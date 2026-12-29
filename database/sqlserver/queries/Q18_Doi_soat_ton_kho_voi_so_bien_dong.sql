-- Q18 • Đối soát tồn kho với sổ biến động
SET NOCOUNT ON;

SELECT
    t.MaKho,
    t.MaHangHoa,
    t.SoLuongTon,
    COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0) AS SoLuongSoCai
FROM dbo.TON_KHO t
LEFT JOIN dbo.BIEN_DONG_KHO b
    ON b.MaKho = t.MaKho
   AND b.MaHangHoa = t.MaHangHoa
GROUP BY t.MaKho, t.MaHangHoa, t.SoLuongTon
HAVING t.SoLuongTon <> COALESCE(SUM(CONVERT(bigint, b.SoLuongBienDong)), 0);
