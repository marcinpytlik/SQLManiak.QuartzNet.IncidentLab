:ON ERROR EXIT
-- Impersonacja loginów musi rozpoczynać się w dostępnej dla obu bazie master.
USE [master];
GO
SET NOCOUNT ON;
IF ISNULL(IS_SRVROLEMEMBER('sysadmin','quartz22_legacy'),1)<>0
    THROW 51000, 'Unexpected sysadmin membership', 1;
SELECT name,recovery_model_desc,is_read_committed_snapshot_on FROM sys.databases WHERE name=N'Quartz22LegacyLab';
SELECT name,type_desc,is_disabled FROM sys.server_principals WHERE name='quartz22_legacy';
DECLARE @a int, @b int, @other int, @login sysname;
EXECUTE AS LOGIN = 'quartz22_legacy';
BEGIN TRY
    SELECT @a=HAS_DBACCESS('Quartz22LegacyLab'), @b=HAS_DBACCESS('QuartzCompatibilityLab'), @login=SUSER_SNAME();
    REVERT;
END TRY
BEGIN CATCH
    REVERT;
    THROW;
END CATCH;
EXECUTE AS LOGIN = 'quartz22_probe';
BEGIN TRY
    SELECT @other=HAS_DBACCESS('Quartz22LegacyLab');
    REVERT;
END TRY
BEGIN CATCH
    REVERT;
    THROW;
END CATCH;
SELECT @login AS LegacyLogin,@a AS LegacyAccess,@b AS CompatibilityAccess,@other AS ProbeAccessToLegacy;
IF ISNULL(@a,-1)<>1 OR ISNULL(@b,-1)<>0 OR ISNULL(@other,-1)<>0
    THROW 51001, 'Unexpected database access', 1;
PRINT 'PASS: Cross-lab access denied';
GO
