:ON ERROR EXIT
USE [Quartz22LegacyLab];
GO
SET NOCOUNT ON;
SELECT SCHED_NAME,INSTANCE_NAME,LAST_CHECKIN_TIME,CHECKIN_INTERVAL FROM dbo.QRTZ_SCHEDULER_STATE ORDER BY INSTANCE_NAME;
SELECT * FROM dbo.QRTZ_LOCKS;
SELECT COUNT_BIG(*) AS Jobs FROM dbo.QRTZ_JOB_DETAILS;
SELECT COUNT_BIG(*) AS Triggers FROM dbo.QRTZ_TRIGGERS;
SELECT COUNT_BIG(*) AS FiredTriggers FROM dbo.QRTZ_FIRED_TRIGGERS;
SELECT session_id,login_name,program_name,status FROM sys.dm_exec_sessions WHERE login_name=N'quartz22_legacy';
IF ISNULL(HAS_PERMS_BY_NAME(NULL,NULL,'VIEW SERVER PERFORMANCE STATE'),0) <> 1
 AND ISNULL(IS_SRVROLEMEMBER('sysadmin'),0) <> 1
 THROW 51000,'Administrative session visibility required',1;
IF EXISTS (SELECT 1 FROM dbo.QRTZ_JOB_DETAILS) OR EXISTS (SELECT 1 FROM dbo.QRTZ_TRIGGERS)
 OR EXISTS (SELECT 1 FROM dbo.QRTZ_FIRED_TRIGGERS)
 OR EXISTS (SELECT 1 FROM sys.dm_exec_sessions WHERE login_name=N'quartz22_legacy')
 THROW 51001,'Unexpected residual jobs, triggers or sessions',1;
PRINT 'PASS: No jobs, triggers or residual sessions; inspect retained scheduler-state rows';
GO
