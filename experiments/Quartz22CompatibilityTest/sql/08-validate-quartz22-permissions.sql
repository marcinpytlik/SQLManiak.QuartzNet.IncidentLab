:ON ERROR EXIT
USE [QuartzCompatibilityLab];
GO
SET NOCOUNT ON;
DECLARE @expected TABLE (TableName sysname PRIMARY KEY);
INSERT @expected VALUES (N'QRTZ_CALENDARS'),
(N'QRTZ_CRON_TRIGGERS'),
(N'QRTZ_FIRED_TRIGGERS'),
(N'QRTZ_PAUSED_TRIGGER_GRPS'),
(N'QRTZ_SCHEDULER_STATE'),
(N'QRTZ_LOCKS'),
(N'QRTZ_JOB_DETAILS'),
(N'QRTZ_SIMPLE_TRIGGERS'),
(N'QRTZ_SIMPROP_TRIGGERS'),
(N'QRTZ_BLOB_TRIGGERS'),
(N'QRTZ_TRIGGERS');
DECLARE @results TABLE (TableName sysname, PermissionName sysname, HasPermission int);
EXECUTE AS USER = 'quartz22_probe';
BEGIN TRY
    INSERT @results
    SELECT e.TableName,p.PermissionName,
           HAS_PERMS_BY_NAME(N'dbo.' + e.TableName,N'OBJECT',p.PermissionName)
    FROM @expected e
    CROSS JOIN (VALUES (N'SELECT'),(N'INSERT'),(N'UPDATE'),(N'DELETE')) p(PermissionName);
    DECLARE @create int=HAS_PERMS_BY_NAME(DB_NAME(),N'DATABASE',N'CREATE TABLE'),
            @control int=HAS_PERMS_BY_NAME(DB_NAME(),N'DATABASE',N'CONTROL'),
            @alter int=HAS_PERMS_BY_NAME(N'dbo',N'SCHEMA',N'ALTER'),
            @owner int=IS_MEMBER(N'db_owner'),
            @reader int=IS_MEMBER(N'db_datareader'),
            @writer int=IS_MEMBER(N'db_datawriter');
    REVERT;
END TRY
BEGIN CATCH
    REVERT;
    THROW;
END CATCH;
SELECT * FROM @results ORDER BY TableName,PermissionName;
SELECT @create AS CanCreateTable,@control AS DatabaseControl,@alter AS CanAlterDboSchema,
       @owner AS IsDbOwner,@reader AS IsDbDataReader,@writer AS IsDbDataWriter;
IF (SELECT COUNT(*) FROM @results WHERE HasPermission=1) <> 44
    THROW 51005, 'Missing effective Quartz DML permission', 1;
IF ISNULL(@create,-1)<>0 OR ISNULL(@control,-1)<>0 OR ISNULL(@alter,-1)<>0
   OR ISNULL(@owner,-1)<>0 OR ISNULL(@reader,-1)<>0 OR ISNULL(@writer,-1)<>0
    THROW 51006, 'Unexpected broad database permissions', 1;
PRINT 'PASS: 44/44 effective DML permissions; selected broad permissions absent';
GO
