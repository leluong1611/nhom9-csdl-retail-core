-- Q06 • Hàng có giá cao hơn trung bình danh mục
SET NOCOUNT ON;

SELECT
    h.MaHangHoa,
    h.GiaBan
FROM dbo.HANG_HOA h
WHERE h.GiaBan > (
    SELECT AVG(x.GiaBan)
    FROM dbo.HANG_HOA x
    WHERE x.MaDanhMuc = h.MaDanhMuc
);
