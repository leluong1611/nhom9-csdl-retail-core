-- Q12 • Tổng số lượng xuất theo kho
SET NOCOUNT ON;

SELECT
    p.MaKho,
    SUM(CONVERT(bigint, d.SoLuongXuat)) AS TongXuat
FROM dbo.PHIEU_XUAT p
JOIN dbo.CHI_TIET_PHIEU_XUAT d
    ON d.MaPhieuXuat = p.MaPhieuXuat
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho;
