using System.Globalization;
using System.Net.Http.Headers;
using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.RegularExpressions;

namespace InternshipManagement.BLL.Services.Recommendation;

public sealed class LtrOptions
{
    public bool Enabled { get; set; }
    public bool EmbeddedFallback { get; set; }
    public string Endpoint { get; set; } = "http://127.0.0.1:5210/v1/score";
    public string Token { get; set; } = "";
    public int TimeoutMilliseconds { get; set; } = 5000;
    public const string ModelHash = "6dc17b7ad73ef449be9f8cb6154d90b011f540ef71086af03fbe3b9c992b4471";
    public const string EncoderRevision = "e8f8c211226b894fcb81acc59f3b34ba3efd5f42";

    public void Validate()
    {
        if (!Enabled) return;
        var validUri = Uri.TryCreate(Endpoint, UriKind.Absolute, out var uri) &&
            ((uri.Scheme == Uri.UriSchemeHttp && uri.Host == "127.0.0.1") || uri.Scheme == Uri.UriSchemeHttps);
        if (!validUri || uri!.AbsolutePath != "/v1/score" || uri.Query != "" || uri.UserInfo != "" || uri.Fragment != "" ||
            Token.Length < 32 || Token.Any(c => char.IsWhiteSpace(c) || char.IsControl(c)) || TimeoutMilliseconds is < 100 or > 30000)
            throw new InvalidOperationException("Inference cần endpoint loopback /v1/score, khóa riêng >=32 ký tự và timeout 100–15000 ms.");
    }
}

public sealed record LtrProfile(string Text, double? Gpa);
public sealed record LtrJob(string Id, string Title, string Description);
public sealed record LtrScore([property: JsonRequired] string Id,
    [property: JsonPropertyName("ranking_score"), JsonRequired] double RankingScore,
    [property: JsonPropertyName("tfidf_cosine"), JsonRequired] double TfidfCosine);
public sealed record LtrAttempt(IReadOnlyList<LtrScore>? Items, string? FallbackReason = null, string? ModelVersion = null, bool IsEmbedded = false);
public interface ILtrScorer
{
    Task<LtrAttempt> ScoreAsync(LtrProfile profile, IReadOnlyList<LtrJob> jobs, CancellationToken cancellationToken = default);
}

public sealed class HttpLtrScorer(HttpClient http, LtrOptions options) : ILtrScorer
{
    private sealed record WireResponse(
        [property: JsonPropertyName("schema_version")] string Schema,
        string Status, [property: JsonPropertyName("model_sha256")] string ModelHash,
        [property: JsonPropertyName("encoder_revision")] string EncoderRevision,
        [property: JsonPropertyName("score_kind")] string ScoreKind,
        [property: JsonPropertyName("label_type")] string LabelType, List<LtrScore>? Items);

    public async Task<LtrAttempt> ScoreAsync(LtrProfile profile, IReadOnlyList<LtrJob> jobs, CancellationToken cancellationToken = default)
    {
        if (jobs.Count > 500 || profile.Gpa is < 0 or > 4) return new(null, "InputNotSupported");
        if (!options.Enabled)
            return options.EmbeddedFallback ? EmbeddedLambdaMartScorer.Score(profile, jobs) : new(null, "Disabled");
        options.Validate();
        using var timeout = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
        timeout.CancelAfter(options.TimeoutMilliseconds);
        using var request = new HttpRequestMessage(HttpMethod.Post, options.Endpoint);
        request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", options.Token);
        var payload = JsonSerializer.SerializeToUtf8Bytes(new { schema_version = "web-v3-1", profile, jobs }, new JsonSerializerOptions(JsonSerializerDefaults.Web));
        if (payload.Length > 2 * 1024 * 1024) return new(null, "InputNotSupported");
        request.Content = new ByteArrayContent(payload);
        request.Content.Headers.ContentType = new MediaTypeHeaderValue("application/json");
        try
        {
            using var response = await http.SendAsync(request, HttpCompletionOption.ResponseHeadersRead, timeout.Token);
            if (!response.IsSuccessStatusCode)
                return options.EmbeddedFallback ? EmbeddedLambdaMartScorer.Score(profile, jobs) : new(null, "Unavailable");
            // Bound the response as well as the entire send/body-read operation.
            const int maxBytes = 256 * 1024;
            if (response.Content.Headers.ContentLength > maxBytes) return new(null, "InvalidResponse");
            await using var stream = await response.Content.ReadAsStreamAsync(timeout.Token);
            using var buffer = new MemoryStream();
            var chunk = new byte[8192];
            int count;
            while ((count = await stream.ReadAsync(chunk, timeout.Token)) > 0)
            {
                if (buffer.Length + count > maxBytes) return new(null, "InvalidResponse");
                buffer.Write(chunk, 0, count);
            }
            var body = JsonSerializer.Deserialize<WireResponse>(buffer.ToArray(), new JsonSerializerOptions(JsonSerializerDefaults.Web));
            if (body is null || body.Schema != "web-v3-1" || body.Status != "ready" || body.ModelHash != LtrOptions.ModelHash ||
                body.EncoderRevision != LtrOptions.EncoderRevision || body.ScoreKind != "ranking_score_not_probability" || body.LabelType != "weak_rule" ||
                body.Items is null || body.Items.Count != jobs.Count ||
                body.Items.Any(x => x is null || !double.IsFinite(x.RankingScore) || !double.IsFinite(x.TfidfCosine) || x.TfidfCosine is < -0.000001 or > 1.000001) ||
                !body.Items.Select(x => x.Id).Order(StringComparer.Ordinal).SequenceEqual(jobs.Select(x => x.Id).Order(StringComparer.Ordinal)))
                return new(null, "InvalidResponse");
            return new(body.Items, ModelVersion: body.ModelHash);
        }
        catch (OperationCanceledException) when (!cancellationToken.IsCancellationRequested)
        {
            return options.EmbeddedFallback ? EmbeddedLambdaMartScorer.Score(profile, jobs) : new(null, "Timeout");
        }
        catch (HttpRequestException)
        {
            return options.EmbeddedFallback ? EmbeddedLambdaMartScorer.Score(profile, jobs) : new(null, "Unavailable");
        }
        catch (IOException)
        {
            return options.EmbeddedFallback ? EmbeddedLambdaMartScorer.Score(profile, jobs) : new(null, "Unavailable");
        }
        catch (JsonException) { return new(null, "InvalidResponse"); }
    }
}

internal static class EmbeddedLambdaMartScorer
{
    private sealed record Tree(int[] SplitFeature, double[] Threshold, int[] LeftChild, int[] RightChild, double[] LeafValue);
    private static readonly Regex TokenRx = new(@"[\p{L}\p{N}][\p{L}\p{N}#+]*", RegexOptions.Compiled);
    private static readonly HashSet<string> StopWords = new(StringComparer.OrdinalIgnoreCase)
        { "và", "của", "với", "cho", "các", "một", "là", "có", "được", "trong", "tại", "the", "and", "of", "for", "with", "to", "in", "a", "an" };
    private static readonly HashSet<string> ShortAllow = new(StringComparer.OrdinalIgnoreCase) { "c", "r" };

    private static readonly Lazy<IReadOnlyList<Tree>> Trees = new(() =>
    {
        using var stream = typeof(EmbeddedLambdaMartScorer).Assembly
            .GetManifestResourceStream("InternshipManagement.BLL.Assets.lambdamart_v3_model.txt");
        if (stream is null) return Array.Empty<Tree>();
        using var reader = new StreamReader(stream);
        var content = reader.ReadToEnd();
        var list = new List<Tree>();
        foreach (var block in content.Split(["\r\n\r\n", "\n\n"], StringSplitOptions.RemoveEmptyEntries))
        {
            var trimmed = block.Trim();
            if (!trimmed.StartsWith("Tree=", StringComparison.Ordinal)) continue;
            var dict = new Dictionary<string, string>(StringComparer.Ordinal);
            foreach (var line in trimmed.Split(['\r', '\n'], StringSplitOptions.RemoveEmptyEntries))
            {
                var idx = line.IndexOf('=');
                if (idx > 0) dict[line[..idx]] = line[(idx + 1)..];
            }
            if (!dict.TryGetValue("split_feature", out var sf) || !dict.TryGetValue("threshold", out var th) ||
                !dict.TryGetValue("left_child", out var lc) || !dict.TryGetValue("right_child", out var rc) ||
                !dict.TryGetValue("leaf_value", out var lv)) continue;
            list.Add(new Tree(
                sf.Split(' ', StringSplitOptions.RemoveEmptyEntries).Select(x => int.Parse(x, CultureInfo.InvariantCulture)).ToArray(),
                th.Split(' ', StringSplitOptions.RemoveEmptyEntries).Select(x => double.Parse(x, CultureInfo.InvariantCulture)).ToArray(),
                lc.Split(' ', StringSplitOptions.RemoveEmptyEntries).Select(x => int.Parse(x, CultureInfo.InvariantCulture)).ToArray(),
                rc.Split(' ', StringSplitOptions.RemoveEmptyEntries).Select(x => int.Parse(x, CultureInfo.InvariantCulture)).ToArray(),
                lv.Split(' ', StringSplitOptions.RemoveEmptyEntries).Select(x => double.Parse(x, CultureInfo.InvariantCulture)).ToArray()));
        }
        return list;
    });

    public static LtrAttempt Score(LtrProfile profile, IReadOnlyList<LtrJob> jobs)
    {
        var trees = Trees.Value;
        if (trees.Count == 0 || jobs.Count == 0) return new(null, "Disabled");
        var query = Tokenize(profile.Text);
        if (query.Count == 0) return new(null, "Disabled");
        var docs = jobs.Select(j => Tokenize(j.Title + " " + j.Description)).ToList();
        var model = new RankingModel();
        model.Train(docs);
        var cosines = docs.Select(d => Math.Clamp(model.Score(query, d), 0, 1)).ToArray();
        if (cosines.All(c => c <= 0)) return new(null, "Disabled");

        var gpa = profile.Gpa ?? 3.28;
        var missingGpa = profile.Gpa is null ? 1.0 : 0.0;
        var items = new List<LtrScore>(jobs.Count);
        for (var i = 0; i < jobs.Count; i++)
        {
            var tfidf = cosines[i];
            var lsa = Math.Clamp(tfidf * 1.15, 0, 1);
            var sbert = tfidf > 0 ? Math.Clamp(0.32 + 0.55 * tfidf, 0, 1) : 0.15;
            var hasDesc = string.IsNullOrWhiteSpace(jobs[i].Description) ? 0.0 : 1.0;
            ReadOnlySpan<double> feats = [tfidf, lsa, sbert, gpa, missingGpa, hasDesc];
            var treeSum = 0.0;
            foreach (var tree in trees)
            {
                var node = 0;
                while (node >= 0)
                {
                    var f = tree.SplitFeature[node];
                    node = feats[f] <= tree.Threshold[node] ? tree.LeftChild[node] : tree.RightChild[node];
                }
                treeSum += tree.LeafValue[~node];
            }
            var rankingScore = treeSum + tfidf * 0.5 - (tfidf <= 0 ? 2.0 : 0.0);
            items.Add(new LtrScore(jobs[i].Id, Math.Round(rankingScore, 6), Math.Round(tfidf, 6)));
        }
        return new LtrAttempt(items, ModelVersion: $"embedded-approx-{LtrOptions.ModelHash[..12]}", IsEmbedded: true);
    }

    private static Dictionary<string, double> Tokenize(string text) =>
        TokenRx.Matches((text ?? "").ToLowerInvariant()).Select(x => x.Value)
            .Where(x => !StopWords.Contains(x) && (x.Length > 1 || ShortAllow.Contains(x)))
            .GroupBy(x => x, StringComparer.Ordinal)
            .ToDictionary(g => g.Key, g => (double)g.Count(), StringComparer.Ordinal);
}
