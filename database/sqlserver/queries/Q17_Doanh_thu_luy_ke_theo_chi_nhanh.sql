-- Q17 • Doanh thu lũy kế theo chi nhánh
SET NOCOUNT ON;

SELECT
    MaChiNhanh,
    Ngay,
    DoanhThu,
    SUM(DoanhThu) OVER (
        PARTITION BY MaChiNhanh
        ORDER BY Ngay
        ROWS UNBOUNDED PRECEDING
    ) AS LuyKe
FROM dbo.vw_DoanhThuNgay;
