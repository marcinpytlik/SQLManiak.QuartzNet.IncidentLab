-- Wykonać ręcznie w niezapisanym oknie MSSQL VS Code, tylko na zweryfikowanym labie.
-- Zastąp znacznik silnym unikalnym hasłem; apostrof w literale wymaga podwojenia.
USE master;
GO
SET XACT_ABORT ON;
IF CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) <> N'16.0.4265.3' OR DB_ID(N'Quartz22LegacyLab') IS NULL
    THROW 51000, 'Unexpected lab', 1;
IF SUSER_ID(N'quartz22_legacy') IS NOT NULL
    THROW 51001, 'Login already exists; no overwrite', 1;
DECLARE @password nvarchar(128)=N'__REPLACE_IN_UNSAVED_QUERY__';
IF @password=N'__REPLACE_' + N'IN_UNSAVED_QUERY__'
    THROW 51002, 'Set lab password first', 1;
DECLARE @sql nvarchar(max)=N'CREATE LOGIN [quartz22_legacy] WITH PASSWORD=' + QUOTENAME(@password,'''') +
    N', CHECK_POLICY=ON, CHECK_EXPIRATION=OFF, DEFAULT_DATABASE=[Quartz22LegacyLab];';
BEGIN TRANSACTION;
EXEC sys.sp_executesql @sql;
EXEC [Quartz22LegacyLab].sys.sp_executesql N'CREATE USER [quartz22_legacy] FOR LOGIN [quartz22_legacy]; GRANT CONNECT TO [quartz22_legacy];';
COMMIT TRANSACTION;
PRINT 'PASS: Legacy login and user created';
GO
