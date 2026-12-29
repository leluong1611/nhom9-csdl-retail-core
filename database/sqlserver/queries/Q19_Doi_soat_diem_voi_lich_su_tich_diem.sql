-- Q19 • Đối soát điểm với lịch sử tích điểm
SET NOCOUNT ON;

SELECT
    k.MaKhachHang,
    k.SoDiemHienCo
FROM dbo.KHACH_HANG k
LEFT JOIN dbo.LICH_SU_DIEM l
    ON l.MaKhachHang = k.MaKhachHang
GROUP BY k.MaKhachHang, k.SoDiemHienCo
HAVING k.SoDiemHienCo <> COALESCE(SUM(CONVERT(bigint, l.SoDiemThayDoi)), 0);
