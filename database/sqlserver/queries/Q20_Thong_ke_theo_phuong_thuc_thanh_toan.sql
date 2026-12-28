-- Q20 • Thống kê theo phương thức thanh toán
SET NOCOUNT ON;

SELECT
    t.PhuongThucThanhToan,
    COUNT_BIG(*) AS SoGiaoDich,
    SUM(t.SoTienThanhToan) AS TongTien
FROM dbo.THANH_TOAN t
JOIN dbo.HOA_DON h
    ON h.MaHoaDon = t.MaHoaDon
WHERE h.TrangThai = 'HOAN_TAT'
GROUP BY t.PhuongThucThanhToan;
