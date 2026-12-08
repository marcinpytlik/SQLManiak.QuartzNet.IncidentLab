# Zamknięcie funkcjonalnej walidacji Legacy Reference

Data: 2026-12-08. C09.8.4 CLOSED; Phase 01.2.1: wyniki badań zamknięte, akceptacja architektury oczekuje decyzji.

## Cel i metoda
Zacząłem od pytania, czy Quartz.NET 2.2.0 można uruchomić na .NET 10 bez zmiany biblioteki. Rozdzieliłem kompilację, dostępność API runtime, komunikację SQL, cykl życia schedulera i zachowanie klastra. Zachowałem nieudane próby jako dowody, a po potwierdzeniu barier uruchomiłem odrębny projekt net481. Nie utożsamiam środowiska referencyjnego z produkcją. Szczegóły metody: [28](28-LEGACY-BUILD-AND-RUNTIME.md).

## Macierz wyników
| Zakres | LAB B net10.0 | LAB A net481 | Dowód |
|---|---|---|---|
| Restore/build Quartz 2.2.0 | PASS z NU1701 | PASS | 01–05, 19, 28 |
| Domyślna fabryka | FAIL HttpContext po dodaniu ConfigurationManager | Nie badano tej ścieżki | 02 |
| Programowa konfiguracja RAMJobStore | PASS | PASS | 03, 19 |
| Jednorazowe zadanie RAM | PASS ciała joba | PASS | 05, 20 |
| Graceful Shutdown | FAIL RemotingException | PASS | 04, 19 |
| Provider SQL | PASS po dodaniu System.Data.SqlClient 4.9.1 | PASS systemowy SqlClient | 08, 11, 22 |
| SQL scalar/parametry/commit/rollback | PASS w izolowanej sondzie | SELECT 1 PASS, transakcyjny AdoJobStore funkcjonalnie PASS | 12–13, 22–25 |
| Historyczny schemat i granty | PASS w zakresie kontroli | PASS w zakresie kontroli | 13–14, 20–21 |
| AdoJobStore Start | FAIL LogicalThreadContext/HttpContext | PASS | 17, 22 |
| Trwałość i ponowny odczyt | BLOCKED | PASS | 23–25 |
| Trzy schedulery i check-in | BLOCKED | PASS | 26–29 |
| Współdzielone wykonanie 18 jobów | BLOCKED | PASS 18/18, 6/6/6 | 30–31 |
| Utrata instancji bez jobów | BLOCKED | PASS | 32–33 |
| Odzyskanie joba | BLOCKED | Funkcjonalnie PASS 2 próby; walidator FAIL→PASS | 34–37 |
| Final cleanup | Ograniczony PASS C08.4.3 | PASS C09.8.4 | 18, niniejszy dokument |

## Wynik końcowy
Na commicie 8677649 uzyskałem build 1,7 s, guard PASS, DeleteJob przez API bez Start, Shutdown PASS, exit 0 i clean working tree. SQL 15: dziewięć tabel danych pustych (JOB_DETAILS, TRIGGERS, SIMPLE_TRIGGERS, CRON_TRIGGERS, SIMPROP_TRIGGERS, BLOB_TRIGGERS, FIRED_TRIGGERS, PAUSED_TRIGGER_GRPS, CALENDARS), zero sesji quartz22_legacy. NODE01=639323627209924104 i NODE02=639323627209767431, oba 7500 ms; wartości identyczne z odczytem po regresji. Locks: Quartz22LegacyCluster/STATE_ACCESS, Quartz22LegacyCluster/TRIGGER_ACCESS, Quartz22LegacyReference/TRIGGER_ACCESS. Nie otrzymałem osobnego PRINT SQL 15; przedstawione wyniki spełniają kryteria. Zachowuję wpisy, kontener, bazę, login i lokalne logi. Nie jest to pełny reset.

## Wnioski ze źródła i eksperymentów
- FileUtil i LogicalThreadContext odwołują się do historycznego System.Web; Shutdown wymaga typu RemotingException. Sam build nie wystarcza do zgodności.
- Historyczny provider SqlServer-20 korzysta z ADO.NET. Nie dowiodłem istnienia odrębnej fizycznej puli Quartz. Smoke z Pooling=false nie jest testem pool exhaustion.
- Historyczny szablon odczytu wszystkich scheduler state nie zawiera WHERE SCHED_NAME. Nie przypisuję jeszcze rzeczywistego SQL z incydentu do konkretnego klienta bez XE.
- Rekord state może przetrwać graceful shutdown; lock row nie jest aktywną blokadą SQL.
- W jednym przebiegu 18 jobów rozdzieliło się po sześć na trzy node. Nie dowodzi to fairness ani exactly-once.
- W idle recovery zaobserwowałem brak NODE03 po ok. 21,99 s; dwa przebiegi running recovery rozpoczęły odzyskiwane wykonanie po 14,329 i 14,227 s od polecenia Kill. Nie jest to SLA.
- RecoveringTriggerKey zamienia name/group w v2.2. Potwierdziłem źródło i dwa przebiegi; zachowałem historyczne zachowanie, poprawiłem walidator, nie DLL. Pierwszy exit 1 pozostaje.
- Recovery ponownie wywołuje ciało joba, nie wznawia go w miejscu przerwania.

## Granice i decyzja
Funkcjonalny zakres C09.1–8.4 zamykam. LAB B zachowuję jako negatywny eksperyment runtime. LAB A wybieram jako referencję do dalszych badań historycznych, LAB C pozostaje planowanym porównaniem nowoczesnego stosu. Nie dowiodłem identyczności binarium z tagiem, pełnej zgodności DDL, bitowej powtarzalności, konfiguracji produkcyjnej ani przyczyny incydentu. Misfire jako odrębny scenariusz, XE, blokady, sieć, pool, presja zasobów i baseline pozostają otwarte. Smoke nie zastępuje T01–T17. Dotychczasowy SQL współdzielony przez dwa odrębne katalogi danych nie oznacza izolacji zasobów instancji. Przed docelowym pomiarem wymagam oddzielnego celu, weryfikacji izolacji, wersji i parametrów. Proponowane ADR-013–016 wymagają akceptacji. Nie przechodzę do Phase 01.3 bez tej bramki.
