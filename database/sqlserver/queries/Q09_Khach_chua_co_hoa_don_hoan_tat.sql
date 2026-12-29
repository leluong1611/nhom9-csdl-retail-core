-- Q09 • Khách chưa có hóa đơn hoàn tất
SET NOCOUNT ON;

SELECT
    k.MaKhachHang,
    k.HoTen
FROM dbo.KHACH_HANG k
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.HOA_DON h
    WHERE h.MaKhachHang = k.MaKhachHang
       AND h.TrangThai = 'HOAN_TAT'
);
