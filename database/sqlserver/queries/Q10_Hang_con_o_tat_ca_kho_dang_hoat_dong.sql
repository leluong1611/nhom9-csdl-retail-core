-- Q10 • Hàng còn ở tất cả kho đang hoạt động
SET NOCOUNT ON;

SELECT h.MaHangHoa
FROM dbo.HANG_HOA h
WHERE EXISTS (
    SELECT 1
    FROM dbo.KHO_HANG
    WHERE TrangThai = 1
)
AND NOT EXISTS (
    SELECT 1
    FROM dbo.KHO_HANG k
    WHERE k.TrangThai = 1
    AND NOT EXISTS (
        SELECT 1
        FROM dbo.TON_KHO t
        WHERE t.MaKho = k.MaKho
           AND t.MaHangHoa = h.MaHangHoa
           AND t.SoLuongTon > 0
    )
);
