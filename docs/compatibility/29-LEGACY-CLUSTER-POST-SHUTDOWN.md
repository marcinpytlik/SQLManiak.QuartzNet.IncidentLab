# C09.8.1b — Stan klastra po Shutdown

W kontroli po zakończeniu smoke C09.8.1a odczytałem trzy zachowane rekordy schedulera Quartz22LegacyCluster.

| Instance | LAST_CHECKIN_TIME (ticks) | UTC | CHECKIN_INTERVAL (ms) |
|---|---:|---|---:|
| NODE01 | 639323589611471668 | 2026-12-08T20:36:01.1471668Z | 7500 |
| NODE02 | 639323589612982087 | 2026-12-08T20:36:01.2982087Z | 7500 |
| NODE03 | 639323589612029787 | 2026-12-08T20:36:01.2029787Z | 7500 |

QRTZ_LOCKS zawiera dwa rekordy: Quartz22LegacyCluster/STATE_ACCESS oraz Quartz22LegacyReference/TRIGGER_ACCESS. Potwierdziłem, że rekordy state pozostały po naturalnym zakończeniu trzech procesów z exit 0. Zgodne z analizą JobStoreSupport.Shutdown i ClusterManager.Shutdown w tagu v2.2. Nie utożsamiam rekordów z aktywnymi procesami ani blokadami silnika. Nie wykonałem jeszcze obserwacji recovery ani przechwycenia SQL przez XE.

Status: PASS dla dwóch przekazanych result sets. Nie otrzymałem wyników pozostałych kontroli SQL 12 (jobs/triggers/fired/sessions) ani końcowego PRINT. Przed zamknięciem C09.8.1b wykonam pełny SQL 12 jako administrator, bez usuwania state. C09.8.2 pozostaje zablokowany do potwierdzenia tych kontroli. Nie uruchamiam ponownie dotychczasowego launchera, ponieważ wymaga pustego state. Zachowane wpisy będą materiałem do dalszej obserwacji. Nie zmieniam kodu ani danych w tym commicie.

## Uzupełnienie wyniku
Odczytałem Jobs=0, Triggers=0, FiredTriggers=0 i brak sesji quartz22_legacy. C09.8.1b PASS dla wszystkich przedstawionych kontroli (bez osobnego komunikatu PRINT). Zamykam etap; zachowuję state i lock rows.
