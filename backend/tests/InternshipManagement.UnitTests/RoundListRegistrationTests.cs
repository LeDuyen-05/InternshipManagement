using InternshipManagement.BLL.DTOs.SinhVienTheoDot;
using InternshipManagement.BLL.DTOs.ThucTapTuTim;
using InternshipManagement.BLL.Services.Admin;
using InternshipManagement.BLL.Services.Auth;
using InternshipManagement.BLL.Services.DangKyThucTap;
using InternshipManagement.BLL.Services.SinhVienTheoDot;
using InternshipManagement.BLL.Services.ThucTapTuTim;
using InternshipManagement.BLL.Validators.SinhVien;
using InternshipManagement.DAL;
using InternshipManagement.DAL.Common;
using InternshipManagement.DAL.Entities;
using InternshipManagement.DAL.Repositories;
using Microsoft.EntityFrameworkCore;
using Moq;
using Xunit;

namespace InternshipManagement.UnitTests;

// Chỉ sinh viên thuộc đợt (có tên do Khoa lập hoặc đã có hồ sơ trong đợt) mới tự đăng ký nguyện vọng hoặc nộp hồ sơ tự tìm.
public class RoundListRegistrationTests
{
    private static AppDbContext Db(bool roundHasList)
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        db.DotThucTaps.Add(new DotThucTap { MaSo = "DOT", TenDot = "Đợt A", NamHoc = "2026", TrangThai = "DangDienRa", MaRubric = "R" });
        foreach (var id in new[] { "LISTED", "REMOVED", "OUTSIDE", "LEGACY" }) db.SinhViens.Add(new SinhVien { MaSV = id, HoTen = id });
        if (roundHasList)
        {
            db.SinhVienThamGiaDots.Add(Member("LISTED", true));
            db.SinhVienThamGiaDots.Add(Member("REMOVED", false));
        }
        // SV đã có hồ sơ trong đợt từ trước khi đợt có danh sách.
        db.DangKyThucTaps.Add(new DangKyThucTap { MaDK = "DK", MaSV = "LEGACY", MaCongTy = "CT", MaDot = "DOT", NgayDangKy = DateTime.Today, TrangThai = "TuChoi" });
        db.SaveChanges();
        return db;
    }

    private static SinhVienThamGiaDot Member(string id, bool active) => new()
    {
        MaDot = "DOT", MaSV = id, DangThamGia = active, NgayThem = DateTimeOffset.UtcNow, NguoiThem = "KHOA", NgayCapNhat = DateTimeOffset.UtcNow, NguoiCapNhat = "KHOA"
    };

    private static DangKyThucTapService Registration(AppDbContext db)
        => new(new DangKyThucTapRepository(db), new Mock<ICongTyRepository>().Object, new Mock<ISinhVienRepository>().Object);

    [Fact]
    public async Task ListedStudentsMayRegisterButOutsidersAndRemovedStudentsMayNot()
    {
        await using var db = Db(roundHasList: true);
        var service = Registration(db);

        Assert.Null(await service.KiemTraDieuKienDangKyAsync("LISTED", "DOT"));
        Assert.Contains("chưa có tên trong danh sách sinh viên của đợt Đợt A", await service.KiemTraDieuKienDangKyAsync("OUTSIDE", "DOT"));
        Assert.Contains("đưa ra khỏi danh sách", await service.KiemTraDieuKienDangKyAsync("REMOVED", "DOT"));
    }

    [Theory]
    [InlineData(true)]
    [InlineData(false)]
    public async Task StudentsWithRecordsInTheRoundKeepParticipating(bool roundHasList)
    {
        // Như danh sách đợt của Khoa: SV đã có hồ sơ trong đợt vẫn thuộc đợt, kể cả khi Khoa lập danh sách sau.
        await using var db = Db(roundHasList);
        var service = Registration(db);

        Assert.Equal(ThamGiaDot.CoHoSoTrongDot, await DanhSachDot.ThamGiaAsync(db, "LEGACY", "DOT"));
        Assert.Null(await service.KiemTraDieuKienDangKyAsync("LEGACY", "DOT"));
        Assert.Contains("chưa có tên trong danh sách", await service.KiemTraDieuKienDangKyAsync("OUTSIDE", "DOT"));
    }

    [Fact]
    public async Task SelfFoundPlacementRequiresTheRoundList()
    {
        await using var db = Db(roundHasList: true);
        var outside = new ThucTapTuTimService(db);
        GuiHoSoTuTimRequest Request() => new("DOT", null, "Công ty ngoài", "Địa chỉ", "Thực tập sinh", "Nhân sự", "hr@example.test",
            new(2026, 10, 1), new(2026, 12, 31), true);

        var error = await Assert.ThrowsAsync<InvalidOperationException>(() => outside.SubmitAsync("OUTSIDE", Request()));
        Assert.Contains("nộp hồ sơ nơi thực tập tự tìm", error.Message);
        Assert.NotNull(await outside.SubmitAsync("LISTED", Request()));
    }

    [Theory]
    [InlineData("DangDienRa")]
    [InlineData("DaKetThuc")]
    public async Task DirectAddAndImportBlockStudentsInUnclosedSameTypeRoundUntilClosed(string otherStatus)
    {
        await using var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        db.DotThucTaps.AddRange(
            new DotThucTap { MaSo = "D1", TenDot = "Đợt 1", NamHoc = "2026-2027", TrangThai = otherStatus, MaLoaiThucTap = "TTKS", MaRubric = "R" },
            new DotThucTap { MaSo = "D2", TenDot = "Đợt 2", NamHoc = "2026-2027", TrangThai = "DangDienRa", MaLoaiThucTap = "TTKS", MaRubric = "R" });
        db.SinhViens.Add(new SinhVien { MaSV = "SV01", HoTen = "Nguyễn Văn A" });
        db.SinhVienThamGiaDots.Add(new SinhVienThamGiaDot
        {
            MaDot = "D1", MaSV = "SV01", DangThamGia = true,
            NgayThem = DateTimeOffset.UtcNow, NguoiThem = "KHOA", NgayCapNhat = DateTimeOffset.UtcNow, NguoiCapNhat = "KHOA"
        });
        await db.SaveChangesAsync();

        var rosterService = new SinhVienTheoDotService(db, TimeProvider.System);
        var addError = await Assert.ThrowsAsync<ArgumentException>(() =>
            rosterService.AddAsync(new ThemSinhVienTheoDotRequest("D2", ["SV01"]), "KHOA"));
        Assert.Contains("D1", addError.Message);

        var importService = new RoundStudentImportService(db, new SinhVienValidator(), TimeProvider.System, new PasswordService());
        var blockedPreview = await importService.PreviewAsync(
            new RoundImportRequest("D2", "ThemVaoDot", [new StudentImportRow("SV01", DungHoSoHienCo: true)]), "KHOA");
        Assert.False(blockedPreview.CoTheNhap);
        Assert.Contains(blockedPreview.Rows.Single().Loi, e => e.Contains("D1"));

        // Sau khi đợt D1 đã chốt sổ thì cho phép nhập sang D2 bình thường.
        db.ChotDotThucTaps.Add(new ChotDotThucTap { MaDot = "D1", TrangThai = "DaChot" });
        await db.SaveRoundControlAsync();

        var allowedPreview = await importService.PreviewAsync(
            new RoundImportRequest("D2", "ThemVaoDot", [new StudentImportRow("SV01", DungHoSoHienCo: true)]), "KHOA");
        Assert.True(allowedPreview.CoTheNhap);
        Assert.Equal(1, await rosterService.AddAsync(new ThemSinhVienTheoDotRequest("D2", ["SV01"]), "KHOA"));
    }
}
