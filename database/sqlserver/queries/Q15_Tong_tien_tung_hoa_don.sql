-- Q15 • Tổng tiền từng hóa đơn
SET NOCOUNT ON;

SELECT
    MaHoaDon,
    dbo.fn_TongTienHoaDon(MaHoaDon) AS TongTien
FROM dbo.HOA_DON;
