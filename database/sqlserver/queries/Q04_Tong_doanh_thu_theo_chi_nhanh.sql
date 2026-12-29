-- Q04 • Tổng doanh thu theo chi nhánh
SET NOCOUNT ON;

SELECT
    c.MaChiNhanh,
    c.TenChiNhanh,
    SUM(t.SoTienThanhToan) AS DoanhThu
FROM dbo.CHI_NHANH c
JOIN dbo.HOA_DON h
    ON h.MaChiNhanh = c.MaChiNhanh
JOIN dbo.THANH_TOAN t
    ON t.MaHoaDon = h.MaHoaDon
WHERE h.TrangThai = 'HOAN_TAT'
GROUP BY c.MaChiNhanh, c.TenChiNhanh;
