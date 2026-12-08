:ON ERROR EXIT
USE [Quartz22LegacyLab];
GO
SET NOCOUNT ON;
IF CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) <> N'16.0.4265.3'
    THROW 51000, 'Unexpected lab SQL version', 1;

SELECT SCHED_NAME, LOCK_NAME FROM dbo.QRTZ_LOCKS ORDER BY SCHED_NAME, LOCK_NAME;
SELECT * FROM dbo.QRTZ_SCHEDULER_STATE;
SELECT COUNT_BIG(*) AS Jobs FROM dbo.QRTZ_JOB_DETAILS;
SELECT COUNT_BIG(*) AS Triggers FROM dbo.QRTZ_TRIGGERS;
SELECT COUNT_BIG(*) AS FiredTriggers FROM dbo.QRTZ_FIRED_TRIGGERS;
SELECT session_id, login_name, program_name, status
FROM sys.dm_exec_sessions
WHERE program_name = N'Quartz22LegacyAdoInit';

IF ISNULL(HAS_PERMS_BY_NAME(NULL,NULL,'VIEW SERVER PERFORMANCE STATE'),0) <> 1
   AND ISNULL(IS_SRVROLEMEMBER('sysadmin'),0) <> 1
    THROW 51001, 'Administrative session visibility required', 1;

IF EXISTS (SELECT 1 FROM dbo.QRTZ_SCHEDULER_STATE)
   OR EXISTS (SELECT 1 FROM dbo.QRTZ_JOB_DETAILS)
   OR EXISTS (SELECT 1 FROM dbo.QRTZ_TRIGGERS)
   OR EXISTS (SELECT 1 FROM dbo.QRTZ_FIRED_TRIGGERS)
   OR EXISTS (SELECT 1 FROM sys.dm_exec_sessions WHERE program_name = N'Quartz22LegacyAdoInit')
    THROW 51002, 'Unexpected residual scheduler state, jobs, triggers or sessions', 1;

IF EXISTS (SELECT 1 FROM dbo.QRTZ_LOCKS WHERE SCHED_NAME <> N'Quartz22LegacyReference')
    THROW 51003, 'Unexpected scheduler name in lock table', 1;

PRINT 'PASS: Legacy AdoJobStore post-init state';
GO
