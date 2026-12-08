:ON ERROR EXIT
USE [Quartz22LegacyLab];
GO
SET NOCOUNT ON;
IF CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) <> N'16.0.4265.3'
    THROW 51000, 'Unexpected lab SQL version', 1;
IF ISNULL(HAS_PERMS_BY_NAME(NULL,NULL,'VIEW SERVER PERFORMANCE STATE'),0) <> 1
   AND ISNULL(IS_SRVROLEMEMBER('sysadmin'),0) <> 1
    THROW 51001, 'Administrative session visibility required', 1;
SELECT SCHED_NAME, JOB_NAME, JOB_GROUP, JOB_CLASS_NAME, IS_DURABLE FROM dbo.QRTZ_JOB_DETAILS;
SELECT * FROM dbo.QRTZ_TRIGGERS;
SELECT * FROM dbo.QRTZ_SIMPLE_TRIGGERS;
SELECT * FROM dbo.QRTZ_LOCKS;
SELECT COUNT_BIG(*) AS SchedulerStateRows FROM dbo.QRTZ_SCHEDULER_STATE;
SELECT COUNT_BIG(*) AS FiredTriggers FROM dbo.QRTZ_FIRED_TRIGGERS;
SELECT session_id,login_name,program_name,status FROM sys.dm_exec_sessions WHERE login_name=N'quartz22_legacy';
IF (SELECT COUNT(*) FROM dbo.QRTZ_JOB_DETAILS) <> 1
 OR NOT EXISTS (SELECT 1 FROM dbo.QRTZ_JOB_DETAILS WHERE SCHED_NAME=N'Quartz22LegacyReference'
 AND JOB_NAME=N'PersistentTestJob' AND JOB_GROUP=N'LegacyLab' AND IS_DURABLE=1)
    THROW 51002, 'Unexpected durable job state', 1;
IF EXISTS (SELECT 1 FROM dbo.QRTZ_TRIGGERS)
 OR EXISTS (SELECT 1 FROM dbo.QRTZ_SIMPLE_TRIGGERS)
 OR EXISTS (SELECT 1 FROM dbo.QRTZ_FIRED_TRIGGERS)
 OR EXISTS (SELECT 1 FROM dbo.QRTZ_SCHEDULER_STATE)
 OR EXISTS (SELECT 1 FROM sys.dm_exec_sessions WHERE login_name=N'quartz22_legacy')
    THROW 51003, 'Unexpected residual trigger or session; inspect before retry', 1;
PRINT 'PASS: Durable job retained, one-shot trigger removed';
GO
