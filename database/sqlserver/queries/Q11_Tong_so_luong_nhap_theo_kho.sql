-- Q11 • Tổng số lượng nhập theo kho
SET NOCOUNT ON;

SELECT
    p.MaKho,
    SUM(CONVERT(bigint, d.SoLuongNhap)) AS TongNhap
FROM dbo.PHIEU_NHAP p
JOIN dbo.CHI_TIET_PHIEU_NHAP d
    ON d.MaPhieuNhap = p.MaPhieuNhap
WHERE p.TrangThai = 'XAC_NHAN'
GROUP BY p.MaKho;
