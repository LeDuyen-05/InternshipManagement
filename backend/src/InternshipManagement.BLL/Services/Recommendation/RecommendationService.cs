using System.Text.RegularExpressions;
using InternshipManagement.BLL.Common;
using InternshipManagement.BLL.DTOs.Recommendation;
using InternshipManagement.DAL;
using Microsoft.EntityFrameworkCore;

namespace InternshipManagement.BLL.Services.Recommendation;

// Hai API gợi ý dùng chung bộ lọc vị trí và cách xếp hạng.
public class RecommendationService(AppDbContext db, TimeProvider? clock = null, ILtrScorer? scorer = null)
{
    private readonly TimeProvider _clock = clock ?? TimeProvider.System;
    private static void Validate(string? round, int k)
    {
        if (string.IsNullOrWhiteSpace(round)) throw new ArgumentException("Vui lòng chọn đợt thực tập để xem gợi ý.");
        if (k is < 1 or > 20) throw new ArgumentException("Top-K phải là số nguyên từ 1 đến 20.");
    }

    public async Task<RecommendationResponse> RecommendAsync(string maSV, int k = 5, bool persist = false, string? maDot = null, CancellationToken cancellationToken = default)
    {
        Validate(maDot, k);
        if (persist) throw new InvalidOperationException("Chưa lưu gợi ý vào bảng cũ vì bảng này không có mã đợt/phiên bản hồ sơ. Hãy dùng kết quả tính trực tiếp theo đợt.");
        var student = await db.SinhViens.AsNoTracking().Include(x => x.HoSoNangLuc).SingleOrDefaultAsync(x => x.MaSV == maSV)
            ?? throw new KeyNotFoundException("Không tìm thấy sinh viên.");
        var round = await db.DotThucTaps.AsNoTracking().SingleOrDefaultAsync(x => x.MaSo == maDot)
            ?? throw new KeyNotFoundException("Không tìm thấy đợt thực tập.");
        var state = await db.ChotDotThucTaps.AsNoTracking().SingleOrDefaultAsync(x => x.MaDot == maDot);
        RecommendationResponse Empty(string message, int count = 0) => new(student.MaSV, student.HoTen, student.HoSoNangLuc?.MaHoSo ?? "CHUA_CO_HO_SO", k, [], round.MaSo, count, message);
        if (round.TrangThai != "DangDienRa" || (state is not null && state.TrangThai != "ChuaChot"))
            return Empty("Đợt không mở tiếp nhận mới hoặc đã chốt; không gợi ý đăng ký mới trong đợt này.");

        var eligible = (await new Admin.CompanyRoundService(db, _clock).AvailableAsync(maDot))
            .Where(x => !string.IsNullOrWhiteSpace(x.YeuCau)).OrderBy(x => x.MaCongTy, StringComparer.Ordinal)
            .ThenBy(x => x.MaViTri, StringComparer.Ordinal).ToList();
        if (eligible.Count == 0) return Empty("Chưa có công ty/JD hợp lệ còn nhận đăng ký trong đợt đang chọn.");

        var eligibleCompanyCount = eligible.Select(x => x.MaCongTy).Distinct().Count();
        // GET không tạo hồ sơ hoặc tự gán GPA/chuyên ngành mặc định.
        var actualFields = new[] { student.KyNang, student.CongNghe, student.DuAnDaThucHien, student.HoSoNangLuc?.NDHoSo };
        if (actualFields.All(string.IsNullOrWhiteSpace)) return Empty("Hãy cập nhật kỹ năng, công nghệ, dự án hoặc mô tả năng lực để nhận gợi ý.", eligibleCompanyCount);
        static string Text(InternshipManagement.DAL.Entities.SinhVien sv) => string.Join(" . ",
            new[] { sv.HoSoNangLuc?.NDHoSo, sv.KyNang, sv.CongNghe, sv.DuAnDaThucHien, sv.ChuyenNganh }.Where(x => !string.IsNullOrWhiteSpace(x)));
        var profileText = Text(student);
        var query = Tokenize(profileText);
        if (query.Count == 0) return Empty("Hồ sơ chưa có nội dung năng lực có thể đối sánh.", eligibleCompanyCount);
        var jobs = eligible.Select((x, index) => new LtrJob(index.ToString(System.Globalization.CultureInfo.InvariantCulture), x.ViTriTuyen ?? "", x.YeuCau!)).ToList();
        var attempt = scorer is null ? new LtrAttempt(null, "Disabled") : await scorer.ScoreAsync(
            new(profileText, student.Gpa is null ? null : (double)student.Gpa.Value), jobs, cancellationToken);
        cancellationToken.ThrowIfCancellationRequested();
        // Kiểm tra lại JD sau khi tính điểm vì hạn và chỉ tiêu có thể vừa thay đổi.
        var latest = (await new Admin.CompanyRoundService(db, _clock).AvailableAsync(maDot))
            .Where(x => !string.IsNullOrWhiteSpace(x.YeuCau)).OrderBy(x => x.MaCongTy, StringComparer.Ordinal).ThenBy(x => x.MaViTri, StringComparer.Ordinal).ToList();
        if (latest.Count == 0) return Empty("Không còn JD hợp lệ nhận đăng ký trong đợt; danh sách vừa được cập nhật.");
        var latestStudent = await db.SinhViens.AsNoTracking().Include(x => x.HoSoNangLuc).SingleAsync(x => x.MaSV == maSV, cancellationToken);
        static (string, string?, string?, string?) OfferKey(InternshipManagement.BLL.DTOs.DangKyThucTap.CongTyDto offer) =>
            (offer.MaCongTy, offer.MaViTri, offer.ViTriTuyen, offer.YeuCau);
        var originalOfferIds = eligible.Select((offer, index) => (Key: OfferKey(offer), Id: index.ToString(System.Globalization.CultureInfo.InvariantCulture)))
            .ToDictionary(x => x.Key, x => x.Id);
        if (Text(latestStudent) != profileText || latestStudent.Gpa != student.Gpa || latest.Any(x => !originalOfferIds.ContainsKey(OfferKey(x))))
            attempt = new(null, "InputChanged");
        var scoreByOffer = attempt.Items?.ToDictionary(x => x.Id, StringComparer.Ordinal);
        eligible = latest;
        student = latestStudent;
        query = Tokenize(Text(student));
        if (new[] { student.KyNang, student.CongNghe, student.DuAnDaThucHien, student.HoSoNangLuc?.NDHoSo }.All(string.IsNullOrWhiteSpace) || query.Count == 0)
            return Empty("Hãy cập nhật nội dung năng lực để nhận gợi ý.");
        eligibleCompanyCount = eligible.Select(x => x.MaCongTy).Distinct().Count();
        var scored = scoreByOffer is not null;
        var embedded = scored && attempt.IsEmbedded;
        var trained = scored && !embedded;
        var documents = eligible.Select(x => Tokenize(x.ViTriTuyen + " " + x.YeuCau)).ToList();
        var model = new RankingModel();
        if (!scored) model.Train(documents);
        var ranked = eligible.Select((offer, index) =>
            {
                var score = scored ? scoreByOffer![originalOfferIds[OfferKey(offer)]] : null;
                var cosine = score?.TfidfCosine ?? Math.Clamp(model.Score(query, documents[index]), 0, 1);
                return new { Offer = offer, Document = documents[index], Score = score?.RankingScore ?? cosine, Cosine = cosine };
            })
            .Where(x => double.IsFinite(x.Score) && (scored || x.Score > 0)).OrderByDescending(x => x.Score).ThenBy(x => x.Offer.MaViTri, StringComparer.Ordinal)
            .GroupBy(x => x.Offer.MaCongTy).Select(g => g.First()).OrderByDescending(x => x.Score).ThenBy(x => x.Offer.MaCongTy, StringComparer.Ordinal)
            .Take(k).Select((x, index) => new RecommendationItem(x.Offer.MaCongTy, x.Offer.TenCongTy,
                Math.Round(x.Cosine, 6), scored ? null : Math.Round(x.Score * 100, 2), index + 1, x.Offer.YeuCau!, round.MaSo,
                x.Offer.ViTriTuyen!, x.Offer.SoLuongNhan ?? 0,
                ExtractMatchedSkills(query.Keys, x.Document.Keys, x.Offer.ViTriTuyen + " " + x.Offer.YeuCau), x.Offer.MaViTri,
                scored ? x.Score : null, x.Offer.DaTiepNhan, x.Offer.ConLai, x.Offer.HanDangKy, x.Offer.DiaChi)).ToList();
        return new(student.MaSV, student.HoTen, student.HoSoNangLuc?.MaHoSo ?? "CHUA_CO_HO_SO", k, ranked, round.MaSo,
            eligibleCompanyCount, ranked.Count == 0 ? "Chưa tìm thấy nội dung hồ sơ khớp với JD đang mở trong đợt. Có thể tìm công ty hoặc liên hệ Khoa hỗ trợ."
                : embedded ? "Đang dùng LambdaMART nhúng với đặc trưng xấp xỉ để vận hành trên hosting; kết quả thực nghiệm trong báo cáo được đo trên pipeline Python đầy đủ (TF-IDF, LSA, SBERT)."
                : trained ? "Gợi ý LambdaMART tham khảo, huấn luyện/đánh giá trên nhãn luật; chưa có đánh giá người chấm độc lập."
                : "Đang dùng TF-IDF/cosine tham khảo" + (attempt.FallbackReason == "Disabled" ? "; dịch vụ mô hình chưa bật." : "; dịch vụ mô hình chưa sẵn sàng hoặc dữ liệu vừa đổi."),
            embedded ? "LambdaMART nhúng với đặc trưng xấp xỉ"
                : trained ? "LightGBM LambdaMART v3 (six_features_wide)" : "TF-IDF + cosine (baseline tham khảo)",
            embedded ? "EmbeddedApproximation" : trained ? "TrainedModel" : attempt.FallbackReason == "Disabled" ? "BaselineOnly" : "BaselineFallback", trained,
            embedded ? "Điểm xếp hạng từ LambdaMART nhúng (đặc trưng xấp xỉ), không phải xác suất trúng tuyển."
                : trained ? "Điểm xếp hạng, không phải phần trăm hoặc xác suất trúng tuyển." : "Độ tương đồng nội dung, không phải xác suất trúng tuyển.",
            scored ? attempt.ModelVersion : null, scored ? null : attempt.FallbackReason);
    }

    public async Task<EvaluationResponse> EvaluateAsync(string maSV, int k = 5, string? maDot = null)
    {
        Validate(maDot, k);
        if (!await db.SinhViens.AnyAsync(x => x.MaSV == maSV)) throw new KeyNotFoundException("Không tìm thấy sinh viên.");
        if (!await db.DotThucTaps.AnyAsync(x => x.MaSo == maDot)) throw new KeyNotFoundException("Không tìm thấy đợt thực tập.");
        // NDCG được đánh giá trên bộ dữ liệu riêng, không tính từ đăng ký hiện tại.
        return new(k);
    }

    private static readonly Regex TokenRx = new(@"[\p{L}\p{N}][\p{L}\p{N}#+]*", RegexOptions.Compiled);
    private static readonly HashSet<string> StopWords = new(StringComparer.OrdinalIgnoreCase)
        { "và", "của", "với", "cho", "các", "một", "là", "có", "được", "trong", "tại", "the", "and", "of", "for", "with", "to", "in", "a", "an" };
    private static readonly HashSet<string> ShortAllow = new(StringComparer.OrdinalIgnoreCase) { "c", "r" };
    private static readonly HashSet<string> LoneVietnameseNoise = new(StringComparer.OrdinalIgnoreCase)
    {
        "kỹ", "sư", "viên", "thực", "tập", "sinh", "lập", "trình", "phần", "mềm", "hệ", "thống", "ứng", "dụng",
        "công", "nghệ", "thông", "tin", "dữ", "liệu", "xử", "lý", "phân", "tích", "quản", "kiểm", "thử",
        "ngôn", "ngữ", "tự", "nhiên", "trí", "tuệ", "nhân", "tạo", "học", "máy", "mạng", "an", "toàn",
        "tối", "ưu", "phát", "triển", "thiết", "kế", "tích", "hợp", "quy", "điện", "toán", "đám", "mây",
        "di", "động", "thanh", "giải", "pháp", "kinh", "nghiệm", "yêu", "cầu", "tốt", "cơ", "bản", "chuyên", "ngành",
        "thuật", "khoa", "sở", "bảo", "mật", "khai", "phá", "kiến", "trúc", "dịch", "vụ", "trực", "quan", "hóa"
    };

    private static List<string> ExtractMatchedSkills(IEnumerable<string> queryKeys, IEnumerable<string> docKeys, string offerText)
    {
        var matched = new HashSet<string>(queryKeys.Intersect(docKeys, StringComparer.Ordinal), StringComparer.Ordinal);
        if (matched.Count == 0) return [];

        var lower = (offerText ?? "").ToLowerInvariant();
        var matches = TokenRx.Matches(lower);
        var phrases = new List<string>();
        var seen = new HashSet<string>(StringComparer.Ordinal);

        for (var i = 0; i < matches.Count; i++)
        {
            var token = matches[i].Value;
            if (!matched.Contains(token)) continue;

            var parts = new List<string> { token };
            var end = matches[i].Index + matches[i].Length;
            while (i + 1 < matches.Count)
            {
                var next = matches[i + 1];
                var between = lower[end..next.Index];
                // Chỉ ghép các âm tiết tiếng Việt đã biết; giữ các công nghệ cạnh nhau thành mục riêng.
                if (between.Length > 0 && between.All(char.IsWhiteSpace) && matched.Contains(next.Value)
                    && LoneVietnameseNoise.Contains(parts[^1]) && LoneVietnameseNoise.Contains(next.Value))
                {
                    parts.Add(next.Value);
                    end = next.Index + next.Length;
                    i++;
                }
                else break;
            }

            if (parts.Count == 1 && LoneVietnameseNoise.Contains(parts[0])) continue;
            var phrase = string.Join(' ', parts);
            if (seen.Add(phrase)) phrases.Add(phrase);
        }

        return phrases.OrderBy(t => t, StringComparer.Ordinal).Take(12).ToList();
    }

    private static Dictionary<string, double> Tokenize(string text) => TokenRx.Matches(text.ToLowerInvariant()).Select(x => x.Value)
        .Where(x => !StopWords.Contains(x) && (x.Length > 1 || ShortAllow.Contains(x)))
        .GroupBy(x => x, StringComparer.Ordinal).ToDictionary(g => g.Key, g => (double)g.Count(), StringComparer.Ordinal);
}
