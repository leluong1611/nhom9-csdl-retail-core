-- Q07 • Cây danh mục hàng hóa
SET NOCOUNT ON;

;WITH Tree AS (
    SELECT
        MaDanhMuc,
        TenDanhMuc,
        MaDanhMucCha,
        0 AS Cap,
        CAST('/' + MaDanhMuc + '/' AS varchar(max)) AS DuongDan
    FROM dbo.DANH_MUC
    WHERE MaDanhMucCha IS NULL

    UNION ALL

    SELECT
        d.MaDanhMuc,
        d.TenDanhMuc,
        d.MaDanhMucCha,
        t.Cap + 1,
        CAST(t.DuongDan + d.MaDanhMuc + '/' AS varchar(max))
    FROM dbo.DANH_MUC d
    JOIN Tree t
        ON d.MaDanhMucCha = t.MaDanhMuc
    WHERE CHARINDEX('/' + d.MaDanhMuc + '/', t.DuongDan) = 0
)
SELECT *
FROM Tree
OPTION (MAXRECURSION 100);
