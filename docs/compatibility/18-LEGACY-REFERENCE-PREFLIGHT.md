# C08.4.3 i C09.1–3 — Legacy Reference

Kontrola końcowa LAB B: QRTZ_LOCKS, QRTZ_SCHEDULER_STATE, JOB_DETAILS, TRIGGERS oraz sesje Quartz22AdoInitProbe: wszystkie 0. PASS dla pięciu kontroli; nie jest to pełna inwentaryzacja wszystkich tabel.

Preflight właściciela: Release 534296, Version 4.8.10008, Install=1; katalog reference assemblies v4.8.1 obecny, v4.8 mscorlib.dll nieobecny; SDK 8.0.428, 9.0.124/205/321, 10.0.115. Przyjmujemy net481 zamiast net48, bez instalowania dodatkowego targeting pack. Obecność konkretnego mscorlib.dll v4.8.1 sprawdza launcher; build/runtime smoke nadal wymagane. [TFM Microsoft](https://learn.microsoft.com/dotnet/standard/frameworks).

C09.2: osobny SDK-style projekt Quartz22LegacyReference, Quartz [2.2.0], x64, C# 7.3, systemowe assemblies. C09.3: RAMJobStore start/stop, weryfikacja metadanych i naturalnego zakończenia procesu, watchdog 60 s. Brak dostępu do SQL. Nie instalujemy pakietów System.Configuration.ConfigurationManager i System.Data.SqlClient użytych w LAB B. Nie modyfikujemy Quartz. C09.4 job execution i dalsze etapy oczekują wyników. Runtime produkcyjny nieznany; net481 jest środowiskiem referencyjnym. Planowana osobna baza/login LAB A w istniejącej instancji, bez izolacji zasobów instancji; decyzja nie jest jeszcze wdrożona.
