-- Wyłącznie dedykowany kontener.
USE master;
GO
IF DB_ID(N'QuartzCompatibilityLab') IS NULL
    CREATE DATABASE QuartzCompatibilityLab;
GO
