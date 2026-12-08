-- Wyłącznie dedykowany lokalny kontener quartz22-compat-sql.
:ON ERROR EXIT
USE [Quartz22LegacyLab];
GO
SET XACT_ABORT ON;
IF DB_NAME() <> N'Quartz22LegacyLab' OR CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) <> N'16.0.4265.3'
    THROW 51000, 'Unexpected lab database or SQL version', 1;
IF USER_ID(N'quartz22_legacy') IS NULL OR SUSER_ID(N'quartz22_legacy') IS NULL
    THROW 51001, 'Missing lab principal', 1;
IF ISNULL(IS_SRVROLEMEMBER(N'sysadmin',N'quartz22_legacy'),1) <> 0
    THROW 51002, 'Unexpected sysadmin membership', 1;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name=N'quartz22_legacy' AND sid=SUSER_SID(N'quartz22_legacy'))
    THROW 51003, 'Login/user SID mismatch', 1;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name LIKE N'QRTZ[_]%') <> 11
    THROW 51004, 'Unexpected Quartz table count', 1;
BEGIN TRANSACTION;
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_CALENDARS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_CRON_TRIGGERS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_FIRED_TRIGGERS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_PAUSED_TRIGGER_GRPS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_SCHEDULER_STATE TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_LOCKS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_JOB_DETAILS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_SIMPLE_TRIGGERS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_SIMPROP_TRIGGERS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_BLOB_TRIGGERS TO [quartz22_legacy];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::dbo.QRTZ_TRIGGERS TO [quartz22_legacy];
COMMIT TRANSACTION;
PRINT 'PASS: DML permissions granted on 11 Quartz tables';
GO
