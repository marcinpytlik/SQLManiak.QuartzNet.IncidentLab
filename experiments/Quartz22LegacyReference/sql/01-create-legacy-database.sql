:ON ERROR EXIT
USE master;
GO
IF CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) <> N'16.0.4265.3'
    THROW 51000, 'Unexpected lab SQL version', 1;
IF DB_ID(N'QuartzCompatibilityLab') IS NULL
    THROW 51001, 'Expected existing LAB B database', 1;
IF DB_ID(N'Quartz22LegacyLab') IS NOT NULL OR SUSER_ID(N'quartz22_legacy') IS NOT NULL
    THROW 51002, 'Legacy database or login already exists; inspect before proceeding', 1;
CREATE DATABASE [Quartz22LegacyLab];
GO
ALTER DATABASE [Quartz22LegacyLab] SET READ_COMMITTED_SNAPSHOT OFF;
ALTER DATABASE [Quartz22LegacyLab] SET RECOVERY SIMPLE;
GO
PRINT 'PASS: Legacy database created';
GO
