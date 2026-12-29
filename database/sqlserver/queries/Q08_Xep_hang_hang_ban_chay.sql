-- Q08 • Xếp hạng hàng bán chạy
SET NOCOUNT ON;

SELECT
    d.MaHangHoa,
    SUM(CONVERT(bigint, d.SoLuongBan)) AS SoLuong,
    DENSE_RANK() OVER (
        ORDER BY SUM(CONVERT(bigint, d.SoLuongBan)) DESC
    ) AS Hang
FROM dbo.CHI_TIET_HOA_DON d
JOIN dbo.HOA_DON h
    ON h.MaHoaDon = d.MaHoaDon
WHERE h.TrangThai = 'HOAN_TAT'
GROUP BY d.MaHangHoa;
