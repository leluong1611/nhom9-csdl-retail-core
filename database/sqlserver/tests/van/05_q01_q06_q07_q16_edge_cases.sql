/*
  05_q01_q06_q07_q16_edge_cases.sql
  Kiem thu truong hop bien (edge cases) cho Q01, Q06, Q07, Q16 tren DB thu nghiem co lap.
  An toan: chi cho phep chay tren DB co ten bat dau bang RetailCore021_VanTest.
  Temporal fixtures commit separately and are cleaned up in a transaction.
*/
SET NOCOUNT ON;
IF @@TRANCOUNT <> 0 OR (@@OPTIONS & 2) = 2
    THROW 54090, 'Run in a new autocommit session.', 1;
SET XACT_ABORT ON;

IF DB_NAME() NOT LIKE N'RetailCore021[_]VanTest%'
BEGIN
    THROW 54000, 'Refusing to run outside isolated DB RetailCore021_VanTest*.', 1;
END;

DECLARE @Results TABLE (
    Seq int IDENTITY(1,1) PRIMARY KEY,
    QueryCode varchar(10),
    CaseId varchar(20),
    Scenario nvarchar(160),
    Expected nvarchar(100),
    Actual nvarchar(160),
    Status varchar(10)
);

-- ============================================================
-- Q01: dbo.vw_TonKho (INNER JOIN TON_KHO, KHO_HANG, HANG_HOA)
-- ============================================================

-- Q01-EC1: Hang hoa moi khong co dong TON_KHO -> bi mat khoi vw_TonKho (do INNER JOIN)
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES ('HH_Q01_EC1', N'Hang khong co ton kho', 'DM02', N'Cai', 10000, 'KHONG_HSD', 1);

    DECLARE @c1 int = (SELECT COUNT(*) FROM dbo.vw_TonKho WHERE MaHangHoa = 'HH_Q01_EC1');
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC1', N'HANG_HOA moi khong co dong TON_KHO', N'rows=0 (INNER JOIN bo sot)',
            N'rows=' + CAST(@c1 AS nvarchar(10)), CASE WHEN @c1 = 0 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC1', N'HANG_HOA moi khong co dong TON_KHO', N'rows=0', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q01-EC2: Hang TrangThai = 0 van co TON_KHO -> van hien trong vw_TonKho
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.HANG_HOA SET TrangThai = 0 WHERE MaHangHoa = 'HH001';
    DECLARE @c2 int = (SELECT COUNT(*) FROM dbo.vw_TonKho WHERE MaHangHoa = 'HH001');
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC2', N'HANG_HOA TrangThai=0 van xuat hien trong vw_TonKho', N'rows=5 (khong loc TrangThai)',
            N'rows=' + CAST(@c2 AS nvarchar(10)), CASE WHEN @c2 = 5 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC2', N'HANG_HOA TrangThai=0', N'rows=5', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q01-EC3: Kho TrangThai = 0 van co TON_KHO -> van hien trong vw_TonKho
BEGIN TRY
    BEGIN TRAN;
    UPDATE dbo.KHO_HANG SET TrangThai = 0 WHERE MaKho = 'KH01';
    DECLARE @c3 int = (SELECT COUNT(*) FROM dbo.vw_TonKho WHERE MaKho = 'KH01');
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC3', N'KHO_HANG TrangThai=0 van xuat hien trong vw_TonKho', N'rows=100 (khong loc TrangThai kho)',
            N'rows=' + CAST(@c3 AS nvarchar(10)), CASE WHEN @c3 = 100 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q01', 'Q01-EC3', N'KHO_HANG TrangThai=0', N'rows=100', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- ============================================================
-- Q06: Hang co gia cao hon trung binh danh muc (strict >)
-- ============================================================

-- Q06-EC1: Danh muc chi co 1 mat hang -> GiaBan = AVG -> 0 dong
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('DM_Q06_1', N'DM 1 hang', NULL);
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES ('HH_Q06_1', N'Hang duy nhat', 'DM_Q06_1', N'Cai', 15000, 'KHONG_HSD', 1);

    DECLARE @q6_1 int = (
        SELECT COUNT(*) FROM dbo.HANG_HOA h
        WHERE h.MaDanhMuc = 'DM_Q06_1'
          AND h.GiaBan > (SELECT AVG(x.GiaBan) FROM dbo.HANG_HOA x WHERE x.MaDanhMuc = h.MaDanhMuc)
    );
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC1', N'Danh muc chi co 1 mat hang (GiaBan = AVG)', N'rows=0 (dau > chat)',
            N'rows=' + CAST(@q6_1 AS nvarchar(10)), CASE WHEN @q6_1 = 0 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC1', N'Danh muc 1 mat hang', N'rows=0', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q06-EC2: Hai mat hang cung gia trong danh muc -> 0 dong
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('DM_Q06_2', N'DM dong gia', NULL);
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES ('HH_Q06_2A', N'Hang A', 'DM_Q06_2', N'Cai', 10000, 'KHONG_HSD', 1),
           ('HH_Q06_2B', N'Hang B', 'DM_Q06_2', N'Cai', 10000, 'KHONG_HSD', 1);

    DECLARE @q6_2 int = (
        SELECT COUNT(*) FROM dbo.HANG_HOA h
        WHERE h.MaDanhMuc = 'DM_Q06_2'
          AND h.GiaBan > (SELECT AVG(x.GiaBan) FROM dbo.HANG_HOA x WHERE x.MaDanhMuc = h.MaDanhMuc)
    );
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC2', N'Hai mat hang bang gia (khong vuot AVG)', N'rows=0',
            N'rows=' + CAST(@q6_2 AS nvarchar(10)), CASE WHEN @q6_2 = 0 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC2', N'Hai mat hang bang gia', N'rows=0', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q06-EC3: AVG(decimal(18,0)) tra decimal(38,6), khong cat cut so nguyen
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('DM_Q06_3', N'DM AVG le', NULL);
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES ('HH_Q06_3A', N'Hang A', 'DM_Q06_3', N'Cai', 1, 'KHONG_HSD', 1),
           ('HH_Q06_3B', N'Hang B', 'DM_Q06_3', N'Cai', 2, 'KHONG_HSD', 1),
           ('HH_Q06_3C', N'Hang C', 'DM_Q06_3', N'Cai', 2, 'KHONG_HSD', 1);
    DECLARE @avgType sql_variant = (SELECT SQL_VARIANT_PROPERTY(AVG(GiaBan), 'BaseType') FROM dbo.HANG_HOA WHERE MaDanhMuc = 'DM_Q06_3');
    DECLARE @avgVal decimal(38,6) = (SELECT AVG(GiaBan) FROM dbo.HANG_HOA WHERE MaDanhMuc = 'DM_Q06_3');
    DECLARE @avgScale int = CAST((SELECT SQL_VARIANT_PROPERTY(AVG(GiaBan), 'Scale') FROM dbo.HANG_HOA WHERE MaDanhMuc = 'DM_Q06_3') AS int);

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC3', N'Kieu tra ve AVG(GiaBan) voi decimal(18,0)', N'decimal scale=6 (cat cut o so le thu 6: 1.666666)',
            CAST(@avgType AS nvarchar(20)) + N' scale=' + CAST(@avgScale AS nvarchar(10)) + N' val=' + CAST(@avgVal AS nvarchar(20)),
            CASE WHEN CAST(@avgType AS nvarchar(20)) = N'decimal' AND @avgScale = 6 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC3', N'Kieu AVG(GiaBan)', N'decimal scale=6', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q06-EC4: Danh muc rong (DM01, DM05, DM08) -> 0 dong, khong loi
BEGIN TRY
    DECLARE @q6_4 int = (
        SELECT COUNT(*) FROM dbo.HANG_HOA h
        WHERE h.MaDanhMuc IN ('DM01', 'DM05', 'DM08')
          AND h.GiaBan > (SELECT AVG(x.GiaBan) FROM dbo.HANG_HOA x WHERE x.MaDanhMuc = h.MaDanhMuc)
    );
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC4', N'Danh muc cha khong co hang hoa (DM01/DM05/DM08)', N'rows=0 (khong loi)',
            N'rows=' + CAST(@q6_4 AS nvarchar(10)), CASE WHEN @q6_4 = 0 THEN 'PASS' ELSE 'FAIL' END);
END TRY
BEGIN CATCH
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC4', N'Danh muc rong', N'rows=0', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q06-EC5: Hang TrangThai=0 van tham gia mau so AVG va co the xuat hien trong ket qua
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('DM_Q06_5', N'DM active/inactive', NULL);
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES ('HH_Q06_5A', N'Hang ngung ban gia cao', 'DM_Q06_5', N'Cai', 90000, 'KHONG_HSD', 0),
           ('HH_Q06_5B', N'Hang dang ban gia thap', 'DM_Q06_5', N'Cai', 10000, 'KHONG_HSD', 1);

    DECLARE @q6_5 nvarchar(40) = (
        SELECT h.MaHangHoa FROM dbo.HANG_HOA h
        WHERE h.MaDanhMuc = 'DM_Q06_5'
          AND h.GiaBan > (SELECT AVG(x.GiaBan) FROM dbo.HANG_HOA x WHERE x.MaDanhMuc = h.MaDanhMuc)
    );
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC5', N'Hang TrangThai=0 van tinh vao AVG va ket qua Q06', N'HH_Q06_5A (khong loc TrangThai)',
            ISNULL(@q6_5, N'NULL'), CASE WHEN @q6_5 = N'HH_Q06_5A' THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q06', 'Q06-EC5', N'Hang TrangThai=0', N'HH_Q06_5A', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- ============================================================
-- Q07: Cay danh muc de quy (neo MaDanhMucCha IS NULL, MAXRECURSION 100)
-- ============================================================

-- Q07-EC1: Chu trinh tach roi 2 cap CYC1 <-> CYC2 bi Q07 bo sot hoan toan
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_CYC1', N'Cyc 1', NULL);
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_CYC2', N'Cyc 2', 'Q07_CYC1');
    UPDATE dbo.DANH_MUC SET MaDanhMucCha = 'Q07_CYC2' WHERE MaDanhMuc = 'Q07_CYC1';

    DECLARE @q7_1 int;
    ;WITH Tree AS (
        SELECT MaDanhMuc, MaDanhMucCha, 0 AS Cap, CAST('/' + MaDanhMuc + '/' AS varchar(max)) AS DuongDan
        FROM dbo.DANH_MUC WHERE MaDanhMucCha IS NULL
        UNION ALL
        SELECT d.MaDanhMuc, d.MaDanhMucCha, t.Cap + 1, CAST(t.DuongDan + d.MaDanhMuc + '/' AS varchar(max))
        FROM dbo.DANH_MUC d JOIN Tree t ON d.MaDanhMucCha = t.MaDanhMuc
        WHERE CHARINDEX('/' + d.MaDanhMuc + '/', t.DuongDan) = 0
    )
    SELECT @q7_1 = COUNT(*) FROM Tree WHERE MaDanhMuc IN ('Q07_CYC1', 'Q07_CYC2') OPTION (MAXRECURSION 100);

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC1', N'Chu trinh tach roi CYC1<->CYC2 trong Q07', N'visible=0 (bi bo sot vi khong co goc NULL)',
            N'visible=' + CAST(@q7_1 AS nvarchar(10)), CASE WHEN @q7_1 = 0 THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC1', N'Chu trinh tach roi', N'visible=0', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q07-EC2: Nhanh sau 3 cap (Cap 0..3)
BEGIN TRY
    BEGIN TRAN;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_L0', N'L0', NULL);
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_L1', N'L1', 'Q07_L0');
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_L2', N'L2', 'Q07_L1');
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES ('Q07_L3', N'L3', 'Q07_L2');

    DECLARE @q7_cap int, @q7_path varchar(max);
    ;WITH Tree AS (
        SELECT MaDanhMuc, MaDanhMucCha, 0 AS Cap, CAST('/' + MaDanhMuc + '/' AS varchar(max)) AS DuongDan
        FROM dbo.DANH_MUC WHERE MaDanhMucCha IS NULL
        UNION ALL
        SELECT d.MaDanhMuc, d.MaDanhMucCha, t.Cap + 1, CAST(t.DuongDan + d.MaDanhMuc + '/' AS varchar(max))
        FROM dbo.DANH_MUC d JOIN Tree t ON d.MaDanhMucCha = t.MaDanhMuc
        WHERE CHARINDEX('/' + d.MaDanhMuc + '/', t.DuongDan) = 0
    )
    SELECT @q7_cap = Cap, @q7_path = DuongDan FROM Tree WHERE MaDanhMuc = 'Q07_L3' OPTION (MAXRECURSION 100);

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC2', N'Nhanh sau 3 cap (L0->L1->L2->L3)', N'Cap=3, /Q07_L0/Q07_L1/Q07_L2/Q07_L3/',
            N'Cap=' + CAST(@q7_cap AS nvarchar(10)) + N', ' + CAST(@q7_path AS nvarchar(120)),
            CASE WHEN @q7_cap = 3 AND @q7_path = '/Q07_L0/Q07_L1/Q07_L2/Q07_L3/' THEN 'PASS' ELSE 'FAIL' END);
    ROLLBACK;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC2', N'Nhanh sau 3 cap', N'Cap=3', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Q07-EC3: Cay sau 101 cap -> Q07 nem Msg 530 do OPTION (MAXRECURSION 100)
BEGIN TRY
    BEGIN TRAN;
    DECLARE @i int = 0;
    WHILE @i <= 101
    BEGIN
        DECLARE @id varchar(32) = 'D_' + RIGHT('000' + CAST(@i AS varchar(10)), 3);
        DECLARE @pid varchar(32) = CASE WHEN @i = 0 THEN NULL ELSE 'D_' + RIGHT('000' + CAST(@i - 1 AS varchar(10)), 3) END;
        INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc, MaDanhMucCha) VALUES (@id, N'Level ' + CAST(@i AS nvarchar(10)), @pid);
        SET @i += 1;
    END;

    DECLARE @q7_deep int;
    ;WITH Tree AS (
        SELECT MaDanhMuc, MaDanhMucCha, 0 AS Cap, CAST('/' + MaDanhMuc + '/' AS varchar(max)) AS DuongDan
        FROM dbo.DANH_MUC WHERE MaDanhMucCha IS NULL
        UNION ALL
        SELECT d.MaDanhMuc, d.MaDanhMucCha, t.Cap + 1, CAST(t.DuongDan + d.MaDanhMuc + '/' AS varchar(max))
        FROM dbo.DANH_MUC d JOIN Tree t ON d.MaDanhMucCha = t.MaDanhMuc
        WHERE CHARINDEX('/' + d.MaDanhMuc + '/', t.DuongDan) = 0
    )
    SELECT @q7_deep = COUNT(*) FROM Tree OPTION (MAXRECURSION 100);

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC3', N'Cay sau 101 cap vuot MAXRECURSION 100', N'Error 530', N'rows=' + CAST(@q7_deep AS nvarchar(10)), 'FAIL');
    ROLLBACK;
END TRY
BEGIN CATCH
    DECLARE @e7 int = ERROR_NUMBER();
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q07', 'Q07-EC3', N'Cay sau 101 cap vuot MAXRECURSION 100', N'Error 530',
            N'Error ' + CAST(@e7 AS nvarchar(10)), CASE WHEN @e7 = 530 THEN 'PASS' ELSE 'FAIL' END);
END CATCH;

-- ============================================================
-- Q16: Lich su gia HANG_HOA FOR SYSTEM_TIME ALL
-- ============================================================

-- Q16-EC1: Ma hang khong ton tai -> 0 dong, khong loi
DECLARE @q16_1 int = (SELECT COUNT(*) FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL WHERE MaHangHoa = 'HH_NOT_EXIST');
INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
VALUES ('Q16', 'Q16-EC1', N'MaHangHoa khong ton tai trong FOR SYSTEM_TIME ALL', N'rows=0 (khong loi)',
        N'rows=' + CAST(@q16_1 AS nvarchar(10)), CASE WHEN @q16_1 = 0 THEN 'PASS' ELSE 'FAIL' END);

-- Q16-EC2A, EC2B & EC3:
-- EC2A: 3 giao dich tach biet (INSERT -> UPDATE 12000 -> UPDATE 15000) luon sinh all=3, zeroLen=0.
-- EC2B: FOR SYSTEM_TIME ALL excludes zero-duration rows. Read history directly for 16000.
-- EC3:  DELETE mat hang -> cur=0 nhung lich su van con trong FOR SYSTEM_TIME ALL.
-- Only use the isolated test database. Track ownership after a successful INSERT.
DECLARE @fixture varchar(32) = REPLACE(CONVERT(varchar(36), NEWID()), '-', '');
DECLARE @owned bit = 0;
BEGIN TRY
    IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE object_id = OBJECT_ID(N'dbo.HANG_HOA')
        AND temporal_type = 2 AND history_table_id = OBJECT_ID(N'dbo.HANG_HOA_HISTORY'))
        THROW 54091, 'Unexpected temporal configuration.', 1;
    IF EXISTS (SELECT 1 FROM dbo.HANG_HOA WHERE MaHangHoa = @fixture)
       OR EXISTS (SELECT 1 FROM dbo.HANG_HOA_HISTORY WHERE MaHangHoa = @fixture)
       OR EXISTS (SELECT 1 FROM dbo.NHAT_KY_HE_THONG WHERE MaDoiTuong = @fixture)
        THROW 54092, 'Fixture key already in use.', 1;
    INSERT INTO dbo.HANG_HOA (MaHangHoa, TenHangHoa, MaDanhMuc, DonViTinh, GiaBan, LoaiQuanLyHSD, TrangThai)
    VALUES (@fixture, N'Hang thu Q16', 'DM02', N'Cai', 10000, 'KHONG_HSD', 1);
    SET @owned = 1;
    WAITFOR DELAY '00:00:00.050';
    UPDATE dbo.HANG_HOA SET GiaBan = 12000 WHERE MaHangHoa = @fixture;
    WAITFOR DELAY '00:00:00.050';
    UPDATE dbo.HANG_HOA SET GiaBan = 15000 WHERE MaHangHoa = @fixture;

    DECLARE @q16_all int, @q16_zero int;
    SELECT @q16_all = COUNT(*),
           @q16_zero = SUM(CASE WHEN SysStartTime = SysEndTime THEN 1 ELSE 0 END)
    FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL
    WHERE MaHangHoa = @fixture;

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q16', 'Q16-EC2A', N'3 giao dich rieng (INSERT, UPDATE 12000, UPDATE 15000)', N'all=3, zeroLen=0',
            N'all=' + CAST(@q16_all AS nvarchar(10)) + N', zeroLen=' + CAST(@q16_zero AS nvarchar(10)),
            CASE WHEN @q16_all = 3 AND @q16_zero = 0 THEN 'PASS' ELSE 'FAIL' END);

    WAITFOR DELAY '00:00:00.050';
    BEGIN TRAN;
    UPDATE dbo.HANG_HOA SET GiaBan = 16000 WHERE MaHangHoa = @fixture;
    UPDATE dbo.HANG_HOA SET GiaBan = 17000 WHERE MaHangHoa = @fixture;
    COMMIT;

    DECLARE @q16_all2 int, @q16_zero2 int;
    SELECT @q16_all2 = COUNT(*),
           @q16_zero2 = SUM(CASE WHEN SysStartTime = SysEndTime THEN 1 ELSE 0 END)
    FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL
    WHERE MaHangHoa = @fixture;

    DECLARE @physicalZero int = (
        SELECT COUNT(*) FROM dbo.HANG_HOA_HISTORY
        WHERE MaHangHoa = @fixture AND GiaBan = 16000 AND SysStartTime = SysEndTime);
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q16', 'Q16-EC2B', N'Hai UPDATE cung giao dich: temporal va history',
            N'all=4, zeroLen=0, physicalZero16000=1',
            CONCAT(N'all=', @q16_all2, N', zeroLen=', @q16_zero2, N', physicalZero16000=', @physicalZero),
            CASE WHEN @q16_all2 = 4 AND @q16_zero2 = 0 AND @physicalZero = 1
                 THEN 'PASS' ELSE 'FAIL' END);

    WAITFOR DELAY '00:00:00.050';

    DELETE FROM dbo.HANG_HOA WHERE MaHangHoa = @fixture;
    DECLARE @q16_cur int = (SELECT COUNT(*) FROM dbo.HANG_HOA WHERE MaHangHoa = @fixture);
    DECLARE @q16_afterDel int = (SELECT COUNT(*) FROM dbo.HANG_HOA FOR SYSTEM_TIME ALL WHERE MaHangHoa = @fixture);

    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q16', 'Q16-EC3', N'Sau khi DELETE hang hoa, lich su van con trong FOR SYSTEM_TIME ALL', N'cur=0, all>=4',
            N'cur=' + CAST(@q16_cur AS nvarchar(10)) + N', all=' + CAST(@q16_afterDel AS nvarchar(10)),
            CASE WHEN @q16_cur = 0 AND @q16_afterDel >= 4 THEN 'PASS' ELSE 'FAIL' END);
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
    VALUES ('Q16', 'Q16-EC2/3', N'Temporal UPDATE/DELETE', N'PASS', N'ERR ' + CAST(ERROR_NUMBER() AS nvarchar(10)), 'FAIL');
END CATCH;

-- Keep temporal DDL and all test deletes atomic, including on a failed assertion.
IF @owned = 1
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE object_id = OBJECT_ID(N'dbo.HANG_HOA')
        AND temporal_type = 2 AND history_table_id = OBJECT_ID(N'dbo.HANG_HOA_HISTORY'))
        THROW 54091, 'Unexpected temporal configuration.', 1;
        ALTER TABLE dbo.HANG_HOA SET (SYSTEM_VERSIONING = OFF);
        DELETE FROM dbo.HANG_HOA WHERE MaHangHoa = @fixture;
        EXEC sys.sp_executesql N'DELETE FROM dbo.HANG_HOA_HISTORY WHERE MaHangHoa = @id;',
            N'@id varchar(32)', @id = @fixture;
        DELETE FROM dbo.NHAT_KY_HE_THONG WHERE LoaiDoiTuong = N'HANG_HOA' AND MaDoiTuong = @fixture;
        ALTER TABLE dbo.HANG_HOA SET (SYSTEM_VERSIONING = ON
            (HISTORY_TABLE = dbo.HANG_HOA_HISTORY, DATA_CONSISTENCY_CHECK = ON));
        IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE object_id = OBJECT_ID(N'dbo.HANG_HOA')
        AND temporal_type = 2 AND history_table_id = OBJECT_ID(N'dbo.HANG_HOA_HISTORY'))
        THROW 54091, 'Unexpected temporal configuration.', 1;
        IF EXISTS (SELECT 1 FROM dbo.HANG_HOA WHERE MaHangHoa = @fixture)
           OR EXISTS (SELECT 1 FROM dbo.HANG_HOA_HISTORY WHERE MaHangHoa = @fixture)
           OR EXISTS (SELECT 1 FROM dbo.NHAT_KY_HE_THONG WHERE MaDoiTuong = @fixture)
            THROW 54093, 'Fixture cleanup incomplete.', 1;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        PRINT CONCAT('Cleanup failed for ', @fixture);
        THROW;
    END CATCH;
END;

-- POST_CHECK_CLEAN
DECLARE @postCN int = (SELECT COUNT(*) FROM dbo.CHI_NHANH);
DECLARE @postDM int = (SELECT COUNT(*) FROM dbo.DANH_MUC);
DECLARE @postHH int = (SELECT COUNT(*) FROM dbo.HANG_HOA);
DECLARE @postHist int = (SELECT COUNT(*) FROM dbo.HANG_HOA_HISTORY);
DECLARE @postAudit int = (SELECT COUNT(*) FROM dbo.NHAT_KY_HE_THONG WHERE MaDoiTuong = @fixture);
DECLARE @postKho int = (SELECT COUNT(*) FROM dbo.KHO_HANG);
DECLARE @postTK int = (SELECT COUNT(*) FROM dbo.TON_KHO);
DECLARE @postBadFk int = (SELECT COUNT(*) FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1);
DECLARE @postTemp varchar(60) = (SELECT temporal_type_desc FROM sys.tables WHERE object_id = OBJECT_ID('dbo.HANG_HOA'));

INSERT INTO @Results (QueryCode, CaseId, Scenario, Expected, Actual, Status)
VALUES ('POST', 'POST_CHECK_CLEAN', N'Xac nhan DB sach va Temporal/FK nguyen ven sau test',
        N'CN=5,DM=10,HH=100,Hist=0,AuditTest=0,Kho=5,TK=500,badFK=0',
        N'CN=' + CAST(@postCN AS nvarchar(10)) + N',DM=' + CAST(@postDM AS nvarchar(10)) +
        N',HH=' + CAST(@postHH AS nvarchar(10)) + N',Hist=' + CAST(@postHist AS nvarchar(10)) +
        N',AuditTest=' + CAST(@postAudit AS nvarchar(10)) +
        N',Kho=' + CAST(@postKho AS nvarchar(10)) + N',TK=' + CAST(@postTK AS nvarchar(10)) +
        N',badFK=' + CAST(@postBadFk AS nvarchar(10)) + N',temp=' + CAST(@postTemp AS nvarchar(40)),
        CASE WHEN @postCN=5 AND @postDM=10 AND @postHH=100 AND @postHist=0 AND @postAudit=0 AND @postKho=5
                  AND @postTK=500 AND @postBadFk=0 AND @postTemp='SYSTEM_VERSIONED_TEMPORAL_TABLE'
             THEN 'PASS' ELSE 'FAIL' END);

SELECT QueryCode, CaseId, Scenario, Expected, Actual, Status
FROM @Results
ORDER BY Seq;
