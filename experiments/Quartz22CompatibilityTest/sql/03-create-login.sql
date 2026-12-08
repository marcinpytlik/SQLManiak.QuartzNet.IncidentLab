-- Szablon do wykonania ręcznie w SSMS wyłącznie w dedykowanym kontenerze.
-- Zastąp znacznik własnym silnym hasłem w NIEZAPISANYM oknie zapytania.
-- Nie zapisuj ani nie commituj wersji z hasłem. Istniejącego hasła nie zmieniamy.
USE master;
GO
IF SUSER_ID(N'quartz22_probe') IS NULL
BEGIN
    DECLARE @password nvarchar(128) = N'__REPLACE_IN_UNSAVED_QUERY__';
    IF @password = N'__REPLACE_' + N'IN_UNSAVED_QUERY__'
        THROW 51000, 'Set lab password first', 1;
    DECLARE @sql nvarchar(max) = N'CREATE LOGIN quartz22_probe WITH PASSWORD = '
        + QUOTENAME(@password, '''')
        + N', CHECK_POLICY=ON, CHECK_EXPIRATION=OFF, DEFAULT_DATABASE=QuartzCompatibilityLab;';
    EXEC sys.sp_executesql @sql;
END;
GO
USE QuartzCompatibilityLab;
GO
IF SUSER_ID(N'quartz22_probe') IS NULL
    THROW 51001, 'Missing login', 1;
IF USER_ID(N'quartz22_probe') IS NULL
    CREATE USER quartz22_probe FOR LOGIN quartz22_probe;
GRANT CONNECT TO quartz22_probe;
GO
