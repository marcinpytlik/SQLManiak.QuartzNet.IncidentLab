USE QuartzCompatibilityLab;
GO
SELECT SERVERPROPERTY('ProductVersion') AS ProductVersion,
       SERVERPROPERTY('ProductUpdateLevel') AS CU,
       SERVERPROPERTY('Edition') AS Edition, DB_NAME() AS DatabaseName;
SELECT name,value,value_in_use FROM sys.configurations WHERE name='max server memory (MB)';
SELECT name,type_desc,is_disabled FROM sys.server_principals WHERE name='quartz22_probe';
SELECT name,type_desc FROM sys.database_principals WHERE name='quartz22_probe';
SELECT IS_SRVROLEMEMBER('sysadmin','quartz22_probe') AS IsSysadmin;
GO
