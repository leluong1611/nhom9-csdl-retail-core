-- Isolated test script for Q11, Q12, Q13, Q14 and Huong's Procedures/Triggers/Transactions (SQL Server)
-- Safety guard: only runs inside a temporary database named K75_Huong_Test_*
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() NOT LIKE 'K75_Huong_Test_%'
    THROW 59000, 'SAFETY STOP: Run this script only on an isolated database named K75_Huong_Test_*.', 1;

PRINT '=== 0. ENVIRONMENT ===';
SELECT @@SERVERNAME AS ServerName,
       CAST(SERVERPROPERTY('ProductVersion') AS varchar(50)) AS SqlVersion,
       DB_NAME() AS DatabaseName,
       CONVERT(varchar(33), SYSUTCDATETIME(), 126) + 'Z' AS UtcTime;

-- === 1. INBOUND (Q11 test data + duplicate product lines + NHAP + HUY) ===
PRINT '=== 1. INBOUND & Q11 SETUP ===';
-- Confirmed PN at KH01: 2 separate lines for HH001 (40 + 60 = 100) + HH002 (50) => total 150
EXEC dbo.sp_TaoPhieuNhap 'PN_T_OK1', 'KH01', 'NV008', 'NCC01';
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_OK1', 'NV008', 'HH001', 40, 3000;
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_OK1', 'NV008', 'HH001', 60, 3100;
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_OK1', 'NV008', 'HH002', 50, 4000;
EXEC dbo.sp_XacNhanPhieuNhap 'PN_T_OK1', 'NV008';

-- Confirmed PN at KH02: HH003 (20)
EXEC dbo.sp_TaoPhieuNhap 'PN_T_OK2', 'KH02', 'NV010', 'NCC01';
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_OK2', 'NV010', 'HH003', 20, 3500;
EXEC dbo.sp_XacNhanPhieuNhap 'PN_T_OK2', 'NV010';

-- Draft PN at KH01 (must be excluded from Q11)
EXEC dbo.sp_TaoPhieuNhap 'PN_T_DRAFT', 'KH01', 'NV008', 'NCC01';
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_DRAFT', 'NV008', 'HH001', 999, 3000;

-- Cancelled PN at KH01 (must be excluded from Q11)
EXEC dbo.sp_TaoPhieuNhap 'PN_T_CANCEL', 'KH01', 'NV008', 'NCC01';
EXEC dbo.sp_ThemChiTietPhieuNhap 'PN_T_CANCEL', 'NV008', 'HH001', 888, 3000;
UPDATE dbo.PHIEU_NHAP SET TrangThai = 'HUY' WHERE MaPhieuNhap = 'PN_T_CANCEL';

-- Edge case: double-confirm must fail with 51002
BEGIN TRY
    EXEC dbo.sp_XacNhanPhieuNhap 'PN_T_OK1', 'NV008';
    PRINT 'FAIL: double-confirm PN_T_OK1 should have thrown 51002';
END TRY
BEGIN CATCH
    PRINT 'PASS PN double-confirm rejected: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- Edge case: wrong branch employee must fail with 51001
BEGIN TRY
    EXEC dbo.sp_TaoPhieuNhap 'PN_T_DENY', 'KH01', 'NV010', 'NCC01';
    PRINT 'FAIL: cross-branch access should have thrown 51001';
END TRY
BEGIN CATCH
    PRINT 'PASS PN cross-branch denied: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- === 2. OUTBOUND (Q12 test data + NHAP + HUY + insufficient stock rollback) ===
PRINT '=== 2. OUTBOUND & Q12 SETUP ===';
-- Confirmed PX at KH01: HH001 (25) + HH002 (15) => total 40
EXEC dbo.sp_TaoPhieuXuat 'PX_T_OK1', 'KH01', 'NV008', N'Xuất hỏng bao bì (test)';
EXEC dbo.sp_ThemChiTietPhieuXuat 'PX_T_OK1', 'NV008', 'HH001', 25;
EXEC dbo.sp_ThemChiTietPhieuXuat 'PX_T_OK1', 'NV008', 'HH002', 15;
EXEC dbo.sp_XacNhanPhieuXuat 'PX_T_OK1', 'NV008';

-- Draft PX at KH01 (must be excluded from Q12)
EXEC dbo.sp_TaoPhieuXuat 'PX_T_DRAFT', 'KH01', 'NV008', N'Nháp kiểm thử';
EXEC dbo.sp_ThemChiTietPhieuXuat 'PX_T_DRAFT', 'NV008', 'HH001', 10;

-- Cancelled PX at KH01 (must be excluded from Q12)
EXEC dbo.sp_TaoPhieuXuat 'PX_T_CANCEL', 'KH01', 'NV008', N'Phiếu hủy kiểm thử';
EXEC dbo.sp_ThemChiTietPhieuXuat 'PX_T_CANCEL', 'NV008', 'HH001', 20;
UPDATE dbo.PHIEU_XUAT SET TrangThai = 'HUY' WHERE MaPhieuXuat = 'PX_T_CANCEL';

-- Insufficient stock rollback test (KH01 HH001 currently has 100 - 25 = 75)
EXEC dbo.sp_TaoPhieuXuat 'PX_T_OVER', 'KH01', 'NV008', N'Xuất vượt tồn (test)';
EXEC dbo.sp_ThemChiTietPhieuXuat 'PX_T_OVER', 'NV008', 'HH001', 100;
BEGIN TRY
    EXEC dbo.sp_XacNhanPhieuXuat 'PX_T_OVER', 'NV008';
    PRINT 'FAIL: PX_T_OVER should have thrown 51005';
END TRY
BEGIN CATCH
    PRINT 'PASS PX insufficient stock rollback: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;
SELECT 'PX_T_OVER_AFTER' AS CheckTag, p.TrangThai, t.SoLuongTon
FROM dbo.PHIEU_XUAT p
JOIN dbo.TON_KHO t ON t.MaKho = p.MaKho AND t.MaHangHoa = 'HH001'
WHERE p.MaPhieuXuat = 'PX_T_OVER';

-- Whitespace-only reason test (caught by CK_PX_LYDO)
BEGIN TRY
    EXEC dbo.sp_TaoPhieuXuat 'PX_T_BLANK', 'KH01', 'NV008', N'   ';
    PRINT 'FAIL: blank reason should have failed CK_PX_LYDO';
END TRY
BEGIN CATCH
    PRINT 'PASS PX blank reason rejected: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- === 3. TRANSFERS (Q13 & Q14 test data: NHAP, DANG_CHUYEN, CHO_XU_LY short, CHO_XU_LY over, HOAN_TAT resolved, HUY) ===
PRINT '=== 3. TRANSFER, Q13 & Q14 SETUP ===';
-- 3a. NHAP (excluded from Q13)
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_DRAFT', 'NV008', 'KH01', 'KH02';
EXEC dbo.sp_ThemChiTietChuyen 'PCK_T_DRAFT', 'NV008', 'HH001', 5;

-- 3b. HUY (excluded from Q13)
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_CANCEL', 'NV008', 'KH01', 'KH02';
UPDATE dbo.PHIEU_CHUYEN_KHO SET TrangThai = 'HUY' WHERE MaPhieuChuyen = 'PCK_T_CANCEL';

-- 3c. DANG_CHUYEN (included in Q13): KH01 HH001: 75 - 10 = 65
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_INTRANS', 'NV008', 'KH01', 'KH02';
EXEC dbo.sp_ThemChiTietChuyen 'PCK_T_INTRANS', 'NV008', 'HH001', 10;
EXEC dbo.sp_XuatChuyen 'PCK_T_INTRANS', 'NV008';

-- 3d. CHO_XU_LY with SHORTAGE (included in Q13 & Q14): KH01 HH001: 65 - 10 = 55; counted 7
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_SHORT', 'NV008', 'KH01', 'KH02';
EXEC dbo.sp_ThemChiTietChuyen 'PCK_T_SHORT', 'NV008', 'HH001', 10;
EXEC dbo.sp_XuatChuyen 'PCK_T_SHORT', 'NV008';
DECLARE @lineShort bigint = (SELECT MaChiTietChuyen FROM dbo.CHI_TIET_CHUYEN_KHO WHERE MaPhieuChuyen = 'PCK_T_SHORT');
DECLARE @jsonShort nvarchar(max) = N'[{"id":' + CAST(@lineShort AS nvarchar(20)) + N',"qty":7}]';
EXEC dbo.sp_KiemDemChuyen 'PCK_T_SHORT', 'NV010', @jsonShort;

-- Verify sp_NhanChuyen blocks unresolved discrepancy (51006)
BEGIN TRY
    EXEC dbo.sp_NhanChuyen 'PCK_T_SHORT', 'NV010';
    PRINT 'FAIL: sp_NhanChuyen should block unresolved discrepancy';
END TRY
BEGIN CATCH
    PRINT 'PASS sp_NhanChuyen blocked unresolved discrepancy: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- 3e. CHO_XU_LY with OVER-DELIVERY (included in Q13 & Q14): KH01 HH001: 55 - 10 = 45; counted 12
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_OVER', 'NV008', 'KH01', 'KH02';
EXEC dbo.sp_ThemChiTietChuyen 'PCK_T_OVER', 'NV008', 'HH001', 10;
EXEC dbo.sp_XuatChuyen 'PCK_T_OVER', 'NV008';
DECLARE @lineOver bigint = (SELECT MaChiTietChuyen FROM dbo.CHI_TIET_CHUYEN_KHO WHERE MaPhieuChuyen = 'PCK_T_OVER');
DECLARE @jsonOver nvarchar(max) = N'[{"id":' + CAST(@lineOver AS nvarchar(20)) + N',"qty":12}]';
EXEC dbo.sp_KiemDemChuyen 'PCK_T_OVER', 'NV010', @jsonOver;

-- Manager VT03 tries actual=12 > sent=10 => must fail 51006
BEGIN TRY
    EXEC dbo.sp_XuLyChenhLechChuyen 'PCK_T_OVER', 'NV004', @lineOver, 12, N'Thử ghi nhận vượt thực gửi';
    PRINT 'FAIL: over-delivery actual=12 should fail 51006';
END TRY
BEGIN CATCH
    PRINT 'PASS over-delivery actual>sent rejected: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- 3f. HOAN_TAT with RESOLVED SHORTAGE (excluded from Q13, INCLUDED in Q14!): KH01 HH002: 35 - 10 = 25; counted 8; actual 8; loss 2
EXEC dbo.sp_TaoPhieuChuyen 'PCK_T_DONE', 'NV008', 'KH01', 'KH02';
EXEC dbo.sp_ThemChiTietChuyen 'PCK_T_DONE', 'NV008', 'HH002', 10;
EXEC dbo.sp_XuatChuyen 'PCK_T_DONE', 'NV008';
DECLARE @lineDone bigint = (SELECT MaChiTietChuyen FROM dbo.CHI_TIET_CHUYEN_KHO WHERE MaPhieuChuyen = 'PCK_T_DONE');
DECLARE @jsonDone nvarchar(max) = N'[{"id":' + CAST(@lineDone AS nvarchar(20)) + N',"qty":8}]';
EXEC dbo.sp_KiemDemChuyen 'PCK_T_DONE', 'NV010', @jsonDone;
EXEC dbo.sp_XuLyChenhLechChuyen 'PCK_T_DONE', 'NV004', @lineDone, 8, N'Hao hụt vận chuyển 2 sp (test)';
EXEC dbo.sp_NhanChuyen 'PCK_T_DONE', 'NV010';

-- === 4. SALES, ROLLBACK & TRIGGERS ===
PRINT '=== 4. SALES, ROLLBACK & TRIGGERS ===';
EXEC dbo.sp_TaoHoaDon 'HD_T_1', 'NV018', 'KH0001';
EXEC dbo.sp_ThemChiTietHoaDon 'HD_T_1', 'NV018', 'HH001', 3; -- 3 * 4500 = 13500

-- Invalid payment method -> error 547, full rollback
BEGIN TRY
    EXEC dbo.sp_ThanhToanHoaDon 'HD_T_1', 'NV018', 'INVALID', 13500;
    PRINT 'FAIL: INVALID payment method should fail 547';
END TRY
BEGIN CATCH
    PRINT 'PASS HD rollback on INVALID method: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;
SELECT 'HD_T_1_AFTER_ROLLBACK' AS CheckTag, h.TrangThai, t.SoLuongTon,
       (SELECT COUNT(*) FROM dbo.THANH_TOAN WHERE MaHoaDon = 'HD_T_1') AS SoThanhToan,
       (SELECT COUNT(*) FROM dbo.LICH_SU_DIEM WHERE MaHoaDon = 'HD_T_1') AS SoLichSuDiem
FROM dbo.HOA_DON h
JOIN dbo.TON_KHO t ON t.MaKho = 'KH01' AND t.MaHangHoa = 'HH001'
WHERE h.MaHoaDon = 'HD_T_1';

-- Valid payment -> trg_HoaDon_TichDiem awards FLOOR(13500/10000) = 1 point
EXEC dbo.sp_ThanhToanHoaDon 'HD_T_1', 'NV018', 'TIEN_MAT', 13500;
SELECT 'HD_T_1_AFTER_COMMIT' AS CheckTag, h.TrangThai, t.SoLuongTon, kh.SoDiemHienCo, l.SoDiemThayDoi
FROM dbo.HOA_DON h
JOIN dbo.TON_KHO t ON t.MaKho = 'KH01' AND t.MaHangHoa = 'HH001'
JOIN dbo.KHACH_HANG kh ON kh.MaKhachHang = h.MaKhachHang
JOIN dbo.LICH_SU_DIEM l ON l.MaHoaDon = h.MaHoaDon
WHERE h.MaHoaDon = 'HD_T_1';

-- Trigger blocks reopening completed invoice (51301)
BEGIN TRY
    UPDATE dbo.HOA_DON SET TrangThai = 'NHAP', ThoiGianHoanTat = NULL WHERE MaHoaDon = 'HD_T_1';
    PRINT 'FAIL: reopening completed invoice should fail 51301';
END TRY
BEGIN CATCH
    PRINT 'PASS trigger blocked reopen: err=' + CAST(ERROR_NUMBER() AS varchar(20)) + ' msg=' + ERROR_MESSAGE();
END CATCH;

-- Trigger trg_HangHoa_Audit logs price change (note: MaNhanVien is NULL)
UPDATE dbo.HANG_HOA SET GiaBan = 5000 WHERE MaHangHoa = 'HH001';
SELECT 'AUDIT_CHECK' AS CheckTag, NguonThaoTac, LoaiHanhDong, MaNhanVien, MaDoiTuong, DuLieuTruoc, DuLieuSau
FROM dbo.NHAT_KY_HE_THONG
WHERE MaDoiTuong = 'HH001';

-- === 5. EXECUTE Q11, Q12, Q13, Q14 ===
PRINT '=== 5. Q11 RESULT (expected: KH01|150, KH02|20) ===';
SELECT p.MaKho, SUM(CONVERT(bigint, d.SoLuongNhap)) AS TongNhap
FROM dbo.PHIEU_NHAP p
JOIN dbo.CHI_TIET_PHIEU_NHAP d ON d.MaPhieuNhap = p.MaPhieuNhap
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho
ORDER BY p.MaKho;

PRINT '=== 6. Q12 RESULT (expected: KH01|40) ===';
SELECT p.MaKho, SUM(CONVERT(bigint, d.SoLuongXuat)) AS TongXuat
FROM dbo.PHIEU_XUAT p
JOIN dbo.CHI_TIET_PHIEU_XUAT d ON d.MaPhieuXuat = p.MaPhieuXuat
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho
ORDER BY p.MaKho;

PRINT '=== 7. Q13 RESULT (expected: PCK_T_INTRANS, PCK_T_SHORT, PCK_T_OVER) ===';
SELECT MaPhieuChuyen, MaKhoNguon, MaKhoDich, TrangThai
FROM dbo.PHIEU_CHUYEN_KHO
WHERE TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY')
ORDER BY MaPhieuChuyen;

PRINT '=== 8. Q14 RESULT (expected: PCK_T_DONE|loss=2|DA_XU_LY, PCK_T_OVER|12|0|CHO_XU_LY, PCK_T_SHORT|7|0|CHO_XU_LY) ===';
SELECT p.MaPhieuChuyen, d.MaHangHoa, c.SoLuongKiemDem, c.SoLuongThatThoat, c.TrangThaiXuLy
FROM dbo.CHENH_LECH_CHUYEN_KHO c
JOIN dbo.CHI_TIET_CHUYEN_KHO d ON d.MaChiTietChuyen = c.MaChiTietChuyen
JOIN dbo.PHIEU_CHUYEN_KHO p ON p.MaPhieuChuyen = d.MaPhieuChuyen
ORDER BY p.MaPhieuChuyen, d.MaHangHoa;

-- === 9. STOCK RECONCILIATION CHECK (TON_KHO vs SUM(BIEN_DONG_KHO)) ===
PRINT '=== 9. STOCK RECONCILIATION (expected: 0 mismatches) ===';
SELECT COUNT(*) AS MismatchCount
FROM dbo.TON_KHO t
LEFT JOIN (
    SELECT MaKho, MaHangHoa, SUM(CONVERT(bigint, SoLuongBienDong)) AS NetMove
    FROM dbo.BIEN_DONG_KHO
    GROUP BY MaKho, MaHangHoa
) b ON b.MaKho = t.MaKho AND b.MaHangHoa = t.MaHangHoa
WHERE t.SoLuongTon <> ISNULL(b.NetMove, 0);
GO
