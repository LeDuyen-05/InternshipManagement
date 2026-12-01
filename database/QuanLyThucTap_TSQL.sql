-- ============================================================
-- HỆ THỐNG QUẢN LÝ THỰC TẬP TỐT NGHIỆP
-- T-SQL khởi tạo QuanLyThucTap cho backend. Chỉ chạy trên CSDL rỗng.
-- ============================================================

USE master;
GO

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'QuanLyThucTap')
BEGIN
    CREATE DATABASE QuanLyThucTap
    COLLATE Vietnamese_CI_AS;
END
GO

USE QuanLyThucTap;
GO

SET QUOTED_IDENTIFIER ON;
GO

-- ============================================================
-- CHỈ KHỞI TẠO CSDL RỖNG. Chạy lại giữ nguyên dữ liệu hiện có.
-- Khi bị chặn, mở kết nối/query mới trước khi chạy script khác (NOEXEC ON).
IF DB_ID() <= 4 OR EXISTS (SELECT 1 FROM sys.tables)
BEGIN
    RAISERROR(N'CSDL đã có bảng. Dừng để bảo toàn dữ liệu; hãy dùng CSDL rỗng.', 16, 1);
    SET NOEXEC ON;
END;
GO

-- ============================================================
-- BẢNG 1: GIANGVIEN
-- Lưu thông tin giảng viên hướng dẫn thực tập
-- ============================================================
CREATE TABLE GIANGVIEN (
    maGV            NVARCHAR(20)    NOT NULL,
    hoTen           NVARCHAR(100)   NOT NULL,
    chuyenMon       NVARCHAR(200)   NULL,
    soLuongSVHD     INT             NOT NULL DEFAULT 0,
    chiTieuHD       INT             NOT NULL DEFAULT 10,
    CONSTRAINT PK_GIANGVIEN PRIMARY KEY (maGV)
);
GO

-- ============================================================
-- BẢNG 2: SINHVIEN
-- Lưu thông tin sinh viên tham gia thực tập
-- ============================================================
CREATE TABLE SINHVIEN (
    maSV                NVARCHAR(20)    NOT NULL,
    hoTen               NVARCHAR(100)   NOT NULL,
    lop                 NVARCHAR(50)    NULL,
    khoaHoc             NVARCHAR(20)    NULL,
    gpa                 DECIMAL(3,2)    NULL,
    kyNang              NVARCHAR(500)   NULL,
    chuyenNganh         NVARCHAR(100)   NULL,
    congNghe            NVARCHAR(500)   NULL,
    duAnDaThucHien      NVARCHAR(1000)  NULL,
    CONSTRAINT PK_SINHVIEN PRIMARY KEY (maSV)
);
GO

-- ============================================================
-- BẢNG 4: CONGTY
-- Lưu thông tin công ty tuyển sinh viên thực tập
-- ============================================================
CREATE TABLE CONGTY (
    maCongTy            NVARCHAR(20)    NOT NULL,
    tenCongTy           NVARCHAR(200)   NOT NULL,
    MaSoThue            NVARCHAR(30)    NULL,
    DiaChi              NVARCHAR(500)   NULL,
    viTriTuyen          NVARCHAR(200)   NULL,
    thoiGian            NVARCHAR(100)   NULL,
    soLuongNhan         INT             NULL DEFAULT 0,
    yeuCau              NVARCHAR(2000)  NULL,
    trangThai           NVARCHAR(50)    NOT NULL DEFAULT N'ChoDuyet',
    embeddingYeuCau     NVARCHAR(MAX)   NULL,   -- Vector embedding (JSON array) cho ML gợi ý
    maSVDeXuat          NVARCHAR(20)    NULL,   -- SV tự đề xuất doanh nghiệp (NULL = Khoa/GV đưa vào)
    CONSTRAINT PK_CONGTY PRIMARY KEY (maCongTy),
    CONSTRAINT CK_CONGTY_TRANGTHAI CHECK (trangThai IN (N'ChoDuyet', N'DaDuyet', N'TuChoi', N'DongBang'))
);
GO

-- ============================================================
-- BẢNG 18: VAITRO
-- Lưu vai trò người dùng trong hệ thống
-- ============================================================
CREATE TABLE VAITRO (
    maVaiTro    NVARCHAR(20)    NOT NULL,
    tenVaiTro   NVARCHAR(100)   NOT NULL,
    moTa        NVARCHAR(500)   NULL,
    CONSTRAINT PK_VAITRO PRIMARY KEY (maVaiTro)
);
GO

-- ============================================================
-- BẢNG 10: DOTTHUCTAP
-- Lưu thông tin từng đợt thực tập được tổ chức
-- ============================================================
CREATE TABLE DOTTHUCTAP (
    maSo            NVARCHAR(20)    NOT NULL,
    tenDot          NVARCHAR(200)   NOT NULL,
    namHoc          NVARCHAR(20)    NOT NULL,
    thoiGianBD      DATE            NOT NULL,
    thoiGianKT      DATE            NOT NULL,
    trangThai       NVARCHAR(50)    NOT NULL DEFAULT N'ChuaBatDau',
    maRubric        NVARCHAR(40)    NOT NULL DEFAULT 'CNTT_CLO_V1',
    MaLoaiThucTap   NVARCHAR(20)    NULL,
    TrangThaiDanhSachNoi NVARCHAR(20) NOT NULL CONSTRAINT DF_DOT_DANHSACHNOI DEFAULT N'ChuaCongBo',
    HanDieuChinhNoiThucTap DATETIMEOFFSET NULL,
    MoChamGV DATETIMEOFFSET NULL,
    HanChamGV DATETIMEOFFSET NULL,
    HanChamDN DATETIMEOFFSET NULL,
    PhienBanThoiHan INT NOT NULL DEFAULT 0,
    HanXacNhanSV DATETIMEOFFSET NULL,
    PhienBanXacNhan INT NOT NULL CONSTRAINT DF_DOT_XACNHAN DEFAULT 0,
    CONSTRAINT PK_DOTTHUCTAP PRIMARY KEY (maSo),
    CONSTRAINT CK_DOTTHUCTAP_THOIGIAN  CHECK (thoiGianKT >= thoiGianBD),
    CONSTRAINT CK_DOTTHUCTAP_TRANGTHAI CHECK (trangThai IN (N'ChuaBatDau', N'DangDienRa', N'DaKetThuc'))
);
GO

-- ============================================================
-- Danh sách SV tham gia đợt do Khoa chủ động thêm (không tự gán toàn bộ SV).
CREATE TABLE NHATKYTHOIHAN (
    MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
    MaDot NVARCHAR(20) NOT NULL,
    Loai NVARCHAR(30) NOT NULL,
    Truoc NVARCHAR(MAX) NOT NULL,
    Sau NVARCHAR(MAX) NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    CONSTRAINT FK_NKTH_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo)
);
GO

CREATE TABLE CONGTYTHEODOT (
    MaGVGioiThieu NVARCHAR(20) NULL,
    MaCongTy NVARCHAR(20) NOT NULL, MaDot NVARCHAR(20) NOT NULL,
    ViTriTuyen NVARCHAR(500) NOT NULL, YeuCau NVARCHAR(MAX) NOT NULL,
    SoLuongNhan INT NOT NULL, MoDangKy DATETIMEOFFSET NOT NULL, HanDangKy DATETIMEOFFSET NOT NULL,
    HoatDong BIT NOT NULL DEFAULT 1, PhienBan INT NOT NULL DEFAULT 0,
    CONSTRAINT PK_CONGTYTHEODOT PRIMARY KEY (MaCongTy,MaDot),
    CONSTRAINT FK_CT_DOT_CT FOREIGN KEY (MaCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_CT_DOT_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_CT_DOT_GV FOREIGN KEY (MaGVGioiThieu) REFERENCES GIANGVIEN(maGV),
    CONSTRAINT CK_CT_DOT_SOLUONG CHECK (SoLuongNhan > 0),
    CONSTRAINT CK_CT_DOT_HAN CHECK (HanDangKy > MoDangKy)
);
GO

CREATE TABLE VITRITHEODOT (
    MaViTri NVARCHAR(40) NOT NULL PRIMARY KEY,
    MaCongTy NVARCHAR(20) NOT NULL, MaDot NVARCHAR(20) NOT NULL,
    TenViTri NVARCHAR(500) NOT NULL, YeuCau NVARCHAR(MAX) NOT NULL,
    SoLuongNhan INT NOT NULL CHECK (SoLuongNhan > 0), HoatDong BIT NOT NULL DEFAULT 1,
    CONSTRAINT UQ_VT_SCOPE UNIQUE (MaViTri,MaCongTy,MaDot),
    CONSTRAINT FK_VT_KEHOACH FOREIGN KEY (MaCongTy,MaDot) REFERENCES CONGTYTHEODOT(MaCongTy,MaDot)
);
GO

CREATE TABLE SVTHAMGIADOT (
    MaDot NVARCHAR(20) NOT NULL,
    MaSV NVARCHAR(20) NOT NULL,
    DangThamGia BIT NOT NULL CONSTRAINT DF_SVTGD_ACTIVE DEFAULT 1,
    NgayThem DATETIMEOFFSET NOT NULL,
    NguoiThem NVARCHAR(20) NOT NULL,
    NgayCapNhat DATETIMEOFFSET NOT NULL,
    NguoiCapNhat NVARCHAR(20) NOT NULL,
    CONSTRAINT PK_SVTHAMGIADOT PRIMARY KEY (MaDot, MaSV),
    CONSTRAINT FK_SVTGD_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_SVTGD_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV)
);
GO

-- BẢNG 5: DAIDIENDOANHNGHIEP
-- Lưu thông tin đại diện công ty tham gia hướng dẫn
-- ============================================================
CREATE TABLE DAIDIENDOANHNGHIEP (
    maSo            NVARCHAR(20)    NOT NULL,
    hoTen           NVARCHAR(100)   NOT NULL,
    chucVu          NVARCHAR(100)   NULL,
    email           NVARCHAR(200)   NULL,
    thongTinLienHe  NVARCHAR(500)   NULL,
    maCongTy        NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_DAIDIENDOANHNGHIEP PRIMARY KEY (maSo),
    CONSTRAINT FK_DDDN_CONGTY FOREIGN KEY (maCongTy) REFERENCES CONGTY(maCongTy)
);
GO

-- ============================================================
-- BẢNG 3: GVHUONGDAN
-- Ghi nhận việc phân công giảng viên hướng dẫn sinh viên
-- ============================================================
CREATE TABLE GVHUONGDAN (
    maSo        NVARCHAR(20)    NOT NULL,
    ngayPC      DATE            NOT NULL,
    trangThai   NVARCHAR(50)    NOT NULL DEFAULT N'DangHuongDan',
    maGV        NVARCHAR(20)    NOT NULL,
    maSV        NVARCHAR(20)    NOT NULL,
    maDot       NVARCHAR(20)    NULL,
    CONSTRAINT PK_GVHUONGDAN PRIMARY KEY (maSo),
    CONSTRAINT FK_GVHD_GIANGVIEN FOREIGN KEY (maGV) REFERENCES GIANGVIEN(maGV),
    CONSTRAINT FK_GVHD_SINHVIEN  FOREIGN KEY (maSV) REFERENCES SINHVIEN(maSV),
    CONSTRAINT CK_GVHD_TRANGTHAI CHECK (trangThai IN (N'DangHuongDan', N'HoanThanh', N'HuyBo', N'TamDung'))
);
GO

-- ============================================================
-- BẢNG 7: HOSONANGLUC
-- Lưu hồ sơ năng lực của sinh viên (dùng cho ML gợi ý)
-- ============================================================
CREATE TABLE HOSONANGLUC (
    maHoSo          NVARCHAR(20)    NOT NULL,
    NDHoSo          NVARCHAR(MAX)   NOT NULL,
    ngayCapNhat     DATE            NOT NULL,
    embeddingHoSo   NVARCHAR(MAX)   NULL,   -- Vector embedding (JSON array) cho ML
    FileCV          NVARCHAR(500)   NULL,
    maSV            NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_HOSONANGLUC PRIMARY KEY (maHoSo),
    CONSTRAINT FK_HSNL_SINHVIEN FOREIGN KEY (maSV) REFERENCES SINHVIEN(maSV)
);
GO

-- ============================================================
-- BẢNG 6: GOIYCONGTY
-- Kết quả gợi ý công ty phù hợp từ mô hình ML
-- ============================================================
CREATE TABLE GOIYCONGTY (
    maSo            NVARCHAR(20)    NOT NULL,
    tyLeTuongThich  DECIMAL(5,2)    NOT NULL,   -- 0.00 - 100.00 (%)
    ngayGoiY        DATE            NOT NULL,
    maHoSo          NVARCHAR(20)    NOT NULL,
    maCongTy        NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_GOIYCONGTY PRIMARY KEY (maSo),
    CONSTRAINT FK_GOYCT_HOSONANGLUC FOREIGN KEY (maHoSo)   REFERENCES HOSONANGLUC(maHoSo),
    CONSTRAINT FK_GOYCT_CONGTY      FOREIGN KEY (maCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT CK_GOYCT_TYLE        CHECK (tyLeTuongThich BETWEEN 0 AND 100)
);
GO

-- ============================================================
-- BẢNG 9: PHONGVAN
-- Lưu thông tin buổi phỏng vấn tuyển sinh viên thực tập
-- ============================================================
CREATE TABLE PHONGVAN (
    MaDK NVARCHAR(20) NULL,
    LyDoKetQua NVARCHAR(1000) NULL,
    NguonKetQua NVARCHAR(20) NULL,
    NguoiGhiKetQua NVARCHAR(20) NULL,
    ThoiDiemKetQua DATETIMEOFFSET NULL,
    maPV        NVARCHAR(20)    NOT NULL,
    hinhThuc    NVARCHAR(100)   NULL,
    ngayPV      DATETIME2(0)    NOT NULL,   -- ngày + giờ phỏng vấn
    ketQua      NVARCHAR(50)    NULL,
    maDaiDien   NVARCHAR(20)    NOT NULL,
    maSV        NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_PHONGVAN PRIMARY KEY (maPV),
    CONSTRAINT FK_PV_DAIDIENDOANHNGHIEP FOREIGN KEY (maDaiDien) REFERENCES DAIDIENDOANHNGHIEP(maSo),
    CONSTRAINT FK_PV_SINHVIEN           FOREIGN KEY (maSV)      REFERENCES SINHVIEN(maSV),
    CONSTRAINT CK_PV_KETQUA             CHECK (ketQua IN (N'Dat', N'KhongDat', N'Vang', N'ChuaCoKetQua'))
);
GO

-- ============================================================
-- BẢNG 11: DANGKYTHUCTAP
-- Lưu nguyện vọng đăng ký thực tập của sinh viên
-- ============================================================
CREATE TABLE DANGKYTHUCTAP (
    ViTriDangKy NVARCHAR(500) NULL,
    YeuCauDangKy NVARCHAR(MAX) NULL,
    LyDoKetThuc NVARCHAR(1000) NULL,
    maDK            NVARCHAR(20)    NOT NULL,
    ngayDangKy      DATE            NOT NULL,
    thuTuUuTien     INT             NOT NULL DEFAULT 1,
    trangThai       NVARCHAR(50)    NOT NULL DEFAULT N'ChoDuyet',
    maSV            NVARCHAR(20)    NOT NULL,
    maCongTy        NVARCHAR(20)    NOT NULL,
    maDot           NVARCHAR(20)    NOT NULL,
    MaViTri         NVARCHAR(40)    NULL,
    MaLanHoTro      NVARCHAR(32)    NULL,
    LanDangKy       INT             NOT NULL CONSTRAINT DF_DK_LanDangKy DEFAULT 1,
    KetQuaHoSo      NVARCHAR(20)    NULL,
    CONSTRAINT PK_DANGKYTHUCTAP PRIMARY KEY (maDK),
    CONSTRAINT FK_DKTT_SINHVIEN   FOREIGN KEY (maSV)     REFERENCES SINHVIEN(maSV),
    CONSTRAINT FK_DKTT_CONGTY     FOREIGN KEY (maCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_DKTT_DOTTHUCTAP FOREIGN KEY (maDot)    REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT CK_DKTT_TRANGTHAI  CHECK (trangThai IN (N'ChoDuyet', N'DaDuyet', N'TuChoi')),
    CONSTRAINT CK_DKTT_UUTIEN     CHECK (thuTuUuTien >= 1)
);
GO

-- ============================================================
-- BẢNG 12: PHANBOTHUCTAP
ALTER TABLE PHONGVAN ADD CONSTRAINT FK_PV_DANGKY FOREIGN KEY (MaDK) REFERENCES DANGKYTHUCTAP(maDK);
CREATE INDEX IX_PV_DANGKY ON PHONGVAN(MaDK);
CREATE UNIQUE INDEX UQ_PV_DANGKY_CHO ON PHONGVAN(MaDK) WHERE MaDK IS NOT NULL AND ketQua = N'ChuaCoKetQua';
GO

CREATE TABLE NHATKYPHONGVAN (
    MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
    MaPV NVARCHAR(20) NOT NULL,
    MaDK NVARCHAR(20) NOT NULL,
    KetQuaCu NVARCHAR(50) NULL,
    KetQuaMoi NVARCHAR(50) NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    Nguon NVARCHAR(20) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    CONSTRAINT FK_NKPV_PV FOREIGN KEY (MaPV) REFERENCES PHONGVAN(maPV),
    CONSTRAINT FK_NKPV_DK FOREIGN KEY (MaDK) REFERENCES DANGKYTHUCTAP(maDK)
);
GO

-- Lưu kết quả phân bổ chính thức sinh viên vào công ty
-- ============================================================
CREATE TABLE PHANBOTHUCTAP (
    maPB        NVARCHAR(20)    NOT NULL,
    ngayPhanBo  DATE            NOT NULL,
    trangThai   NVARCHAR(50)    NOT NULL DEFAULT N'ChuaNhanViec',
    maDot       NVARCHAR(20)    NOT NULL,
    maCongTy    NVARCHAR(20)    NOT NULL,
    maSV        NVARCHAR(20)    NOT NULL,
    MaViTri     NVARCHAR(40)    NULL,
    CONSTRAINT PK_PHANBOTHUCTAP PRIMARY KEY (maPB),
    CONSTRAINT FK_PBTT_DOTTHUCTAP FOREIGN KEY (maDot)    REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_PBTT_CONGTY     FOREIGN KEY (maCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_PBTT_SINHVIEN   FOREIGN KEY (maSV)     REFERENCES SINHVIEN(maSV),
    daDuocKhoaDuyet BIT NOT NULL CONSTRAINT DF_PBTT_KHOADUYET DEFAULT 1,
    ngaySVXacNhan DATETIME2 NULL,
    ngayKhoaDuyet DATETIME2 NULL,
    nguoiKhoaDuyet NVARCHAR(20) NULL,
    LyDoHuy NVARCHAR(1000) NULL,
    CanCuHuy NVARCHAR(1000) NULL,
    NguoiHuy NVARCHAR(20) NULL,
    NgayHuy DATETIMEOFFSET NULL,
    TrangThaiXuLyLai NVARCHAR(30) NULL,
    MaPhanBoTruoc NVARCHAR(20) NULL,
    NguonPhanBo NVARCHAR(30) NULL,
    NgayBatDauThucTap DATE NULL,
    NgayKetThucThucTap DATE NULL,
    PhienBanThoiGian INT NOT NULL DEFAULT 0,
    CONSTRAINT FK_PBTT_TRUOC FOREIGN KEY (MaPhanBoTruoc) REFERENCES PHANBOTHUCTAP(maPB),
    CONSTRAINT CK_PBTT_TRANGTHAI  CHECK (trangThai IN (N'ChuaNhanViec', N'ChoKhoaDuyet', N'DangThucTap', N'HoanThanh', N'Huy'))
);
GO

-- ============================================================
-- Nhật ký tiếp nhận hồ sơ trực tiếp, đặt hạn, hủy và phân bổ lại do Khoa xử lý.
CREATE TABLE NHATKYDIEUCHINHTHUCTAP (
    MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
    MaDot NVARCHAR(20) NOT NULL,
    MaSV NVARCHAR(20) NULL,
    MaPhanBo NVARCHAR(20) NULL,
    Loai NVARCHAR(30) NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    CanCu NVARCHAR(1000) NOT NULL,
    NoiDung NVARCHAR(2000) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    CONSTRAINT FK_NKDCTT_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_NKDCTT_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV),
    CONSTRAINT FK_NKDCTT_PB FOREIGN KEY (MaPhanBo) REFERENCES PHANBOTHUCTAP(maPB)
);
CREATE INDEX IX_NKDCTT_DOT_SV ON NHATKYDIEUCHINHTHUCTAP(MaDot, MaSV, ThoiDiem);
GO

-- BẢNG 8: HUONGDANDOANHNGHIEP
-- Ghi nhận đại diện doanh nghiệp hướng dẫn sinh viên
-- (liên kết qua phân bổ thực tập)
-- ============================================================
CREATE TABLE HUONGDANDOANHNGHIEP (
    maSo        NVARCHAR(20)    NOT NULL,
    ngayBD      DATE            NOT NULL,
    vaiTro      NVARCHAR(100)   NULL,
    danhGia     NVARCHAR(MAX)   NULL,
    maPB        NVARCHAR(20)    NOT NULL,
    maDaiDien   NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_HUONGDANDOANHNGHIEP PRIMARY KEY (maSo),
    CONSTRAINT FK_HDDN_PHANBOTHUCTAP    FOREIGN KEY (maPB)      REFERENCES PHANBOTHUCTAP(maPB),
    CONSTRAINT FK_HDDN_DAIDIENDOANHNGHIEP FOREIGN KEY (maDaiDien) REFERENCES DAIDIENDOANHNGHIEP(maSo)
);
GO

-- ============================================================
-- BẢNG 13: TIENDOTHUCTAP
-- Theo dõi các mốc tiến độ/báo cáo của sinh viên trong đợt TT
-- ============================================================
CREATE TABLE TIENDOTHUCTAP (
    maTienDo        NVARCHAR(20)    NOT NULL,
    MaPhanBoLuuTru NVARCHAR(20) NULL,
    mocThoiGian     DATE            NOT NULL,
    noiDungBaoCao   NVARCHAR(MAX)   NULL,
    ngayNop         DATETIME2       NULL,
    NopTre          BIT             NULL,
    HanNopBoSung    DATETIMEOFFSET  NULL,
    HanNopLai       DATETIMEOFFSET  NULL,
    trangThaiDuyet  NVARCHAR(50)    NOT NULL DEFAULT N'ChuaNop',
    nhanXet         NVARCHAR(1000)  NULL,
    nhanXetGV       NVARCHAR(500)   NULL,  
    maDot           NVARCHAR(20)    NOT NULL,
    maSV            NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_TIENDOTHUCTAP PRIMARY KEY (maTienDo),
    CONSTRAINT FK_TDTT_LUUTRU FOREIGN KEY (MaPhanBoLuuTru) REFERENCES PHANBOTHUCTAP(maPB),
    CONSTRAINT FK_TDTT_DOTTHUCTAP FOREIGN KEY (maDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_TDTT_SINHVIEN   FOREIGN KEY (maSV)  REFERENCES SINHVIEN(maSV),
    CONSTRAINT CK_TDTT_TRANGTHAI  CHECK (trangThaiDuyet IN (N'ChuaNop', N'DaNop', N'DaDuyet', N'YeuCauSua'))
);
GO

-- ============================================================
-- BẢNG 15: TIEUCHI
-- Danh sách tiêu chí chấm điểm (CLO) thực tập
-- nhomDanhGia: 'GV' = giảng viên hướng dẫn chấm (CLO1.1 - CLO3.4: 5.0đ),
--              'DN' = đơn vị thực tập chấm qua phiếu nhận xét (CLO4.1 - CLO4.2: 5.0đ).
-- ============================================================
CREATE TABLE TIEUCHI (
    maTieuChi   NVARCHAR(20)    NOT NULL,
    tenTieuChi  NVARCHAR(200)   NOT NULL,
    diemToiDa   DECIMAL(5,2)    NOT NULL DEFAULT 10,
    maRubric    NVARCHAR(40)    NOT NULL DEFAULT 'CNTT_CLO_V1',
    maCLO       NVARCHAR(20)    NOT NULL,
    nhomDanhGia NVARCHAR(10)    NULL,
    thuTu       INT             NOT NULL DEFAULT 0,
    CONSTRAINT PK_TIEUCHI PRIMARY KEY (maTieuChi),
    CONSTRAINT CK_TIEUCHI_DIEM CHECK (diemToiDa > 0),
    CONSTRAINT CK_TIEUCHI_NHOM CHECK (nhomDanhGia IN (N'GV', N'DN'))
);
GO

-- ============================================================
-- BẢNG 14: PHIEUCHAMDIEM
-- Phiếu chấm điểm tổng hợp của một sinh viên trong đợt TT
-- ============================================================
CREATE TABLE PHIEUCHAMDIEM (
    maPhieu         NVARCHAR(20)    NOT NULL,
    tongDiem        DECIMAL(5,2)    NULL,
    ngayCham        DATE            NULL,
    maDot           NVARCHAR(20)    NOT NULL,
    maSV            NVARCHAR(20)    NOT NULL,
    maHuongDanDN    NVARCHAR(20)    NULL,   -- Đại diện DN chấm điểm
    maGVHuongDan    NVARCHAR(20)    NULL,   -- GV hướng dẫn chấm điểm
    nhanXetGV       NVARCHAR(MAX)   NULL,   -- Nhận xét của GVHD
    nhanXetDN       NVARCHAR(MAX)   NULL,   -- Nhận xét của đơn vị thực tập (Phiếu nhận xét)
    daDoiChieuPhieuDN BIT            NOT NULL DEFAULT 0,
    ghiChuPhieuDN   NVARCHAR(500)   NULL,
    CONSTRAINT PK_PHIEUCHAMDIEM PRIMARY KEY (maPhieu),
    CONSTRAINT UQ_PCD_SV_DOT    UNIQUE (maSV, maDot),
    CONSTRAINT FK_PCD_DOTTHUCTAP        FOREIGN KEY (maDot)          REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_PCD_SINHVIEN          FOREIGN KEY (maSV)           REFERENCES SINHVIEN(maSV),
    CONSTRAINT FK_PCD_DAIDIENDOANHNGHIEP FOREIGN KEY (maHuongDanDN)  REFERENCES DAIDIENDOANHNGHIEP(maSo),
    CONSTRAINT FK_PCD_GVHUONGDAN        FOREIGN KEY (maGVHuongDan)   REFERENCES GVHUONGDAN(maSo)
);
GO

-- ============================================================
-- BẢNG 16: CHITIETCHAMDIEM
-- Chi tiết điểm theo từng tiêu chí của một phiếu chấm
-- ============================================================
CREATE TABLE CHITIETCHAMDIEM (
    maSo        NVARCHAR(20)    NOT NULL,
    diemCham    DECIMAL(5,2)    NOT NULL,
    maPhieu     NVARCHAR(20)    NOT NULL,
    maTieuChi   NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_CHITIETCHAMDIEM PRIMARY KEY (maSo),
    CONSTRAINT FK_CTCD_PHIEUCHAMDIEM FOREIGN KEY (maPhieu)   REFERENCES PHIEUCHAMDIEM(maPhieu),
    CONSTRAINT FK_CTCD_TIEUCHI      FOREIGN KEY (maTieuChi) REFERENCES TIEUCHI(maTieuChi),
    CONSTRAINT CK_CTCD_DIEM         CHECK (diemCham >= 0),
    CONSTRAINT UQ_CTCD_PHIEU_TC     UNIQUE (maPhieu, maTieuChi)
);
GO

-- ============================================================
-- BẢNG 17: GIOITHIEU
-- Ghi nhận quan hệ giảng viên giới thiệu công ty thực tập
-- ============================================================
CREATE TABLE GIOITHIEU (
    maSo                NVARCHAR(20)    NOT NULL,
    ngayGioiThieu       DATE            NOT NULL,
    trangThaiKetNoi     NVARCHAR(50)    NOT NULL DEFAULT N'DangXem',
    maCongTy            NVARCHAR(20)    NOT NULL,
    maGV                NVARCHAR(20)    NOT NULL,
    CONSTRAINT PK_GIOITHIEU PRIMARY KEY (maSo),
    CONSTRAINT FK_GT_CONGTY    FOREIGN KEY (maCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_GT_GIANGVIEN FOREIGN KEY (maGV)     REFERENCES GIANGVIEN(maGV),
    CONSTRAINT CK_GT_TRANGTHAI CHECK (trangThaiKetNoi IN (N'DangXem', N'DaDuyet', N'TuChoi'))
);
GO

-- ============================================================
-- BẢNG 19: TAIKHOAN
-- Quản lý tài khoản đăng nhập và phân quyền người dùng
-- ============================================================
CREATE TABLE TAIKHOAN (
    maTaiKhoan  NVARCHAR(20)    NOT NULL,
    tenDangNhap NVARCHAR(100)   NOT NULL,
    matKhau     NVARCHAR(500)   NOT NULL,   -- Lưu hash (bcrypt/SHA-256)
    trangThai   NVARCHAR(50)    NOT NULL DEFAULT N'HoatDong',
    email       NVARCHAR(200)   NULL,
    soDienThoai NVARCHAR(30)    NULL,
    securityStamp NVARCHAR(32)   NOT NULL CONSTRAINT DF_TAIKHOAN_securityStamp DEFAULT (REPLACE(CONVERT(NVARCHAR(36), NEWID()), '-', '')),
    maVaiTro    NVARCHAR(20)    NOT NULL,
    maSV        NVARCHAR(20)    NULL,
    maGV        NVARCHAR(20)    NULL,
    maDaiDien   NVARCHAR(20)    NULL,
    CONSTRAINT PK_TAIKHOAN         PRIMARY KEY (maTaiKhoan),
    CONSTRAINT UQ_TAIKHOAN_LOGIN    UNIQUE (tenDangNhap),
    CONSTRAINT FK_TK_VAITRO         FOREIGN KEY (maVaiTro)   REFERENCES VAITRO(maVaiTro),
    CONSTRAINT FK_TK_SINHVIEN       FOREIGN KEY (maSV)       REFERENCES SINHVIEN(maSV),
    CONSTRAINT FK_TK_GIANGVIEN      FOREIGN KEY (maGV)       REFERENCES GIANGVIEN(maGV),
    CONSTRAINT FK_TK_DAIDIENDOANHNGHIEP FOREIGN KEY (maDaiDien) REFERENCES DAIDIENDOANHNGHIEP(maSo),
    CONSTRAINT CK_TK_TRANGTHAI      CHECK (trangThai IN (N'HoatDong', N'BiKhoa', N'ChuaKichHoat')),
    -- Mỗi tài khoản gắn tối đa 1 chủ sở hữu (tài khoản Quản trị/Khoa không gắn ai)
    CONSTRAINT CK_TK_CHUSOHUU       CHECK ((CASE WHEN maSV IS NULL THEN 0 ELSE 1 END
                                          + CASE WHEN maGV IS NULL THEN 0 ELSE 1 END
                                          + CASE WHEN maDaiDien IS NULL THEN 0 ELSE 1 END) <= 1)
);
GO

-- ============================================================
-- BẢNG 20: THONGBAO
-- Quản lý thông báo học vụ do Cán bộ Khoa phát hành
-- ============================================================
CREATE TABLE THONGBAO (
    maThongBao       NVARCHAR(50)   NOT NULL,
    tieuDe           NVARCHAR(250)  NOT NULL,
    noiDung          NVARCHAR(MAX)  NOT NULL,
    ngayTao          DATETIME2      NOT NULL DEFAULT GETDATE(),
    maNguoiGui       NVARCHAR(50)   NULL,
    nguoiGui         NVARCHAR(100)  NULL DEFAULT N'Văn phòng Khoa CNTT',
    doiTuong         NVARCHAR(50)   NOT NULL DEFAULT N'ALL', -- 'ALL', 'GiangVien', 'SinhVien'
    loaiThongBao     NVARCHAR(50)   NULL DEFAULT N'Chung',
    danhMuc          NVARCHAR(50)   NOT NULL DEFAULT N'KHAN_CAP',
    tepDinhKem       NVARCHAR(500)  NULL,
    kichThuocTep     NVARCHAR(50)   NULL,
    actionLink       NVARCHAR(255)  NULL,
    actionText       NVARCHAR(100)  NULL,
    ghim             BIT            NULL DEFAULT 0,
    maDot            NVARCHAR(20)   NULL,
    CONSTRAINT PK_THONGBAO PRIMARY KEY (maThongBao),
    CONSTRAINT FK_THONGBAO_DOT FOREIGN KEY (maDot) REFERENCES DOTTHUCTAP(maSo)
);
GO

CREATE TABLE LOAITHUCTAP (
    MaLoai NVARCHAR(20) NOT NULL PRIMARY KEY,
    TenLoai NVARCHAR(100) NOT NULL,
    HoatDong BIT NOT NULL
);
CREATE TABLE BOTIEUCHI (
    MaRubric NVARCHAR(40) NOT NULL PRIMARY KEY,
    TenBo NVARCHAR(200) NOT NULL,
    MaLoaiThucTap NVARCHAR(20) NULL REFERENCES LOAITHUCTAP(MaLoai),
    PhienBan INT NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    PhienBanCapNhat INT NOT NULL DEFAULT 0,
    NguoiTao NVARCHAR(20) NULL,
    NgayTao DATETIMEOFFSET NOT NULL,
    NguoiPhatHanh NVARCHAR(20) NULL,
    NgayPhatHanh DATETIMEOFFSET NULL
);
CREATE TABLE DEXUATTHUCTAPTUTIM (
    MaHoSo NVARCHAR(20) NOT NULL CONSTRAINT PK_TUTIM PRIMARY KEY,
    MaSV NVARCHAR(20) NOT NULL,
    MaDot NVARCHAR(20) NOT NULL,
    MaCongTy NVARCHAR(20) NULL,
    TenCongTy NVARCHAR(200) NOT NULL,
    MaSoThue NVARCHAR(30) NULL,
    DiaChi NVARCHAR(500) NOT NULL,
    ViTri NVARCHAR(200) NOT NULL,
    NguoiLienHe NVARCHAR(200) NOT NULL,
    LienHe NVARCHAR(200) NOT NULL,
    NgayBatDau DATETIME2 NOT NULL,
    NgayKetThuc DATETIME2 NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    NgayGui DATETIME2 NOT NULL,
    NgayDuyet DATETIME2 NULL,
    NguoiDuyet NVARCHAR(20) NULL,
    LyDo NVARCHAR(1000) NULL,
    MaPhanBo NVARCHAR(20) NULL,
    CONSTRAINT FK_TUTIM_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV),
    CONSTRAINT FK_TUTIM_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT FK_TUTIM_CT FOREIGN KEY (MaCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_TUTIM_PB FOREIGN KEY (MaPhanBo) REFERENCES PHANBOTHUCTAP(maPB),
    CONSTRAINT CK_TUTIM_DATE CHECK (NgayKetThuc >= NgayBatDau),
    CONSTRAINT CK_TUTIM_STATUS CHECK (TrangThai IN (N'ChoDuyet', N'DaDuyet', N'TuChoi'))
);
CREATE UNIQUE INDEX UQ_TUTIM_CHO_DUYET ON DEXUATTHUCTAPTUTIM(MaSV, MaDot) WHERE TrangThai = N'ChoDuyet';
CREATE UNIQUE INDEX UQ_TUTIM_PHANBO ON DEXUATTHUCTAPTUTIM(MaPhanBo) WHERE MaPhanBo IS NOT NULL;
CREATE TABLE CHOTDOTTHUCTAP (
    MaDot NVARCHAR(20) NOT NULL PRIMARY KEY REFERENCES DOTTHUCTAP(maSo),
    TrangThai NVARCHAR(20) NOT NULL,
    PhienBan INT NOT NULL DEFAULT 0,
    HanMoLai DATETIMEOFFSET NULL,
    NguoiCapNhat NVARCHAR(20) NULL,
    NgayCapNhat DATETIMEOFFSET NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL
);
CREATE TABLE KHONGHOANTATDOT (
    MaDot NVARCHAR(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
    MaSV NVARCHAR(20) NOT NULL REFERENCES SINHVIEN(maSV),
    HieuLuc BIT NOT NULL DEFAULT 1,
    LyDo NVARCHAR(1000) NOT NULL,
    CanCu NVARCHAR(1000) NOT NULL,
    NguoiXacNhan NVARCHAR(20) NOT NULL,
    NgayXacNhan DATETIMEOFFSET NOT NULL,
    CONSTRAINT PK_KHONGHOANTATDOT PRIMARY KEY(MaDot,MaSV)
);
CREATE TABLE NHATKYCHOTDOT (
    MaNhatKy NVARCHAR(32) NOT NULL PRIMARY KEY,
    MaDot NVARCHAR(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
    PhienBan INT NOT NULL,
    Loai NVARCHAR(30) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    NoiDung NVARCHAR(MAX) NOT NULL
);
CREATE TABLE LANHOTROTHUCTAP (
    MaLan NVARCHAR(32) NOT NULL PRIMARY KEY,
    MaDot NVARCHAR(20) NOT NULL,
    TenLan NVARCHAR(200) NOT NULL,
    NgayHoTro DATETIME2 NOT NULL,
    TrangThai NVARCHAR(20) NOT NULL,
    MaLanTruoc NVARCHAR(32) NULL,
    PhienBan INT NOT NULL,
    DanhSachJson NVARCHAR(MAX) NOT NULL,
    NhatKyJson NVARCHAR(MAX) NOT NULL,
    CONSTRAINT FK_LANHOTRO_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo)
);
CREATE INDEX IX_LANHOTRO_DOT_NGAY ON LANHOTROTHUCTAP(MaDot, NgayHoTro);
GO



-- ============================================================
-- TẠO INDEX HỖ TRỢ TRUY VẤN PHỔ BIẾN
-- ============================================================

-- Tìm kiếm sinh viên theo lớp, chuyên ngành
CREATE INDEX IDX_SINHVIEN_LOP        ON SINHVIEN(lop);
CREATE INDEX IDX_SINHVIEN_CHUYENNGANH ON SINHVIEN(chuyenNganh);

-- Tìm kiếm công ty theo trạng thái
CREATE INDEX IDX_CONGTY_TRANGTHAI    ON CONGTY(trangThai);

-- Đăng ký thực tập theo đợt và sinh viên
CREATE INDEX IDX_DKTT_MADOT          ON DANGKYTHUCTAP(maDot);
CREATE INDEX IDX_DKTT_MASV           ON DANGKYTHUCTAP(maSV);

-- Phân bổ thực tập
CREATE INDEX IDX_PBTT_MASV           ON PHANBOTHUCTAP(maSV);
CREATE INDEX IDX_PBTT_MADOT          ON PHANBOTHUCTAP(maDot);
-- Mỗi sinh viên chỉ có 1 phân bổ còn hiệu lực trong 1 đợt
CREATE UNIQUE INDEX UQ_PBTT_SV_DOT   ON PHANBOTHUCTAP(maSV, maDot) WHERE trangThai <> N'Huy';

-- Tiến độ theo đợt và sinh viên
CREATE INDEX IDX_TDTT_MASV_MADOT     ON TIENDOTHUCTAP(maSV, maDot);

-- Phiếu chấm điểm
CREATE INDEX IDX_PCD_MASV_MADOT      ON PHIEUCHAMDIEM(maSV, maDot);

-- Giảng viên hướng dẫn: mỗi sinh viên chỉ có tối đa 1 phân công đang hoạt động
CREATE UNIQUE INDEX UQ_GVHD_SV_ACTIVE ON GVHUONGDAN(maSV) WHERE trangThai = N'DangHuongDan';

GO

-- ============================================================
-- TRIGGER: điểm chấm không vượt điểm tối đa của tiêu chí
-- ============================================================
CREATE OR ALTER TRIGGER trg_CTCD_KiemTraDiem ON CHITIETCHAMDIEM
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               JOIN TIEUCHI t ON t.maTieuChi = i.maTieuChi
               WHERE i.diemCham > t.diemToiDa)
    BEGIN
        RAISERROR(N'Điểm chấm vượt quá điểm tối đa của tiêu chí.', 16, 1);
        ROLLBACK TRANSACTION;
    END
END;
GO

-- ============================================================
-- GHI CHÚ VỀ GIANGVIEN.soLuongSVHD:
-- soLuongSVHD là HẠN MỨC CHỈ TIÊU (Quota) tối đa do Khoa giao cho Giảng viên (mặc định 10 SV).
-- Số lượng sinh viên đang hướng dẫn thực tế (soLuongHienTai) được đếm động qua bảng GVHUONGDAN.
-- ============================================================
IF OBJECT_ID('trg_GVHD_CapNhatSoLuong', 'TR') IS NOT NULL DROP TRIGGER trg_GVHD_CapNhatSoLuong;
GO


-- ============================================================
-- DỮ LIỆU MẪU (Seed Data) - ĐỘNG THEO THỜI ĐIỂM HIỆN TẠI (@Today / @NowVN)
-- Bao gồm 39 Sinh viên, 12 Giảng viên, 15 Doanh nghiệp, 4 Đợt thực tập
-- (DOT01: Đã kết thúc & chốt; DOT02: Đang thực tập giữa đợt;
--  DOT03: Đang tuyển & chuẩn bị bắt đầu; DOT04: Vừa kết thúc, đang chấm DN & chờ chốt),
-- Lần hỗ trợ, Hồ sơ tự tìm, Lịch PV sắp tới/chờ kết quả, Báo cáo tiến độ,
-- Phiếu chấm điểm CLO đầy đủ theo từng rubric và 69 Tài khoản mẫu.
-- Mật khẩu mặc định cho tất cả tài khoản: 123456
-- ============================================================

-- 1. Vai trò hệ thống
INSERT INTO VAITRO (maVaiTro, tenVaiTro, moTa) VALUES
    ('VT01', N'QuanTriVien',    N'Quản trị toàn bộ hệ thống, tạo tài khoản và phân quyền'),
    ('VT02', N'Khoa',           N'Cán bộ Khoa quản lý đợt thực tập, phân bổ sinh viên'),
    ('VT03', N'GiangVien',      N'Giảng viên hướng dẫn thực tập'),
    ('VT04', N'SinhVien',       N'Sinh viên tham gia thực tập tốt nghiệp'),
    ('VT05', N'DaiDienDN',      N'Đại diện doanh nghiệp tiếp nhận và hướng dẫn sinh viên');
GO

-- 2. Loại thực tập, Bộ tiêu chí & Tiêu chí chấm điểm CLO
INSERT INTO LOAITHUCTAP (MaLoai, TenLoai, HoatDong) VALUES
    ('TTNN', N'Thực tập nghề nghiệp', 1),
    ('TTKS', N'Thực tập kỹ sư', 1);
GO

INSERT INTO BOTIEUCHI (MaRubric, TenBo, MaLoaiThucTap, PhienBan, TrangThai, PhienBanCapNhat, NgayTao, NgayPhatHanh) VALUES
    ('CNTT_CLO_V1', N'CNTT_CLO_V1', NULL, 1, 'PhatHanh', 0, SYSDATETIMEOFFSET(), SYSDATETIMEOFFSET()),
    ('TTNN_V1', N'Thực tập nghề nghiệp', 'TTNN', 1, 'PhatHanh', 0, SYSDATETIMEOFFSET(), SYSDATETIMEOFFSET()),
    ('TTKS_V1', N'Thực tập kỹ sư', 'TTKS', 1, 'PhatHanh', 0, SYSDATETIMEOFFSET(), SYSDATETIMEOFFSET());
GO

INSERT INTO TIEUCHI (maTieuChi, tenTieuChi, diemToiDa, nhomDanhGia, thuTu, maRubric, maCLO) VALUES
    -- Rubric chuẩn cũ CNTT_CLO_V1 (11 tiêu chí)
    ('CLO1.1', N'Xác định được mục tiêu, nội dung, ý nghĩa của công việc thực tập',                                   0.75, N'GV', 1,  'CNTT_CLO_V1', 'CLO1.1'),
    ('CLO1.2', N'Giới thiệu chung về đơn vị thực tập',                                                                0.75, N'GV', 2,  'CNTT_CLO_V1', 'CLO1.2'),
    ('CLO1.3', N'Nắm vững vị trí công việc thực tập (Thông tin vị trí thực tập, lên kế hoạch thực tập)',              0.50, N'GV', 3,  'CNTT_CLO_V1', 'CLO1.3'),
    ('CLO2.1', N'Vận dụng được kiến thức giải quyết các công việc được giao',                                         0.50, N'GV', 4,  'CNTT_CLO_V1', 'CLO2.1'),
    ('CLO2.2', N'Giải thích được các phương pháp làm để thực hiện công việc được giao',                               0.50, N'GV', 5,  'CNTT_CLO_V1', 'CLO2.2'),
    ('CLO3.1', N'Nắm rõ được yêu cầu công việc tham gia tại doanh nghiệp',                                            0.50, N'GV', 6,  'CNTT_CLO_V1', 'CLO3.1'),
    ('CLO3.2', N'Hoàn thành quyển báo cáo đề tài nghiêm túc, hợp lý, ngữ nghĩa trong sáng, không sai lỗi chính tả',   0.50, N'GV', 7,  'CNTT_CLO_V1', 'CLO3.2'),
    ('CLO3.3', N'Thuyết trình nội dung rõ ràng với giáo viên',                                                         0.50, N'GV', 8,  'CNTT_CLO_V1', 'CLO3.3'),
    ('CLO3.4', N'Trả lời câu hỏi của giáo viên',                                                                        0.50, N'GV', 9,  'CNTT_CLO_V1', 'CLO3.4'),
    ('CLO4.1', N'Nhận xét của đơn vị thực tập về ý thức, trách nhiệm, kỷ luật (Phiếu nhận xét)',                       2.00, N'DN', 10, 'CNTT_CLO_V1', 'CLO4.1'),
    ('CLO4.2', N'Khả năng vận dụng kiến thức vào thực tiễn trong quá trình thực tập (Phiếu nhận xét)',                 3.00, N'DN', 11, 'CNTT_CLO_V1', 'CLO4.2'),
    -- Rubric Thực tập nghề nghiệp TTNN_V1 (11 tiêu chí)
    ('TTNN_V1_CLO1.1', N'Xác định được mục tiêu, nội dung, ý nghĩa của công việc thực tập',                            0.75, N'GV', 1,  'TTNN_V1', 'CLO1.1'),
    ('TTNN_V1_CLO1.2', N'Giới thiệu chung về đơn vị thực tập',                                                         0.75, N'GV', 2,  'TTNN_V1', 'CLO1.2'),
    ('TTNN_V1_CLO1.3', N'Nắm vững vị trí công việc thực tập (Thông tin vị trí thực tập, lên kế hoạch thực tập)',       0.50, N'GV', 3,  'TTNN_V1', 'CLO1.3'),
    ('TTNN_V1_CLO2.1', N'Vận dụng được kiến thức giải quyết các công việc được giao',                                  0.50, N'GV', 4,  'TTNN_V1', 'CLO2.1'),
    ('TTNN_V1_CLO2.2', N'Giải thích được các phương pháp làm để thực hiện công việc được giao',                        0.50, N'GV', 5,  'TTNN_V1', 'CLO2.2'),
    ('TTNN_V1_CLO3.1', N'Nắm rõ được yêu cầu công việc tham gia tại doanh nghiệp',                                     0.50, N'GV', 6,  'TTNN_V1', 'CLO3.1'),
    ('TTNN_V1_CLO3.2', N'Hoàn thành quyển báo cáo đề tài nghiêm túc, hợp lý, ngữ nghĩa trong sáng, không sai lỗi chính tả', 0.50, N'GV', 7, 'TTNN_V1', 'CLO3.2'),
    ('TTNN_V1_CLO3.3', N'Thuyết trình nội dung rõ ràng với giáo viên',                                                  0.50, N'GV', 8,  'TTNN_V1', 'CLO3.3'),
    ('TTNN_V1_CLO3.4', N'Trả lời câu hỏi của giáo viên',                                                                 0.50, N'GV', 9,  'TTNN_V1', 'CLO3.4'),
    ('TTNN_V1_CLO4.1', N'Nhận xét của đơn vị thực tập về ý thức, trách nhiệm, kỷ luật (Phiếu nhận xét)',                2.00, N'DN', 10, 'TTNN_V1', 'CLO4.1'),
    ('TTNN_V1_CLO4.2', N'Khả năng vận dụng kiến thức vào thực tiễn trong quá trình thực tập (Phiếu nhận xét)',          3.00, N'DN', 11, 'TTNN_V1', 'CLO4.2'),
    -- Rubric Thực tập kỹ sư TTKS_V1 (12 tiêu chí)
    ('TTKS_V1_CLO1.1', N'Xác định được mục tiêu, nội dung, ý nghĩa của công việc thực tập',                            0.75, N'GV', 1,  'TTKS_V1', 'CLO1.1'),
    ('TTKS_V1_CLO1.2', N'Giới thiệu chung về đơn vị thực tập',                                                         0.50, N'GV', 2,  'TTKS_V1', 'CLO1.2'),
    ('TTKS_V1_CLO1.3', N'Nắm vững vị trí công việc thực tập (Thông tin vị trí thực tập, lên kế hoạch thực tập)',       0.50, N'GV', 3,  'TTKS_V1', 'CLO1.3'),
    ('TTKS_V1_CLO2.1', N'Phân tích đánh giá các công việc được giao',                                                  0.50, N'GV', 4,  'TTKS_V1', 'CLO2.1'),
    ('TTKS_V1_CLO2.2', N'Ưu điểm, nhược điểm khi thực hiện công việc được giao',                                       0.50, N'GV', 5,  'TTKS_V1', 'CLO2.2'),
    ('TTKS_V1_CLO3.1', N'Trình bày được các nội dung công việc tham gia tại doanh nghiệp',                             0.25, N'GV', 6,  'TTKS_V1', 'CLO3.1'),
    ('TTKS_V1_CLO3.2', N'Trình bày rõ ràng các kỹ thuật dùng trong dự án thực tập',                                    0.50, N'GV', 7,  'TTKS_V1', 'CLO3.2'),
    ('TTKS_V1_CLO3.3', N'Trình bày quyển báo cáo nghiêm túc, hợp lý, ngữ nghĩa trong sáng, không sai lỗi chính tả',   0.50, N'GV', 8,  'TTKS_V1', 'CLO3.3'),
    ('TTKS_V1_CLO3.4', N'Trình bày nội dung rõ ràng với GV',                                                           0.50, N'GV', 9,  'TTKS_V1', 'CLO3.4'),
    ('TTKS_V1_CLO3.5', N'Trả lời câu hỏi của GV',                                                                      0.50, N'GV', 10, 'TTKS_V1', 'CLO3.5'),
    ('TTKS_V1_CLO4.1', N'Nhận xét của đơn vị thực tập về ý thức, trách nhiệm, kỷ luật (Phiếu nhận xét)',                2.00, N'DN', 11, 'TTKS_V1', 'CLO4.1'),
    ('TTKS_V1_CLO4.2', N'Khả năng vận dụng kiến thức vào thực tiễn trong quá trình thực tập (Phiếu nhận xét)',          3.00, N'DN', 12, 'TTKS_V1', 'CLO4.2');
GO

-- 3. Giảng viên: chiTieuHD là hạn mức; tải thực tế đếm từ GVHUONGDAN theo đợt.
INSERT INTO GIANGVIEN (maGV, hoTen, chuyenMon, soLuongSVHD, chiTieuHD) VALUES
    ('GV001', N'Nguyễn Văn An', N'Công nghệ phần mềm & Kiến trúc hệ thống', 0, 10),
    ('GV002', N'Trần Thị Bình', N'Hệ thống thông tin & Phân tích nghiệp vụ', 0, 10),
    ('GV003', N'Lê Quốc Cường', N'Trí tuệ nhân tạo & Học máy', 0, 10),
    ('GV004', N'Phạm Thị Dung', N'Phát triển ứng dụng di động & Flutter', 0, 10),
    ('GV005', N'Hoàng Minh Em', N'Khoa học dữ liệu & Big Data', 0, 10),
    ('GV006', N'Đỗ Minh Trí', N'An toàn thông tin & Kiểm thử thâm nhập', 0, 10),
    ('GV007', N'Vũ Thị Hồng', N'Công nghệ phần mềm & CI/CD DevOps', 0, 10),
    ('GV008', N'Bùi Quang Dũng', N'Thị giác máy tính & Xử lý ngôn ngữ tự nhiên', 0, 10),
    ('GV009', N'Đinh Tuấn Kiệt', N'Hệ thống thông tin quản lý & ERP', 0, 10),
    ('GV010', N'Ngô Mai Lan', N'Phát triển ứng dụng Web Cloud & Microservices', 0, 10),
    ('GV011', N'Trịnh Công Minh', N'Khoa học máy tính & Thuật toán tối ưu', 0, 10),
    ('GV012', N'Phan Thanh Hà', N'Kiểm thử phần mềm tự động & Đảm bảo chất lượng QA', 0, 10);
GO

-- 4. Sinh viên (SV001 - SV039)
INSERT INTO SINHVIEN (maSV, hoTen, lop, khoaHoc, gpa, kyNang, chuyenNganh, congNghe, duAnDaThucHien) VALUES
    ('SV001', N'Phạm Minh Đức', N'CNTT01', N'2022', 3.20, N'Lập trình Web, Quản lý dự án', N'Công nghệ thông tin', N'React, Node.js, SQL Server', N'Hệ thống quản lý bán hàng'),
    ('SV002', N'Nguyễn Thu Hà', N'CNTT01', N'2022', 3.50, N'Machine Learning, Python', N'Khoa học dữ liệu', N'Python, TensorFlow, PostgreSQL', N'Phân loại ảnh sản phẩm'),
    ('SV003', N'Võ Thanh Huy', N'CNTT02', N'2022', 2.80, N'Lập trình Web, UI/UX', N'Công nghệ thông tin', N'Vue.js, PHP, MySQL', N'Website thương mại điện tử'),
    ('SV004', N'Trần Quốc Bảo', N'CNTT02', N'2022', 3.10, N'Lập trình Web, Làm việc nhóm', N'Công nghệ thông tin', N'React, Spring Boot, MySQL', N'Hệ thống quản lý thư viện'),
    ('SV005', N'Lê Ngọc Ánh', N'CNTT01', N'2022', 3.40, N'Phát triển di động, UI/UX', N'Công nghệ thông tin', N'Flutter, Firebase', N'Ứng dụng đặt lịch khám bệnh'),
    ('SV006', N'Đặng Hoàng Nam', N'KHDL01', N'2022', 3.60, N'Machine Learning, Phân tích dữ liệu', N'Khoa học dữ liệu', N'Python, PyTorch, SQL Server', N'Hệ thống gợi ý sản phẩm'),
    ('SV007', N'Bùi Thị Mai', N'CNTT03', N'2022', 2.90, N'Lập trình Backend, REST API', N'Công nghệ thông tin', N'Java, Spring Boot, PostgreSQL', N'API quản lý đơn hàng'),
    ('SV008', N'Hoàng Gia Khang', N'CNTT03', N'2022', 3.00, N'Lập trình Backend, Docker', N'Công nghệ thông tin', N'Node.js, MongoDB, Docker', N'Hệ thống chat thời gian thực'),
    ('SV009', N'Ngô Thanh Tâm', N'CNTT02', N'2022', 3.30, N'Phát triển di động, Kotlin', N'Công nghệ thông tin', N'Kotlin, Android, SQLite', N'Ứng dụng quản lý chi tiêu'),
    ('SV010', N'Phan Anh Tuấn', N'KHDL01', N'2022', 3.70, N'Data Engineering, ETL', N'Khoa học dữ liệu', N'Python, Airflow, SQL Server', N'Data warehouse bán lẻ'),
    ('SV011', N'Lê Văn Khải', N'CNTT01', N'2022', 3.45, N'DevOps, Cloud Computing, Docker', N'Công nghệ thông tin', N'AWS, Docker, CI/CD, Linux', N'Hệ thống tự động hóa CI/CD cho microservices'),
    ('SV012', N'Trần Mai Phương', N'CNTT02', N'2022', 3.65, N'An toàn thông tin, Kiểm thử thâm nhập', N'An toàn thông tin', N'Python, Kali Linux, Wireshark, BurpSuite', N'Đánh giá an toàn hệ thống thông tin nội bộ'),
    ('SV013', N'Đoàn Bảo Long', N'CNTT03', N'2022', 2.95, N'Lập trình Web, ReactJS, TypeScript', N'Công nghệ thông tin', N'ReactJS, TypeScript, Tailwind CSS, Redux', N'Trang thương mại điện tử phụ kiện số'),
    ('SV014', N'Vũ Hoàng Yến', N'KHDL01', N'2022', 3.80, N'Trí tuệ nhân tạo, Xử lý ngôn ngữ tự nhiên', N'Khoa học dữ liệu', N'Python, BERT, LLM, PyTorch', N'Trợ lý ảo hỏi đáp quy chế học vụ'),
    ('SV015', N'Nguyễn Đức Huy', N'CNTT02', N'2022', 2.65, N'Kiểm thử phần mềm, Automation Testing', N'Công nghệ thông tin', N'Selenium, Postman, Jest, Cypress', N'Bộ kiểm thử tự động cho hệ thống E-commerce'),
    ('SV016', N'Lý Minh Khoa', N'CNTT01', N'2022', 3.15, N'Lập trình Web Fullstack, Làm việc nhóm', N'Công nghệ thông tin', N'React, Node.js, Express, MySQL', N'Website đặt vé xem phim'),
    ('SV017', N'Trương Gia Hân', N'CNTT02', N'2022', 3.25, N'An toàn mạng, Phân tích log, Linux', N'An toàn thông tin', N'Linux, Wireshark, Splunk, Python', N'Hệ thống giám sát phát hiện xâm nhập mạng'),
    ('SV018', N'Phạm Quỳnh Như', N'CNTT03', N'2022', 3.05, N'Lập trình Frontend, UI/UX', N'Công nghệ thông tin', N'ReactJS, Redux, Tailwind CSS, Figma', N'Dashboard quản lý bán hàng responsive'),
    ('SV019', N'Hồ Tấn Phát', N'KHDL01', N'2022', 3.50, N'Phân tích dữ liệu, Machine Learning', N'Khoa học dữ liệu', N'Python, Pandas, scikit-learn, SQL', N'Dự báo doanh số bán lẻ'),
    ('SV020', N'Nguyễn Hoài Bảo', N'CNTT01', N'2022', 2.95, N'Phát triển di động, Dart, Flutter', N'Công nghệ thông tin', N'Flutter, Dart, Firebase', N'Ứng dụng ghi chú học tập'),
    ('SV021', N'Đỗ Phương Thảo', N'CNTT01', N'2022', 3.60, N'Fullstack Web & Cloud Services', N'Công nghệ thông tin', N'C#, ASP.NET Core, React, Azure', N'Hệ thống quản lý đào tạo trực tuyến'),
    ('SV022', N'Lâm Quốc Trọng', N'CNTT02', N'2022', 3.10, N'Lập trình Backend & CSDL lớn', N'Công nghệ thông tin', N'Go, PostgreSQL, Redis, Docker', N'Cổng thanh toán điện tử giả lập'),
    ('SV023', N'Tạ Thanh Ngân', N'CNTT03', N'2022', 3.35, N'UI/UX & Frontend Optimization', N'Công nghệ thông tin', N'Next.js, Tailwind CSS, TypeScript', N'Trang tin tức số đa phương tiện'),
    ('SV024', N'Võ Minh Trí', N'KHDL01', N'2022', 3.40, N'Deep Learning & Thị giác máy', N'Khoa học dữ liệu', N'Python, OpenCV, YOLO, PyTorch', N'Nhận diện biển số xe thông minh'),
    ('SV025', N'Bùi Anh Tuấn', N'CNTT01', N'2022', 2.85, N'Lập trình Web PHP/Laravel', N'Công nghệ thông tin', N'PHP, Laravel, MySQL, Vue.js', N'Hệ thống tuyển dụng việc làm'),
    ('SV026', N'Mai Hồng Nhung', N'CNTT02', N'2022', 3.75, N'An toàn thông tin & Kỹ thuật dịch ngược', N'An toàn thông tin', N'Ghidra, Python, C++, Network Security', N'Phân tích mã độc ransomware thử nghiệm'),
    ('SV027', N'Nguyễn Hải Đăng', N'CNTT03', N'2022', 3.00, N'Frontend Development & GraphQL', N'Công nghệ thông tin', N'React, GraphQL, Apollo, Ant Design', N'Sàn đấu giá sản phẩm trực tuyến'),
    ('SV028', N'Dương Tấn Thành', N'KHDL01', N'2022', 3.20, N'Big Data Analytics & Spark', N'Khoa học dữ liệu', N'Python, PySpark, Hadoop, PowerBI', N'Phân tích hành vi người tiêu dùng'),
    ('SV029', N'Phan Gia Phúc', N'CNTT01', N'2022', 2.70, N'Kiểm thử phần mềm & Viết tài liệu', N'Công nghệ thông tin', N'Jira, Postman, JMeter, TestLink', N'Kiểm thử hiệu năng hệ thống đặt vé'),
    ('SV030', N'Huỳnh Kim Ngân', N'CNTT02', N'2022', 3.55, N'Ứng dụng di động & Clean Architecture', N'Công nghệ thông tin', N'Kotlin, Jetpack Compose, MVVM', N'Sổ tay sức khỏe cá nhân'),
    ('SV031', N'Trần Văn Bình', N'CNTT03', N'2022', 2.50, N'Cơ sở dữ liệu & Quản trị mạng', N'Công nghệ thông tin', N'SQL Server, Cisco Packet Tracer', N'Quản trị mạng doanh nghiệp vừa và nhỏ'),
    ('SV032', N'Lê Thị Cúc', N'CNTT01', N'2022', 3.05, N'Lập trình ứng dụng Java Desktop', N'Công nghệ thông tin', N'Java Swing, Hibernate, MySQL', N'Phần mềm quản lý khách sạn'),
    ('SV033', N'Nguyễn Tiến Đạt', N'KHDL01', N'2022', 3.15, N'Xử lý dữ liệu & Báo cáo BI', N'Khoa học dữ liệu', N'Python, Tableau, SQL Server', N'Báo cáo thông minh cho chuỗi cà phê'),
    ('SV034', N'Hoàng Kim Oanh', N'CNTT02', N'2022', 3.45, N'Lập trình ứng dụng Web ASP.NET', N'Công nghệ thông tin', N'C#, .NET 8, Blazor, SQL Server', N'Cổng thông tin sinh viên nội bộ'),
    ('SV035', N'Vũ Quốc Việt', N'CNTT03', N'2022', 2.90, N'Lập trình nhúng & Vi điều khiển', N'Công nghệ thông tin', N'C, ESP32, MQTT, Node-RED', N'Hệ thống nhà thông minh IoT'),
    ('SV036', N'Lê Hoàng Phúc', N'CNTT01', N'2022', 3.35, N'Lập trình Web Fullstack, React, Node.js', N'Công nghệ thông tin', N'React, Node.js, PostgreSQL', N'Hệ thống đặt phòng hội thảo'),
    ('SV038', N'Nguyễn Quốc Huy', N'CNTT02', N'2022', 3.25, N'Backend Microservices, Java', N'Công nghệ thông tin', N'Java, Spring Boot, Kafka, Docker', N'Hệ thống xử lý đơn vận chuyển');
GO

-- ============================================================
-- MỐC THỜI GIAN ĐỘNG THEO GIỜ VIỆT NAM (+07:00)
-- Mọi dữ liệu bên dưới tự động tính tương đối theo ngày chạy script (@Today)
-- để luôn demo được toàn bộ quy trình trên trang web.
-- ============================================================
DECLARE @Today DATE = CAST(SWITCHOFFSET(SYSDATETIMEOFFSET(), '+07:00') AS DATE);
DECLARE @NowVN DATETIMEOFFSET(0) = TODATETIMEOFFSET(CAST(SWITCHOFFSET(SYSDATETIMEOFFSET(), '+07:00') AS DATETIME2(0)), '+07:00');
DECLARE @YearNow INT = YEAR(@Today);
DECLARE @NamHocTruoc NVARCHAR(20) = CASE WHEN MONTH(@Today) >= 8
    THEN CAST(@YearNow - 1 AS NVARCHAR(4)) + '-' + CAST(@YearNow AS NVARCHAR(4))
    ELSE CAST(@YearNow - 2 AS NVARCHAR(4)) + '-' + CAST(@YearNow - 1 AS NVARCHAR(4)) END;
DECLARE @NamHocNay NVARCHAR(20) = CASE WHEN MONTH(@Today) >= 8
    THEN CAST(@YearNow AS NVARCHAR(4)) + '-' + CAST(@YearNow + 1 AS NVARCHAR(4))
    ELSE CAST(@YearNow - 1 AS NVARCHAR(4)) + '-' + CAST(@YearNow AS NVARCHAR(4)) END;
DECLARE @ThoiGianDOT02 NVARCHAR(100) = CONVERT(NVARCHAR(10), DATEADD(DAY, -38, @Today), 103) + N' - ' + CONVERT(NVARCHAR(10), DATEADD(DAY, 52, @Today), 103);

-- 5. Đợt thực tập (4 đợt tương ứng 4 giai đoạn để demo đầy đủ mọi chức năng)
INSERT INTO DOTTHUCTAP (maSo, tenDot, namHoc, thoiGianBD, thoiGianKT, trangThai, maRubric, MaLoaiThucTap, TrangThaiDanhSachNoi, HanDieuChinhNoiThucTap, MoChamGV, HanChamGV, HanChamDN, HanXacNhanSV) VALUES
    ('DOT01', N'Thực tập nghề nghiệp đợt 1 năm ' + CAST(@YearNow AS NVARCHAR(4)), @NamHocTruoc,
        DATEADD(DAY, -210, @Today), DATEADD(DAY, -90, @Today), N'DaKetThuc', 'TTNN_V1', 'TTNN', N'ChinhThuc',
        DATEADD(DAY, -160, @NowVN), DATEADD(DAY, -110, @NowVN), DATEADD(DAY, -75, @NowVN), DATEADD(DAY, -75, @NowVN), DATEADD(DAY, -195, @NowVN)),
    ('DOT02', N'Thực tập kỹ sư đợt giữa kỳ (Đang thực tập)', @NamHocNay,
        DATEADD(DAY, -38, @Today), DATEADD(DAY, 52, @Today), N'DangDienRa', 'TTKS_V1', 'TTKS', N'ChuaCongBo',
        DATEADD(DAY, 14, @NowVN), DATEADD(DAY, -7, @NowVN), DATEADD(DAY, 66, @NowVN), DATEADD(DAY, 66, @NowVN), DATEADD(DAY, 10, @NowVN)),
    ('DOT03', N'Thực tập kỹ sư đợt sắp tới (Đang tuyển & Lập DS)', @NamHocNay,
        DATEADD(DAY, 20, @Today), DATEADD(DAY, 110, @Today), N'DangDienRa', 'TTKS_V1', 'TTKS', N'ChuaCongBo',
        DATEADD(DAY, 18, @NowVN), DATEADD(DAY, 20, @NowVN), DATEADD(DAY, 124, @NowVN), DATEADD(DAY, 124, @NowVN), DATEADD(DAY, 14, @NowVN)),
    ('DOT04', N'Thực tập nghề nghiệp đợt 2 (Chờ chấm DN & Chốt)', @NamHocNay,
        DATEADD(DAY, -95, @Today), DATEADD(DAY, -3, @Today), N'DangDienRa', 'TTNN_V1', 'TTNN', N'ChinhThuc',
        DATEADD(DAY, -60, @NowVN), DATEADD(DAY, -15, @NowVN), DATEADD(DAY, 10, @NowVN), DATEADD(DAY, 10, @NowVN), DATEADD(DAY, -80, @NowVN));

-- 6. Công ty tiếp nhận thực tập
INSERT INTO CONGTY (maCongTy, tenCongTy, MaSoThue, DiaChi, viTriTuyen, thoiGian, soLuongNhan, yeuCau, trangThai) VALUES
    ('CT001', N'Công ty TNHH Phần mềm FPT (FPT Software)', '0101601092', N'Lô T2, Đường D1, Khu Công nghệ cao, TP. Thủ Đức, TP.HCM', N'Lập trình viên Web Fullstack React/Node.js', @ThoiGianDOT02, 10, N'React, Node.js, REST API, GPA >= 2.5', N'DaDuyet'),
    ('CT002', N'Công ty Cổ phần VNG (VNG Corporation)', '0303490096', N'Z06 Đường số 13, KCX Tân Thuận, Quận 7, TP.HCM', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', @ThoiGianDOT02, 8, N'Python, PyTorch/TensorFlow, GPA >= 3.0', N'DaDuyet'),
    ('CT003', N'Công ty TNHH Ti Ki (Tiki Corporation)', '0309532909', N'29/1 Nguyễn Bỉnh Khiêm, Quận 1, TP.HCM', N'Kỹ sư Backend Golang / Java Microservices', @ThoiGianDOT02, 8, N'Java, Golang, MySQL, Kafka, GPA >= 2.8', N'DaDuyet'),
    ('CT004', N'Công ty Cổ phần Công nghệ Sao Việt', '0312456789', N'123 Cộng Hòa, Quận Tân Bình, TP.HCM', N'Lập trình viên Mobile Flutter / React Native', @ThoiGianDOT02, 6, N'Flutter, Dart, Firebase, GPA >= 2.7', N'DaDuyet'),
    ('CT005', N'Công ty TNHH Dữ liệu Lạc Việt', '0301448733', N'23 Nguyễn Thị Huỳnh, Quận Phú Nhuận, TP.HCM', N'Kỹ sư Kỹ thuật dữ liệu (Data Engineer)', @ThoiGianDOT02, 6, N'SQL, Python, Apache Airflow, GPA >= 3.0', N'DaDuyet'),
    ('CT006', N'Công ty TNHH Giải pháp Phần mềm ABC', '0315678901', N'45 Hoàng Văn Thụ, Quận Phú Nhuận, TP.HCM', N'Thực tập sinh Kiểm thử phần mềm QA/QC', @ThoiGianDOT02, 4, N'Hiểu quy trình kiểm thử, test cases, GPA >= 2.5', N'ChoDuyet'),
    ('CT007', N'Tập đoàn Công nghiệp - Viễn thông Quân đội (Viettel)', '0100109106', N'285 Cách Mạng Tháng Tám, Quận 10, TP.HCM', N'Kỹ sư An toàn thông tin & Điện toán đám mây', @ThoiGianDOT02, 8, N'Linux, Wireshark, AWS, Docker, GPA >= 2.8', N'DaDuyet'),
    ('CT008', N'Công ty CP Dịch vụ Di động Trực tuyến (MoMo)', '0305289153', N'Tầng 6, Tòa nhà Phú Mỹ Hưng, Quận 7, TP.HCM', N'Kỹ sư Phát triển Backend & Hệ thống thanh toán', @ThoiGianDOT02, 6, N'Microservices, Redis, Spring Boot, GPA >= 3.0', N'DaDuyet'),
    ('CT009', N'Công ty TNHH Shopee Việt Nam', '0106773786', N'Tầng 17, Saigon Centre 2, 67 Lê Lợi, Quận 1, TP.HCM', N'Lập trình viên Frontend ReactJS / TypeScript', @ThoiGianDOT02, 8, N'ReactJS, TypeScript, Tailwind CSS, GPA >= 2.8', N'DaDuyet'),
    ('CT010', N'Công ty CP Giải pháp Thanh toán Việt Nam (VNPAY)', '0102182292', N'22 Láng Hạ, Quận Đống Đa, Hà Nội', N'Kỹ sư Kiểm thử tự động (Automation Test QA)', @ThoiGianDOT02, 6, N'Selenium, Postman, Jest, Cypress, GPA >= 2.7', N'DaDuyet'),
    ('CT011', N'Tập đoàn Bưu chính Viễn thông Việt Nam (VNPT)', '0100684378', N'42 Phạm Ngọc Thạch, Quận 3, TP.HCM', N'Kỹ sư Trí tuệ nhân tạo & Xử lý ngôn ngữ tự nhiên', @ThoiGianDOT02, 6, N'Python, NLP, LLM, Computer Vision, GPA >= 3.0', N'DaDuyet'),
    ('CT012', N'Công ty TNHH KMS Technology Việt Nam', '0309898761', N'Số 2 Tản Viên, Quận Tân Bình, TP.HCM', N'Software Engineer .NET / ReactJS', @ThoiGianDOT02, 6, N'C#, ASP.NET Core, React, SQL Server, GPA >= 2.8', N'DaDuyet'),
    ('CT013', N'Công ty TNHH DXC Technology Việt Nam', '0301432699', N'364 Cộng Hòa, Quận Tân Bình, TP.HCM', N'Enterprise Application Consultant', @ThoiGianDOT02, 5, N'Java, Oracle, Cloud Fundamentals, GPA >= 2.7', N'DaDuyet'),
    ('CT014', N'Công ty TNHH NashTech Việt Nam', '0302104832', N'364 Cộng Hòa, E.Town 2, Tân Bình, TP.HCM', N'Junior Fullstack Developer (.NET & Angular)', @ThoiGianDOT02, 5, N'.NET Core, Angular, Azure DevOps, GPA >= 2.8', N'DaDuyet'),
    ('CT015', N'Trung tâm R&D Bosch Global Software Technologies', '0310402991', N'364 Cộng Hòa, E.Town 2, Tân Bình, TP.HCM', N'Embedded Software & IoT Engineer', @ThoiGianDOT02, 5, N'C/C++, RTOS, IoT Protocols, GPA >= 3.0', N'DaDuyet');

-- 7. Đại diện doanh nghiệp
INSERT INTO DAIDIENDOANHNGHIEP (maSo, hoTen, chucVu, email, thongTinLienHe, maCongTy) VALUES
    ('DD001', N'Trần Đình Khang', N'Trưởng phòng Kỹ thuật FPT', 'khangtd@fpt.com', '0901234001', 'CT001'),
    ('DD002', N'Lê Hoàng Yến', N'Senior Technical Lead VNG', 'yenlh@vng.com.vn', '0901234002', 'CT002'),
    ('DD003', N'Nguyễn Văn Hùng', N'Trưởng nhóm AI Research VNG', 'hungnv@vng.com.vn', '0901234003', 'CT002'),
    ('DD004', N'Phạm Quốc Toàn', N'Giám đốc Kỹ thuật Tiki', 'toanpq@tiki.vn', '0901234004', 'CT003'),
    ('DD005', N'Đỗ Thị Thu Thảo', N'Tech Lead Mobile Sao Việt', 'thaodtt@saoviet.vn', '0901234005', 'CT004'),
    ('DD006', N'Vũ Minh Tuấn', N'Trưởng bộ phận Data Lạc Việt', 'tuanvm@lacviet.com', '0901234006', 'CT005'),
    ('DD007', N'Ngô Đức Cảnh', N'Phó Giám đốc ABC Solutions', 'canhnd@abcsolutions.vn', '0901234007', 'CT006'),
    ('DD008', N'Hoàng Văn Thái', N'Trưởng phòng ATTT & Cloud Viettel', 'thaihv@viettel.com.vn', '0901234008', 'CT007'),
    ('DD009', N'Đặng Minh Quân', N'Principal Architect MoMo', 'quandm@momo.vn', '0901234009', 'CT008'),
    ('DD010', N'Bùi Thanh Phong', N'Engineering Manager Shopee', 'phongbt@shopee.com', '0901234010', 'CT009'),
    ('DD011', N'Trịnh Hải Đăng', N'Lead QA Automation VNPAY', 'dangth@vnpay.vn', '0901234011', 'CT010'),
    ('DD012', N'Lý Thanh Hương', N'Chuyên gia Dữ liệu cấp cao VNPT', 'huonglt@vnpt.vn', '0901234012', 'CT011'),
    ('DD013', N'Cao Bá Quát', N'Software Delivery Manager KMS', 'quatcb@kms-technology.com', '0901234013', 'CT012'),
    ('DD014', N'Dương Nhật Nam', N'Technical Consultant DXC', 'namdn@dxc.com', '0901234014', 'CT013'),
    ('DD015', N'Đinh Trọng Thắng', N'IoT Systems Lead Bosch', 'thangdt@bosch.com', '0901234015', 'CT015');

-- 8. Kế hoạch công ty theo đợt & Vị trí tuyển dụng
INSERT INTO CONGTYTHEODOT (MaCongTy, MaDot, ViTriTuyen, YeuCau, SoLuongNhan, MoDangKy, HanDangKy, HoatDong, MaGVGioiThieu) VALUES
    -- DOT01 (Đã kết thúc)
    ('CT001', 'DOT01', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, DATEADD(DAY, -240, @NowVN), DATEADD(DAY, -215, @NowVN), 0, 'GV001'),
    ('CT002', 'DOT01', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 5, DATEADD(DAY, -240, @NowVN), DATEADD(DAY, -215, @NowVN), 0, 'GV003'),
    ('CT003', 'DOT01', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, DATEADD(DAY, -240, @NowVN), DATEADD(DAY, -215, @NowVN), 0, NULL),
    -- DOT02 (Đang thực tập & vẫn mở bổ sung / phỏng vấn giữa đợt)
    ('CT001', 'DOT02', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 10, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV001'),
    ('CT002', 'DOT02', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 8, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV003'),
    ('CT003', 'DOT02', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 8, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, NULL),
    ('CT004', 'DOT02', N'Lập trình viên Mobile Flutter / React Native', N'Flutter, Dart, Firebase, GPA >= 2.7', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV004'),
    ('CT005', 'DOT02', N'Kỹ sư Kỹ thuật dữ liệu (Data Engineer)', N'SQL, Python, Apache Airflow, GPA >= 3.0', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, NULL),
    ('CT007', 'DOT02', N'Kỹ sư An toàn thông tin & Điện toán đám mây', N'Linux, Wireshark, AWS, Docker, GPA >= 2.8', 8, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV006'),
    ('CT008', 'DOT02', N'Kỹ sư Phát triển Backend & Hệ thống thanh toán', N'Microservices, Redis, Spring Boot, GPA >= 3.0', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV007'),
    ('CT009', 'DOT02', N'Lập trình viên Frontend ReactJS / TypeScript', N'ReactJS, TypeScript, Tailwind CSS, GPA >= 2.8', 8, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV010'),
    ('CT010', 'DOT02', N'Kỹ sư Kiểm thử tự động (Automation Test QA)', N'Selenium, Postman, Jest, Cypress, GPA >= 2.7', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, NULL),
    ('CT011', 'DOT02', N'Kỹ sư Trí tuệ nhân tạo & Xử lý ngôn ngữ tự nhiên', N'Python, NLP, LLM, Computer Vision, GPA >= 3.0', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, NULL),
    ('CT012', 'DOT02', N'Software Engineer .NET / ReactJS', N'C#, ASP.NET Core, React, SQL Server, GPA >= 2.8', 6, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV001'),
    ('CT013', 'DOT02', N'Enterprise Application Consultant', N'Java, Oracle, Cloud Fundamentals, GPA >= 2.7', 5, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, NULL),
    ('CT014', 'DOT02', N'Junior Fullstack Developer (.NET & Angular)', N'.NET Core, Angular, Azure DevOps, GPA >= 2.8', 5, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV011'),
    ('CT015', 'DOT02', N'Embedded Software & IoT Engineer', N'C/C++, RTOS, IoT Protocols, GPA >= 3.0', 5, DATEADD(DAY, -50, @NowVN), DATEADD(DAY, 20, @NowVN), 1, 'GV004'),
    -- DOT03 (Sắp bắt đầu — Đang mở tuyển & lập danh sách)
    ('CT001', 'DOT03', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV001'),
    ('CT002', 'DOT03', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV003'),
    ('CT003', 'DOT03', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, NULL),
    ('CT004', 'DOT03', N'Lập trình viên Mobile Flutter / React Native', N'Flutter, Dart, Firebase, GPA >= 2.7', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV004'),
    ('CT005', 'DOT03', N'Kỹ sư Kỹ thuật dữ liệu (Data Engineer)', N'SQL, Python, Apache Airflow, GPA >= 3.0', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, NULL),
    ('CT007', 'DOT03', N'Kỹ sư An toàn thông tin & Điện toán đám mây', N'Linux, Wireshark, AWS, Docker, GPA >= 2.8', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV006'),
    ('CT008', 'DOT03', N'Kỹ sư Phát triển Backend & Hệ thống thanh toán', N'Microservices, Redis, Spring Boot, GPA >= 3.0', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV007'),
    ('CT009', 'DOT03', N'Lập trình viên Frontend ReactJS / TypeScript', N'ReactJS, TypeScript, Tailwind CSS, GPA >= 2.8', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV010'),
    ('CT010', 'DOT03', N'Kỹ sư Kiểm thử tự động (Automation Test QA)', N'Selenium, Postman, Jest, Cypress, GPA >= 2.7', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, NULL),
    ('CT011', 'DOT03', N'Kỹ sư Trí tuệ nhân tạo & Xử lý ngôn ngữ tự nhiên', N'Python, NLP, LLM, Computer Vision, GPA >= 3.0', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, NULL),
    ('CT012', 'DOT03', N'Software Engineer .NET / ReactJS', N'C#, ASP.NET Core, React, SQL Server, GPA >= 2.8', 6, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV001'),
    ('CT013', 'DOT03', N'Enterprise Application Consultant', N'Java, Oracle, Cloud Fundamentals, GPA >= 2.7', 5, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, NULL),
    ('CT014', 'DOT03', N'Junior Fullstack Developer (.NET & Angular)', N'.NET Core, Angular, Azure DevOps, GPA >= 2.8', 5, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV011'),
    ('CT015', 'DOT03', N'Embedded Software & IoT Engineer', N'C/C++, RTOS, IoT Protocols, GPA >= 3.0', 5, DATEADD(DAY, -5, @NowVN), DATEADD(DAY, 15, @NowVN), 1, 'GV004'),
    -- DOT04 (Đã kết thúc thực tập, chờ chấm điểm DN & chốt đợt)
    ('CT001', 'DOT04', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, DATEADD(DAY, -110, @NowVN), DATEADD(DAY, -95, @NowVN), 1, 'GV001'),
    ('CT002', 'DOT04', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 6, DATEADD(DAY, -110, @NowVN), DATEADD(DAY, -95, @NowVN), 1, 'GV003'),
    ('CT003', 'DOT04', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, DATEADD(DAY, -110, @NowVN), DATEADD(DAY, -95, @NowVN), 1, NULL);

INSERT INTO VITRITHEODOT (MaViTri, MaCongTy, MaDot, TenViTri, YeuCau, SoLuongNhan, HoatDong) VALUES
    -- DOT01
    ('VT_D1_CT001', 'CT001', 'DOT01', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, 0),
    ('VT_D1_CT002', 'CT002', 'DOT01', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 5, 0),
    ('VT_D1_CT003', 'CT003', 'DOT01', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, 0),
    -- DOT02
    ('VT_D2_CT001', 'CT001', 'DOT02', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 6, 1),
    ('VT_D2_CT001_BE', 'CT001', 'DOT02', N'Thực tập sinh Backend .NET / Cloud', N'C#, .NET 8, SQL Server, Docker', 4, 1),
    ('VT_D2_CT002', 'CT002', 'DOT02', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 5, 1),
    ('VT_D2_CT002_DE', 'CT002', 'DOT02', N'Thực tập sinh Data Platform', N'Python, SQL, Spark, Kafka', 3, 1),
    ('VT_D2_CT003', 'CT003', 'DOT02', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 8, 1),
    ('VT_D2_CT004', 'CT004', 'DOT02', N'Lập trình viên Mobile Flutter / React Native', N'Flutter, Dart, Firebase, GPA >= 2.7', 6, 1),
    ('VT_D2_CT005', 'CT005', 'DOT02', N'Kỹ sư Kỹ thuật dữ liệu (Data Engineer)', N'SQL, Python, Apache Airflow, GPA >= 3.0', 6, 1),
    ('VT_D2_CT007', 'CT007', 'DOT02', N'Kỹ sư An toàn thông tin & Điện toán đám mây', N'Linux, Wireshark, AWS, Docker, GPA >= 2.8', 8, 1),
    ('VT_D2_CT008', 'CT008', 'DOT02', N'Kỹ sư Phát triển Backend & Hệ thống thanh toán', N'Microservices, Redis, Spring Boot, GPA >= 3.0', 6, 1),
    ('VT_D2_CT009', 'CT009', 'DOT02', N'Lập trình viên Frontend ReactJS / TypeScript', N'ReactJS, TypeScript, Tailwind CSS, GPA >= 2.8', 8, 1),
    ('VT_D2_CT010', 'CT010', 'DOT02', N'Kỹ sư Kiểm thử tự động (Automation Test QA)', N'Selenium, Postman, Jest, Cypress, GPA >= 2.7', 6, 1),
    ('VT_D2_CT011', 'CT011', 'DOT02', N'Kỹ sư Trí tuệ nhân tạo & Xử lý ngôn ngữ tự nhiên', N'Python, NLP, LLM, Computer Vision, GPA >= 3.0', 6, 1),
    ('VT_D2_CT012', 'CT012', 'DOT02', N'Software Engineer .NET / ReactJS', N'C#, ASP.NET Core, React, SQL Server, GPA >= 2.8', 6, 1),
    ('VT_D2_CT013', 'CT013', 'DOT02', N'Enterprise Application Consultant', N'Java, Oracle, Cloud Fundamentals, GPA >= 2.7', 5, 1),
    ('VT_D2_CT014', 'CT014', 'DOT02', N'Junior Fullstack Developer (.NET & Angular)', N'.NET Core, Angular, Azure DevOps, GPA >= 2.8', 5, 1),
    ('VT_D2_CT015', 'CT015', 'DOT02', N'Embedded Software & IoT Engineer', N'C/C++, RTOS, IoT Protocols, GPA >= 3.0', 5, 1),
    -- DOT03
    ('VT_D3_CT001', 'CT001', 'DOT03', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, 1),
    ('VT_D3_CT002', 'CT002', 'DOT03', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 6, 1),
    ('VT_D3_CT003', 'CT003', 'DOT03', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, 1),
    ('VT_D3_CT004', 'CT004', 'DOT03', N'Lập trình viên Mobile Flutter / React Native', N'Flutter, Dart, Firebase, GPA >= 2.7', 6, 1),
    ('VT_D3_CT005', 'CT005', 'DOT03', N'Kỹ sư Kỹ thuật dữ liệu (Data Engineer)', N'SQL, Python, Apache Airflow, GPA >= 3.0', 6, 1),
    ('VT_D3_CT007', 'CT007', 'DOT03', N'Kỹ sư An toàn thông tin & Điện toán đám mây', N'Linux, Wireshark, AWS, Docker, GPA >= 2.8', 6, 1),
    ('VT_D3_CT008', 'CT008', 'DOT03', N'Kỹ sư Phát triển Backend & Hệ thống thanh toán', N'Microservices, Redis, Spring Boot, GPA >= 3.0', 6, 1),
    ('VT_D3_CT009', 'CT009', 'DOT03', N'Lập trình viên Frontend ReactJS / TypeScript', N'ReactJS, TypeScript, Tailwind CSS, GPA >= 2.8', 6, 1),
    ('VT_D3_CT010', 'CT010', 'DOT03', N'Kỹ sư Kiểm thử tự động (Automation Test QA)', N'Selenium, Postman, Jest, Cypress, GPA >= 2.7', 6, 1),
    ('VT_D3_CT011', 'CT011', 'DOT03', N'Kỹ sư Trí tuệ nhân tạo & Xử lý ngôn ngữ tự nhiên', N'Python, NLP, LLM, Computer Vision, GPA >= 3.0', 6, 1),
    ('VT_D3_CT012', 'CT012', 'DOT03', N'Software Engineer .NET / ReactJS', N'C#, ASP.NET Core, React, SQL Server, GPA >= 2.8', 6, 1),
    ('VT_D3_CT013', 'CT013', 'DOT03', N'Enterprise Application Consultant', N'Java, Oracle, Cloud Fundamentals, GPA >= 2.7', 5, 1),
    ('VT_D3_CT014', 'CT014', 'DOT03', N'Junior Fullstack Developer (.NET & Angular)', N'.NET Core, Angular, Azure DevOps, GPA >= 2.8', 5, 1),
    ('VT_D3_CT015', 'CT015', 'DOT03', N'Embedded Software & IoT Engineer', N'C/C++, RTOS, IoT Protocols, GPA >= 3.0', 5, 1),
    -- DOT04
    ('VT_D4_CT001', 'CT001', 'DOT04', N'Lập trình viên Web Fullstack React/Node.js', N'React, Node.js, REST API, GPA >= 2.5', 8, 1),
    ('VT_D4_CT002', 'CT002', 'DOT04', N'Kỹ sư Trí tuệ nhân tạo / Machine Learning', N'Python, PyTorch/TensorFlow, GPA >= 3.0', 6, 1),
    ('VT_D4_CT003', 'CT003', 'DOT04', N'Kỹ sư Backend Golang / Java Microservices', N'Java, Golang, MySQL, Kafka, GPA >= 2.8', 6, 1);

-- 9. Danh sách sinh viên tham gia theo từng đợt (Bắt buộc để SV nhìn thấy đợt của mình)
INSERT INTO SVTHAMGIADOT (MaDot, MaSV, DangThamGia, NgayThem, NguoiThem, NgayCapNhat, NguoiCapNhat) VALUES
    -- DOT01: Đã kết thúc & chốt (SV003 không đạt để học lại ở DOT03)
    ('DOT01', 'SV001', 1, DATEADD(DAY, -230, @NowVN), 'khoa01', DATEADD(DAY, -230, @NowVN), 'khoa01'),
    ('DOT01', 'SV002', 1, DATEADD(DAY, -230, @NowVN), 'khoa01', DATEADD(DAY, -230, @NowVN), 'khoa01'),
    ('DOT01', 'SV003', 1, DATEADD(DAY, -230, @NowVN), 'khoa01', DATEADD(DAY, -230, @NowVN), 'khoa01'),
    -- DOT02: Đang thực tập giữa kỳ (SV004-SV025, SV031-SV033)
    ('DOT02', 'SV004', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV005', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV006', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV007', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV008', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV009', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV010', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV011', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV012', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV013', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV014', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV015', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV016', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV017', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV018', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV019', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV020', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV021', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV022', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV023', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV024', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV025', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV031', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV032', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    ('DOT02', 'SV033', 1, DATEADD(DAY, -55, @NowVN), 'khoa01', DATEADD(DAY, -55, @NowVN), 'khoa01'),
    -- DOT03: Sắp bắt đầu (SV003 học lại, SV026-SV030, SV034-SV035)
    ('DOT03', 'SV003', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV026', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV027', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV028', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV029', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV030', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV034', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    ('DOT03', 'SV035', 1, DATEADD(DAY, -10, @NowVN), 'khoa01', DATEADD(DAY, -10, @NowVN), 'khoa01'),
    -- DOT04: Đã xong thực tập, chờ chấm DN & chốt đợt (SV036, SV038)
    ('DOT04', 'SV036', 1, DATEADD(DAY, -110, @NowVN), 'khoa01', DATEADD(DAY, -110, @NowVN), 'khoa01'),
    ('DOT04', 'SV038', 1, DATEADD(DAY, -110, @NowVN), 'khoa01', DATEADD(DAY, -110, @NowVN), 'khoa01');

-- 10. Hồ sơ năng lực sinh viên
INSERT INTO HOSONANGLUC (maHoSo, NDHoSo, ngayCapNhat, maSV) VALUES
    ('HS001', N'Thành thạo React và Node.js, đã làm hệ thống quản lý bán hàng, mong muốn thực tập Web Fullstack.', DATEADD(DAY, -210, @Today), 'SV001'),
    ('HS002', N'Nền tảng Python và Machine Learning, đã làm đề tài phân loại ảnh sản phẩm, mong muốn thực tập AI/ML.', DATEADD(DAY, -210, @Today), 'SV002'),
    ('HS003', N'Lập trình Web với Vue.js và PHP, có kinh nghiệm thiết kế UI/UX, mong muốn thực tập Fullstack.', DATEADD(DAY, -5, @Today), 'SV003'),
    ('HS004', N'Lập trình Web với React và Spring Boot, làm việc nhóm tốt, mong muốn thực tập Fullstack.', DATEADD(DAY, -40, @Today), 'SV004'),
    ('HS005', N'Phát triển ứng dụng di động Flutter, đã làm app đặt lịch khám bệnh, mong muốn thực tập Mobile.', DATEADD(DAY, -40, @Today), 'SV005'),
    ('HS006', N'Machine Learning và hệ thống gợi ý với PyTorch, mong muốn thực tập AI/ML.', DATEADD(DAY, -40, @Today), 'SV006'),
    ('HS007', N'Lập trình Backend Java Spring Boot, đã xây dựng API quản lý đơn hàng, mong muốn thực tập Backend.', DATEADD(DAY, -40, @Today), 'SV007'),
    ('HS008', N'Backend Node.js và Docker, đã làm hệ thống chat thời gian thực, mong muốn thực tập Backend.', DATEADD(DAY, -40, @Today), 'SV008'),
    ('HS009', N'Phát triển Android với Kotlin, đã làm ứng dụng quản lý chi tiêu, mong muốn thực tập Mobile.', DATEADD(DAY, -40, @Today), 'SV009'),
    ('HS010', N'Data Engineering với Airflow và SQL Server, đã làm data warehouse bán lẻ, mong muốn thực tập Dữ liệu.', DATEADD(DAY, -40, @Today), 'SV010'),
    ('HS011', N'Chuyên sâu về Docker, CI/CD Pipeline, AWS Cloud, mong muốn thực tập DevOps/Cloud.', DATEADD(DAY, -40, @Today), 'SV011'),
    ('HS012', N'Đam mê bảo mật, an toàn thông tin mạng, kiểm thử thâm nhập, mong muốn thực tập Security/SOC.', DATEADD(DAY, -40, @Today), 'SV012'),
    ('HS013', N'Kỹ năng lập trình ReactJS, TypeScript và UI/UX Responsive, mong muốn thực tập Frontend Developer.', DATEADD(DAY, -40, @Today), 'SV013'),
    ('HS014', N'Nghiên cứu mô hình ngôn ngữ lớn (LLM), NLP với PyTorch, mong muốn thực tập Kỹ sư AI/NLP.', DATEADD(DAY, -40, @Today), 'SV014'),
    ('HS015', N'Kiến thức kiểm thử hộp đen, viết test tự động bằng Selenium và Postman, mong muốn thực tập QA/Tester.', DATEADD(DAY, -40, @Today), 'SV015'),
    ('HS016', N'Lập trình Web Fullstack với React, Node.js và MySQL, mong muốn thực tập Web Fullstack.', DATEADD(DAY, -40, @Today), 'SV016'),
    ('HS017', N'An toàn mạng, phân tích log hệ thống trên Linux, mong muốn thực tập Security/SOC.', DATEADD(DAY, -40, @Today), 'SV017'),
    ('HS018', N'Lập trình Frontend ReactJS, Redux, Tailwind CSS, Figma, mong muốn thực tập Frontend Developer.', DATEADD(DAY, -40, @Today), 'SV018'),
    ('HS019', N'Phân tích dữ liệu với Python, Pandas, scikit-learn và SQL, mong muốn thực tập Data/AI.', DATEADD(DAY, -20, @Today), 'SV019'),
    ('HS020', N'Phát triển ứng dụng di động với Flutter và Firebase, mong muốn thực tập Mobile Developer.', DATEADD(DAY, -20, @Today), 'SV020'),
    ('HS021', N'Fullstack Web & Cloud Services với C#, ASP.NET Core, React, Azure.', DATEADD(DAY, -5, @Today), 'SV021'),
    ('HS022', N'Lập trình Backend Go, PostgreSQL, Redis, Docker, mong muốn thực tập Backend.', DATEADD(DAY, -5, @Today), 'SV022'),
    ('HS023', N'UI/UX & Frontend Optimization với Next.js, TypeScript, mong muốn thực tập Frontend/AI.', DATEADD(DAY, -5, @Today), 'SV023'),
    ('HS024', N'Deep Learning & Thị giác máy tính Python, OpenCV, YOLO, PyTorch.', DATEADD(DAY, -5, @Today), 'SV024'),
    ('HS025', N'Lập trình Web Fullstack PHP/Laravel, Vue.js, MySQL, mong muốn thực tập Web.', DATEADD(DAY, -3, @Today), 'SV025'),
    ('HS026', N'An toàn thông tin, kỹ thuật dịch ngược và bảo mật mạng.', DATEADD(DAY, -8, @Today), 'SV026'),
    ('HS027', N'Frontend Development React, GraphQL, TypeScript, Tailwind CSS.', DATEADD(DAY, -8, @Today), 'SV027'),
    ('HS028', N'Big Data Analytics với PySpark, Hadoop, PowerBI.', DATEADD(DAY, -8, @Today), 'SV028'),
    ('HS029', N'Kiểm thử phần mềm, Postman, JMeter, Automation Testing.', DATEADD(DAY, -8, @Today), 'SV029'),
    ('HS030', N'Ứng dụng di động Kotlin, Jetpack Compose, Flutter.', DATEADD(DAY, -3, @Today), 'SV030'),
    ('HS031', N'Quản trị cơ sở dữ liệu SQL Server và hạ tầng mạng doanh nghiệp.', DATEADD(DAY, -3, @Today), 'SV031'),
    ('HS032', N'Lập trình ứng dụng Web & Java, Spring Boot, MySQL.', DATEADD(DAY, -3, @Today), 'SV032'),
    ('HS033', N'Xử lý dữ liệu Python, Tableau, SQL Server, phân tích BI.', DATEADD(DAY, -3, @Today), 'SV033'),
    ('HS034', N'Phát triển ứng dụng Web ASP.NET Core, Blazor, React, SQL Server.', DATEADD(DAY, -3, @Today), 'SV034'),
    ('HS035', N'Lập trình nhúng C/C++, ESP32, IoT Protocols, MQTT.', DATEADD(DAY, -3, @Today), 'SV035');

-- 11. Gợi ý công ty từ mô hình ML
INSERT INTO GOIYCONGTY (maSo, tyLeTuongThich, ngayGoiY, maHoSo, maCongTy) VALUES
    ('GY001', 92.50, DATEADD(DAY, -200, @Today), 'HS001', 'CT001'),
    ('GY002', 95.00, DATEADD(DAY, -200, @Today), 'HS002', 'CT002'),
    ('GY003', 86.00, DATEADD(DAY, -2, @Today),   'HS003', 'CT001'),
    ('GY004', 88.50, DATEADD(DAY, -35, @Today),  'HS004', 'CT001'),
    ('GY005', 81.00, DATEADD(DAY, -35, @Today),  'HS005', 'CT001'),
    ('GY006', 93.50, DATEADD(DAY, -35, @Today),  'HS006', 'CT002'),
    ('GY007', 79.50, DATEADD(DAY, -35, @Today),  'HS007', 'CT003'),
    ('GY008', 90.00, DATEADD(DAY, -35, @Today),  'HS009', 'CT004'),
    ('GY009', 91.50, DATEADD(DAY, -35, @Today),  'HS010', 'CT005'),
    ('GY010', 94.00, DATEADD(DAY, -35, @Today),  'HS011', 'CT007'),
    ('GY011', 96.50, DATEADD(DAY, -35, @Today),  'HS012', 'CT007'),
    ('GY012', 91.00, DATEADD(DAY, -35, @Today),  'HS013', 'CT009'),
    ('GY013', 95.50, DATEADD(DAY, -35, @Today),  'HS014', 'CT011'),
    ('GY014', 89.00, DATEADD(DAY, -35, @Today),  'HS015', 'CT010'),
    ('GY015', 89.50, @Today,                     'HS025', 'CT001'),
    ('GY016', 84.00, @Today,                     'HS025', 'CT012'),
    ('GY017', 91.00, @Today,                     'HS030', 'CT004'),
    ('GY018', 82.50, @Today,                     'HS031', 'CT007'),
    ('GY019', 88.00, @Today,                     'HS032', 'CT003'),
    ('GY020', 90.50, @Today,                     'HS033', 'CT005'),
    ('GY021', 93.00, @Today,                     'HS034', 'CT012'),
    ('GY022', 94.50, @Today,                     'HS035', 'CT015');

-- 12. Giảng viên giới thiệu công ty
INSERT INTO GIOITHIEU (maSo, ngayGioiThieu, trangThaiKetNoi, maCongTy, maGV) VALUES
    ('GT001', DATEADD(DAY, -220, @Today), N'DaDuyet', 'CT001', 'GV001'),
    ('GT002', DATEADD(DAY, -220, @Today), N'DaDuyet', 'CT002', 'GV003'),
    ('GT003', DATEADD(DAY, -60, @Today),  N'DaDuyet', 'CT004', 'GV004'),
    ('GT004', DATEADD(DAY, -5, @Today),   N'DangXem', 'CT006', 'GV002'),
    ('GT005', DATEADD(DAY, -55, @Today),  N'DaDuyet', 'CT007', 'GV006'),
    ('GT006', DATEADD(DAY, -55, @Today),  N'DaDuyet', 'CT008', 'GV007'),
    ('GT007', DATEADD(DAY, -50, @Today),  N'DaDuyet', 'CT009', 'GV010'),
    ('GT008', DATEADD(DAY, -4, @Today),   N'DangXem', 'CT010', 'GV009'),
    ('GT009', DATEADD(DAY, -45, @Today),  N'TuChoi',  'CT011', 'GV008'),
    ('GT010', DATEADD(DAY, -45, @Today),  N'DaDuyet', 'CT012', 'GV001'),
    ('GT011', DATEADD(DAY, -45, @Today),  N'DaDuyet', 'CT014', 'GV011'),
    ('GT012', DATEADD(DAY, -45, @Today),  N'DaDuyet', 'CT015', 'GV004');

-- 13. Phân công giảng viên hướng dẫn (gắn đúng maDot)
-- DOT02: SV016-SV018 chưa phân công GVHD để Khoa demo phân công thủ công / tự động.
INSERT INTO GVHUONGDAN (maSo, ngayPC, trangThai, maGV, maSV, maDot) VALUES
    ('PC001', DATEADD(DAY, -200, @Today), N'HoanThanh',    'GV001', 'SV001', 'DOT01'),
    ('PC002', DATEADD(DAY, -200, @Today), N'HoanThanh',    'GV002', 'SV002', 'DOT01'),
    ('PC003', DATEADD(DAY, -200, @Today), N'HoanThanh',    'GV003', 'SV003', 'DOT01'),
    ('PC004', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV001', 'SV004', 'DOT02'),
    ('PC005', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV001', 'SV005', 'DOT02'),
    ('PC006', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV002', 'SV006', 'DOT02'),
    ('PC007', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV002', 'SV007', 'DOT02'),
    ('PC008', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV003', 'SV008', 'DOT02'),
    ('PC009', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV004', 'SV009', 'DOT02'),
    ('PC010', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV005', 'SV010', 'DOT02'),
    ('PC011', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV006', 'SV011', 'DOT02'),
    ('PC012', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV007', 'SV012', 'DOT02'),
    ('PC013', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV010', 'SV013', 'DOT02'),
    ('PC014', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV008', 'SV014', 'DOT02'),
    ('PC015', DATEADD(DAY, -40, @Today),  N'DangHuongDan', 'GV009', 'SV015', 'DOT02'),
    ('PC016', DATEADD(DAY, -5, @Today),   N'DangHuongDan', 'GV006', 'SV026', 'DOT03'),
    ('PC017', DATEADD(DAY, -5, @Today),   N'DangHuongDan', 'GV010', 'SV027', 'DOT03'),
    ('PC018', DATEADD(DAY, -90, @Today),  N'DangHuongDan', 'GV001', 'SV036', 'DOT04'),
    ('PC020', DATEADD(DAY, -90, @Today),  N'DangHuongDan', 'GV003', 'SV038', 'DOT04');

-- 14. Đăng ký thực tập
INSERT INTO DANGKYTHUCTAP (maDK, ngayDangKy, thuTuUuTien, LanDangKy, trangThai, KetQuaHoSo, LyDoKetThuc, maSV, maCongTy, maDot, MaViTri) VALUES
    -- DOT01
    ('DK001', DATEADD(DAY, -225, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV001', 'CT001', 'DOT01', 'VT_D1_CT001'),
    ('DK002', DATEADD(DAY, -225, @Today), 2, 2, N'TuChoi',  N'KhongDat', N'Đã được FPT Software tiếp nhận.', 'SV001', 'CT003', 'DOT01', 'VT_D1_CT003'),
    ('DK003', DATEADD(DAY, -225, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV002', 'CT002', 'DOT01', 'VT_D1_CT002'),
    ('DK004', DATEADD(DAY, -224, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV003', 'CT003', 'DOT01', 'VT_D1_CT003'),
    -- DOT02: SV004-SV020 đã trúng tuyển; SV021 ChoDuyet; SV022-SV023 đang chờ PV; SV033 có 1 đơn TuChoi
    ('DK005', DATEADD(DAY, -48, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV004', 'CT001', 'DOT02', 'VT_D2_CT001'),
    ('DK006', DATEADD(DAY, -48, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV005', 'CT001', 'DOT02', 'VT_D2_CT001'),
    ('DK007', DATEADD(DAY, -49, @Today), 2, 2, N'TuChoi',  N'KhongDat', N'Đã có nguyện vọng khác được duyệt.', 'SV005', 'CT004', 'DOT02', 'VT_D2_CT004'),
    ('DK008', DATEADD(DAY, -48, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV006', 'CT002', 'DOT02', 'VT_D2_CT002'),
    ('DK009', DATEADD(DAY, -48, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV007', 'CT003', 'DOT02', 'VT_D2_CT003'),
    ('DK010', DATEADD(DAY, -48, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV008', 'CT003', 'DOT02', 'VT_D2_CT003'),
    ('DK011', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV010', 'CT005', 'DOT02', 'VT_D2_CT005'),
    ('DK012', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV009', 'CT004', 'DOT02', 'VT_D2_CT004'),
    ('DK013', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV011', 'CT007', 'DOT02', 'VT_D2_CT007'),
    ('DK014', DATEADD(DAY, -49, @Today), 2, 2, N'TuChoi',  N'KhongDat', N'Hồ sơ chưa phù hợp vị trí ML.', 'SV010', 'CT002', 'DOT02', 'VT_D2_CT002'),
    ('DK015', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV012', 'CT007', 'DOT02', 'VT_D2_CT007'),
    ('DK016', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV013', 'CT009', 'DOT02', 'VT_D2_CT009'),
    ('DK017', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV014', 'CT011', 'DOT02', 'VT_D2_CT011'),
    ('DK018', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV015', 'CT010', 'DOT02', 'VT_D2_CT010'),
    ('DK019', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV016', 'CT001', 'DOT02', 'VT_D2_CT001'),
    ('DK020', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV017', 'CT007', 'DOT02', 'VT_D2_CT007'),
    ('DK021', DATEADD(DAY, -47, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV018', 'CT009', 'DOT02', 'VT_D2_CT009'),
    ('DK022', DATEADD(DAY, -5,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV019', 'CT011', 'DOT02', 'VT_D2_CT011'),
    ('DK023', DATEADD(DAY, -5,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV020', 'CT004', 'DOT02', 'VT_D2_CT004'),
    ('DK024', DATEADD(DAY, -4,  @Today), 1, 1, N'TuChoi',  N'KhongDat', N'Doanh nghiệp từ chối hồ sơ do chưa đáp ứng yêu cầu Golang.', 'SV033', 'CT003', 'DOT02', 'VT_D2_CT003'),
    ('DK025', DATEADD(DAY, -2,  @Today), 1, 1, N'ChoDuyet', NULL, NULL, 'SV021', 'CT001', 'DOT02', 'VT_D2_CT001_BE'),
    ('DK026', DATEADD(DAY, -3,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV022', 'CT001', 'DOT02', 'VT_D2_CT001_BE'),
    ('DK027', DATEADD(DAY, -3,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV023', 'CT002', 'DOT02', 'VT_D2_CT002'),
    -- DOT03: SV026-SV027 đã trúng tuyển; SV028 rớt 1 lần; SV029 hết 3 lượt (chờ mở bổ sung)
    ('DK029', DATEADD(DAY, -4,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV026', 'CT007', 'DOT03', 'VT_D3_CT007'),
    ('DK030', DATEADD(DAY, -4,  @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV027', 'CT009', 'DOT03', 'VT_D3_CT009'),
    ('DK031', DATEADD(DAY, -4,  @Today), 1, 1, N'TuChoi',  N'KhongDat', N'Doanh nghiệp từ chối hồ sơ trước phỏng vấn.', 'SV028', 'CT001', 'DOT03', 'VT_D3_CT001'),
    ('DK032', DATEADD(DAY, -4,  @Today), 1, 1, N'TuChoi',  N'KhongDat', N'Chưa đáp ứng yêu cầu chuyên sâu ML.', 'SV029', 'CT002', 'DOT03', 'VT_D3_CT002'),
    ('DK033', DATEADD(DAY, -3,  @Today), 2, 2, N'TuChoi',  N'KhongDat', N'Chưa phù hợp vị trí Backend Microservices.', 'SV029', 'CT003', 'DOT03', 'VT_D3_CT003'),
    ('DK034', DATEADD(DAY, -2,  @Today), 3, 3, N'TuChoi',  N'KhongDat', N'Chưa phù hợp kinh nghiệm Data Engineer.', 'SV029', 'CT005', 'DOT03', 'VT_D3_CT005'),
    -- DOT04: SV036, SV038 đã hoàn thành kỳ thực tập tại DN
    ('DK035', DATEADD(DAY, -105, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV036', 'CT001', 'DOT04', 'VT_D4_CT001'),
    ('DK037', DATEADD(DAY, -105, @Today), 1, 1, N'DaDuyet', NULL, NULL, 'SV038', 'CT003', 'DOT04', 'VT_D4_CT003');

-- 15. Phân bổ thực tập
INSERT INTO PHANBOTHUCTAP (maPB, ngayPhanBo, trangThai, maDot, maCongTy, maSV, MaViTri, daDuocKhoaDuyet, ngaySVXacNhan, ngayKhoaDuyet, nguoiKhoaDuyet) VALUES
    -- DOT01
    ('PB001', DATEADD(DAY, -212, @Today), N'HoanThanh',   'DOT01', 'CT001', 'SV001', 'VT_D1_CT001', 1, DATEADD(DAY, -211, @Today), DATEADD(DAY, -210, @Today), 'khoa01'),
    ('PB002', DATEADD(DAY, -212, @Today), N'HoanThanh',   'DOT01', 'CT002', 'SV002', 'VT_D1_CT002', 1, DATEADD(DAY, -211, @Today), DATEADD(DAY, -210, @Today), 'khoa01'),
    ('PB003', DATEADD(DAY, -212, @Today), N'HoanThanh',   'DOT01', 'CT003', 'SV003', 'VT_D1_CT003', 1, DATEADD(DAY, -211, @Today), DATEADD(DAY, -210, @Today), 'khoa01'),
    -- DOT02: SV004-SV018 đang thực tập; SV019 ChuaNhanViec; SV020 ChoKhoaDuyet
    ('PB004', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT001', 'SV004', 'VT_D2_CT001', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB005', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT001', 'SV005', 'VT_D2_CT001', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB006', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT002', 'SV006', 'VT_D2_CT002', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB007', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT003', 'SV007', 'VT_D2_CT003', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB008', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT003', 'SV008', 'VT_D2_CT003', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB009', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT004', 'SV009', 'VT_D2_CT004', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB010', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT005', 'SV010', 'VT_D2_CT005', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB011', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT007', 'SV011', 'VT_D2_CT007', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB012', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT007', 'SV012', 'VT_D2_CT007', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB013', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT009', 'SV013', 'VT_D2_CT009', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB014', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT011', 'SV014', 'VT_D2_CT011', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB015', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT010', 'SV015', 'VT_D2_CT010', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB016', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT001', 'SV016', 'VT_D2_CT001', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB017', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT007', 'SV017', 'VT_D2_CT007', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB018', DATEADD(DAY, -44, @Today),  N'DangThucTap', 'DOT02', 'CT009', 'SV018', 'VT_D2_CT009', 1, DATEADD(DAY, -43, @Today), DATEADD(DAY, -42, @Today), 'khoa01'),
    ('PB019', DATEADD(DAY, -1,  @Today),  N'ChuaNhanViec','DOT02', 'CT011', 'SV019', 'VT_D2_CT011', 0, NULL, NULL, NULL),
    ('PB020', DATEADD(DAY, -2,  @Today),  N'ChoKhoaDuyet','DOT02', 'CT004', 'SV020', 'VT_D2_CT004', 0, DATEADD(DAY, -1, @Today), NULL, NULL),
    -- DOT03: SV026-SV027 đã có nơi trước ngày bắt đầu
    ('PB021', DATEADD(DAY, -2,  @Today),  N'DangThucTap', 'DOT03', 'CT007', 'SV026', 'VT_D3_CT007', 1, DATEADD(DAY, -1, @Today), @Today, 'khoa01'),
    ('PB022', DATEADD(DAY, -2,  @Today),  N'DangThucTap', 'DOT03', 'CT009', 'SV027', 'VT_D3_CT009', 1, DATEADD(DAY, -1, @Today), @Today, 'khoa01'),
    -- DOT04: SV036, SV038 đang chờ chấm điểm cuối đợt & chốt
    ('PB023', DATEADD(DAY, -98, @Today),  N'DangThucTap', 'DOT04', 'CT001', 'SV036', 'VT_D4_CT001', 1, DATEADD(DAY, -97, @Today), DATEADD(DAY, -96, @Today), 'khoa01'),
    ('PB025', DATEADD(DAY, -98, @Today),  N'DangThucTap', 'DOT04', 'CT003', 'SV038', 'VT_D4_CT003', 1, DATEADD(DAY, -97, @Today), DATEADD(DAY, -96, @Today), 'khoa01');

-- 16. Đại diện doanh nghiệp hướng dẫn sinh viên
INSERT INTO HUONGDANDOANHNGHIEP (maSo, ngayBD, vaiTro, danhGia, maPB, maDaiDien) VALUES
    ('HD001', DATEADD(DAY, -210, @Today), N'Hướng dẫn chính', N'Hoàn thành tốt công việc, chủ động học hỏi.',          'PB001', 'DD001'),
    ('HD002', DATEADD(DAY, -210, @Today), N'Hướng dẫn chính', N'Nắm vững kiến thức ML, hoàn thành đúng hạn.',          'PB002', 'DD003'),
    ('HD003', DATEADD(DAY, -210, @Today), N'Hướng dẫn chính', N'Cần cải thiện nhiều về kỹ năng chuyên môn và kỷ luật.', 'PB003', 'DD004'),
    ('HD004', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Nắm bắt nhanh quy trình, hoàn thành tốt task được giao.','PB004', 'DD001'),
    ('HD005', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Tư duy logic tốt, kỷ luật làm việc rất nghiêm túc.',    'PB005', 'DD001'),
    ('HD006', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Hoàn thành yêu cầu nghiên cứu AI cơ bản.',             'PB006', 'DD003'),
    ('HD007', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Kỹ năng Backend Java tốt, tinh thần học hỏi cao.',     'PB007', 'DD004'),
    ('HD008', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Cần chú ý kỷ luật giờ giấc hơn.',                      'PB008', 'DD004'),
    ('HD009', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Nhiệt tình, hoàn thành các màn hình mobile đúng hẹn.',   'PB009', 'DD005'),
    ('HD010', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Tư duy Data Engineering rất tốt, chủ động đề xuất giải pháp.','PB010', 'DD006'),
    ('HD011', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Kỹ năng DevOps nổi trội, tiếp cận hạ tầng AWS rất nhanh.','PB011', 'DD008'),
    ('HD012', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Phát hiện nhiều lỗ hổng bảo mật có giá trị thực tế.',    'PB012', 'DD008'),
    ('HD013', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Giao diện web hoàn thiện tốt, đúng deadline.',           'PB013', 'DD010'),
    ('HD014', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Tố chất nghiên cứu AI nổi trội, độc lập giải quyết bài toán khó.','PB014', 'DD012'),
    ('HD015', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Viết test case tự động đạt chuẩn, cần chủ động hơn.',   'PB015', 'DD011'),
    ('HD016', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Website hoạt động ổn định, hòa đồng với đồng nghiệp.',  'PB016', 'DD001'),
    ('HD017', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Phân tích log mạng chi tiết, xử lý tốt sự cố.',        'PB017', 'DD008'),
    ('HD018', DATEADD(DAY, -42, @Today),  N'Hướng dẫn chính', N'Thiết kế giao diện đẹp mắt, thẩm mỹ cao.',             'PB018', 'DD010'),
    ('HD019', @Today,                     N'Hướng dẫn chính', N'Đã gửi thư mời tiếp nhận vị trí AI/Data.',              'PB019', 'DD012'),
    ('HD020', @Today,                     N'Hướng dẫn chính', N'Chờ Khoa duyệt phân bổ chính thức.',                   'PB020', 'DD005'),
    ('HD021', DATEADD(DAY, 20, @Today),   N'Hướng dẫn chính', N'Sẵn sàng tiếp nhận vào đợt sắp tới.',                  'PB021', 'DD008'),
    ('HD022', DATEADD(DAY, 20, @Today),   N'Hướng dẫn chính', N'Sẵn sàng tiếp nhận vào đợt sắp tới.',                  'PB022', 'DD010'),
    ('HD023', DATEADD(DAY, -95, @Today),  N'Hướng dẫn chính', N'Hoàn thành tốt công việc tại FPT Software.',           'PB023', 'DD001'),
    ('HD025', DATEADD(DAY, -95, @Today),  N'Hướng dẫn chính', N'Nắm vững Java Spring Boot và Kafka.',                  'PB025', 'DD004');

-- 17. Hồ sơ thực tập tự tìm (SV024 chờ Khoa duyệt trong DOT02)
INSERT INTO DEXUATTHUCTAPTUTIM (MaHoSo, MaSV, MaDot, MaCongTy, TenCongTy, MaSoThue, DiaChi, ViTri, NguoiLienHe, LienHe, NgayBatDau, NgayKetThuc, TrangThai, NgayGui) VALUES
    ('TT001', 'SV024', 'DOT02', 'CT012', N'Công ty TNHH KMS Technology Việt Nam', '0309898761', N'Số 2 Tản Viên, Quận Tân Bình, TP.HCM',
     N'Thực tập sinh Computer Vision / .NET', N'Cao Bá Quát', 'quatcb@kms-technology.com',
     CAST(DATEADD(DAY, -35, @Today) AS DATETIME2), CAST(DATEADD(DAY, 45, @Today) AS DATETIME2),
     N'ChoDuyet', DATEADD(DAY, -2, CAST(@Today AS DATETIME2)));

-- 18. Phỏng vấn (đều gắn MaDK; có PV022 lịch tương lai để dời lịch, PV023 đã qua giờ hẹn để ghi kết quả)
INSERT INTO PHONGVAN (maPV, MaDK, hinhThuc, ngayPV, ketQua, maDaiDien, maSV) VALUES
    ('PV001', 'DK001', N'Trực tuyến', DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -218, @Today) AS DATETIME2(0))), N'Dat', 'DD001', 'SV001'),
    ('PV002', 'DK003', N'Trực tiếp',  DATEADD(HOUR, 10, CAST(DATEADD(DAY, -218, @Today) AS DATETIME2(0))), N'Dat', 'DD003', 'SV002'),
    ('PV003', 'DK004', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -217, @Today) AS DATETIME2(0))), N'Dat', 'DD004', 'SV003'),
    ('PV004', 'DK005', N'Trực tuyến', DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -46, @Today)  AS DATETIME2(0))), N'Dat', 'DD001', 'SV004'),
    ('PV005', 'DK006', N'Trực tiếp',  DATEADD(HOUR, 10, CAST(DATEADD(DAY, -46, @Today)  AS DATETIME2(0))), N'Dat', 'DD001', 'SV005'),
    ('PV006', 'DK008', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -46, @Today)  AS DATETIME2(0))), N'Dat', 'DD003', 'SV006'),
    ('PV007', 'DK009', N'Trực tuyến', DATEADD(HOUR, 15, CAST(DATEADD(DAY, -46, @Today)  AS DATETIME2(0))), N'Dat', 'DD004', 'SV007'),
    ('PV008', 'DK010', N'Trực tiếp',  DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD004', 'SV008'),
    ('PV009', 'DK012', N'Trực tiếp',  DATEADD(HOUR, 10, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD005', 'SV009'),
    ('PV010', 'DK011', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD006', 'SV010'),
    ('PV011', 'DK013', N'Trực tuyến', DATEADD(HOUR, 15, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD008', 'SV011'),
    ('PV012', 'DK015', N'Trực tiếp',  DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD008', 'SV012'),
    ('PV013', 'DK016', N'Trực tuyến', DATEADD(HOUR, 10, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD010', 'SV013'),
    ('PV014', 'DK017', N'Trực tiếp',  DATEADD(HOUR, 14, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD012', 'SV014'),
    ('PV015', 'DK018', N'Trực tuyến', DATEADD(HOUR, 15, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD011', 'SV015'),
    ('PV016', 'DK019', N'Trực tuyến', DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD001', 'SV016'),
    ('PV017', 'DK020', N'Trực tiếp',  DATEADD(HOUR, 10, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD008', 'SV017'),
    ('PV018', 'DK021', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -45, @Today)  AS DATETIME2(0))), N'Dat', 'DD010', 'SV018'),
    ('PV019', 'DK022', N'Trực tiếp',  DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -2,  @Today)  AS DATETIME2(0))), N'Dat', 'DD012', 'SV019'),
    ('PV020', 'DK023', N'Trực tiếp',  DATEADD(HOUR, 10, CAST(DATEADD(DAY, -3,  @Today)  AS DATETIME2(0))), N'Dat', 'DD005', 'SV020'),
    ('PV022', 'DK026', N'Trực tuyến qua Google Meet', DATEADD(MINUTE, 30, DATEADD(HOUR, 9, CAST(DATEADD(DAY, 2, @Today) AS DATETIME2(0)))), N'ChuaCoKetQua', 'DD001', 'SV022'),
    ('PV023', 'DK027', N'Trực tiếp tại văn phòng', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -1, @Today) AS DATETIME2(0))), N'ChuaCoKetQua', 'DD002', 'SV023'),
    ('PV024', 'DK029', N'Trực tiếp',  DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -3,  @Today)  AS DATETIME2(0))), N'Dat', 'DD008', 'SV026'),
    ('PV025', 'DK030', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -3,  @Today)  AS DATETIME2(0))), N'Dat', 'DD010', 'SV027'),
    ('PV026', 'DK035', N'Trực tuyến', DATEADD(HOUR, 9,  CAST(DATEADD(DAY, -100, @Today) AS DATETIME2(0))), N'Dat', 'DD001', 'SV036'),
    ('PV028', 'DK037', N'Trực tuyến', DATEADD(HOUR, 14, CAST(DATEADD(DAY, -100, @Today) AS DATETIME2(0))), N'Dat', 'DD004', 'SV038');

-- 19. Tiến độ thực tập (DOT01, DOT02 có đủ tình huống nộp/duyệt/sửa/quá hạn/mở bổ sung, DOT04)
INSERT INTO TIENDOTHUCTAP (maTienDo, mocThoiGian, noiDungBaoCao, ngayNop, NopTre, HanNopBoSung, HanNopLai, trangThaiDuyet, nhanXetGV, nhanXet, maDot, maSV) VALUES
    -- DOT01
    ('TD001', DATEADD(DAY, -180, @Today), N'Báo cáo tuần 1-4: làm quen dự án và môi trường làm việc.', CAST(DATEADD(DAY, -181, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Nắm bắt công việc tốt, báo cáo đúng hạn.', N'Nắm bắt công việc tốt, báo cáo đúng hạn.', 'DOT01', 'SV001'),
    ('TD002', DATEADD(DAY, -105, @Today), N'Báo cáo tổng kết thực tập.', CAST(DATEADD(DAY, -106, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Báo cáo hoàn chỉnh, đánh giá cao kết quả.', N'Báo cáo hoàn chỉnh, đánh giá cao kết quả.', 'DOT01', 'SV001'),
    ('TD003', DATEADD(DAY, -180, @Today), N'Báo cáo tuần 1-4: chuẩn bị dữ liệu và huấn luyện mô hình.', CAST(DATEADD(DAY, -180, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Tiến độ nghiên cứu tốt, phát huy tiếp.', N'Tiến độ nghiên cứu tốt, phát huy tiếp.', 'DOT01', 'SV002'),
    ('TD004', DATEADD(DAY, -105, @Today), N'Báo cáo tổng kết thực tập.', CAST(DATEADD(DAY, -105, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Kết quả mô hình đạt chỉ tiêu đề ra.', N'Kết quả mô hình đạt chỉ tiêu đề ra.', 'DOT01', 'SV002'),
    ('TD005', DATEADD(DAY, -180, @Today), N'Báo cáo tuần 1-4: xây dựng API cho hệ thống nội bộ.', CAST(DATEADD(DAY, -179, @Today) AS DATETIME2), 1, NULL, NULL, N'DaDuyet', N'Cần chú ý tiến độ báo cáo.', N'Cần chú ý tiến độ báo cáo.', 'DOT01', 'SV003'),
    ('TD006', DATEADD(DAY, -105, @Today), N'Báo cáo tổng kết thực tập.', CAST(DATEADD(DAY, -104, @Today) AS DATETIME2), 1, NULL, NULL, N'DaDuyet', N'Nội dung báo cáo còn sơ sài.', N'Nội dung báo cáo còn sơ sài.', 'DOT01', 'SV003'),
    -- DOT02 Mốc 1 (@Today - 24 = Tuần 1-2): Đã duyệt
    ('TD007', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: tìm hiểu quy trình và công nghệ của FPT Software.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Báo cáo chi tiết, nắm quy trình nhanh.', N'Báo cáo chi tiết, nắm quy trình nhanh.', 'DOT02', 'SV004'),
    ('TD008', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: cài đặt môi trường, nhận task đầu tiên.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Tiến độ đúng hạn, chủ động hỏi han.', N'Tiến độ đúng hạn, chủ động hỏi han.', 'DOT02', 'SV005'),
    ('TD009', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: tìm hiểu bộ dữ liệu của dự án VNG.', CAST(DATEADD(DAY, -24, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Cấu trúc dữ liệu tổng hợp chi tiết.', N'Cấu trúc dữ liệu tổng hợp chi tiết.', 'DOT02', 'SV006'),
    ('TD010', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: đọc tài liệu hệ thống backend Tiki.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Tốt, tiếp tục triển khai module tiếp theo.', N'Tốt, tiếp tục triển khai module tiếp theo.', 'DOT02', 'SV007'),
    ('TD011', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: làm quen hệ thống microservices.', CAST(DATEADD(DAY, -23, @Today) AS DATETIME2), 1, NULL, NULL, N'DaDuyet', N'Nộp muộn 1 ngày nhưng nội dung chất lượng.', N'Nộp muộn 1 ngày nhưng nội dung chất lượng.', 'DOT02', 'SV008'),
    ('TD012', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: làm quen codebase ứng dụng di động Sao Việt.', CAST(DATEADD(DAY, -24, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Kiến trúc code rõ ràng, tiếp thu nhanh.', N'Kiến trúc code rõ ràng, tiếp thu nhanh.', 'DOT02', 'SV009'),
    ('TD013', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: tìm hiểu pipeline ETL hiện có tại Lạc Việt.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Đã nắm được luồng dữ liệu chính.', N'Đã nắm được luồng dữ liệu chính.', 'DOT02', 'SV010'),
    ('TD014', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: làm quen hạ tầng cloud và CI/CD Viettel.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Tiếp cận nhanh, hoàn thành tốt task đầu.', N'Tiếp cận nhanh, hoàn thành tốt task đầu.', 'DOT02', 'SV011'),
    ('TD015', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: thiết lập môi trường lab pentest an toàn.', CAST(DATEADD(DAY, -24, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Kế hoạch rà quét an toàn, đúng quy định.', N'Kế hoạch rà quét an toàn, đúng quy định.', 'DOT02', 'SV012'),
    ('TD016', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: dựng component thư viện UI Shopee.', CAST(DATEADD(DAY, -24, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Component đẹp, tuân thủ design system.', N'Component đẹp, tuân thủ design system.', 'DOT02', 'SV013'),
    ('TD017', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: tiền xử lý tập dữ liệu văn bản NLP VNPT.', CAST(DATEADD(DAY, -25, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Dữ liệu sạch, phương pháp chuẩn.', N'Dữ liệu sạch, phương pháp chuẩn.', 'DOT02', 'SV014'),
    ('TD018', DATEADD(DAY, -24, @Today), N'Báo cáo tuần 1-2: viết test case tự động cho module giỏ hàng VNPAY.', CAST(DATEADD(DAY, -24, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Đã bổ sung đầy đủ các edge cases.', N'Đã bổ sung đầy đủ các edge cases.', 'DOT02', 'SV015'),
    -- DOT02 Mốc 2 (@Today - 10 = Tuần 3-4): SV006 YeuCauSua còn hạn nộp lại; SV007 quá hạn chưa mở bổ sung; SV008 quá hạn ĐÃ mở bổ sung
    ('TD019', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: hoàn thành tính năng quản lý đơn hàng.', CAST(DATEADD(DAY, -11, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Chức năng hoàn thiện tốt.', N'Chức năng hoàn thiện tốt.', 'DOT02', 'SV004'),
    ('TD020', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: thử nghiệm module đặt lịch khám.', CAST(DATEADD(DAY, -10, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Giao diện sạch sẽ, luồng xử lý ổn.', N'Giao diện sạch sẽ, luồng xử lý ổn.', 'DOT02', 'SV005'),
    ('TD021', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: nghiên cứu áp dụng Redis Cache và tối ưu mô hình.', CAST(DATEADD(DAY, -9, @Today) AS DATETIME2), 1, NULL, DATEADD(SECOND, -1, TODATETIMEOFFSET(DATEADD(DAY, 4, CAST(@Today AS DATETIME2)), '+07:00')), N'YeuCauSua', N'Cần bổ sung biểu đồ đo lường hiệu năng trước và sau khi có cache.', N'Cần bổ sung biểu đồ đo lường hiệu năng trước và sau khi có cache.', 'DOT02', 'SV006'),
    ('TD022', DATEADD(DAY, -10, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV007'),
    ('TD023', DATEADD(DAY, -10, @Today), NULL, NULL, NULL, DATEADD(DAY, 4, @NowVN), NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV008'),
    ('TD024', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: triển khai màn hình Push Notification.', CAST(DATEADD(DAY, -10, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Hoạt động ổn định trên Android.', N'Hoạt động ổn định trên Android.', 'DOT02', 'SV009'),
    ('TD025', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: tự động hóa luồng chuyển dữ liệu hàng ngày.', CAST(DATEADD(DAY, -11, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Pipeline chạy ổn định, có monitoring đầy đủ.', N'Pipeline chạy ổn định, có monitoring đầy đủ.', 'DOT02', 'SV010'),
    ('TD026', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: cấu hình auto-scaling trên AWS ECS.', CAST(DATEADD(DAY, -11, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Kiến trúc chịu tải cao rất ấn tượng.', N'Kiến trúc chịu tải cao rất ấn tượng.', 'DOT02', 'SV011'),
    ('TD027', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: phát hiện và báo cáo 3 lỗ hổng bảo mật mức Medium.', CAST(DATEADD(DAY, -10, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Báo cáo chứng minh PoC rõ ràng.', N'Báo cáo chứng minh PoC rõ ràng.', 'DOT02', 'SV012'),
    ('TD028', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: tích hợp Redux Toolkit quản lý state giỏ hàng.', CAST(DATEADD(DAY, -10, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'State quản lý rõ ràng, tối ưu re-render.', N'State quản lý rõ ràng, tối ưu re-render.', 'DOT02', 'SV013'),
    ('TD029', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: tinh chỉnh mô hình PhBERT tiếng Việt.', CAST(DATEADD(DAY, -11, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Fine-tuning hiệu quả, loss giảm đều.', N'Fine-tuning hiệu quả, loss giảm đều.', 'DOT02', 'SV014'),
    ('TD030', DATEADD(DAY, -10, @Today), N'Báo cáo tuần 3-4: chạy bộ kiểm thử tải bằng JMeter.', CAST(DATEADD(DAY, -10, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Đã có kịch bản 1000 người dùng đồng thời.', N'Đã có kịch bản 1000 người dùng đồng thời.', 'DOT02', 'SV015'),
    -- DOT02 Mốc 3 (@Today + 4 = Tuần 5-6): Còn hạn nộp! SV004 ChuaNop để SV nộp; SV005, SV009 DaNop để GV duyệt
    ('TD031', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV004'),
    ('TD032', DATEADD(DAY, 4, @Today), N'Báo cáo tuần 5-6: hoàn thiện API thanh toán và viết unit test đạt 85% coverage.', CAST(DATEADD(DAY, -1, @Today) AS DATETIME2), 0, NULL, NULL, N'DaNop', NULL, NULL, 'DOT02', 'SV005'),
    ('TD033', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV006'),
    ('TD034', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV007'),
    ('TD035', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV008'),
    ('TD036', DATEADD(DAY, 4, @Today), N'Báo cáo tuần 5-6: tối ưu hiệu năng danh sách và xử lý offline cache bằng SQLite.', CAST(DATEADD(DAY, -1, @Today) AS DATETIME2), 0, NULL, NULL, N'DaNop', NULL, NULL, 'DOT02', 'SV009'),
    ('TD037', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV010'),
    ('TD038', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV011'),
    ('TD039', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV012'),
    ('TD040', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV013'),
    ('TD041', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV014'),
    ('TD042', DATEADD(DAY, 4, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV015'),
    -- DOT02 Mốc 4 (@Today + 18 = Tuần 7-8): Mốc tương lai
    ('TD043', DATEADD(DAY, 18, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV004'),
    ('TD044', DATEADD(DAY, 18, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV005'),
    ('TD045', DATEADD(DAY, 18, @Today), NULL, NULL, NULL, NULL, NULL, N'ChuaNop', NULL, NULL, 'DOT02', 'SV006'),
    -- DOT04: Đã nộp đủ
    ('TD046', DATEADD(DAY, -65, @Today), N'Báo cáo giữa kỳ tại FPT Software.', CAST(DATEADD(DAY, -66, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Tiến độ tốt.', N'Tiến độ tốt.', 'DOT04', 'SV036'),
    ('TD047', DATEADD(DAY, -15, @Today), N'Báo cáo tổng kết tại FPT Software.', CAST(DATEADD(DAY, -16, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Hoàn thành báo cáo tổng kết.', N'Hoàn thành báo cáo tổng kết.', 'DOT04', 'SV036'),
    ('TD050', DATEADD(DAY, -65, @Today), N'Báo cáo giữa kỳ tại Tiki.', CAST(DATEADD(DAY, -65, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Đúng tiến độ.', N'Đúng tiến độ.', 'DOT04', 'SV038'),
    ('TD051', DATEADD(DAY, -15, @Today), N'Báo cáo tổng kết tại Tiki.', CAST(DATEADD(DAY, -15, @Today) AS DATETIME2), 0, NULL, NULL, N'DaDuyet', N'Đạt yêu cầu.', N'Đạt yêu cầu.', 'DOT04', 'SV038');

-- 20. Phiếu chấm điểm (DOT01: TTNN_V1; DOT02: TTKS_V1; DOT04: TTNN_V1 cho chấm DN/GV & Chốt đợt)
INSERT INTO PHIEUCHAMDIEM (maPhieu, tongDiem, ngayCham, maDot, maSV, maHuongDanDN, maGVHuongDan, nhanXetGV, nhanXetDN, daDoiChieuPhieuDN) VALUES
    -- DOT01 (Đã chốt; SV003 không đạt 3.20)
    ('PCD001', 9.00, DATEADD(DAY, -85, @Today), 'DOT01', 'SV001', 'DD001', 'PC001', N'Báo cáo đầy đủ, bảo vệ tự tin, thái độ tốt.', N'Chủ động học hỏi, hòa nhập nhanh với team.', 1),
    ('PCD002', 9.70, DATEADD(DAY, -85, @Today), 'DOT01', 'SV002', 'DD003', 'PC002', N'Năng lực nghiên cứu xuất sắc, trả lời thuyết phục.', N'Nắm vững kỹ thuật AI, hoàn thành vượt mức.', 1),
    ('PCD003', 3.20, DATEADD(DAY, -85, @Today), 'DOT01', 'SV003', 'DD004', 'PC003', N'Báo cáo sơ sài, chưa nắm rõ kiến thức chuyên môn.', N'Chưa hoàn thành nhiệm vụ được giao tại công ty.', 1),
    -- DOT02 (SV004-SV011 đã chấm đủ 12 tiêu chí TTKS_V1; SV012-SV015 chưa chấm để GV demo chấm)
    ('PCD004', 8.90, DATEADD(DAY, -2, @Today), 'DOT02', 'SV004', 'DD001', 'PC004', N'Kiến thức nền vững chắc, trả lời phản biện xuất sắc.', N'Đóng góp tính năng quan trọng cho dự án.', 1),
    ('PCD005', 9.50, DATEADD(DAY, -2, @Today), 'DOT02', 'SV005', 'DD001', 'PC005', N'Sản phẩm thực tập hoàn thiện cao, giao diện chuẩn UI/UX.', N'Chuyên cần, kỷ luật cao, tư duy sáng tạo.', 1),
    ('PCD006', 6.80, DATEADD(DAY, -2, @Today), 'DOT02', 'SV006', 'DD003', 'PC006', N'Cần nắm sâu hơn về thuật toán tối ưu dữ liệu.', N'Hoàn thành nhiệm vụ ở mức cơ bản.', 1),
    ('PCD007', 8.10, DATEADD(DAY, -2, @Today), 'DOT02', 'SV007', 'DD004', 'PC007', N'Báo cáo rõ ràng, nắm vững quy trình backend.', N'Kỹ năng chuyên môn tốt, hòa đồng với đồng nghiệp.', 1),
    ('PCD008', 5.20, DATEADD(DAY, -2, @Today), 'DOT02', 'SV008', 'DD004', 'PC008', N'Kiến thức thực tế còn hạn chế, cần rèn luyện thêm.', N'Còn đi muộn vài buổi, cần cải thiện kỷ luật.', 1),
    ('PCD009', 7.60, DATEADD(DAY, -2, @Today), 'DOT02', 'SV009', 'DD005', 'PC009', N'Ứng dụng chạy mượt, trả lời tốt phần kiến trúc mobile.', N'Nhiệt tình, ham học hỏi.', 1),
    ('PCD010', 9.10, DATEADD(DAY, -2, @Today), 'DOT02', 'SV010', 'DD006', 'PC010', N'Pipeline ETL thiết kế chuyên nghiệp, xử lý tốt dữ liệu lớn.', N'Có tư duy data engineering rất vững.', 1),
    ('PCD011', 8.75, DATEADD(DAY, -2, @Today), 'DOT02', 'SV011', 'DD008', 'PC011', N'Tự động hóa CI/CD rất bài bản, triển khai cloud nhanh.', N'Kỹ năng DevOps nổi bật.', 1),
    -- DOT04 (Chờ chấm điểm DN & Chốt đợt)
    ('PCD022', NULL, DATEADD(DAY, -5, @Today), 'DOT04', 'SV036', NULL,    'PC018', N'GVHD đã chấm đủ CLO1-3, chờ doanh nghiệp đánh giá CLO4.', NULL, 0),
    ('PCD024', 8.60, DATEADD(DAY, -2, @Today), 'DOT04', 'SV038', 'DD004', 'PC020', N'Hoàn thành tốt kỳ thực tập nghề nghiệp.', N'Làm việc nghiêm túc, đáp ứng tốt yêu cầu.', 1);

-- 21. Chi tiết chấm điểm theo đúng rubric của từng đợt
INSERT INTO CHITIETCHAMDIEM (maSo, diemCham, maPhieu, maTieuChi) VALUES
    -- DOT01 (TTNN_V1: 11 tiêu chí)
    ('CD0001', 0.65, 'PCD001', 'TTNN_V1_CLO1.1'), ('CD0002', 0.70, 'PCD001', 'TTNN_V1_CLO1.2'), ('CD0003', 0.45, 'PCD001', 'TTNN_V1_CLO1.3'),
    ('CD0004', 0.45, 'PCD001', 'TTNN_V1_CLO2.1'), ('CD0005', 0.45, 'PCD001', 'TTNN_V1_CLO2.2'), ('CD0006', 0.45, 'PCD001', 'TTNN_V1_CLO3.1'),
    ('CD0007', 0.45, 'PCD001', 'TTNN_V1_CLO3.2'), ('CD0008', 0.45, 'PCD001', 'TTNN_V1_CLO3.3'), ('CD0009', 0.45, 'PCD001', 'TTNN_V1_CLO3.4'),
    ('CD0010', 1.80, 'PCD001', 'TTNN_V1_CLO4.1'), ('CD0011', 2.70, 'PCD001', 'TTNN_V1_CLO4.2'),

    ('CD0012', 0.75, 'PCD002', 'TTNN_V1_CLO1.1'), ('CD0013', 0.75, 'PCD002', 'TTNN_V1_CLO1.2'), ('CD0014', 0.50, 'PCD002', 'TTNN_V1_CLO1.3'),
    ('CD0015', 0.50, 'PCD002', 'TTNN_V1_CLO2.1'), ('CD0016', 0.45, 'PCD002', 'TTNN_V1_CLO2.2'), ('CD0017', 0.50, 'PCD002', 'TTNN_V1_CLO3.1'),
    ('CD0018', 0.50, 'PCD002', 'TTNN_V1_CLO3.2'), ('CD0019', 0.50, 'PCD002', 'TTNN_V1_CLO3.3'), ('CD0020', 0.45, 'PCD002', 'TTNN_V1_CLO3.4'),
    ('CD0021', 1.90, 'PCD002', 'TTNN_V1_CLO4.1'), ('CD0022', 2.90, 'PCD002', 'TTNN_V1_CLO4.2'),

    ('CD0023', 0.25, 'PCD003', 'TTNN_V1_CLO1.1'), ('CD0024', 0.25, 'PCD003', 'TTNN_V1_CLO1.2'), ('CD0025', 0.15, 'PCD003', 'TTNN_V1_CLO1.3'),
    ('CD0026', 0.15, 'PCD003', 'TTNN_V1_CLO2.1'), ('CD0027', 0.15, 'PCD003', 'TTNN_V1_CLO2.2'), ('CD0028', 0.15, 'PCD003', 'TTNN_V1_CLO3.1'),
    ('CD0029', 0.15, 'PCD003', 'TTNN_V1_CLO3.2'), ('CD0030', 0.15, 'PCD003', 'TTNN_V1_CLO3.3'), ('CD0031', 0.15, 'PCD003', 'TTNN_V1_CLO3.4'),
    ('CD0032', 0.70, 'PCD003', 'TTNN_V1_CLO4.1'), ('CD0033', 0.95, 'PCD003', 'TTNN_V1_CLO4.2'),

    -- DOT02 (TTKS_V1: 12 tiêu chí, CLO1.2 <= 0.50, CLO3.1 <= 0.25)
    ('CD0034', 0.70, 'PCD004', 'TTKS_V1_CLO1.1'), ('CD0035', 0.45, 'PCD004', 'TTKS_V1_CLO1.2'), ('CD0036', 0.45, 'PCD004', 'TTKS_V1_CLO1.3'),
    ('CD0037', 0.45, 'PCD004', 'TTKS_V1_CLO2.1'), ('CD0038', 0.45, 'PCD004', 'TTKS_V1_CLO2.2'), ('CD0039', 0.25, 'PCD004', 'TTKS_V1_CLO3.1'),
    ('CD0040', 0.45, 'PCD004', 'TTKS_V1_CLO3.2'), ('CD0041', 0.45, 'PCD004', 'TTKS_V1_CLO3.3'), ('CD0042', 0.45, 'PCD004', 'TTKS_V1_CLO3.4'),
    ('CD0043', 0.40, 'PCD004', 'TTKS_V1_CLO3.5'), ('CD0044', 1.80, 'PCD004', 'TTKS_V1_CLO4.1'), ('CD0045', 2.60, 'PCD004', 'TTKS_V1_CLO4.2'),

    ('CD0046', 0.75, 'PCD005', 'TTKS_V1_CLO1.1'), ('CD0047', 0.50, 'PCD005', 'TTKS_V1_CLO1.2'), ('CD0048', 0.50, 'PCD005', 'TTKS_V1_CLO1.3'),
    ('CD0049', 0.50, 'PCD005', 'TTKS_V1_CLO2.1'), ('CD0050', 0.50, 'PCD005', 'TTKS_V1_CLO2.2'), ('CD0051', 0.25, 'PCD005', 'TTKS_V1_CLO3.1'),
    ('CD0052', 0.45, 'PCD005', 'TTKS_V1_CLO3.2'), ('CD0053', 0.50, 'PCD005', 'TTKS_V1_CLO3.3'), ('CD0054', 0.45, 'PCD005', 'TTKS_V1_CLO3.4'),
    ('CD0055', 0.40, 'PCD005', 'TTKS_V1_CLO3.5'), ('CD0056', 1.90, 'PCD005', 'TTKS_V1_CLO4.1'), ('CD0057', 2.80, 'PCD005', 'TTKS_V1_CLO4.2'),

    ('CD0058', 0.50, 'PCD006', 'TTKS_V1_CLO1.1'), ('CD0059', 0.40, 'PCD006', 'TTKS_V1_CLO1.2'), ('CD0060', 0.35, 'PCD006', 'TTKS_V1_CLO1.3'),
    ('CD0061', 0.35, 'PCD006', 'TTKS_V1_CLO2.1'), ('CD0062', 0.35, 'PCD006', 'TTKS_V1_CLO2.2'), ('CD0063', 0.20, 'PCD006', 'TTKS_V1_CLO3.1'),
    ('CD0064', 0.35, 'PCD006', 'TTKS_V1_CLO3.2'), ('CD0065', 0.35, 'PCD006', 'TTKS_V1_CLO3.3'), ('CD0066', 0.35, 'PCD006', 'TTKS_V1_CLO3.4'),
    ('CD0067', 0.30, 'PCD006', 'TTKS_V1_CLO3.5'), ('CD0068', 1.40, 'PCD006', 'TTKS_V1_CLO4.1'), ('CD0069', 1.90, 'PCD006', 'TTKS_V1_CLO4.2'),

    ('CD0070', 0.65, 'PCD007', 'TTKS_V1_CLO1.1'), ('CD0071', 0.45, 'PCD007', 'TTKS_V1_CLO1.2'), ('CD0072', 0.40, 'PCD007', 'TTKS_V1_CLO1.3'),
    ('CD0073', 0.45, 'PCD007', 'TTKS_V1_CLO2.1'), ('CD0074', 0.40, 'PCD007', 'TTKS_V1_CLO2.2'), ('CD0075', 0.20, 'PCD007', 'TTKS_V1_CLO3.1'),
    ('CD0076', 0.40, 'PCD007', 'TTKS_V1_CLO3.2'), ('CD0077', 0.40, 'PCD007', 'TTKS_V1_CLO3.3'), ('CD0078', 0.40, 'PCD007', 'TTKS_V1_CLO3.4'),
    ('CD0079', 0.35, 'PCD007', 'TTKS_V1_CLO3.5'), ('CD0080', 1.70, 'PCD007', 'TTKS_V1_CLO4.1'), ('CD0081', 2.30, 'PCD007', 'TTKS_V1_CLO4.2'),

    ('CD0082', 0.40, 'PCD008', 'TTKS_V1_CLO1.1'), ('CD0083', 0.35, 'PCD008', 'TTKS_V1_CLO1.2'), ('CD0084', 0.25, 'PCD008', 'TTKS_V1_CLO1.3'),
    ('CD0085', 0.25, 'PCD008', 'TTKS_V1_CLO2.1'), ('CD0086', 0.25, 'PCD008', 'TTKS_V1_CLO2.2'), ('CD0087', 0.15, 'PCD008', 'TTKS_V1_CLO3.1'),
    ('CD0088', 0.25, 'PCD008', 'TTKS_V1_CLO3.2'), ('CD0089', 0.25, 'PCD008', 'TTKS_V1_CLO3.3'), ('CD0090', 0.25, 'PCD008', 'TTKS_V1_CLO3.4'),
    ('CD0091', 0.20, 'PCD008', 'TTKS_V1_CLO3.5'), ('CD0092', 1.10, 'PCD008', 'TTKS_V1_CLO4.1'), ('CD0093', 1.50, 'PCD008', 'TTKS_V1_CLO4.2'),

    ('CD0094', 0.60, 'PCD009', 'TTKS_V1_CLO1.1'), ('CD0095', 0.40, 'PCD009', 'TTKS_V1_CLO1.2'), ('CD0096', 0.40, 'PCD009', 'TTKS_V1_CLO1.3'),
    ('CD0097', 0.40, 'PCD009', 'TTKS_V1_CLO2.1'), ('CD0098', 0.35, 'PCD009', 'TTKS_V1_CLO2.2'), ('CD0099', 0.20, 'PCD009', 'TTKS_V1_CLO3.1'),
    ('CD0100', 0.40, 'PCD009', 'TTKS_V1_CLO3.2'), ('CD0101', 0.40, 'PCD009', 'TTKS_V1_CLO3.3'), ('CD0102', 0.35, 'PCD009', 'TTKS_V1_CLO3.4'),
    ('CD0103', 0.35, 'PCD009', 'TTKS_V1_CLO3.5'), ('CD0104', 1.60, 'PCD009', 'TTKS_V1_CLO4.1'), ('CD0105', 2.15, 'PCD009', 'TTKS_V1_CLO4.2'),

    ('CD0106', 0.75, 'PCD010', 'TTKS_V1_CLO1.1'), ('CD0107', 0.50, 'PCD010', 'TTKS_V1_CLO1.2'), ('CD0108', 0.45, 'PCD010', 'TTKS_V1_CLO1.3'),
    ('CD0109', 0.45, 'PCD010', 'TTKS_V1_CLO2.1'), ('CD0110', 0.45, 'PCD010', 'TTKS_V1_CLO2.2'), ('CD0111', 0.25, 'PCD010', 'TTKS_V1_CLO3.1'),
    ('CD0112', 0.45, 'PCD010', 'TTKS_V1_CLO3.2'), ('CD0113', 0.45, 'PCD010', 'TTKS_V1_CLO3.3'), ('CD0114', 0.45, 'PCD010', 'TTKS_V1_CLO3.4'),
    ('CD0115', 0.40, 'PCD010', 'TTKS_V1_CLO3.5'), ('CD0116', 1.85, 'PCD010', 'TTKS_V1_CLO4.1'), ('CD0117', 2.65, 'PCD010', 'TTKS_V1_CLO4.2'),

    ('CD0118', 0.70, 'PCD011', 'TTKS_V1_CLO1.1'), ('CD0119', 0.45, 'PCD011', 'TTKS_V1_CLO1.2'), ('CD0120', 0.45, 'PCD011', 'TTKS_V1_CLO1.3'),
    ('CD0121', 0.45, 'PCD011', 'TTKS_V1_CLO2.1'), ('CD0122', 0.45, 'PCD011', 'TTKS_V1_CLO2.2'), ('CD0123', 0.25, 'PCD011', 'TTKS_V1_CLO3.1'),
    ('CD0124', 0.45, 'PCD011', 'TTKS_V1_CLO3.2'), ('CD0125', 0.45, 'PCD011', 'TTKS_V1_CLO3.3'), ('CD0126', 0.40, 'PCD011', 'TTKS_V1_CLO3.4'),
    ('CD0127', 0.40, 'PCD011', 'TTKS_V1_CLO3.5'), ('CD0128', 1.80, 'PCD011', 'TTKS_V1_CLO4.1'), ('CD0129', 2.50, 'PCD011', 'TTKS_V1_CLO4.2'),

    -- DOT04 (TTNN_V1: PCD022 mới có điểm GV, PCD024 đủ điểm)
    ('CD0130', 0.65, 'PCD022', 'TTNN_V1_CLO1.1'), ('CD0131', 0.70, 'PCD022', 'TTNN_V1_CLO1.2'), ('CD0132', 0.45, 'PCD022', 'TTNN_V1_CLO1.3'),
    ('CD0133', 0.45, 'PCD022', 'TTNN_V1_CLO2.1'), ('CD0134', 0.45, 'PCD022', 'TTNN_V1_CLO2.2'), ('CD0135', 0.45, 'PCD022', 'TTNN_V1_CLO3.1'),
    ('CD0136', 0.45, 'PCD022', 'TTNN_V1_CLO3.2'), ('CD0137', 0.45, 'PCD022', 'TTNN_V1_CLO3.3'), ('CD0138', 0.40, 'PCD022', 'TTNN_V1_CLO3.4'),

    ('CD0141', 0.65, 'PCD024', 'TTNN_V1_CLO1.1'), ('CD0142', 0.65, 'PCD024', 'TTNN_V1_CLO1.2'), ('CD0143', 0.45, 'PCD024', 'TTNN_V1_CLO1.3'),
    ('CD0144', 0.45, 'PCD024', 'TTNN_V1_CLO2.1'), ('CD0145', 0.40, 'PCD024', 'TTNN_V1_CLO2.2'), ('CD0146', 0.45, 'PCD024', 'TTNN_V1_CLO3.1'),
    ('CD0147', 0.45, 'PCD024', 'TTNN_V1_CLO3.2'), ('CD0148', 0.40, 'PCD024', 'TTNN_V1_CLO3.3'), ('CD0149', 0.40, 'PCD024', 'TTNN_V1_CLO3.4'),
    ('CD0150', 1.75, 'PCD024', 'TTNN_V1_CLO4.1'), ('CD0151', 2.55, 'PCD024', 'TTNN_V1_CLO4.2');

-- 22. Lần hỗ trợ sinh viên (DOT03 - Trước ngày bắt đầu thực tập)
INSERT INTO LANHOTROTHUCTAP (MaLan, MaDot, TenLan, NgayHoTro, TrangThai, MaLanTruoc, PhienBan, DanhSachJson, NhatKyJson) VALUES
    ('LH001', 'DOT03', N'Đợt hỗ trợ tìm nơi thực tập lần 1', CAST(@Today AS DATETIME2), N'DaThucHien', NULL, 1,
     N'[{"MaSV":"SV028","HoTen":"Dương Tấn Thành","Lop":"KHDL01","KetQua":"ChuaGhiNhan","GhiChu":""},{"MaSV":"SV029","HoTen":"Phan Gia Phúc","Lop":"CNTT01","KetQua":"CanHoTro","GhiChu":"Đã hết 3 lượt đăng ký nhưng chưa đạt, đề xuất mở lượt bổ sung."},{"MaSV":"SV030","HoTen":"Huỳnh Kim Ngân","Lop":"CNTT02","KetQua":"ChuaGhiNhan","GhiChu":""}]',
     N'[{"Loai":"Tao","Nguoi":"khoa01","Luc":"' + CONVERT(NVARCHAR(33), @NowVN, 127) + N'","Truoc":"","Sau":"Khoi tao lan ho tro 1"}]');

-- 23. Chốt đợt lịch sử (DOT01 đã chốt)
INSERT INTO CHOTDOTTHUCTAP (MaDot, TrangThai, PhienBan, HanMoLai, NguoiCapNhat, NgayCapNhat, LyDo) VALUES
    ('DOT01', N'DaChot', 1, NULL, N'khoa01', DATEADD(DAY, -70, @NowVN), N'Đã hoàn tất toàn bộ điểm CLO của đợt.');
INSERT INTO NHATKYCHOTDOT (MaNhatKy, MaDot, PhienBan, Loai, NguoiThucHien, ThoiDiem, LyDo, NoiDung) VALUES
    ('CDL001', 'DOT01', 1, N'ChotDot', N'khoa01', DATEADD(DAY, -70, @NowVN), N'Đã hoàn tất toàn bộ điểm CLO của đợt.', N'{"MaDot":"DOT01","TrangThai":"DaChot"}');

-- 24. Thông báo học vụ mẫu
INSERT INTO THONGBAO (maThongBao, tieuDe, noiDung, ngayTao, maNguoiGui, nguoiGui, doiTuong, loaiThongBao, danhMuc, ghim, maDot) VALUES
    ('TB001', N'Nhắc nộp báo cáo tiến độ kỳ 3 (Đợt thực tập kỹ sư)',
        N'Sinh viên đang thực tập đợt DOT02 vui lòng nộp báo cáo tiến độ kỳ 3 đúng hạn trước ngày ' + CONVERT(NVARCHAR(10), DATEADD(DAY, 4, @Today), 103) + N'.',
        DATEADD(DAY, -3, CAST(@Today AS DATETIME2)), 'khoa01', N'Văn phòng Khoa CNTT', N'SinhVien', N'TienDo', N'KHAN_CAP', 1, 'DOT02'),
    ('TB002', N'Mở đăng ký thực tập đợt sắp tới (DOT03)',
        N'Khoa đã mở kế hoạch tiếp nhận của 14 doanh nghiệp đối tác cho đợt DOT03. Sinh viên vào mục Đăng ký thực tập để ứng tuyển trước ngày ' + CONVERT(NVARCHAR(10), DATEADD(DAY, 15, @Today), 103) + N'.',
        DATEADD(DAY, -4, CAST(@Today AS DATETIME2)), 'khoa01', N'Văn phòng Khoa CNTT', N'SinhVien', N'TuyenDung', N'QUAN_TRONG', 1, 'DOT03'),
    ('TB003', N'Thông báo chấm điểm CLO cuối đợt DOT04 (Giảng viên & Doanh nghiệp)',
        N'Đợt thực tập nghề nghiệp DOT04 đã kết thúc thời gian tại doanh nghiệp. Quý Doanh nghiệp và Giảng viên hướng dẫn vui lòng hoàn tất đánh giá CLO trước ngày ' + CONVERT(NVARCHAR(10), DATEADD(DAY, 10, @Today), 103) + N'.',
        DATEADD(DAY, -2, CAST(@Today AS DATETIME2)), 'khoa01', N'Văn phòng Khoa CNTT', N'ALL', N'ChamDiem', N'KHAN_CAP', 1, 'DOT04');
GO

-- 19. Tài khoản người dùng (Mật khẩu mặc định: 123456)
INSERT INTO TAIKHOAN (maTaiKhoan, tenDangNhap, matKhau, trangThai, maVaiTro, maSV, maGV, maDaiDien, email, soDienThoai) VALUES
    ('TK001', 'admin', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT01', NULL, NULL, NULL, 'admin@huit.edu.vn', '0909000001'),
    ('TK002', 'khoa01', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT02', NULL, NULL, NULL, 'khoacntt@huit.edu.vn', '0909000002'),
    ('TK002B', 'khoa02', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT02', NULL, NULL, NULL, 'khoapdt@huit.edu.vn', '0909000003'),
    ('TK_GV001', 'gv001', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV001', NULL, 'gv001@huit.edu.vn', '0912000001'),
    ('TK_GV002', 'gv002', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV002', NULL, 'gv002@huit.edu.vn', '0912000002'),
    ('TK_GV003', 'gv003', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV003', NULL, 'gv003@huit.edu.vn', '0912000003'),
    ('TK_GV004', 'gv004', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV004', NULL, 'gv004@huit.edu.vn', '0912000004'),
    ('TK_GV005', 'gv005', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV005', NULL, 'gv005@huit.edu.vn', '0912000005'),
    ('TK_GV006', 'gv006', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV006', NULL, 'gv006@huit.edu.vn', '0912000006'),
    ('TK_GV007', 'gv007', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV007', NULL, 'gv007@huit.edu.vn', '0912000007'),
    ('TK_GV008', 'gv008', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV008', NULL, 'gv008@huit.edu.vn', '0912000008'),
    ('TK_GV009', 'gv009', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV009', NULL, 'gv009@huit.edu.vn', '0912000009'),
    ('TK_GV010', 'gv010', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV010', NULL, 'gv010@huit.edu.vn', '0912000010'),
    ('TK_GV011', 'gv011', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV011', NULL, 'gv011@huit.edu.vn', '0912000011'),
    ('TK_GV012', 'gv012', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT03', NULL, 'GV012', NULL, 'gv012@huit.edu.vn', '0912000012'),
    ('TK_SV001', 'sv001', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV001', NULL, NULL, 'sv001@student.huit.edu.vn', '0987000001'),
    ('TK_SV002', 'sv002', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV002', NULL, NULL, 'sv002@student.huit.edu.vn', '0987000002'),
    ('TK_SV003', 'sv003', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV003', NULL, NULL, 'sv003@student.huit.edu.vn', '0987000003'),
    ('TK_SV004', 'sv004', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV004', NULL, NULL, 'sv004@student.huit.edu.vn', '0987000004'),
    ('TK_SV005', 'sv005', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV005', NULL, NULL, 'sv005@student.huit.edu.vn', '0987000005'),
    ('TK_SV006', 'sv006', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV006', NULL, NULL, 'sv006@student.huit.edu.vn', '0987000006'),
    ('TK_SV007', 'sv007', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV007', NULL, NULL, 'sv007@student.huit.edu.vn', '0987000007'),
    ('TK_SV008', 'sv008', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV008', NULL, NULL, 'sv008@student.huit.edu.vn', '0987000008'),
    ('TK_SV009', 'sv009', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV009', NULL, NULL, 'sv009@student.huit.edu.vn', '0987000009'),
    ('TK_SV010', 'sv010', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV010', NULL, NULL, 'sv010@student.huit.edu.vn', '0987000010'),
    ('TK_SV011', 'sv011', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV011', NULL, NULL, 'sv011@student.huit.edu.vn', '0987000011'),
    ('TK_SV012', 'sv012', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV012', NULL, NULL, 'sv012@student.huit.edu.vn', '0987000012'),
    ('TK_SV013', 'sv013', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV013', NULL, NULL, 'sv013@student.huit.edu.vn', '0987000013'),
    ('TK_SV014', 'sv014', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV014', NULL, NULL, 'sv014@student.huit.edu.vn', '0987000014'),
    ('TK_SV015', 'sv015', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV015', NULL, NULL, 'sv015@student.huit.edu.vn', '0987000015'),
    ('TK_SV016', 'sv016', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV016', NULL, NULL, 'sv016@student.huit.edu.vn', '0987000016'),
    ('TK_SV017', 'sv017', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV017', NULL, NULL, 'sv017@student.huit.edu.vn', '0987000017'),
    ('TK_SV018', 'sv018', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV018', NULL, NULL, 'sv018@student.huit.edu.vn', '0987000018'),
    ('TK_SV019', 'sv019', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV019', NULL, NULL, 'sv019@student.huit.edu.vn', '0987000019'),
    ('TK_SV020', 'sv020', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV020', NULL, NULL, 'sv020@student.huit.edu.vn', '0987000020'),
    ('TK_SV021', 'sv021', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV021', NULL, NULL, 'sv021@student.huit.edu.vn', '0987000021'),
    ('TK_SV022', 'sv022', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV022', NULL, NULL, 'sv022@student.huit.edu.vn', '0987000022'),
    ('TK_SV023', 'sv023', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV023', NULL, NULL, 'sv023@student.huit.edu.vn', '0987000023'),
    ('TK_SV024', 'sv024', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV024', NULL, NULL, 'sv024@student.huit.edu.vn', '0987000024'),
    ('TK_SV025', 'sv025', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV025', NULL, NULL, 'sv025@student.huit.edu.vn', '0987000025'),
    ('TK_SV026', 'sv026', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV026', NULL, NULL, 'sv026@student.huit.edu.vn', '0987000026'),
    ('TK_SV027', 'sv027', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV027', NULL, NULL, 'sv027@student.huit.edu.vn', '0987000027'),
    ('TK_SV028', 'sv028', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV028', NULL, NULL, 'sv028@student.huit.edu.vn', '0987000028'),
    ('TK_SV029', 'sv029', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV029', NULL, NULL, 'sv029@student.huit.edu.vn', '0987000029'),
    ('TK_SV030', 'sv030', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV030', NULL, NULL, 'sv030@student.huit.edu.vn', '0987000030'),
    ('TK_SV031', 'sv031', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV031', NULL, NULL, 'sv031@student.huit.edu.vn', '0987000031'),
    ('TK_SV032', 'sv032', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV032', NULL, NULL, 'sv032@student.huit.edu.vn', '0987000032'),
    ('TK_SV033', 'sv033', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV033', NULL, NULL, 'sv033@student.huit.edu.vn', '0987000033'),
    ('TK_SV034', 'sv034', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV034', NULL, NULL, 'sv034@student.huit.edu.vn', '0987000034'),
    ('TK_SV035', 'sv035', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV035', NULL, NULL, 'sv035@student.huit.edu.vn', '0987000035'),
    ('TK_SV036', 'sv036', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV036', NULL, NULL, 'sv036@student.huit.edu.vn', '0987000036'),
    ('TK_SV038', 'sv038', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT04', 'SV038', NULL, NULL, 'sv038@student.huit.edu.vn', '0987000038'),
    ('TK_DD001', 'dd001', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD001', 'dd001@partner.com', '0933000001'),
    ('TK_DD002', 'dd002', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD002', 'dd002@partner.com', '0933000002'),
    ('TK_DD003', 'dd003', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD003', 'dd003@partner.com', '0933000003'),
    ('TK_DD004', 'dd004', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD004', 'dd004@partner.com', '0933000004'),
    ('TK_DD005', 'dd005', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD005', 'dd005@partner.com', '0933000005'),
    ('TK_DD006', 'dd006', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD006', 'dd006@partner.com', '0933000006'),
    ('TK_DD007', 'dd007', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD007', 'dd007@partner.com', '0933000007'),
    ('TK_DD008', 'dd008', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD008', 'dd008@partner.com', '0933000008'),
    ('TK_DD009', 'dd009', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD009', 'dd009@partner.com', '0933000009'),
    ('TK_DD010', 'dd010', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD010', 'dd010@partner.com', '0933000010'),
    ('TK_DD011', 'dd011', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD011', 'dd011@partner.com', '0933000011'),
    ('TK_DD012', 'dd012', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD012', 'dd012@partner.com', '0933000012'),
    ('TK_DD013', 'dd013', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD013', 'dd013@partner.com', '0933000013'),
    ('TK_DD014', 'dd014', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD014', 'dd014@partner.com', '0933000014'),
    ('TK_DD015', 'dd015', 'AQAAAAIAAYagAAAAEKt1AQTn5/4ZNMq58lDtuRLyXq7gDpMzLfd0uemeqVYUmnJ5kpjcpP7+eCySF1SJ8g==', N'HoatDong', 'VT05', NULL, NULL, 'DD015', 'dd015@partner.com', '0933000015');
GO


-- ============================================================
-- CÁC HÀM QUY ĐỔI THANG ĐIỂM (Bảng 3. Quy đổi giữa các thang điểm)
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_QuyDoiDiemChu(@tongDiem DECIMAL(5,2))
RETURNS VARCHAR(5)
AS
BEGIN
    IF @tongDiem IS NULL RETURN NULL;
    DECLARE @d DECIMAL(4,1) = ROUND(@tongDiem, 1);
    RETURN (
        CASE
            WHEN @d >= 8.5 THEN 'A'
            WHEN @d >= 8.0 THEN 'B+'
            WHEN @d >= 7.0 THEN 'B'
            WHEN @d >= 6.5 THEN 'C+'
            WHEN @d >= 5.5 THEN 'C'
            WHEN @d >= 5.0 THEN 'D+'
            WHEN @d >= 4.0 THEN 'D'
            ELSE 'F'
        END
    );
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_QuyDoiThang4(@tongDiem DECIMAL(5,2))
RETURNS DECIMAL(3,1)
AS
BEGIN
    IF @tongDiem IS NULL RETURN NULL;
    DECLARE @d DECIMAL(4,1) = ROUND(@tongDiem, 1);
    RETURN (
        CASE
            WHEN @d >= 8.5 THEN 4.0
            WHEN @d >= 8.0 THEN 3.5
            WHEN @d >= 7.0 THEN 3.0
            WHEN @d >= 6.5 THEN 2.5
            WHEN @d >= 5.5 THEN 2.0
            WHEN @d >= 5.0 THEN 1.5
            WHEN @d >= 4.0 THEN 1.0
            ELSE 0.0
        END
    );
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_QuyDoiXepLoai(@tongDiem DECIMAL(5,2))
RETURNS NVARCHAR(30)
AS
BEGIN
    IF @tongDiem IS NULL RETURN NULL;
    DECLARE @d DECIMAL(4,1) = ROUND(@tongDiem, 1);
    RETURN (
        CASE
            WHEN @d >= 8.5 THEN N'Giỏi'
            WHEN @d >= 7.0 THEN N'Khá'
            WHEN @d >= 5.5 THEN N'Trung bình'
            WHEN @d >= 4.0 THEN N'Trung bình yếu'
            ELSE N'Kém'
        END
    );
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_QuyDoiKetQua(@tongDiem DECIMAL(5,2))
RETURNS NVARCHAR(20)
AS
BEGIN
    IF @tongDiem IS NULL RETURN NULL;
    DECLARE @d DECIMAL(4,1) = ROUND(@tongDiem, 1);
    RETURN (
        CASE
            WHEN @d >= 4.0 THEN N'Đạt'
            ELSE N'Không đạt'
        END
    );
END;
GO

-- ============================================================
-- VIEW: Thống kê số lượng sinh viên theo công ty mỗi đợt
-- ============================================================
CREATE OR ALTER VIEW vw_ThongKeSVTheoCongTy AS
SELECT
    d.maSo         AS MaDot,
    d.tenDot       AS TenDot,
    c.maCongTy,
    c.tenCongTy,
    COUNT(pb.maSV) AS SoSinhVien
FROM DOTTHUCTAP d
LEFT JOIN PHANBOTHUCTAP pb ON pb.maDot = d.maSo
LEFT JOIN CONGTY c         ON c.maCongTy = pb.maCongTy
GROUP BY d.maSo, d.tenDot, c.maCongTy, c.tenCongTy;
GO

-- ============================================================
-- VIEW: Kết quả điểm thực tập của sinh viên
-- ============================================================
CREATE OR ALTER VIEW vw_DiemCLOHopLe AS
SELECT p.maPhieu,
 CASE WHEN COUNT(c.maSo)=r.SoTieuChi AND r.SoTieuChi>0 AND r.SoGV>0 AND r.SoDN>0 AND r.TongToiDa=10
 AND COUNT(c.maSo)=SUM(CASE WHEN t.maRubric=d.maRubric AND c.diemCham BETWEEN 0 AND t.diemToiDa THEN 1 ELSE 0 END)
 THEN ROUND(SUM(c.diemCham),1) ELSE NULL END AS TongDiemHopLe
FROM PHIEUCHAMDIEM p JOIN DOTTHUCTAP d ON d.maSo=p.maDot
CROSS APPLY (SELECT COUNT(*) SoTieuChi,SUM(CASE WHEN nhomDanhGia='GV' THEN 1 ELSE 0 END) SoGV,
 SUM(CASE WHEN nhomDanhGia='DN' THEN 1 ELSE 0 END) SoDN,SUM(diemToiDa) TongToiDa FROM TIEUCHI WHERE maRubric=d.maRubric) r
LEFT JOIN CHITIETCHAMDIEM c ON c.maPhieu=p.maPhieu LEFT JOIN TIEUCHI t ON t.maTieuChi=c.maTieuChi
GROUP BY p.maPhieu,r.SoTieuChi,r.SoGV,r.SoDN,r.TongToiDa,d.maRubric;
GO

CREATE OR ALTER VIEW vw_KetQuaDiemThucTap AS
SELECT
    sv.maSV,
    sv.hoTen                                AS TenSinhVien,
    sv.lop,
    d.tenDot,
    clo.TongDiemHopLe AS tongDiem,
    dbo.fn_QuyDoiThang4(clo.TongDiemHopLe)       AS DiemThang4,
    dbo.fn_QuyDoiDiemChu(clo.TongDiemHopLe)      AS DiemChu,
    dbo.fn_QuyDoiXepLoai(clo.TongDiemHopLe)      AS XepLoai,
    dbo.fn_QuyDoiKetQua(clo.TongDiemHopLe)       AS KetQua,
    pcd.ngayCham,
    gv.hoTen                                AS GiangVienHuongDan,
    ct.tenCongTy                            AS CongTyThucTap
FROM PHIEUCHAMDIEM pcd JOIN vw_DiemCLOHopLe clo ON clo.maPhieu=pcd.maPhieu
JOIN SINHVIEN     sv  ON sv.maSV      = pcd.maSV
JOIN DOTTHUCTAP   d   ON d.maSo       = pcd.maDot
LEFT JOIN GVHUONGDAN gvhd ON gvhd.maSo  = pcd.maGVHuongDan
LEFT JOIN GIANGVIEN  gv   ON gv.maGV    = gvhd.maGV
LEFT JOIN PHANBOTHUCTAP pb ON pb.maSV   = pcd.maSV AND pb.maDot = pcd.maDot AND pb.trangThai <> N'Huy'
LEFT JOIN CONGTY         ct ON ct.maCongTy = pb.maCongTy;
GO

-- ============================================================
-- VIEW: Tiến độ thực tập của sinh viên
-- ============================================================
CREATE OR ALTER VIEW vw_TienDoThucTap AS
SELECT
    sv.maSV,
    sv.hoTen        AS TenSinhVien,
    d.tenDot,
    td.mocThoiGian,
    td.ngayNop,
    td.trangThaiDuyet,
    td.nhanXetGV,
    ct.tenCongTy
FROM TIENDOTHUCTAP td
JOIN SINHVIEN     sv ON sv.maSV    = td.maSV
JOIN DOTTHUCTAP   d  ON d.maSo     = td.maDot
LEFT JOIN PHANBOTHUCTAP pb ON pb.maSV = td.maSV AND pb.maDot = td.maDot
LEFT JOIN CONGTY        ct ON ct.maCongTy = pb.maCongTy;
GO

-- ============================================================
-- STORED PROCEDURE: Phân bổ sinh viên vào công ty
-- ============================================================
IF OBJECT_ID(N'dbo.sp_PhanBoSinhVien', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_PhanBoSinhVien;
GO
CREATE PROCEDURE dbo.sp_PhanBoSinhVien
    @maDot      NVARCHAR(20),
    @maSV       NVARCHAR(20),
    @maCongTy   NVARCHAR(20),
    @ngayPhanBo DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @ngayPhanBo IS NULL
        SET @ngayPhanBo = CAST(GETDATE() AS DATE);

    BEGIN TRANSACTION;

    -- Khóa dòng công ty để tránh phân bổ vượt chỉ tiêu khi chạy đồng thời
    DECLARE @ttCongTy NVARCHAR(50), @soLuongNhan INT;
    SELECT @ttCongTy = trangThai, @soLuongNhan = soLuongNhan
    FROM CONGTY WITH (UPDLOCK, HOLDLOCK)
    WHERE maCongTy = @maCongTy;

    IF @ttCongTy IS NULL
    BEGIN
        RAISERROR(N'Công ty không tồn tại.', 16, 1);
        ROLLBACK TRANSACTION; RETURN;
    END;

    IF @ttCongTy <> N'DaDuyet'
    BEGIN
        RAISERROR(N'Công ty chưa được duyệt nên không thể phân bổ.', 16, 1);
        ROLLBACK TRANSACTION; RETURN;
    END;

    -- Sinh viên chưa được phân bổ (còn hiệu lực) trong đợt này
    IF EXISTS (SELECT 1 FROM PHANBOTHUCTAP
               WHERE maSV = @maSV AND maDot = @maDot AND trangThai <> N'Huy')
    BEGIN
        RAISERROR(N'Sinh viên đã được phân bổ trong đợt thực tập này.', 16, 1);
        ROLLBACK TRANSACTION; RETURN;
    END;

    -- Công ty còn chỉ tiêu trong đợt này (soLuongNhan NULL = không giới hạn)
    IF @soLuongNhan IS NOT NULL
       AND (SELECT COUNT(*) FROM PHANBOTHUCTAP
            WHERE maCongTy = @maCongTy AND maDot = @maDot AND trangThai <> N'Huy') >= @soLuongNhan
    BEGIN
        RAISERROR(N'Công ty đã đủ chỉ tiêu nhận sinh viên trong đợt này.', 16, 1);
        ROLLBACK TRANSACTION; RETURN;
    END;

    DECLARE @maPB NVARCHAR(20) = 'PB' + FORMAT(GETDATE(), 'yyyyMMddHHmmss') +
                                  RIGHT('000' + CAST(ABS(CHECKSUM(NEWID())) % 1000 AS NVARCHAR), 3);

    INSERT INTO PHANBOTHUCTAP (maPB, ngayPhanBo, trangThai, maDot, maCongTy, maSV)
    VALUES (@maPB, @ngayPhanBo, N'ChuaNhanViec', @maDot, @maCongTy, @maSV);

    COMMIT TRANSACTION;

    SELECT @maPB AS MaPhanBoMoi, N'Phân bổ thành công' AS ThongBao;
END;
GO

-- ============================================================
-- STORED PROCEDURE: Tính tổng điểm phiếu chấm điểm
-- ============================================================
IF OBJECT_ID(N'dbo.sp_TinhTongDiem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_TinhTongDiem;
GO
CREATE PROCEDURE dbo.sp_TinhTongDiem
    @maPhieu NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @tongDiem DECIMAL(5,2);

    SELECT @tongDiem = TongDiemHopLe FROM vw_DiemCLOHopLe WHERE maPhieu = @maPhieu;

    UPDATE PHIEUCHAMDIEM
    SET tongDiem = @tongDiem,
        ngayCham = CAST(GETDATE() AS DATE)
    WHERE maPhieu = @maPhieu;

    SELECT 
        @maPhieu AS MaPhieu, 
        @tongDiem AS TongDiem,
        dbo.fn_QuyDoiThang4(@tongDiem)  AS DiemThang4,
        dbo.fn_QuyDoiDiemChu(@tongDiem) AS DiemChu,
        dbo.fn_QuyDoiXepLoai(@tongDiem) AS XepLoai,
        dbo.fn_QuyDoiKetQua(@tongDiem)  AS KetQua;
END;
GO

-- AccountSecurityMigration
IF COL_LENGTH('TAIKHOAN','securityStamp') IS NULL
          ALTER TABLE TAIKHOAN ADD securityStamp NVARCHAR(32) NOT NULL
              CONSTRAINT DF_TAIKHOAN_securityStamp DEFAULT (REPLACE(CONVERT(NVARCHAR(36), NEWID()), '-', '')) WITH VALUES;
GO

-- GVHuongDanRoundMigration
IF COL_LENGTH('GVHUONGDAN', 'maDot') IS NULL
    ALTER TABLE GVHUONGDAN ADD maDot NVARCHAR(20) NULL;
GO

UPDATE hd SET maDot = source.maDot
FROM GVHUONGDAN hd
JOIN (
    SELECT maGVHuongDan, MIN(maDot) AS maDot
    FROM PHIEUCHAMDIEM
    WHERE maGVHuongDan IS NOT NULL
    GROUP BY maGVHuongDan HAVING COUNT(DISTINCT maDot) = 1
) source ON source.maGVHuongDan = hd.maSo
WHERE hd.maDot IS NULL;

UPDATE hd SET maDot = source.maDot
FROM GVHUONGDAN hd
JOIN (
    SELECT maSV, MIN(maDot) AS maDot
    FROM PHANBOTHUCTAP
    GROUP BY maSV HAVING COUNT(DISTINCT maDot) = 1
) source ON source.maSV = hd.maSV
WHERE hd.maDot IS NULL
  AND NOT EXISTS (SELECT 1 FROM PHIEUCHAMDIEM p WHERE p.maGVHuongDan = hd.maSo);
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_GVHD_DOTTHUCTAP')
    ALTER TABLE GVHUONGDAN WITH CHECK ADD CONSTRAINT FK_GVHD_DOTTHUCTAP
        FOREIGN KEY (maDot) REFERENCES DOTTHUCTAP(maSo);
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('GVHUONGDAN') AND name = 'UQ_GVHD_SV_ACTIVE')
    DROP INDEX UQ_GVHD_SV_ACTIVE ON GVHUONGDAN;
IF EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('GVHUONGDAN') AND name = 'IX_GVHUONGDAN_maSV' AND is_unique = 1)
    DROP INDEX IX_GVHUONGDAN_maSV ON GVHUONGDAN;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('GVHUONGDAN') AND name = 'UQ_GVHD_SV_DOT_ACTIVE')
    CREATE UNIQUE INDEX UQ_GVHD_SV_DOT_ACTIVE ON GVHUONGDAN(maSV, maDot)
        WHERE trangThai = N'DangHuongDan' AND maDot IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('GVHUONGDAN') AND name = 'UQ_GVHD_LEGACY_ACTIVE')
    CREATE UNIQUE INDEX UQ_GVHD_LEGACY_ACTIVE ON GVHUONGDAN(maSV)
        WHERE trangThai = N'DangHuongDan' AND maDot IS NULL;
COMMIT TRANSACTION;
GO

-- ThucTapTuTimMigration
IF COL_LENGTH('CONGTY', 'chiTiepNhanTuTim') IS NULL
    ALTER TABLE CONGTY ADD chiTiepNhanTuTim BIT NOT NULL CONSTRAINT DF_CT_TUTIM DEFAULT 0;
GO

IF OBJECT_ID(N'DEXUATTHUCTAPTUTIM', N'U') IS NULL
BEGIN
    CREATE TABLE DEXUATTHUCTAPTUTIM (
        MaHoSo NVARCHAR(20) NOT NULL CONSTRAINT PK_TUTIM PRIMARY KEY,
        MaSV NVARCHAR(20) NOT NULL,
        MaDot NVARCHAR(20) NOT NULL,
        MaCongTy NVARCHAR(20) NULL,
        TenCongTy NVARCHAR(200) NOT NULL,
        MaSoThue NVARCHAR(30) NULL,
        DiaChi NVARCHAR(500) NOT NULL,
        ViTri NVARCHAR(200) NOT NULL,
        NguoiLienHe NVARCHAR(200) NOT NULL,
        LienHe NVARCHAR(200) NOT NULL,
        NgayBatDau DATETIME2 NOT NULL,
        NgayKetThuc DATETIME2 NOT NULL,
        TrangThai NVARCHAR(20) NOT NULL,
        NgayGui DATETIME2 NOT NULL,
        NgayDuyet DATETIME2 NULL,
        NguoiDuyet NVARCHAR(20) NULL,
        LyDo NVARCHAR(1000) NULL,
        MaPhanBo NVARCHAR(20) NULL,
        CONSTRAINT FK_TUTIM_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV),
        CONSTRAINT FK_TUTIM_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
        CONSTRAINT FK_TUTIM_CT FOREIGN KEY (MaCongTy) REFERENCES CONGTY(maCongTy),
        CONSTRAINT FK_TUTIM_PB FOREIGN KEY (MaPhanBo) REFERENCES PHANBOTHUCTAP(maPB),
        CONSTRAINT CK_TUTIM_DATE CHECK (NgayKetThuc >= NgayBatDau),
        CONSTRAINT CK_TUTIM_STATUS CHECK (TrangThai IN (N'ChoDuyet', N'DaDuyet', N'TuChoi'))
    );
END;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('DEXUATTHUCTAPTUTIM') AND name = 'UQ_TUTIM_CHO_DUYET')
    CREATE UNIQUE INDEX UQ_TUTIM_CHO_DUYET ON DEXUATTHUCTAPTUTIM(MaSV, MaDot) WHERE TrangThai = N'ChoDuyet';
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('DEXUATTHUCTAPTUTIM') AND name = 'UQ_TUTIM_PHANBO')
    CREATE UNIQUE INDEX UQ_TUTIM_PHANBO ON DEXUATTHUCTAPTUTIM(MaPhanBo) WHERE MaPhanBo IS NOT NULL;
GO

-- KhoaChotPhanBoMigration
IF COL_LENGTH('PHANBOTHUCTAP', 'daDuocKhoaDuyet') IS NULL
    ALTER TABLE PHANBOTHUCTAP ADD daDuocKhoaDuyet BIT NOT NULL CONSTRAINT DF_PBTT_KHOADUYET DEFAULT 1 WITH VALUES;
IF COL_LENGTH('PHANBOTHUCTAP', 'ngaySVXacNhan') IS NULL
    ALTER TABLE PHANBOTHUCTAP ADD ngaySVXacNhan DATETIME2 NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'ngayKhoaDuyet') IS NULL
    ALTER TABLE PHANBOTHUCTAP ADD ngayKhoaDuyet DATETIME2 NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'nguoiKhoaDuyet') IS NULL
    ALTER TABLE PHANBOTHUCTAP ADD nguoiKhoaDuyet NVARCHAR(20) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('PHANBOTHUCTAP')
               AND name = 'CK_PBTT_TRANGTHAI' AND definition LIKE '%ChoKhoaDuyet%')
BEGIN
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID('PHANBOTHUCTAP') AND name = 'CK_PBTT_TRANGTHAI')
        ALTER TABLE PHANBOTHUCTAP DROP CONSTRAINT CK_PBTT_TRANGTHAI;
    ALTER TABLE PHANBOTHUCTAP WITH CHECK ADD CONSTRAINT CK_PBTT_TRANGTHAI
        CHECK (trangThai IN (N'ChuaNhanViec', N'ChoKhoaDuyet', N'DangThucTap', N'HoanThanh', N'Huy'));
    COMMIT TRANSACTION;
END;
GO

-- SinhVienThamGiaDotMigration
IF OBJECT_ID(N'SVTHAMGIADOT', N'U') IS NULL
BEGIN
    CREATE TABLE SVTHAMGIADOT (
        MaDot NVARCHAR(20) NOT NULL,
        MaSV NVARCHAR(20) NOT NULL,
        DangThamGia BIT NOT NULL CONSTRAINT DF_SVTGD_ACTIVE DEFAULT 1,
        NgayThem DATETIMEOFFSET NOT NULL,
        NguoiThem NVARCHAR(20) NOT NULL,
        NgayCapNhat DATETIMEOFFSET NOT NULL,
        NguoiCapNhat NVARCHAR(20) NOT NULL,
        CONSTRAINT PK_SVTHAMGIADOT PRIMARY KEY (MaDot, MaSV),
        CONSTRAINT FK_SVTGD_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
        CONSTRAINT FK_SVTGD_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV)
    );
END;
GO

-- DieuChinhNoiThucTapMigration
IF COL_LENGTH('DOTTHUCTAP', 'HanDieuChinhNoiThucTap') IS NULL
    ALTER TABLE DOTTHUCTAP ADD HanDieuChinhNoiThucTap DATETIMEOFFSET NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'LyDoHuy') IS NULL ALTER TABLE PHANBOTHUCTAP ADD LyDoHuy NVARCHAR(1000) NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'CanCuHuy') IS NULL ALTER TABLE PHANBOTHUCTAP ADD CanCuHuy NVARCHAR(1000) NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'NguoiHuy') IS NULL ALTER TABLE PHANBOTHUCTAP ADD NguoiHuy NVARCHAR(20) NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'NgayHuy') IS NULL ALTER TABLE PHANBOTHUCTAP ADD NgayHuy DATETIMEOFFSET NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'TrangThaiXuLyLai') IS NULL ALTER TABLE PHANBOTHUCTAP ADD TrangThaiXuLyLai NVARCHAR(30) NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'MaPhanBoTruoc') IS NULL ALTER TABLE PHANBOTHUCTAP ADD MaPhanBoTruoc NVARCHAR(20) NULL;
IF COL_LENGTH('PHANBOTHUCTAP', 'NguonPhanBo') IS NULL ALTER TABLE PHANBOTHUCTAP ADD NguonPhanBo NVARCHAR(30) NULL;
IF COL_LENGTH('TIENDOTHUCTAP', 'MaPhanBoLuuTru') IS NULL ALTER TABLE TIENDOTHUCTAP ADD MaPhanBoLuuTru NVARCHAR(20) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_PBTT_TRUOC')
    ALTER TABLE PHANBOTHUCTAP ADD CONSTRAINT FK_PBTT_TRUOC FOREIGN KEY (MaPhanBoTruoc) REFERENCES PHANBOTHUCTAP(maPB);
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_TDTT_LUUTRU')
    ALTER TABLE TIENDOTHUCTAP ADD CONSTRAINT FK_TDTT_LUUTRU FOREIGN KEY (MaPhanBoLuuTru) REFERENCES PHANBOTHUCTAP(maPB);
IF OBJECT_ID('NHATKYDIEUCHINHTHUCTAP', 'U') IS NULL
BEGIN
    CREATE TABLE NHATKYDIEUCHINHTHUCTAP (
        MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
        MaDot NVARCHAR(20) NOT NULL,
        MaSV NVARCHAR(20) NULL,
        MaPhanBo NVARCHAR(20) NULL,
        Loai NVARCHAR(30) NOT NULL,
        LyDo NVARCHAR(1000) NOT NULL,
        CanCu NVARCHAR(1000) NOT NULL,
        NoiDung NVARCHAR(2000) NOT NULL,
        NguoiThucHien NVARCHAR(20) NOT NULL,
        ThoiDiem DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_NKDCTT_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
        CONSTRAINT FK_NKDCTT_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV),
        CONSTRAINT FK_NKDCTT_PB FOREIGN KEY (MaPhanBo) REFERENCES PHANBOTHUCTAP(maPB)
    );
    CREATE INDEX IX_NKDCTT_DOT_SV ON NHATKYDIEUCHINHTHUCTAP(MaDot, MaSV, ThoiDiem);
END;
GO

-- InterviewOutcomeMigration
IF COL_LENGTH('PHONGVAN', 'MaDK') IS NULL ALTER TABLE PHONGVAN ADD MaDK NVARCHAR(20) NULL;
IF COL_LENGTH('PHONGVAN', 'LyDoKetQua') IS NULL ALTER TABLE PHONGVAN ADD LyDoKetQua NVARCHAR(1000) NULL;
IF COL_LENGTH('PHONGVAN', 'NguonKetQua') IS NULL ALTER TABLE PHONGVAN ADD NguonKetQua NVARCHAR(20) NULL;
IF COL_LENGTH('PHONGVAN', 'NguoiGhiKetQua') IS NULL ALTER TABLE PHONGVAN ADD NguoiGhiKetQua NVARCHAR(20) NULL;
IF COL_LENGTH('PHONGVAN', 'ThoiDiemKetQua') IS NULL ALTER TABLE PHONGVAN ADD ThoiDiemKetQua DATETIMEOFFSET NULL;
IF COL_LENGTH('DANGKYTHUCTAP', 'LyDoKetThuc') IS NULL ALTER TABLE DANGKYTHUCTAP ADD LyDoKetThuc NVARCHAR(1000) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_PV_DANGKY')
    ALTER TABLE PHONGVAN ADD CONSTRAINT FK_PV_DANGKY FOREIGN KEY (MaDK) REFERENCES DANGKYTHUCTAP(maDK);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('PHONGVAN') AND name = 'IX_PV_DANGKY')
    CREATE INDEX IX_PV_DANGKY ON PHONGVAN(MaDK);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('PHONGVAN') AND name = 'UQ_PV_DANGKY_CHO')
    CREATE UNIQUE INDEX UQ_PV_DANGKY_CHO ON PHONGVAN(MaDK) WHERE MaDK IS NOT NULL AND ketQua = N'ChuaCoKetQua';
IF OBJECT_ID('NHATKYPHONGVAN', 'U') IS NULL
CREATE TABLE NHATKYPHONGVAN (
    MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
    MaPV NVARCHAR(20) NOT NULL,
    MaDK NVARCHAR(20) NOT NULL,
    KetQuaCu NVARCHAR(50) NULL,
    KetQuaMoi NVARCHAR(50) NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    Nguon NVARCHAR(20) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    CONSTRAINT FK_NKPV_PV FOREIGN KEY (MaPV) REFERENCES PHONGVAN(maPV),
    CONSTRAINT FK_NKPV_DK FOREIGN KEY (MaDK) REFERENCES DANGKYTHUCTAP(maDK)
);
GO

IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_PV_KETQUA' AND definition LIKE '%Vang%')
BEGIN
    IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_PV_KETQUA')
        ALTER TABLE PHONGVAN DROP CONSTRAINT CK_PV_KETQUA;
    ALTER TABLE PHONGVAN WITH NOCHECK ADD CONSTRAINT CK_PV_KETQUA CHECK
        (ketQua IN (N'ChuaCoKetQua', N'Dat', N'KhongDat', N'Vang'));
END;
GO

-- InterviewCorrectionMigration
IF COL_LENGTH('PHONGVAN','PhienBan') IS NULL ALTER TABLE PHONGVAN ADD PhienBan INT NOT NULL DEFAULT 0;
IF COL_LENGTH('PHONGVAN','MaPVTruoc') IS NULL ALTER TABLE PHONGVAN ADD MaPVTruoc NVARCHAR(20) NULL;
IF COL_LENGTH('DANGKYTHUCTAP','MaPVKetThuc') IS NULL ALTER TABLE DANGKYTHUCTAP ADD MaPVKetThuc NVARCHAR(20) NULL;
IF COL_LENGTH('NHATKYPHONGVAN','Loai') IS NULL ALTER TABLE NHATKYPHONGVAN ADD Loai NVARCHAR(20) NOT NULL DEFAULT 'KetQua';
IF COL_LENGTH('NHATKYPHONGVAN','MaPVMoi') IS NULL ALTER TABLE NHATKYPHONGVAN ADD MaPVMoi NVARCHAR(20) NULL;
IF COL_LENGTH('NHATKYPHONGVAN','NoiDungCu') IS NULL ALTER TABLE NHATKYPHONGVAN ADD NoiDungCu NVARCHAR(MAX) NULL;
IF COL_LENGTH('NHATKYPHONGVAN','NoiDungMoi') IS NULL ALTER TABLE NHATKYPHONGVAN ADD NoiDungMoi NVARCHAR(MAX) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_PV_TRUOC')
    ALTER TABLE PHONGVAN ADD CONSTRAINT FK_PV_TRUOC FOREIGN KEY (MaPVTruoc) REFERENCES PHONGVAN(maPV);
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_DK_PV_KETTHUC')
    ALTER TABLE DANGKYTHUCTAP ADD CONSTRAINT FK_DK_PV_KETTHUC FOREIGN KEY (MaPVKetThuc) REFERENCES PHONGVAN(maPV);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('PHONGVAN') AND name='UQ_PV_THAYTHE')
    CREATE UNIQUE INDEX UQ_PV_THAYTHE ON PHONGVAN(MaPVTruoc) WHERE MaPVTruoc IS NOT NULL;
-- Backfill only a uniquely linked, audited negative result with its exact generated closing reason.
UPDATE d SET MaPVKetThuc=p.maPV FROM DANGKYTHUCTAP d JOIN PHONGVAN p ON p.MaDK=d.maDK
WHERE d.MaPVKetThuc IS NULL AND d.trangThai=N'TuChoi' AND p.ketQua IN (N'KhongDat',N'Vang')
  AND d.LyDoKetThuc=LEFT(CASE WHEN p.ketQua=N'Vang' THEN N'Vắng/bỏ phỏng vấn: ' ELSE N'Phỏng vấn không đạt: ' END+ISNULL(p.LyDoKetQua,N''),1000)
  AND (SELECT COUNT(*) FROM PHONGVAN p2 WHERE p2.MaDK=d.maDK)=1
  AND EXISTS (SELECT 1 FROM NHATKYPHONGVAN n WHERE n.MaPV=p.maPV AND n.MaDK=d.maDK AND n.KetQuaMoi=p.ketQua);
GO

-- ThoiHanMigration
IF COL_LENGTH('DOTTHUCTAP', 'MoChamGV') IS NULL ALTER TABLE DOTTHUCTAP ADD MoChamGV DATETIMEOFFSET NULL;
IF COL_LENGTH('DOTTHUCTAP', 'HanChamGV') IS NULL ALTER TABLE DOTTHUCTAP ADD HanChamGV DATETIMEOFFSET NULL;
IF COL_LENGTH('DOTTHUCTAP', 'HanChamDN') IS NULL ALTER TABLE DOTTHUCTAP ADD HanChamDN DATETIMEOFFSET NULL;
IF COL_LENGTH('DOTTHUCTAP', 'PhienBanThoiHan') IS NULL ALTER TABLE DOTTHUCTAP ADD PhienBanThoiHan INT NOT NULL CONSTRAINT DF_DOT_THOIHAN DEFAULT 0;
IF COL_LENGTH('TIENDOTHUCTAP', 'NopTre') IS NULL ALTER TABLE TIENDOTHUCTAP ADD NopTre BIT NULL;
IF COL_LENGTH('TIENDOTHUCTAP', 'HanNopBoSung') IS NULL ALTER TABLE TIENDOTHUCTAP ADD HanNopBoSung DATETIMEOFFSET NULL;
IF COL_LENGTH('TIENDOTHUCTAP', 'HanNopLai') IS NULL
BEGIN
    ALTER TABLE TIENDOTHUCTAP ADD HanNopLai DATETIMEOFFSET NULL;
    -- Báo cáo đang bị yêu cầu sửa từ trước khi có hạn nộp lại: cho nộp lại 3 ngày (InternshipDeadlinePolicy.SoNgayNopLai),
    -- tính hết ngày giờ Việt Nam, kể từ lần cập nhật này. Chỉ chạy một lần cùng lúc thêm cột.
    EXEC(N'UPDATE TIENDOTHUCTAP SET HanNopLai = DATEADD(SECOND, -1, TODATETIMEOFFSET(DATEADD(DAY, 4, CAST(CAST(SWITCHOFFSET(SYSDATETIMEOFFSET(), ''+07:00'') AS date) AS datetime2)), ''+07:00''))
        WHERE trangThaiDuyet = N''YeuCauSua'' AND MaPhanBoLuuTru IS NULL');
END
IF EXISTS (SELECT 1 FROM sys.columns WHERE object_id = OBJECT_ID('TIENDOTHUCTAP') AND name = 'ngayNop' AND system_type_id = TYPE_ID('date'))
    ALTER TABLE TIENDOTHUCTAP ALTER COLUMN ngayNop DATETIME2 NULL;
IF OBJECT_ID('NHATKYTHOIHAN', 'U') IS NULL
CREATE TABLE NHATKYTHOIHAN (
    MaNhatKy NVARCHAR(20) NOT NULL PRIMARY KEY,
    MaDot NVARCHAR(20) NOT NULL,
    Loai NVARCHAR(30) NOT NULL,
    Truoc NVARCHAR(MAX) NOT NULL,
    Sau NVARCHAR(MAX) NOT NULL,
    LyDo NVARCHAR(1000) NOT NULL,
    NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL,
    CONSTRAINT FK_NKTH_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo)
);
GO

-- ConfirmationDeadlineMigration
IF COL_LENGTH('DOTTHUCTAP', 'HanXacNhanSV') IS NULL
    ALTER TABLE DOTTHUCTAP ADD HanXacNhanSV DATETIMEOFFSET NULL;
IF COL_LENGTH('DOTTHUCTAP', 'PhienBanXacNhan') IS NULL
    ALTER TABLE DOTTHUCTAP ADD PhienBanXacNhan INT NOT NULL CONSTRAINT DF_DOT_XACNHAN DEFAULT 0;
GO

-- PlacementPeriodMigration
IF COL_LENGTH('PHANBOTHUCTAP','NgayBatDauThucTap') IS NULL ALTER TABLE PHANBOTHUCTAP ADD NgayBatDauThucTap DATE NULL;
IF COL_LENGTH('PHANBOTHUCTAP','NgayKetThucThucTap') IS NULL ALTER TABLE PHANBOTHUCTAP ADD NgayKetThucThucTap DATE NULL;
IF COL_LENGTH('PHANBOTHUCTAP','PhienBanThoiGian') IS NULL ALTER TABLE PHANBOTHUCTAP ADD PhienBanThoiGian INT NOT NULL CONSTRAINT DF_PB_THOIGIAN DEFAULT 0;
GO

-- CompanyRoundMigration
IF COL_LENGTH('DANGKYTHUCTAP','ViTriDangKy') IS NULL ALTER TABLE DANGKYTHUCTAP ADD ViTriDangKy NVARCHAR(500) NULL;
IF COL_LENGTH('DANGKYTHUCTAP','YeuCauDangKy') IS NULL ALTER TABLE DANGKYTHUCTAP ADD YeuCauDangKy NVARCHAR(MAX) NULL;
IF OBJECT_ID('CONGTYTHEODOT','U') IS NULL
CREATE TABLE CONGTYTHEODOT (
    MaCongTy NVARCHAR(20) NOT NULL, MaDot NVARCHAR(20) NOT NULL,
    ViTriTuyen NVARCHAR(500) NOT NULL, YeuCau NVARCHAR(MAX) NOT NULL,
    SoLuongNhan INT NOT NULL, MoDangKy DATETIMEOFFSET NOT NULL, HanDangKy DATETIMEOFFSET NOT NULL,
    HoatDong BIT NOT NULL DEFAULT 1, PhienBan INT NOT NULL DEFAULT 0,
    CONSTRAINT PK_CONGTYTHEODOT PRIMARY KEY (MaCongTy,MaDot),
    CONSTRAINT FK_CT_DOT_CT FOREIGN KEY (MaCongTy) REFERENCES CONGTY(maCongTy),
    CONSTRAINT FK_CT_DOT_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
    CONSTRAINT CK_CT_DOT_SOLUONG CHECK (SoLuongNhan > 0),
    CONSTRAINT CK_CT_DOT_HAN CHECK (HanDangKy > MoDangKy)
);
GO

IF COL_LENGTH('CONGTYTHEODOT','MaGVGioiThieu') IS NULL ALTER TABLE CONGTYTHEODOT ADD MaGVGioiThieu NVARCHAR(20) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_CT_DOT_GV')
    ALTER TABLE CONGTYTHEODOT ADD CONSTRAINT FK_CT_DOT_GV FOREIGN KEY (MaGVGioiThieu) REFERENCES GIANGVIEN(maGV);
GO

-- CompanyPositionMigration
IF OBJECT_ID('VITRITHEODOT','U') IS NULL
CREATE TABLE VITRITHEODOT (
    MaViTri NVARCHAR(40) NOT NULL PRIMARY KEY,
    MaCongTy NVARCHAR(20) NOT NULL, MaDot NVARCHAR(20) NOT NULL,
    TenViTri NVARCHAR(500) NOT NULL, YeuCau NVARCHAR(MAX) NOT NULL,
    SoLuongNhan INT NOT NULL CHECK (SoLuongNhan > 0), HoatDong BIT NOT NULL DEFAULT 1,
    CONSTRAINT UQ_VT_SCOPE UNIQUE (MaViTri,MaCongTy,MaDot),
    CONSTRAINT FK_VT_KEHOACH FOREIGN KEY (MaCongTy,MaDot) REFERENCES CONGTYTHEODOT(MaCongTy,MaDot)
);
IF COL_LENGTH('DANGKYTHUCTAP','MaViTri') IS NULL ALTER TABLE DANGKYTHUCTAP ADD MaViTri NVARCHAR(40) NULL;
IF COL_LENGTH('PHANBOTHUCTAP','MaViTri') IS NULL ALTER TABLE PHANBOTHUCTAP ADD MaViTri NVARCHAR(40) NULL;
GO

-- Only the first conversion creates a position and links existing records. Restarts never relink external/new records.
DECLARE @Converted TABLE (MaViTri NVARCHAR(40),MaCongTy NVARCHAR(20),MaDot NVARCHAR(20));
INSERT INTO VITRITHEODOT (MaViTri,MaCongTy,MaDot,TenViTri,YeuCau,SoLuongNhan,HoatDong)
OUTPUT inserted.MaViTri,inserted.MaCongTy,inserted.MaDot INTO @Converted
SELECT CONVERT(NVARCHAR(36),NEWID()),c.MaCongTy,c.MaDot,c.ViTriTuyen,c.YeuCau,c.SoLuongNhan,1
FROM CONGTYTHEODOT c WHERE NOT EXISTS (SELECT 1 FROM VITRITHEODOT v WHERE v.MaCongTy=c.MaCongTy AND v.MaDot=c.MaDot);
UPDATE d SET MaViTri=v.MaViTri FROM DANGKYTHUCTAP d JOIN @Converted v ON d.maCongTy=v.MaCongTy AND d.maDot=v.MaDot WHERE d.MaViTri IS NULL;
UPDATE d SET ViTriDangKy=v.TenViTri, YeuCauDangKy=COALESCE(d.YeuCauDangKy, v.YeuCau)
FROM DANGKYTHUCTAP d JOIN VITRITHEODOT v ON v.MaViTri=d.MaViTri WHERE d.ViTriDangKy IS NULL;
UPDATE p SET MaViTri=v.MaViTri FROM PHANBOTHUCTAP p JOIN @Converted v ON p.maCongTy=v.MaCongTy AND p.maDot=v.MaDot
WHERE p.MaViTri IS NULL AND ISNULL(p.NguonPhanBo,'') <> 'TiepNhanBenNgoai';
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_DK_VITRI')
    ALTER TABLE DANGKYTHUCTAP ADD CONSTRAINT FK_DK_VITRI FOREIGN KEY (MaViTri,maCongTy,maDot) REFERENCES VITRITHEODOT(MaViTri,MaCongTy,MaDot);
IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name='FK_PB_VITRI')
    ALTER TABLE PHANBOTHUCTAP ADD CONSTRAINT FK_PB_VITRI FOREIGN KEY (MaViTri,maCongTy,maDot) REFERENCES VITRITHEODOT(MaViTri,MaCongTy,MaDot);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_PB_VITRI' AND object_id=OBJECT_ID('PHANBOTHUCTAP'))
    CREATE INDEX IX_PB_VITRI ON PHANBOTHUCTAP(MaViTri,maCongTy,maDot,trangThai);
GO

-- ChotDotMigration
IF OBJECT_ID('CHOTDOTTHUCTAP','U') IS NULL
CREATE TABLE CHOTDOTTHUCTAP (
    MaDot NVARCHAR(20) NOT NULL PRIMARY KEY REFERENCES DOTTHUCTAP(maSo),
    TrangThai NVARCHAR(20) NOT NULL, PhienBan INT NOT NULL DEFAULT 0,
    HanMoLai DATETIMEOFFSET NULL, NguoiCapNhat NVARCHAR(20) NULL,
    NgayCapNhat DATETIMEOFFSET NOT NULL, LyDo NVARCHAR(1000) NOT NULL
);
IF OBJECT_ID('KHONGHOANTATDOT','U') IS NULL
CREATE TABLE KHONGHOANTATDOT (
    MaDot NVARCHAR(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
    MaSV NVARCHAR(20) NOT NULL REFERENCES SINHVIEN(maSV), HieuLuc BIT NOT NULL DEFAULT 1,
    LyDo NVARCHAR(1000) NOT NULL, CanCu NVARCHAR(1000) NOT NULL,
    NguoiXacNhan NVARCHAR(20) NOT NULL, NgayXacNhan DATETIMEOFFSET NOT NULL,
    CONSTRAINT PK_KHONGHOANTATDOT PRIMARY KEY(MaDot,MaSV)
);
IF OBJECT_ID('NHATKYCHOTDOT','U') IS NULL
CREATE TABLE NHATKYCHOTDOT (
    MaNhatKy NVARCHAR(32) NOT NULL PRIMARY KEY, MaDot NVARCHAR(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
    PhienBan INT NOT NULL, Loai NVARCHAR(30) NOT NULL, NguoiThucHien NVARCHAR(20) NOT NULL,
    ThoiDiem DATETIMEOFFSET NOT NULL, LyDo NVARCHAR(1000) NOT NULL, NoiDung NVARCHAR(MAX) NOT NULL
);
GO

-- DocumentStorageMigration
IF OBJECT_ID('STORED_DOCUMENT','U') IS NULL
CREATE TABLE STORED_DOCUMENT (
    Id NVARCHAR(32) NOT NULL PRIMARY KEY, Kind NVARCHAR(30) NOT NULL, ResourceId NVARCHAR(40) NOT NULL,
    RoundId NVARCHAR(20) NULL, ActorId NVARCHAR(20) NOT NULL, RequestId NVARCHAR(32) NOT NULL,
    ObjectKey NVARCHAR(120) NOT NULL, FileName NVARCHAR(200) NOT NULL, ContentType NVARCHAR(100) NOT NULL,
    Size BIGINT NOT NULL, Sha256 NVARCHAR(64) NOT NULL, State NVARCHAR(20) NOT NULL,
    StorageId NVARCHAR(64) NOT NULL, CleanedAt DATETIMEOFFSET NULL, CleanedBy NVARCHAR(20) NULL,
    CreatedAt DATETIMEOFFSET NOT NULL, LastAttemptAt DATETIMEOFFSET NOT NULL, ReadyAt DATETIMEOFFSET NULL,
    CONSTRAINT UQ_DOCUMENT_REQUEST UNIQUE(ActorId, RequestId),
    CONSTRAINT UQ_DOCUMENT_OBJECT UNIQUE(ObjectKey),
    CONSTRAINT CK_DOCUMENT_SIZE CHECK(Size > 0),
    CONSTRAINT CK_DOCUMENT_STATE CHECK(State IN ('Uploading','Ready','Failed'))
);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='IX_DOCUMENT_RESOURCE' AND object_id=OBJECT_ID('STORED_DOCUMENT'))
    CREATE INDEX IX_DOCUMENT_RESOURCE ON STORED_DOCUMENT(Kind,ResourceId,State);
IF COL_LENGTH('STORED_DOCUMENT','StorageId') IS NULL
    ALTER TABLE STORED_DOCUMENT ADD StorageId NVARCHAR(64) NOT NULL CONSTRAINT DF_DOCUMENT_STORAGEID DEFAULT N'';
IF COL_LENGTH('STORED_DOCUMENT','CleanedAt') IS NULL ALTER TABLE STORED_DOCUMENT ADD CleanedAt DATETIMEOFFSET NULL;
IF COL_LENGTH('STORED_DOCUMENT','CleanedBy') IS NULL ALTER TABLE STORED_DOCUMENT ADD CleanedBy NVARCHAR(20) NULL;
IF COL_LENGTH('STORED_DOCUMENT','LastAttemptAt') IS NULL ALTER TABLE STORED_DOCUMENT ADD LastAttemptAt DATETIMEOFFSET NULL;
IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('STORED_DOCUMENT') AND name='LastAttemptAt' AND is_nullable=1)
BEGIN
    EXEC(N'UPDATE STORED_DOCUMENT SET LastAttemptAt=CreatedAt WHERE LastAttemptAt IS NULL');
    EXEC(N'ALTER TABLE STORED_DOCUMENT ALTER COLUMN LastAttemptAt DATETIMEOFFSET NOT NULL');
END;
GO

-- LanHoTroMigration
IF COL_LENGTH('DOTTHUCTAP','TrangThaiDanhSachNoi') IS NULL
    ALTER TABLE DOTTHUCTAP ADD TrangThaiDanhSachNoi NVARCHAR(20) NOT NULL
        CONSTRAINT DF_DOT_DANHSACHNOI DEFAULT N'ChuaCongBo';
GO

IF OBJECT_ID(N'LANHOTROTHUCTAP', N'U') IS NULL
BEGIN
    CREATE TABLE LANHOTROTHUCTAP (
        MaLan NVARCHAR(32) NOT NULL PRIMARY KEY,
        MaDot NVARCHAR(20) NOT NULL,
        TenLan NVARCHAR(200) NOT NULL,
        NgayHoTro DATETIME2 NOT NULL,
        TrangThai NVARCHAR(20) NOT NULL,
        MaLanTruoc NVARCHAR(32) NULL,
        PhienBan INT NOT NULL,
        DanhSachJson NVARCHAR(MAX) NOT NULL,
        NhatKyJson NVARCHAR(MAX) NOT NULL,
        CONSTRAINT FK_LANHOTRO_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo)
    );
    CREATE INDEX IX_LANHOTRO_DOT_NGAY ON LANHOTROTHUCTAP(MaDot, NgayHoTro);
END;
GO

-- CongBoDanhSachMigration
IF OBJECT_ID(N'CONGBODANHSACHTHUCTAP', N'U') IS NULL
BEGIN
    CREATE TABLE CONGBODANHSACHTHUCTAP (
        MaCongBo NVARCHAR(32) NOT NULL PRIMARY KEY,
        MaDot NVARCHAR(20) NOT NULL,
        PhienBan INT NOT NULL,
        TieuDe NVARCHAR(200) NOT NULL,
        NoiDung NVARCHAR(2000) NOT NULL,
        HanPhanHoi DATETIMEOFFSET NOT NULL,
        NgayCongBo DATETIMEOFFSET NOT NULL,
        NguoiCongBo NVARCHAR(20) NOT NULL,
        DanhSachJson NVARCHAR(MAX) NOT NULL,
        CONSTRAINT FK_CBDS_DOT FOREIGN KEY (MaDot) REFERENCES DOTTHUCTAP(maSo),
        CONSTRAINT UQ_CBDS_VERSION UNIQUE (MaDot, PhienBan)
    );
END;
GO

IF OBJECT_ID(N'PHANHOIDANHSACHTHUCTAP', N'U') IS NULL
BEGIN
    CREATE TABLE PHANHOIDANHSACHTHUCTAP (
        MaPhanHoi NVARCHAR(32) NOT NULL PRIMARY KEY,
        MaDot NVARCHAR(20) NOT NULL,
        MaCongBo NVARCHAR(32) NOT NULL,
        MaSV NVARCHAR(20) NOT NULL,
        LanPhanHoi INT NOT NULL,
        ThongTinDung BIT NOT NULL,
        NoiDung NVARCHAR(2000) NOT NULL,
        NguoiGui NVARCHAR(20) NOT NULL,
        NgayGui DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_PHDS_CB FOREIGN KEY (MaCongBo) REFERENCES CONGBODANHSACHTHUCTAP(MaCongBo),
        CONSTRAINT FK_PHDS_SV FOREIGN KEY (MaSV) REFERENCES SINHVIEN(maSV),
        CONSTRAINT UQ_PHDS_LAN UNIQUE (MaCongBo, MaSV, LanPhanHoi)
    );
END;
GO

-- XuLyDanhSachMigration
IF COL_LENGTH('KHONGHOANTATDOT','TruocChotDanhSach') IS NULL
    ALTER TABLE KHONGHOANTATDOT ADD TruocChotDanhSach BIT NOT NULL CONSTRAINT DF_KHT_TRUOCCHOT DEFAULT 0;
GO

IF COL_LENGTH('PHANHOIDANHSACHTHUCTAP','ThongTinMoiJson') IS NULL
    ALTER TABLE PHANHOIDANHSACHTHUCTAP ADD ThongTinMoiJson NVARCHAR(MAX) NULL,
        ThongTinCuJson NVARCHAR(MAX) NULL, PhienBanThongTin INT NOT NULL CONSTRAINT DF_PHDS_INFO DEFAULT 0;
IF COL_LENGTH('PHANBOTHUCTAP','TenCongTyXacNhan') IS NULL
    ALTER TABLE PHANBOTHUCTAP ADD TenCongTyXacNhan NVARCHAR(500) NULL, DiaChiCongTyXacNhan NVARCHAR(1000) NULL,
        MaSoThueCongTyXacNhan NVARCHAR(30) NULL;
GO

IF OBJECT_ID(N'XULYPHANHOIDANHSACH', N'U') IS NULL
    CREATE TABLE XULYPHANHOIDANHSACH (
        MaXuLy NVARCHAR(32) NOT NULL PRIMARY KEY,
        MaDot NVARCHAR(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
        MaPhanHoi NVARCHAR(32) NOT NULL UNIQUE REFERENCES PHANHOIDANHSACHTHUCTAP(MaPhanHoi),
        ChapThuan BIT NOT NULL, LyDo NVARCHAR(2000) NOT NULL, NguoiXuLy NVARCHAR(20) NOT NULL,
        NgayXuLy DATETIMEOFFSET NOT NULL, ThongTinCuJson NVARCHAR(MAX) NOT NULL, ThongTinMoiJson NVARCHAR(MAX) NOT NULL
    );
IF OBJECT_ID(N'DANHSACHTHUCTAPCHINHTHUC', N'U') IS NULL
    CREATE TABLE DANHSACHTHUCTAPCHINHTHUC (
        MaDot NVARCHAR(20) NOT NULL PRIMARY KEY REFERENCES DOTTHUCTAP(maSo),
        MaCongBo NVARCHAR(32) NOT NULL REFERENCES CONGBODANHSACHTHUCTAP(MaCongBo),
        PhienBanRaSoat INT NOT NULL, DanhSachJson NVARCHAR(MAX) NOT NULL,
        LyDo NVARCHAR(2000) NOT NULL, NguoiChot NVARCHAR(20) NOT NULL, NgayChot DATETIMEOFFSET NOT NULL
    );
GO

-- InternshipCatalogMigration
IF OBJECT_ID('LOAITHUCTAP','U') IS NULL
    CREATE TABLE LOAITHUCTAP (MaLoai nvarchar(20) NOT NULL PRIMARY KEY, TenLoai nvarchar(100) NOT NULL, HoatDong bit NOT NULL);
IF OBJECT_ID('BOTIEUCHI','U') IS NULL
    CREATE TABLE BOTIEUCHI (MaRubric nvarchar(40) NOT NULL PRIMARY KEY, TenBo nvarchar(200) NOT NULL,
        MaLoaiThucTap nvarchar(20) NULL REFERENCES LOAITHUCTAP(MaLoai), PhienBan int NOT NULL,
        TrangThai nvarchar(20) NOT NULL, PhienBanCapNhat int NOT NULL DEFAULT 0,
        NguoiTao nvarchar(20) NULL, NgayTao datetimeoffset NOT NULL,
        NguoiPhatHanh nvarchar(20) NULL, NgayPhatHanh datetimeoffset NULL);
IF COL_LENGTH('DOTTHUCTAP','MaLoaiThucTap') IS NULL ALTER TABLE DOTTHUCTAP ADD MaLoaiThucTap nvarchar(20) NULL;
IF COL_LENGTH('DANGKYTHUCTAP','MaLanHoTro') IS NULL ALTER TABLE DANGKYTHUCTAP ADD MaLanHoTro nvarchar(32) NULL;
IF COL_LENGTH('DANGKYTHUCTAP','LanDangKy') IS NULL ALTER TABLE DANGKYTHUCTAP ADD LanDangKy int NOT NULL CONSTRAINT DF_DK_LanDangKy DEFAULT 1;
IF COL_LENGTH('DANGKYTHUCTAP','KetQuaHoSo') IS NULL ALTER TABLE DANGKYTHUCTAP ADD KetQuaHoSo nvarchar(20) NULL;
GO

IF NOT EXISTS(SELECT 1 FROM LOAITHUCTAP WHERE MaLoai='TTNN') INSERT LOAITHUCTAP VALUES ('TTNN',N'Thực tập nghề nghiệp',1);
IF NOT EXISTS(SELECT 1 FROM LOAITHUCTAP WHERE MaLoai='TTKS') INSERT LOAITHUCTAP VALUES ('TTKS',N'Thực tập kỹ sư',1);
INSERT BOTIEUCHI(MaRubric,TenBo,MaLoaiThucTap,PhienBan,TrangThai,PhienBanCapNhat,NgayTao)
    SELECT DISTINCT t.maRubric,t.maRubric,NULL,1,'PhatHanh',0,SYSDATETIMEOFFSET()
    FROM TIEUCHI t WHERE t.maRubric IS NOT NULL AND NOT EXISTS(SELECT 1 FROM BOTIEUCHI b WHERE b.MaRubric=t.maRubric);
INSERT BOTIEUCHI(MaRubric,TenBo,MaLoaiThucTap,PhienBan,TrangThai,PhienBanCapNhat,NgayTao)
    SELECT DISTINCT d.maRubric,d.maRubric,NULL,1,'PhatHanh',0,SYSDATETIMEOFFSET()
    FROM DOTTHUCTAP d WHERE d.maRubric IS NOT NULL AND NOT EXISTS(SELECT 1 FROM BOTIEUCHI b WHERE b.MaRubric=d.maRubric);
GO

IF NOT EXISTS(SELECT 1 FROM BOTIEUCHI WHERE MaRubric=N'TTNN_V1')
BEGIN
    INSERT BOTIEUCHI(MaRubric,TenBo,MaLoaiThucTap,PhienBan,TrangThai,PhienBanCapNhat,NgayTao,NgayPhatHanh)
        VALUES(N'TTNN_V1',N'Thực tập nghề nghiệp',N'TTNN',1,'PhatHanh',0,SYSDATETIMEOFFSET(),SYSDATETIMEOFFSET());
    INSERT TIEUCHI(maTieuChi,tenTieuChi,diemToiDa,nhomDanhGia,thuTu,maRubric,maCLO) VALUES (N'TTNN_V1_CLO1.1',N'Xác định được mục tiêu, nội dung, ý nghĩa của công việc thực tập',0.75,N'GV',1,N'TTNN_V1',N'CLO1.1'),(N'TTNN_V1_CLO1.2',N'Giới thiệu chung về đơn vị thực tập',0.75,N'GV',2,N'TTNN_V1',N'CLO1.2'),(N'TTNN_V1_CLO1.3',N'Nắm vững vị trí công việc thực tập (Thông tin vị trí thực tập, lên kế hoạch thực tập)',0.5,N'GV',3,N'TTNN_V1',N'CLO1.3'),(N'TTNN_V1_CLO2.1',N'Vận dụng được kiến thức giải quyết các công việc được giao',0.5,N'GV',4,N'TTNN_V1',N'CLO2.1'),(N'TTNN_V1_CLO2.2',N'Giải thích được các phương pháp làm để thực hiện công việc được giao',0.5,N'GV',5,N'TTNN_V1',N'CLO2.2'),(N'TTNN_V1_CLO3.1',N'Nắm rõ được yêu cầu công việc tham gia tại doanh nghiệp',0.5,N'GV',6,N'TTNN_V1',N'CLO3.1'),(N'TTNN_V1_CLO3.2',N'Hoàn thành quyển báo cáo đề tài nghiêm túc, hợp lý, ngữ nghĩa trong sáng, không sai lỗi chính tả',0.5,N'GV',7,N'TTNN_V1',N'CLO3.2'),(N'TTNN_V1_CLO3.3',N'Thuyết trình nội dung rõ ràng với giáo viên',0.5,N'GV',8,N'TTNN_V1',N'CLO3.3'),(N'TTNN_V1_CLO3.4',N'Trả lời câu hỏi của giáo viên',0.5,N'GV',9,N'TTNN_V1',N'CLO3.4'),(N'TTNN_V1_CLO4.1',N'Nhận xét của đơn vị thực tập về ý thức, trách nhiệm, kỷ luật (Phiếu nhận xét)',2,N'DN',10,N'TTNN_V1',N'CLO4.1'),(N'TTNN_V1_CLO4.2',N'Khả năng vận dụng kiến thức vào thực tiễn trong quá trình thực tập (Phiếu nhận xét)',3,N'DN',11,N'TTNN_V1',N'CLO4.2');
END;
GO

IF NOT EXISTS(SELECT 1 FROM BOTIEUCHI WHERE MaRubric=N'TTKS_V1')
BEGIN
    INSERT BOTIEUCHI(MaRubric,TenBo,MaLoaiThucTap,PhienBan,TrangThai,PhienBanCapNhat,NgayTao,NgayPhatHanh)
        VALUES(N'TTKS_V1',N'Thực tập kỹ sư',N'TTKS',1,'PhatHanh',0,SYSDATETIMEOFFSET(),SYSDATETIMEOFFSET());
    INSERT TIEUCHI(maTieuChi,tenTieuChi,diemToiDa,nhomDanhGia,thuTu,maRubric,maCLO) VALUES (N'TTKS_V1_CLO1.1',N'Xác định được mục tiêu, nội dung, ý nghĩa của công việc thực tập',0.75,N'GV',1,N'TTKS_V1',N'CLO1.1'),(N'TTKS_V1_CLO1.2',N'Giới thiệu chung về đơn vị thực tập',0.5,N'GV',2,N'TTKS_V1',N'CLO1.2'),(N'TTKS_V1_CLO1.3',N'Nắm vững vị trí công việc thực tập (Thông tin vị trí thực tập, lên kế hoạch thực tập)',0.5,N'GV',3,N'TTKS_V1',N'CLO1.3'),(N'TTKS_V1_CLO2.1',N'Phân tích đánh giá các công việc được giao',0.5,N'GV',4,N'TTKS_V1',N'CLO2.1'),(N'TTKS_V1_CLO2.2',N'Ưu điểm, nhược điểm khi thực hiện công việc được giao',0.5,N'GV',5,N'TTKS_V1',N'CLO2.2'),(N'TTKS_V1_CLO3.1',N'Trình bày được các nội dung công việc tham gia tại doanh nghiệp',0.25,N'GV',6,N'TTKS_V1',N'CLO3.1'),(N'TTKS_V1_CLO3.2',N'Trình bày rõ ràng các kỹ thuật dùng trong dự án thực tập',0.5,N'GV',7,N'TTKS_V1',N'CLO3.2'),(N'TTKS_V1_CLO3.3',N'Trình bày quyển báo cáo nhiêm túc, hợp lý, ngữ nghĩa trong sáng, không sai lỗi chính tả',0.5,N'GV',8,N'TTKS_V1',N'CLO3.3'),(N'TTKS_V1_CLO3.4',N'Trình bày nội dung rõ ràng với GV',0.5,N'GV',9,N'TTKS_V1',N'CLO3.4'),(N'TTKS_V1_CLO3.5',N'Trả lời câu hỏi của GV',0.5,N'GV',10,N'TTKS_V1',N'CLO3.5'),(N'TTKS_V1_CLO4.1',N'Nhận xét của đơn vị thực tập về ý thức, trách nhiệm, kỷ luật (Phiếu nhận xét)',2,N'DN',11,N'TTKS_V1',N'CLO4.1'),(N'TTKS_V1_CLO4.2',N'Khả năng vận dụng kiến thức vào thực tiễn trong quá trình thực tập (Phiếu nhận xét)',3,N'DN',12,N'TTKS_V1',N'CLO4.2');
END;
GO

UPDATE DOTTHUCTAP SET MaLoaiThucTap = 'TTNN', maRubric = 'TTNN_V1', tenDot = N'Thực tập nghề nghiệp đợt 1 năm 2026' WHERE maSo = 'DOT01' AND (MaLoaiThucTap IS NULL OR tenDot LIKE N'%tốt nghiệp%');
UPDATE DOTTHUCTAP SET MaLoaiThucTap = 'TTKS', maRubric = 'TTKS_V1', tenDot = N'Thực tập kỹ sư đợt 2 năm 2026' WHERE maSo = 'DOT02' AND (MaLoaiThucTap IS NULL OR tenDot LIKE N'%tốt nghiệp%');
UPDATE DOTTHUCTAP SET MaLoaiThucTap = 'TTKS', maRubric = 'TTKS_V1', tenDot = N'Thực tập kỹ sư đợt 1 năm 2027' WHERE maSo = 'DOT03' AND (MaLoaiThucTap IS NULL OR tenDot LIKE N'%tốt nghiệp%');
IF EXISTS(SELECT 1 FROM sys.key_constraints WHERE name='UQ_DKTT_SV_CT_DOT' AND parent_object_id=OBJECT_ID('DANGKYTHUCTAP'))
    ALTER TABLE DANGKYTHUCTAP DROP CONSTRAINT UQ_DKTT_SV_CT_DOT;
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('DANGKYTHUCTAP') AND name='UQ_DKTT_SV_CT_DOT_LAN')
    CREATE UNIQUE INDEX UQ_DKTT_SV_CT_DOT_LAN ON DANGKYTHUCTAP(maSV,maCongTy,maDot,LanDangKy);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DOT_LOAI')
    ALTER TABLE DOTTHUCTAP ADD CONSTRAINT FK_DOT_LOAI FOREIGN KEY(MaLoaiThucTap) REFERENCES LOAITHUCTAP(MaLoai);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DOT_RUBRIC')
    ALTER TABLE DOTTHUCTAP ADD CONSTRAINT FK_DOT_RUBRIC FOREIGN KEY(maRubric) REFERENCES BOTIEUCHI(MaRubric);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_TC_RUBRIC')
    ALTER TABLE TIEUCHI ADD CONSTRAINT FK_TC_RUBRIC FOREIGN KEY(maRubric) REFERENCES BOTIEUCHI(MaRubric);
IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_DK_LANHOTRO')
    ALTER TABLE DANGKYTHUCTAP ADD CONSTRAINT FK_DK_LANHOTRO FOREIGN KEY(MaLanHoTro) REFERENCES LANHOTROTHUCTAP(MaLan);
GO

-- WorkflowExtensionsMigration
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE parent_object_id=OBJECT_ID('DANGKYTHUCTAP') AND name='CK_DKTT_UUTIEN')
BEGIN
    ALTER TABLE DANGKYTHUCTAP DROP CONSTRAINT CK_DKTT_UUTIEN;
    ALTER TABLE DANGKYTHUCTAP WITH CHECK ADD CONSTRAINT CK_DKTT_UUTIEN CHECK (thuTuUuTien>=1);
END;
GO

IF COL_LENGTH('THONGBAO','danhMuc') IS NOT NULL
   AND EXISTS (SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('THONGBAO') AND name='danhMuc' AND default_object_id=0)
    ALTER TABLE THONGBAO ADD CONSTRAINT DF_THONGBAO_DANHMUC DEFAULT (N'Chung') FOR danhMuc;
GO

IF OBJECT_ID('NHAPDANHSACHDOT','U') IS NULL
BEGIN
    CREATE TABLE NHAPDANHSACHDOT (
        Id nvarchar(32) NOT NULL PRIMARY KEY,
        MaDot nvarchar(20) NOT NULL REFERENCES DOTTHUCTAP(maSo),
        NguoiNhap nvarchar(20) NOT NULL, TenNguon nvarchar(200) NOT NULL,
        CheDo nvarchar(20) NOT NULL, TrangThai nvarchar(20) NOT NULL,
        DuLieuJson nvarchar(max) NOT NULL, KetQuaJson nvarchar(max) NULL,
        NgayTao datetimeoffset NOT NULL, HetHan datetimeoffset NOT NULL,
        NgayNhap datetimeoffset NULL, PhienBan int NOT NULL);
    CREATE INDEX IX_NHAPDOT_DOT_NGAY ON NHAPDANHSACHDOT(MaDot,NgayTao);
END;
IF COL_LENGTH('KHONGHOANTATDOT','MaLyDo') IS NULL ALTER TABLE KHONGHOANTATDOT ADD MaLyDo nvarchar(30) NULL;
IF COL_LENGTH('KHONGHOANTATDOT','MaLanHoTro') IS NULL ALTER TABLE KHONGHOANTATDOT ADD MaLanHoTro nvarchar(32) NULL;
GO

IF NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_KHONGHOANTAT_LANHOTRO')
    ALTER TABLE KHONGHOANTATDOT ADD CONSTRAINT FK_KHONGHOANTAT_LANHOTRO
        FOREIGN KEY(MaLanHoTro) REFERENCES LANHOTROTHUCTAP(MaLan);
GO

IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('PHANBOTHUCTAP') AND name='IX_PB_DOT_SV_READ')
    CREATE INDEX IX_PB_DOT_SV_READ ON PHANBOTHUCTAP(maDot,maSV)
        INCLUDE(maCongTy,trangThai,daDuocKhoaDuyet,ngayPhanBo,NgayBatDauThucTap,NgayKetThucThucTap,TenCongTyXacNhan);
GO

-- FacultyMigration
IF OBJECT_ID('KHOA','U') IS NULL
    CREATE TABLE KHOA (
        MaKhoa NVARCHAR(20) NOT NULL CONSTRAINT PK_KHOA PRIMARY KEY,
        TenKhoa NVARCHAR(200) NOT NULL CONSTRAINT UQ_KHOA_TEN UNIQUE,
        HoatDong BIT NOT NULL CONSTRAINT DF_KHOA_HOATDONG DEFAULT 1
    );
IF NOT EXISTS (SELECT 1 FROM KHOA)
    INSERT INTO KHOA (MaKhoa, TenKhoa, HoatDong) VALUES (N'CNTT', N'Khoa Công nghệ thông tin', 1);
GO

IF COL_LENGTH('SINHVIEN','MaKhoa') IS NULL
BEGIN
    ALTER TABLE SINHVIEN ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE SINHVIEN SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)');
END
GO

IF COL_LENGTH('GIANGVIEN','MaKhoa') IS NULL
BEGIN
    ALTER TABLE GIANGVIEN ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE GIANGVIEN SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)');
END
GO

IF COL_LENGTH('DOTTHUCTAP','MaKhoa') IS NULL
BEGIN
    ALTER TABLE DOTTHUCTAP ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE DOTTHUCTAP SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)');
END
GO

IF COL_LENGTH('BOTIEUCHI','MaKhoa') IS NULL
BEGIN
    ALTER TABLE BOTIEUCHI ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE BOTIEUCHI SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)');
END
GO

IF COL_LENGTH('THONGBAO','MaKhoa') IS NULL
BEGIN
    ALTER TABLE THONGBAO ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE THONGBAO SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)');
END
GO

IF COL_LENGTH('TAIKHOAN','MaKhoa') IS NULL
BEGIN
    ALTER TABLE TAIKHOAN ADD MaKhoa NVARCHAR(20) NULL;
    EXEC(N'UPDATE TAIKHOAN SET MaKhoa = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa) WHERE maVaiTro = N''VT02''');
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_SV_KHOA')
    ALTER TABLE SINHVIEN ADD CONSTRAINT FK_SV_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_SINHVIEN_MAKHOA' AND object_id = OBJECT_ID('SINHVIEN'))
    CREATE INDEX IX_SINHVIEN_MAKHOA ON SINHVIEN(MaKhoa);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_GV_KHOA')
    ALTER TABLE GIANGVIEN ADD CONSTRAINT FK_GV_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_GIANGVIEN_MAKHOA' AND object_id = OBJECT_ID('GIANGVIEN'))
    CREATE INDEX IX_GIANGVIEN_MAKHOA ON GIANGVIEN(MaKhoa);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_DOT_KHOA')
    ALTER TABLE DOTTHUCTAP ADD CONSTRAINT FK_DOT_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_DOTTHUCTAP_MAKHOA' AND object_id = OBJECT_ID('DOTTHUCTAP'))
    CREATE INDEX IX_DOTTHUCTAP_MAKHOA ON DOTTHUCTAP(MaKhoa);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_BTC_KHOA')
    ALTER TABLE BOTIEUCHI ADD CONSTRAINT FK_BTC_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_BOTIEUCHI_MAKHOA' AND object_id = OBJECT_ID('BOTIEUCHI'))
    CREATE INDEX IX_BOTIEUCHI_MAKHOA ON BOTIEUCHI(MaKhoa);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_TB_KHOA')
    ALTER TABLE THONGBAO ADD CONSTRAINT FK_TB_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_THONGBAO_MAKHOA' AND object_id = OBJECT_ID('THONGBAO'))
    CREATE INDEX IX_THONGBAO_MAKHOA ON THONGBAO(MaKhoa);
GO

IF NOT EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name = 'FK_TK_KHOA')
    ALTER TABLE TAIKHOAN ADD CONSTRAINT FK_TK_KHOA FOREIGN KEY (MaKhoa) REFERENCES KHOA(MaKhoa);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_TAIKHOAN_MAKHOA' AND object_id = OBJECT_ID('TAIKHOAN'))
    CREATE INDEX IX_TAIKHOAN_MAKHOA ON TAIKHOAN(MaKhoa);
GO

IF OBJECT_ID('STORED_DOCUMENT','U') IS NOT NULL AND EXISTS (SELECT 1 FROM KHOA)
    UPDATE STORED_DOCUMENT SET ResourceId = (SELECT TOP 1 MaKhoa FROM KHOA ORDER BY MaKhoa)
    WHERE Kind = N'Template' AND ResourceId = N'GLOBAL';
GO

-- GVHuongDanTamDungMigration
IF EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = 'CK_GVHD_TRANGTHAI'
           AND parent_object_id = OBJECT_ID('GVHUONGDAN') AND definition NOT LIKE '%TamDung%')
BEGIN
    ALTER TABLE GVHUONGDAN DROP CONSTRAINT CK_GVHD_TRANGTHAI;
    ALTER TABLE GVHUONGDAN ADD CONSTRAINT CK_GVHD_TRANGTHAI
        CHECK (trangThai IN (N'DangHuongDan', N'HoanThanh', N'HuyBo', N'TamDung'));
    -- Một lần khi mở trạng thái mới: SV đã bị hủy nơi và chưa có nơi khác trong đợt đang mở,
    -- chưa chốt kết quả, thì phân công GVHD chuyển tạm dừng để trả lại chỉ tiêu cho GV.
    EXEC(N'UPDATE g SET trangThai = N''TamDung''
        FROM GVHUONGDAN g JOIN DOTTHUCTAP d ON d.maSo = g.maDot
        WHERE g.trangThai = N''DangHuongDan'' AND d.trangThai IN (N''ChuaBatDau'', N''DangDienRa'')
          AND NOT EXISTS (SELECT 1 FROM CHOTDOTTHUCTAP c WHERE c.MaDot = g.maDot AND c.TrangThai <> N''ChuaChot'')
          AND EXISTS (SELECT 1 FROM PHANBOTHUCTAP p WHERE p.maSV = g.maSV AND p.maDot = g.maDot AND p.trangThai = N''Huy'')
          AND NOT EXISTS (SELECT 1 FROM PHANBOTHUCTAP p WHERE p.maSV = g.maSV AND p.maDot = g.maDot AND p.trangThai <> N''Huy'')');
END
GO

SET NOEXEC OFF;
GO

-- CompanyAddressMigration
IF COL_LENGTH('CONGTY', 'DiaChi') IS NULL
    ALTER TABLE CONGTY ADD DiaChi NVARCHAR(500) NULL;
IF COL_LENGTH('CONGTY', 'MaSoThue') IS NULL
    ALTER TABLE CONGTY ADD MaSoThue NVARCHAR(30) NULL;
IF COL_LENGTH('DEXUATTHUCTAPTUTIM', 'MaSoThue') IS NULL
    ALTER TABLE DEXUATTHUCTAPTUTIM ADD MaSoThue NVARCHAR(30) NULL;
GO
