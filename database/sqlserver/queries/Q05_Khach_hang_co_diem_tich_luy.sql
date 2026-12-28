-- Q05 • Khách hàng có điểm tích lũy
SET NOCOUNT ON;

SELECT
    MaKhachHang,
    HoTen,
    SoDiemHienCo
FROM dbo.KHACH_HANG
WHERE SoDiemHienCo > 0;
