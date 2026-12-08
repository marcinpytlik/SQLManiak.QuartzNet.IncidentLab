-- Wyłącznie dedykowany kontener quartz22-compat-sql; ręczna weryfikacja endpointu przed wykonaniem.
USE master;
GO
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'max server memory (MB)', 2048;
RECONFIGURE;
GO
