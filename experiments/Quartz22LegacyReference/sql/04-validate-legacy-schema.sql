:ON ERROR EXIT
USE [Quartz22LegacyLab];
GO
SET NOCOUNT ON;
DECLARE @expected TABLE (name sysname PRIMARY KEY);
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
IF EXISTS (SELECT name FROM @expected EXCEPT SELECT name FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo'))
    THROW 51002, 'Missing Quartz table', 1;
IF (SELECT COUNT(*) FROM sys.tables WHERE name LIKE N'QRTZ[_]%') <> 11
    THROW 51003, 'Unexpected Quartz table count', 1;
DECLARE @keys TABLE (name sysname PRIMARY KEY);
INSERT @keys VALUES (N'PK_QRTZ_CALENDARS'),
(N'PK_QRTZ_CRON_TRIGGERS'),
(N'PK_QRTZ_FIRED_TRIGGERS'),
(N'PK_QRTZ_PAUSED_TRIGGER_GRPS'),
(N'PK_QRTZ_SCHEDULER_STATE'),
(N'PK_QRTZ_LOCKS'),
(N'PK_QRTZ_JOB_DETAILS'),
(N'PK_QRTZ_SIMPLE_TRIGGERS'),
(N'PK_QRTZ_SIMPROP_TRIGGERS'),
(N'PK_QRTZ_TRIGGERS'),
(N'FK_QRTZ_CRON_TRIGGERS_QRTZ_TRIGGERS'),
(N'FK_QRTZ_SIMPLE_TRIGGERS_QRTZ_TRIGGERS'),
(N'FK_QRTZ_SIMPROP_TRIGGERS_QRTZ_TRIGGERS'),
(N'FK_QRTZ_TRIGGERS_QRTZ_JOB_DETAILS');
IF EXISTS (SELECT name FROM @keys EXCEPT SELECT name FROM sys.objects WHERE schema_id=SCHEMA_ID('dbo') AND type IN ('PK','F'))
    THROW 51004, 'Missing Quartz constraint', 1;
DECLARE @indexes TABLE (name sysname PRIMARY KEY);
INSERT @indexes VALUES (N'IDX_QRTZ_T_J'),
(N'IDX_QRTZ_T_JG'),
(N'IDX_QRTZ_T_C'),
(N'IDX_QRTZ_T_G'),
(N'IDX_QRTZ_T_STATE'),
(N'IDX_QRTZ_T_N_STATE'),
(N'IDX_QRTZ_T_N_G_STATE'),
(N'IDX_QRTZ_T_NEXT_FIRE_TIME'),
(N'IDX_QRTZ_T_NFT_ST'),
(N'IDX_QRTZ_T_NFT_MISFIRE'),
(N'IDX_QRTZ_T_NFT_ST_MISFIRE'),
(N'IDX_QRTZ_T_NFT_ST_MISFIRE_GRP'),
(N'IDX_QRTZ_FT_TRIG_INST_NAME'),
(N'IDX_QRTZ_FT_INST_JOB_REQ_RCVRY'),
(N'IDX_QRTZ_FT_J_G'),
(N'IDX_QRTZ_FT_JG'),
(N'IDX_QRTZ_FT_T_G'),
(N'IDX_QRTZ_FT_TG');
IF EXISTS (SELECT name FROM @indexes EXCEPT SELECT i.name FROM sys.indexes i JOIN sys.tables t ON i.object_id=t.object_id WHERE t.schema_id=SCHEMA_ID('dbo') AND t.name LIKE N'QRTZ[_]%')
    THROW 51005, 'Missing Quartz index', 1;
SELECT t.name AS TableName, c.column_id,c.name AS ColumnName,TYPE_NAME(c.user_type_id) AS DataType,c.max_length,c.is_nullable
FROM sys.tables t JOIN sys.columns c ON t.object_id=c.object_id
WHERE t.schema_id=SCHEMA_ID('dbo') AND t.name LIKE N'QRTZ[_]%' ORDER BY t.name,c.column_id;
SELECT t.name AS TableName,i.name AS IndexName,i.type_desc,i.is_primary_key
FROM sys.tables t JOIN sys.indexes i ON t.object_id=i.object_id
WHERE t.schema_id=SCHEMA_ID('dbo') AND t.name LIKE N'QRTZ[_]%' ORDER BY t.name,i.index_id;
SELECT COUNT(*) AS SchedulerStateRows FROM dbo.QRTZ_SCHEDULER_STATE;
SELECT COUNT(*) AS LockRows FROM dbo.QRTZ_LOCKS;
SELECT 'PASS: expected table, constraint and index names present' AS Result;
GO
