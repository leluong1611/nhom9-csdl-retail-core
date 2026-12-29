-- ============================================================================
-- Test bao mat 3 role CSDL & chu trinh GRANT -> Truy cap -> REVOKE -> Bi tu choi (229)
-- Pham vi: SQL Server 2022 (chay tren CSDL CO LAP / TEST, KHONG sua migration goc)
-- Nguoi phu trach: Truc (TV2) - Issue #6 (PR #11)
-- Luu y:
--   1. Chay bang tai khoan co quyen dbo/sysadmin tren database da ap dung
--      migration 001..010 (va 013 neu co).
--   2. Script tao bang thu tam thoi dbo._truc_sec_probe va 3 user tam WITHOUT LOGIN,
--      tu don dep sach se o cuoi script. Khong thay doi du lieu nghiep vu that.
--   3. Khong de XACT_ABORT ON de TRY/CATCH bat duoc loi phan quyen 229.
-- ============================================================================

SET NOCOUNT ON;
SET XACT_ABORT OFF;

PRINT N'=== BAT DAU KIEM THU BAO MAT 3 ROLE & GRANT/REVOKE (DB: ' + DB_NAME() + N') ===';
PRINT N'Thoi diem: ' + CONVERT(nvarchar(30), SYSDATETIME(), 120);

-- ---------------------------------------------------------------------------
-- 0. Kiem tra tien dieu kien: 3 role db_admin, db_app, db_readonly phai ton tai
-- ---------------------------------------------------------------------------
IF DATABASE_PRINCIPAL_ID(N'db_admin') IS NULL
   OR DATABASE_PRINCIPAL_ID(N'db_app') IS NULL
   OR DATABASE_PRINCIPAL_ID(N'db_readonly') IS NULL
BEGIN
    RAISERROR(N'Thieu role db_admin / db_app / db_readonly. Hay chay migration 010_security.sql truoc.', 16, 1);
    RETURN;
END;

DECLARE @passCount int = 0;
DECLARE @failCount int = 0;
DECLARE @errNum int;
DECLARE @errMsg nvarchar(4000);
DECLARE @rowCount int;

-- ---------------------------------------------------------------------------
-- 1. Khoi tao bang thu nghiem & 3 user tam (WITHOUT LOGIN) gan vao 3 role
-- ---------------------------------------------------------------------------
IF OBJECT_ID(N'dbo._truc_sec_probe', N'U') IS NOT NULL
    DROP TABLE dbo._truc_sec_probe;

CREATE TABLE dbo._truc_sec_probe (
    ProbeId   int           NOT NULL PRIMARY KEY,
    ProbeNote nvarchar(100) NOT NULL
);
INSERT INTO dbo._truc_sec_probe (ProbeId, ProbeNote)
VALUES (1, N'Du lieu gia lap kiem thu GRANT/REVOKE');

IF DATABASE_PRINCIPAL_ID(N'usr_truc_admin') IS NOT NULL DROP USER usr_truc_admin;
IF DATABASE_PRINCIPAL_ID(N'usr_truc_app') IS NOT NULL DROP USER usr_truc_app;
IF DATABASE_PRINCIPAL_ID(N'usr_truc_readonly') IS NOT NULL DROP USER usr_truc_readonly;

CREATE USER usr_truc_admin WITHOUT LOGIN;
CREATE USER usr_truc_app WITHOUT LOGIN;
CREATE USER usr_truc_readonly WITHOUT LOGIN;

ALTER ROLE db_admin ADD MEMBER usr_truc_admin;
ALTER ROLE db_app ADD MEMBER usr_truc_app;
ALTER ROLE db_readonly ADD MEMBER usr_truc_readonly;

PRINT N'--- [SETUP OK] Da tao bang dbo._truc_sec_probe va 3 user tam ---';

-- ---------------------------------------------------------------------------
-- 2. Kiem thu chu trinh GRANT -> Truy cap OK -> REVOKE -> Bi tu choi (229)
--    cho db_readonly
-- ---------------------------------------------------------------------------
PRINT N'';
PRINT N'--- [A] CHU TRINH GRANT / REVOKE CHO db_readonly ---';

-- A1. Truoc khi GRANT: db_readonly KHONG duoc SELECT bang probe (ky vong 229)
EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] A1: db_readonly SELECT _truc_sec_probe truoc GRANT bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] A1: db_readonly SELECT _truc_sec_probe truoc GRANT ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- A2. GRANT SELECT -> db_readonly doc duoc
GRANT SELECT ON OBJECT::dbo._truc_sec_probe TO db_readonly;

EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
SET @rowCount = -1;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 0 AND @rowCount = 1
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] A2: db_readonly SELECT _truc_sec_probe sau GRANT thanh cong (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] A2: db_readonly SELECT sau GRANT loi ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- A3. REVOKE SELECT -> db_readonly phai bi tu choi (ky vong 229)
REVOKE SELECT ON OBJECT::dbo._truc_sec_probe FROM db_readonly;

EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] A3: db_readonly SELECT _truc_sec_probe sau REVOKE bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] A3: db_readonly SELECT sau REVOKE ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- A4. TP-09: db_readonly DELETE tren _truc_sec_probe (ky vong 229)
EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    DELETE FROM dbo._truc_sec_probe WHERE ProbeId = 1;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] A4 (TP-09): db_readonly DELETE bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] A4 (TP-09): db_readonly DELETE ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- ---------------------------------------------------------------------------
-- 3. Kiem thu chu trinh GRANT -> Truy cap OK -> REVOKE -> Bi tu choi (229)
--    cho db_app + TP-10 (DROP TABLE)
-- ---------------------------------------------------------------------------
PRINT N'';
PRINT N'--- [B] CHU TRINH GRANT / REVOKE CHO db_app ---';

-- B1. Truoc khi GRANT: db_app KHONG duoc SELECT bang probe (ky vong 229)
EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] B1: db_app SELECT _truc_sec_probe truoc GRANT bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] B1: db_app SELECT truoc GRANT ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- B2. GRANT SELECT -> db_app doc duoc
GRANT SELECT ON OBJECT::dbo._truc_sec_probe TO db_app;

EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
SET @rowCount = -1;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 0 AND @rowCount = 1
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] B2: db_app SELECT _truc_sec_probe sau GRANT thanh cong (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] B2: db_app SELECT sau GRANT loi ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- B3. REVOKE SELECT -> db_app phai bi tu choi (ky vong 229)
REVOKE SELECT ON OBJECT::dbo._truc_sec_probe FROM db_app;

EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] B3: db_app SELECT _truc_sec_probe sau REVOKE bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] B3: db_app SELECT sau REVOKE ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- B4. TP-10: db_app DROP TABLE phai bi tu choi (SQL Server thuong tra 3701 hoac 229)
EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    DROP TABLE dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum IN (229, 3701, 1088)
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] B4 (TP-10): db_app DROP TABLE bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] B4 (TP-10): db_app DROP TABLE ky vong 229/3701, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- ---------------------------------------------------------------------------
-- 4. Kiem thu GRANT / REVOKE / DENY cho db_admin
--    Luu y: db_admin co CONTROL ON DATABASE (010_security.sql), nen:
--    - GRANT -> truy cap thanh cong.
--    - REVOKE SELECT muc bang KHONG thu hoi quyen ke thua tu CONTROL DATABASE.
--    - Chi DENY (explicit deny) moi chan duoc truy cap (loi 229).
-- ---------------------------------------------------------------------------
PRINT N'';
PRINT N'--- [C] KIEM THU GRANT / REVOKE / DENY CHO db_admin ---';

-- C1. GRANT SELECT va truy cap OK
GRANT SELECT ON OBJECT::dbo._truc_sec_probe TO db_admin;

EXECUTE AS USER = N'usr_truc_admin';
SET @errNum = 0;
SET @rowCount = -1;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 0 AND @rowCount = 1
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] C1: db_admin SELECT _truc_sec_probe sau GRANT thanh cong (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] C1: db_admin SELECT sau GRANT loi ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- C2. REVOKE SELECT muc bang -> db_admin van doc duoc do CONTROL ON DATABASE
REVOKE SELECT ON OBJECT::dbo._truc_sec_probe FROM db_admin;

EXECUTE AS USER = N'usr_truc_admin';
SET @errNum = 0;
SET @rowCount = -1;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 0 AND @rowCount = 1
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] C2: db_admin van SELECT duoc sau REVOKE muc bang (do ke thua CONTROL ON DATABASE)';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] C2: db_admin ky vong van doc duoc do CONTROL, thuc te loi = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- C3. DENY SELECT muc bang -> ghi de CONTROL va tra loi 229
DENY SELECT ON OBJECT::dbo._truc_sec_probe TO db_admin;

EXECUTE AS USER = N'usr_truc_admin';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo._truc_sec_probe;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;

IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] C3: db_admin SELECT _truc_sec_probe sau DENY bi tu choi (Loi ' + CAST(@errNum AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] C3: db_admin SELECT sau DENY ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- Go DENY de tra lai trang thai sach cho db_admin
REVOKE SELECT ON OBJECT::dbo._truc_sec_probe FROM db_admin;

-- ---------------------------------------------------------------------------
-- 5. Kiem tra bo sung quyen hien hanh theo 010_security.sql (khong sua quyen)
-- ---------------------------------------------------------------------------
PRINT N'';
PRINT N'--- [D] KIEM TRA QUYEN HIEN HANH CUA 010_security.sql ---';

-- D1. db_readonly duoc SELECT vw_DanhMucCongKhai
EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.vw_DanhMucCongKhai;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
    SET @errMsg = ERROR_MESSAGE();
END CATCH;
REVERT;
IF @errNum = 0
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D1: db_readonly SELECT vw_DanhMucCongKhai OK (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D1: db_readonly SELECT vw_DanhMucCongKhai loi ' + CAST(@errNum AS nvarchar(10)) + N' ' + COALESCE(@errMsg, N'');
END;

-- D2. db_readonly KHONG duoc SELECT vw_TonKho (229)
EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.vw_TonKho;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
END CATCH;
REVERT;
IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D2: db_readonly SELECT vw_TonKho bi tu choi (Loi 229)';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D2: db_readonly SELECT vw_TonKho ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10));
END;

-- D3. db_readonly KHONG duoc SELECT vw_DoanhThuNgay (229)
EXECUTE AS USER = N'usr_truc_readonly';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.vw_DoanhThuNgay;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
END CATCH;
REVERT;
IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D3: db_readonly SELECT vw_DoanhThuNgay bi tu choi (Loi 229)';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D3: db_readonly SELECT vw_DoanhThuNgay ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10));
END;

-- D4. db_app duoc SELECT vw_TonKho & vw_DoanhThuNgay, KHONG duoc SELECT bang goc TON_KHO (229)
EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.vw_TonKho;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
END CATCH;
REVERT;
IF @errNum = 0
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D4a: db_app SELECT vw_TonKho OK (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D4a: db_app SELECT vw_TonKho loi ' + CAST(@errNum AS nvarchar(10));
END;

EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.vw_DoanhThuNgay;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
END CATCH;
REVERT;
IF @errNum = 0
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D4b: db_app SELECT vw_DoanhThuNgay OK (rows=' + CAST(@rowCount AS nvarchar(10)) + N')';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D4b: db_app SELECT vw_DoanhThuNgay loi ' + CAST(@errNum AS nvarchar(10));
END;

EXECUTE AS USER = N'usr_truc_app';
SET @errNum = 0;
BEGIN TRY
    SELECT @rowCount = COUNT(*) FROM dbo.TON_KHO;
END TRY
BEGIN CATCH
    SET @errNum = ERROR_NUMBER();
END CATCH;
REVERT;
IF @errNum = 229
BEGIN
    SET @passCount += 1;
    PRINT N'[PASS] D4c: db_app SELECT bang goc TON_KHO bi tu choi (Loi 229)';
END
ELSE
BEGIN
    SET @failCount += 1;
    PRINT N'[FAIL] D4c: db_app SELECT bang goc TON_KHO ky vong 229, thuc te = ' + CAST(@errNum AS nvarchar(10));
END;

-- ---------------------------------------------------------------------------
-- 6. Don dep user tam & bang thu nghiem
-- ---------------------------------------------------------------------------
ALTER ROLE db_admin DROP MEMBER usr_truc_admin;
ALTER ROLE db_app DROP MEMBER usr_truc_app;
ALTER ROLE db_readonly DROP MEMBER usr_truc_readonly;

DROP USER usr_truc_admin;
DROP USER usr_truc_app;
DROP USER usr_truc_readonly;
DROP TABLE dbo._truc_sec_probe;

PRINT N'';
PRINT N'=== TONG KET: PASS = ' + CAST(@passCount AS nvarchar(10))
      + N' | FAIL = ' + CAST(@failCount AS nvarchar(10)) + N' ===';
