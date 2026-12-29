-- Reproducible synthetic Perf dataset setup for Q18 & IX_PCK_DICH_STATUS / IX_PN_KHO_TIME benchmarks
-- Safety guard: runs ONLY on an isolated database named MultiBranchRetailCore_Perf_*
-- Prerequisites: apply 001_foundation, 002_seed_master_data, 003..008, 021_loyalty_normalization BEFORE running this script.
-- Do NOT apply 009_indexes.sql before capturing BEFORE benchmark measurements.
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() NOT LIKE 'MultiBranchRetailCore_Perf_%'
    THROW 59100, 'SAFETY STOP: Run only on an isolated database named MultiBranchRetailCore_Perf_*.', 1;

IF EXISTS (SELECT 1 FROM dbo.HOA_DON) OR EXISTS (SELECT 1 FROM dbo.PHIEU_CHUYEN_KHO) OR EXISTS (SELECT 1 FROM dbo.PHIEU_NHAP)
    THROW 59101, 'SAFETY STOP: Target Perf database must have empty HOA_DON, PHIEU_CHUYEN_KHO, PHIEU_NHAP.', 1;

BEGIN TRY
BEGIN TRANSACTION;

-- Helper tally: 1..10000
;WITH n1(x) AS (SELECT 1 FROM (VALUES (1),(1),(1),(1),(1),(1),(1),(1),(1),(1)) v(x)),
      n2(x) AS (SELECT 1 FROM n1 a CROSS JOIN n1 b),
      n4(x) AS (SELECT 1 FROM n2 a CROSS JOIN n2 b),
      t(n)  AS (SELECT TOP (10000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM n4)
SELECT n INTO #Nums FROM t;
CREATE UNIQUE CLUSTERED INDEX IX_Nums ON #Nums(n);

-- 1. Opening inbound (5 confirmed receipts x 100 products = 500 CHI_TIET_PHIEU_NHAP = 500 BIEN_DONG_KHO 'NHAP_KHO')
INSERT INTO dbo.PHIEU_NHAP (MaPhieuNhap, MaKho, MaNhaCungCap, MaNhanVien, ThoiGianLap, ThoiGianXacNhan, TrangThai)
VALUES
  ('PN_OPEN_01', 'KH01', 'NCC01', 'NV008', '2025-12-20T08:00:00+07:00', '2025-12-20T09:00:00+07:00', 'XAC_NHAN'),
  ('PN_OPEN_02', 'KH02', 'NCC02', 'NV010', '2025-12-20T08:00:00+07:00', '2025-12-20T09:00:00+07:00', 'XAC_NHAN'),
  ('PN_OPEN_03', 'KH03', 'NCC03', 'NV012', '2025-12-20T08:00:00+07:00', '2025-12-20T09:00:00+07:00', 'XAC_NHAN'),
  ('PN_OPEN_04', 'KH04', 'NCC04', 'NV014', '2025-12-20T08:00:00+07:00', '2025-12-20T09:00:00+07:00', 'XAC_NHAN'),
  ('PN_OPEN_05', 'KH05', 'NCC05', 'NV016', '2025-12-20T08:00:00+07:00', '2025-12-20T09:00:00+07:00', 'XAC_NHAN');

INSERT INTO dbo.CHI_TIET_PHIEU_NHAP (MaPhieuNhap, MaHangHoa, SoLuongNhap, GiaNhap)
SELECT
    CONCAT('PN_OPEN_0', RIGHT(k.MaKho, 1)),
    h.MaHangHoa,
    1000,
    CONVERT(decimal(18,0), CASE WHEN h.GiaBan > 1000 THEN h.GiaBan - 1000 ELSE h.GiaBan END)
FROM dbo.KHO_HANG k
CROSS JOIN dbo.HANG_HOA h;

INSERT INTO dbo.BIEN_DONG_KHO (MaKho, MaHangHoa, LoaiBienDong, SoLuongBienDong, ThoiGianBienDong, MaChiTietNhap)
SELECT
    p.MaKho,
    d.MaHangHoa,
    'NHAP_KHO',
    d.SoLuongNhap,
    p.ThoiGianXacNhan,
    d.MaChiTietNhap
FROM dbo.CHI_TIET_PHIEU_NHAP d
JOIN dbo.PHIEU_NHAP p ON p.MaPhieuNhap = d.MaPhieuNhap;

-- 2. 10,000 completed sales invoices across CN01..CN05 spanning 2026-01-01..2026-12-20
INSERT INTO dbo.HOA_DON (MaHoaDon, MaChiNhanh, MaNhanVien, MaKhachHang, ThoiGianLap, ThoiGianHoanTat, TrangThai)
SELECT
    CONCAT('HD_P', RIGHT('00000' + CAST(n AS varchar(10)), 5)),
    CONCAT('CN0', ((n - 1) % 5) + 1),
    CASE ((n - 1) % 5) + 1
        WHEN 1 THEN 'NV018'
        WHEN 2 THEN 'NV019'
        WHEN 3 THEN 'NV020'
        WHEN 4 THEN 'NV021'
        ELSE 'NV022'
    END,
    CASE WHEN n % 10 = 0 THEN NULL ELSE CONCAT('KH', RIGHT('0000' + CAST(((n - 1) % 500) + 1 AS varchar(10)), 4)) END,
    DATEADD(MINUTE, (n % 600), DATEADD(DAY, (n - 1) % 350, CAST('2026-01-01T08:00:00+07:00' AS datetimeoffset))),
    DATEADD(MINUTE, (n % 600) + 5, DATEADD(DAY, (n - 1) % 350, CAST('2026-01-01T08:00:00+07:00' AS datetimeoffset))),
    'HOAN_TAT'
FROM #Nums;

-- 100,000 invoice detail lines (10 distinct products per invoice, 1..3 qty cycling -> balanced deterministic sales)
;WITH lines AS (SELECT n AS k FROM #Nums WHERE n <= 10)
INSERT INTO dbo.CHI_TIET_HOA_DON (MaHoaDon, MaHangHoa, SoLuongBan, DonGiaBan)
SELECT
    CONCAT('HD_P', RIGHT('00000' + CAST(t.n AS varchar(10)), 5)),
    h.MaHangHoa,
    1,
    h.GiaBan
FROM #Nums t
CROSS JOIN lines l
JOIN dbo.HANG_HOA h
    ON h.MaHangHoa = CONCAT('HH', RIGHT('000' + CAST(((((t.n - 1) / 5) * 10 + l.k - 1) % 100) + 1 AS varchar(10)), 3));

-- 10,000 payments matching exact invoice totals
INSERT INTO dbo.THANH_TOAN (MaHoaDon, PhuongThucThanhToan, SoTienThanhToan, ThoiGianThanhToan)
SELECT
    h.MaHoaDon,
    CASE WHEN CAST(SUBSTRING(h.MaHoaDon, 5, 5) AS int) % 2 = 0 THEN 'CHUYEN_KHOAN' ELSE 'TIEN_MAT' END,
    SUM(CONVERT(decimal(18,0), d.SoLuongBan) * d.DonGiaBan),
    h.ThoiGianHoanTat
FROM dbo.HOA_DON h
JOIN dbo.CHI_TIET_HOA_DON d ON d.MaHoaDon = h.MaHoaDon
GROUP BY h.MaHoaDon, h.ThoiGianHoanTat;

-- 100,000 sales stock movements ('XUAT_BAN') => total BIEN_DONG_KHO = 100,500 EXACTLY
INSERT INTO dbo.BIEN_DONG_KHO (MaKho, MaHangHoa, LoaiBienDong, SoLuongBienDong, ThoiGianBienDong, MaChiTietHoaDon)
SELECT
    k.MaKho,
    d.MaHangHoa,
    'XUAT_BAN',
    -d.SoLuongBan,
    h.ThoiGianHoanTat,
    d.MaChiTietHoaDon
FROM dbo.CHI_TIET_HOA_DON d
JOIN dbo.HOA_DON h ON h.MaHoaDon = d.MaHoaDon
JOIN dbo.KHO_HANG k ON k.MaChiNhanh = h.MaChiNhanh;

-- Synchronize TON_KHO from BIEN_DONG_KHO (keeps opening stock = 0 assumption exact for Q18)
UPDATE t
SET t.SoLuongTon = ISNULL(b.NetQty, 0)
FROM dbo.TON_KHO t
LEFT JOIN (
    SELECT MaKho, MaHangHoa, SUM(CONVERT(bigint, SoLuongBienDong)) AS NetQty
    FROM dbo.BIEN_DONG_KHO
    GROUP BY MaKho, MaHangHoa
) b ON b.MaKho = t.MaKho AND b.MaHangHoa = t.MaHangHoa;

-- 3. Additional 9,995 PHIEU_NHAP headers (total 10,000 PHIEU_NHAP rows) for IX_PN_KHO_TIME benchmark
--    Does NOT alter BIEN_DONG_KHO (stays 100,500 exact).
INSERT INTO dbo.PHIEU_NHAP (MaPhieuNhap, MaKho, MaNhaCungCap, MaNhanVien, ThoiGianLap, ThoiGianXacNhan, TrangThai)
SELECT
    CONCAT('PN_B', RIGHT('00000' + CAST(n AS varchar(10)), 5)),
    CONCAT('KH0', ((n - 1) % 5) + 1),
    CONCAT('NCC', RIGHT('00' + CAST(((n - 1) % 15) + 1 AS varchar(10)), 2)),
    CASE ((n - 1) % 5) + 1
        WHEN 1 THEN 'NV008'
        WHEN 2 THEN 'NV010'
        WHEN 3 THEN 'NV012'
        WHEN 4 THEN 'NV014'
        ELSE 'NV016'
    END,
    DATEADD(DAY, (n - 1) % 1085, CAST('2024-01-01T08:00:00+07:00' AS datetimeoffset)),
    CASE
        WHEN n <= 8995 THEN DATEADD(HOUR, 2, DATEADD(DAY, (n - 1) % 1085, CAST('2024-01-01T08:00:00+07:00' AS datetimeoffset)))
        ELSE NULL
    END,
    CASE
        WHEN n <= 8995 THEN 'XAC_NHAN'
        WHEN n <= 9595 THEN 'NHAP'
        ELSE 'HUY'
    END
FROM #Nums
WHERE n <= 9995;

-- 4. 10,000 PHIEU_CHUYEN_KHO rows for IX_PCK_DICH_STATUS benchmark
--    HOAN_TAT: 9,000 (90%), NHAP: 400 (4%), HUY: 300 (3%), DANG_CHUYEN: 200 (2%), CHO_XU_LY: 100 (1%)
--    Does NOT alter BIEN_DONG_KHO (stays 100,500 exact).
INSERT INTO dbo.PHIEU_CHUYEN_KHO (MaPhieuChuyen, MaKhoNguon, MaKhoDich, MaNVLap, MaNVXuat, MaNVNhan, ThoiGianLap, ThoiGianXuat, ThoiGianNhan, TrangThai)
SELECT
    CONCAT('PCK_B', RIGHT('00000' + CAST(n AS varchar(10)), 5)),
    CONCAT('KH0', ((n - 1) % 5) + 1),
    CONCAT('KH0', (((n - 1) + 1 + ((n - 1) / 5) % 4) % 5) + 1),
    CASE ((n - 1) % 5) + 1
        WHEN 1 THEN 'NV008' WHEN 2 THEN 'NV010' WHEN 3 THEN 'NV012' WHEN 4 THEN 'NV014' ELSE 'NV016'
    END,
    CASE WHEN n <= 9300 THEN
        CASE ((n - 1) % 5) + 1
            WHEN 1 THEN 'NV008' WHEN 2 THEN 'NV010' WHEN 3 THEN 'NV012' WHEN 4 THEN 'NV014' ELSE 'NV016'
        END
    ELSE NULL END,
    CASE WHEN n <= 9000 THEN
        CASE (((n - 1) + 1 + ((n - 1) / 5) % 4) % 5) + 1
            WHEN 1 THEN 'NV008' WHEN 2 THEN 'NV010' WHEN 3 THEN 'NV012' WHEN 4 THEN 'NV014' ELSE 'NV016'
        END
    ELSE NULL END,
    DATEADD(DAY, (n - 1) % 1080, CAST('2024-01-01T08:00:00+07:00' AS datetimeoffset)),
    CASE WHEN n <= 9300 THEN DATEADD(HOUR, 1, DATEADD(DAY, (n - 1) % 1080, CAST('2024-01-01T08:00:00+07:00' AS datetimeoffset))) ELSE NULL END,
    CASE WHEN n <= 9000 THEN DATEADD(HOUR, 5, DATEADD(DAY, (n - 1) % 1080, CAST('2024-01-01T08:00:00+07:00' AS datetimeoffset))) ELSE NULL END,
    CASE
        WHEN n <= 9000 THEN 'HOAN_TAT'
        WHEN n <= 9200 THEN 'DANG_CHUYEN'
        WHEN n <= 9300 THEN 'CHO_XU_LY'
        WHEN n <= 9700 THEN 'NHAP'
        ELSE 'HUY'
    END
FROM #Nums;

DROP TABLE #Nums;

COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

UPDATE STATISTICS dbo.HOA_DON WITH FULLSCAN;
UPDATE STATISTICS dbo.CHI_TIET_HOA_DON WITH FULLSCAN;
UPDATE STATISTICS dbo.BIEN_DONG_KHO WITH FULLSCAN;
UPDATE STATISTICS dbo.TON_KHO WITH FULLSCAN;
UPDATE STATISTICS dbo.PHIEU_NHAP WITH FULLSCAN;
UPDATE STATISTICS dbo.PHIEU_CHUYEN_KHO WITH FULLSCAN;

SELECT 'HOA_DON' AS TableName, COUNT(*) AS RowCnt FROM dbo.HOA_DON UNION ALL
SELECT 'CHI_TIET_HOA_DON', COUNT(*) FROM dbo.CHI_TIET_HOA_DON UNION ALL
SELECT 'THANH_TOAN', COUNT(*) FROM dbo.THANH_TOAN UNION ALL
SELECT 'BIEN_DONG_KHO', COUNT(*) FROM dbo.BIEN_DONG_KHO UNION ALL
SELECT 'TON_KHO', COUNT(*) FROM dbo.TON_KHO UNION ALL
SELECT 'PHIEU_NHAP', COUNT(*) FROM dbo.PHIEU_NHAP UNION ALL
SELECT 'PHIEU_CHUYEN_KHO', COUNT(*) FROM dbo.PHIEU_CHUYEN_KHO;
GO
