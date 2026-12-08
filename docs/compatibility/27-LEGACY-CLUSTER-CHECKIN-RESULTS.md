# C09.8.1 — Wyniki Cluster Check-in

Wynik właściciela, commit ffda94c: restore 0,4 s, build net481 win-x64 1,4 s bez zgłoszonych ostrzeżeń. Empty preflight PASS. NODE01, NODE02, NODE03 uruchomione z nazwą Quartz22LegacyCluster. Observer potwierdził trzy różne identyfikatory oraz wzrost LAST_CHECKIN_TIME wszystkich instancji przy CHECKIN_INTERVAL=7500 ms. Każdy node zakończył Shutdown i naturalny exit 0. Launcher exit 0, working tree clean.

## Dane pomiarowe UTC (2026-12-08)

| Node | Pierwszy check-in | Drugi check-in | Różnica ms |
|---|---|---|---:|
| NODE01 | 20:35:23.4187058 | 20:35:30.9450262 | 7526,3204 |
| NODE02 | 20:35:23.5943407 | 20:35:31.1131089 | 7518,7682 |
| NODE03 | 20:35:23.5092500 | 20:35:31.0377763 | 7528,5263 |

Średnia 7524,5383 ms, trzy obserwacje; nie jest to baseline. Observer zakończył działanie po spełnieniu warunku, nie obserwował dalszych check-inów. Shutdown NODE01 20:36:03.6408564, NODE02 20:36:03.8701041, NODE03 20:36:03.7767940. Nie dowodzi to HA, cluster recovery, rozproszonego wykonania zadań ani przyczyny incydentu. Observer sam wykonuje SELECT na tabeli scheduler state; nie dowodzi wykonania konkretnego tekstu SQL przez scheduler. W późniejszym XE należy rozdzielić ApplicationName Quartz22Cluster-NODE* i Quartz22ClusterObserver.

## Bramka C09.8.1b

Wynik procesu i obserwacji PASS. SQL 12 (post-shutdown) oczekuje wykonania. Nie zakładamy liczby zachowanych scheduler-state rows, ponieważ historyczne Shutdown nie usuwa bezpośrednio wpisu. Wymagamy braku jobów, triggerów, fired triggers i sesji loginu lab. Nie usuwamy automatycznie wpisów. Nie ponawiać launchera (preflight wymaga pustego state). Następny etap po ocenie wyniku SQL 12: kontrolowane clustered job execution i dalsza obserwacja zachowanych wpisów. Bez zmian kodu i SQL w tym commicie.
