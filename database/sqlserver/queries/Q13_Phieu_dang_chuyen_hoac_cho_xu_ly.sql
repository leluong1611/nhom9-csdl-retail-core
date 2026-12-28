-- Q13 • Phiếu đang chuyển hoặc chờ xử lý
SET NOCOUNT ON;

SELECT
    MaPhieuChuyen,
    MaKhoNguon,
    MaKhoDich,
    TrangThai
FROM dbo.PHIEU_CHUYEN_KHO
WHERE TrangThai IN ('DANG_CHUYEN', 'CHO_XU_LY');
