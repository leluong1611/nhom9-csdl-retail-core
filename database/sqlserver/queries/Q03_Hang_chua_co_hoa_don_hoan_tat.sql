-- Q03 • Hàng chưa có hóa đơn hoàn tất
SET NOCOUNT ON;

SELECT
    h.MaHangHoa,
    h.TenHangHoa
FROM dbo.HANG_HOA h
LEFT JOIN dbo.CHI_TIET_HOA_DON d
    ON d.MaHangHoa = h.MaHangHoa
LEFT JOIN dbo.HOA_DON a
    ON a.MaHoaDon = d.MaHoaDon
   AND a.TrangThai = 'HOAN_TAT'
GROUP BY h.MaHangHoa, h.TenHangHoa
HAVING COUNT(a.MaHoaDon) = 0;
