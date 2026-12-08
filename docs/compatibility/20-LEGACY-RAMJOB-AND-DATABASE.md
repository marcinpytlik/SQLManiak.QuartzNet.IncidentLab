# C09.4–5 — Legacy RAMJobStore i baza

Właściciel: commit 0801771, build net481 win-x64 1,5 s bez ostrzeżeń w logu, init/start/schedule/execute/shutdown PASS; job UTC 2026-12-08T20:08:06.8073281Z, thread 3, execution count=1, naturalny exit 0, working tree clean. C09.4 PASS; nie dowodzi exactly-once w klastrze.

C09.5: osobna baza Quartz22LegacyLab i login quartz22_legacy, ten sam lokalny kontener SQL 2022 CU26. SIMPLE i RCSI OFF jako ustawienia syntetycznego labu. Skrypty 03–06 wyprowadzone z przetestowanych skryptów LAB B, wyłącznie zmiana nazw i dodanie SQLCMD stop-on-error do walidatora. Zachowany historyczny DDL v2.2. 07 sprawdza HAS_DBACCESS pod dwoma loginami. Separacja dostępu nie oznacza izolacji zasobów instancji. Żadnych zmian w LAB B, konfiguracji instancji ani hasłach istniejących loginów. 01 odmawia przy istniejącej bazie/loginie; 02 ręcznie w niezapisanym zapytaniu, nie zapisywać sekretów. Po błędzie zatrzymać i zbadać stan, nie usuwać bazy automatycznie. Skrypty oczekują lokalnego wykonania; nie testowano jeszcze systemowego SqlClient ani AdoJobStore w LAB A.

## C09.5 — korekta walidatora izolacji
Właściciel zgłosił wykonanie 01–06 bez błędów; 07 zwrócił Msg 916 dla quartz22_probe w Quartz22LegacyLab. Jest to dowód odmowy dostępu w tym kontekście, ale nie kompletna walidacja dwukierunkowa. Przyczyna błędu walidatora: start w bazie Legacy zamiast master przed EXECUTE AS LOGIN. Zmieniono kontekst na master oraz filtr sys.databases na jawnie wskazaną bazę Legacy. Bez zmian uprawnień. Ponowny test 07 wymagany.
