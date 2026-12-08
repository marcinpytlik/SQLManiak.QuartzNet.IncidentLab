# C09.8.3b.1–2 — Wyniki cleanup i regresji recovery

## Cleanup przed regresją

Na commicie 923468f uzyskałem build PASS (1,5 s), guard PASS, DeleteJob przez API Quartz bez Start, Shutdown PASS i naturalny exit 0. SQL 15: dziewięć tabel danych pustych, dwa rekordy state, trzy rekordy locks, brak sesji quartz22_legacy. Wartości LAST_CHECKIN_TIME NODE01=639323621736683206 i NODE02=639323621737456400 pozostały identyczne z odczytem przed cleanup. C09.8.3b.1 CLOSED dla przedstawionych wyników.

## Regresja

Na tym samym commicie uzyskałem build PASS (1,4 s), preflight PASS, dwie sondy EXECUTING/REQUESTS_RECOVERY=1, postęp check-in trzech instancji, Kill NODE03 (exit -1), zniknięcie jego state, naturalne zakończenie NODE01/02 oraz launcher exit 0. Working tree clean.

| Zdarzenie UTC 2026-12-08 | Pierwsza próba | Regresja |
|---|---|---|
| ORIGINAL BEGIN | 21:27:54.3423662 | 21:37:02.0802685 |
| Kill command | 21:28:04.3096809 | 21:37:11.6627694 |
| RECOVERED BEGIN | 21:28:18.6388143 | 21:37:25.8895843 |
| Pierwsza próbka bez NODE03 | 21:28:19.0238097 | 21:37:26.3154933 |
| RECOVERED END | 21:28:19.6493126 | 21:37:26.8919110 |
| Node recovery | NODE01 | NODE02 |
| Kill → BEGIN (s) | 14,3291334 | 14,2268149 |
| BEGIN → END (s) | 1,0104983 | 1,0023267 |
| Launcher exit | 1 | 0 |

Średnia Kill → BEGIN 14,27797415 s, różnica 102,3185 ms. Dwie próby nie stanowią baseline ani SLA. Nie utożsamiam odczytu braku state z dokładnym czasem DELETE/commit. W regresji ostatnia próbka zawierająca NODE03 21:37:25.2954029, pierwsza bez niego 21:37:26.3154933.

W obu przebiegach zaobserwowałem jeden ORIGINAL BEGIN bez END, jeden RECOVERED BEGIN/END z nowym FireInstanceId i zamienione name/group w RecoveringTriggerKey. Nie zmieniałem oryginalnej biblioteki. Pierwszy exit 1 pozostaje w historii, regresja walidatora PASS.

SQL 14: state NODE01/02 z interwałem 7500, trzy lock rows, jeden RecoveryJob/RecoveryLab klasy LegacyRecoverableJob, Quartz22LegacyReference, IS_DURABLE=1, REQUESTS_RECOVERY=1; triggers/simple/fired/sessions 0. Brak osobnego PRINT SQL, przedstawione kontrole PASS. C09.8.3b.2 CLOSED.

## C09.8.4 — Final Cluster Cleanup

Ponawiam już zweryfikowany Invoke-LegacyRecoveryJobCleanup.ps1 tylko po potwierdzeniu braku sesji i innych schedulerów. Potem SQL 15. Oczekuję dziewięciu pustych tabel, dwóch zachowanych rekordów state (NODE01 ticks 639323627209924104; NODE02 ticks 639323627209767431), trzech lock rows, zero sesji. Zachowuję state i locks jako udokumentowany stan końcowy, nie usuwam ich ręcznie. Nie jest to reset do pustego state; dotychczasowy empty-preflight nie przejdzie. Jeśli następny eksperyment będzie wymagał pustego state, zaprojektuję osobny reset z guardami lub nową bazę. Nie usuwam bazy, loginu, kontenera ani logów. C09.8.4 oczekuje wykonania.

Nie potwierdziłem jeszcze ruchu SQL przez XE, misfire w osobnym scenariuszu, awarii sieci, pool exhaustion, obciążenia ani przyczyny incydentu produkcyjnego. Phase 01.2.1 pozostaje otwarta do zamknięcia dokumentacji i rewizji ADR.
