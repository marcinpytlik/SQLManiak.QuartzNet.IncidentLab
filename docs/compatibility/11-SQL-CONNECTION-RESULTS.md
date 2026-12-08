# C08.2.4 — Pierwsze połączenie SQL

2026-12-08, lokalny log właściciela, commit 40dd54b. Kontener etykieta quartz22-compat, running=true, mapowanie 127.0.0.1:15440. Restore/build PASS, NU1701 dla Quartz/Common.Logging, CS0618 dla SqlConnectionStringBuilder i SqlException. Quartz 2.2.0, net10.0, SqlClient assembly 4.6.1.6.

```text
Pooling=False; Encrypt=True; TrustServerCertificate=True; ConnectRetryCount=0
PASS: Open; elapsedMs=83,45; database=QuartzCompatibilityLab
PASS: Close
Exit code: 0
```

C08.2.4 PASS. Pojedynczy pomiar nie jest baseline. Nie badano niezależnie protokołu TLS ani szyfru. TrustServerCertificate wyłącznie izolowany lab. Brak zapytań SQL w tym trybie. Git HEAD zgodny z origin, lecz lokalnie usunięto pięć śledzonych plików artifacts (README i cztery .gitkeep); przyczyna nieznana. Nie commitować przypadkowych usunięć.

C08.2.5: nowy tryb sql-command-probe rozszerza ten sam Open/Close o SELECT CAST(1 AS int) oraz SELECT @TestValue (42), z command i parameter utworzonymi przez historyczny provider. Brak operacji zapisu. CommandTimeout 30 s. Exit 0 tylko po poprawnych wynikach i Close. Nie uruchomiono lokalnie nowej wersji. C08.2.6 transakcje, AdoJobStore, clustering, graceful shutdown pozostają otwarte.
