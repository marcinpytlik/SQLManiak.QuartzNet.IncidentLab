# Phase 01.2.1 — Badanie zgodności Quartz.NET 2.2 z .NET 10

Data: 2026-12-08. Status: FUNCTIONAL VALIDATION CLOSED / ARCHITECTURE ACCEPTANCE PENDING. Poniższe wpisy chronologiczne zachowują historyczne statusy. Aktualny stan w końcowej sekcji. Właściciel zgłosił Quartz.NET 2.2 jako wersję produkcyjną; dokładny pakiet, runtime, provider, konfiguracja klastra i schemat nadal wymagają prywatnej weryfikacji. W eksperymencie wybrano pakiet 2.2.0, nie dowiedziono jego identyczności z produkcją.

## Wyniki
Źródło: logi lokalne przekazane przez właściciela, zredagowane do syntetycznego eksperymentu. Nie publikujemy surowych danych produkcyjnych.

| ID | Próba | Wynik |
|---|---|---|
| C01 | Restore | PASS z NU1701 |
| C02 | Build | PASS z NU1701 |
| C03 | Assembly loading | PASS |
| C04 | Domyślna fabryka bez ConfigurationManager | FAIL — FileNotFoundException |
| C05 | Dodanie ConfigurationManager | PASS dla usunięcia poprzedniej bariery; inicjalizacja nadal FAIL — HttpContext |
| C05.1 | Konfiguracja programowa | PASS — fabryka i scheduler |
| C06.1 | Start | PASS |
| C06.2 | Shutdown(true) | FAIL — RemotingException TypeLoadException |
| C07 | Jednorazowe wykonanie jobu RAMJobStore | PASS dla wejścia do Execute i sygnału zakończenia; całe uruchomienie exit 2 |
| C08–C11 | SQL, AdoJobStore, clustering, misfire i recovery | NOT TESTED |

[Rejestr eksperymentów](../compatibility/README.md). [Projekt odtwarzający](../../experiments/Quartz22CompatibilityTest/README.md).

## Decyzja architektoniczna proponowana
- LAB A (Legacy Reference): Quartz 2.2.0, .NET Framework 4.8 na Windows, historyczny provider i schemat do weryfikacji. Priorytet rekonstrukcji.
- LAB B (Compatibility Experiment): oryginalny Quartz 2.2.0 na .NET 10, izolowany eksperyment, nie kandydat produkcyjny. Brak poprawnego shutdown blokuje dopuszczenie do normalnych testów cyklu życia.
- LAB C (Modern Reference): współczesna wersja Quartz na .NET 10, wersje do przypięcia. Porównanie całych stosów, nie izolowany efekt wersji Quartz.

Każdy profil używa odrębnych zasobów, osobnego schematu zgodnego z wersją i własnych artefaktów. Nie wolno współdzielić tabel AdoJobStore między wersjami. Sondy A/B z Phase 00.2 oznaczają ścieżki komunikacji, nie nazwy LAB A/B/C. Plan izolacji Windows host/VM i Linux Compose wymaga odrębnej weryfikacji; nie zakładać, że host Windows jest izolowany przez sieci Compose. ADR-001–012 pozostają projektami; korekta architektury przed Phase 01.3.

## Następne kroki
C08.1: identyfikacja historycznego providera na podstawie pakietu i źródła odpowiedniej wersji.
C08.2: osobny smoke test połączenia SQL z tym providerem.
C08.3: historyczny schemat SQL, pochodzenie, SHA-256, osobna baza syntetyczna.
C08.4: inicjalizacja AdoJobStore.
C08.5: zapis jobu i triggera, potwierdzenie w SQL.
C08.6: wykonanie jobu, stan triggera i błędy.
C08.7: trwałość i ponowne uruchomienie, z rozróżnieniem graceful shutdown i awarii.
C08.8: clustering/check-in; odpowiada C10. C11: misfire/recovery.
Przed C08.2–C11 wymagany izolowany cel SQL, preflight, bezpieczny cleanup i limit czasu. W LAB B nie traktować Environment.Exit jako poprawnego shutdown; przy nieusuwalnej barierze ograniczyć zakres i kontynuować na LAB A.

## Bramka
- [x] Udokumentowano C01–C07 i ograniczenia.
- [x] Przygotowano projekt odtwarzający, powtórzenie 3/3 zgodne z oczekiwaniami na ad4eca7.
- [x] C08.1–3: provider i historyczny schemat zweryfikowane w zakresie przedstawionych kontroli; pełne metadata/hash nadal do weryfikacji.
- [x] Wykonano referencyjny smoke test LAB A (net481), C09.8.4 CLOSED.
- [ ] Rozstrzygnięto zakres dalszych prób LAB B oraz zatwierdzono poprawki ADR.
- [ ] Zatwierdzono przejście do Phase 01.3.

Nie zmieniono oryginalnych DLL. Nie potwierdzono zgodności produkcyjnej ani przyczyny incydentu. Brak oficjalnego wsparcia nie jest równoważny całkowitemu brakowi możliwości wykonania kodu.

## Aktualizacja C08.1
[Powtarzalność](../compatibility/06-REPRODUCIBILITY.md) i [analiza historycznego źródła](../compatibility/07-SQL-PROVIDER-DEEP-DIVE.md) zapisane. Provider SqlServer-20 ustalony w tagu v2.2. Schemat oraz działanie providera w binarnym pakiecie pozostają do weryfikacji; dodano offline provider-probe, jeszcze nie uruchomiony.

## Aktualizacja C08.1b–d
[Wyniki offline](../compatibility/08-OFFLINE-PROVIDER-RESULTS.md): brak SqlClient FAIL, dodanie 4.9.1 PASS, tworzenie command i parameter PASS. Historyczny schemat nadal otwarty. C08.2 wymaga osobnego izolowanego SQL lab; nie zatwierdzono jeszcze docelowej architektury.

## Aktualizacja C08.2.0–1
C08.1 powtórzony na 237e320 PASS (offline). [Preflight](../compatibility/09-SQL-LAB-PREFLIGHT.md) PASS; Compose przygotowany, oczekuje uruchomienia. SQL readiness, baza, login i połączenie nadal NOT TESTED.

## C08.2.2–4
[Inicjalizacja](../compatibility/10-SQL-LAB-INITIALIZATION.md) PASS według przekazanych kontroli. Nowy sql-connection-probe oczekuje lokalnego testu.

## C08.2.4–5
[Open/Close PASS](../compatibility/11-SQL-CONNECTION-RESULTS.md), 83,45 ms, exit 0. C08.2.5 przygotowano, oczekuje lokalnego testu.

## C08.2.5–6
[Wyniki poleceń SQL](../compatibility/12-SQL-COMMAND-RESULTS.md) PASS, exit 0. C08.2.6 przygotowano, oczekuje lokalnego testu.

## C08.2.6–C08.3
[Transakcje PASS i schemat historyczny](../compatibility/13-TRANSACTIONS-AND-HISTORICAL-SCHEMA.md). C08.3 źródło potwierdzone, instalacja oczekuje lokalnej walidacji.

## C08.3b–d
[Walidacja schematu](../compatibility/14-SCHEMA-VALIDATION-AND-PERMISSIONS.md): PASS dla przekazanych kontroli nazw i metadanych. Skrypty uprawnień 07–08 przygotowane; oczekują lokalnego testu. VS Code + PowerShell + Docker/sqlcmd.

## C08.3d–C08.4
44/44 DML, 6/6 kontroli szerokich praw PASS. [AdoJobStore init](../compatibility/15-ADOJOBSTORE-INITIALIZATION.md) przygotowane, oczekuje lokalnego testu.

## C08.4 — wynik częściowy
[Wyniki i hipoteza źródłowa](../compatibility/16-ADOJOBSTORE-RUNTIME-BARRIERS.md): init PASS; Start HttpContext FAIL; Shutdown RemotingException FAIL; exit 3. Diagnostyka stack trace przygotowana. C08.5–8 LAB B zablokowane, plan LAB A net48.

## C08.4.2
[Potwierdzenie stack trace](../compatibility/17-CONFIRMED-RUNTIME-BARRIERS.md): diagnostyka PASS, Start/Shutdown FAIL. LAB B C08.5–8 BLOCKED. Proponowany LAB A: preflight net48, oddzielna baza/login, oryginalna biblioteka.

## C08.4.3 i C09.1–3
[Legacy Reference](../compatibility/18-LEGACY-REFERENCE-PREFLIGHT.md): cleanup 5/5 PASS; preflight wskazuje net481. Projekt i smoke przygotowane, oczekują lokalnej kompilacji i wykonania.

## C09.3–4
[Legacy Smoke](../compatibility/19-LEGACY-SMOKE-RESULTS.md) PASS, naturalny exit 0. C09.4 ram-job przygotowany; oczekuje lokalnej walidacji.

## C09.4–5
[RAMJobStore PASS](../compatibility/20-LEGACY-RAMJOB-AND-DATABASE.md), naturalny exit 0, count=1. C09.5 skrypty odrębnej bazy i loginu przygotowane.

## C09.5–6
[Legacy AdoJobStore](../compatibility/21-LEGACY-ADOJOBSTORE-INITIALIZATION.md): izolacja PASS, init probe przygotowany.

## C09.6–6.1
[Legacy AdoJobStore — lifecycle PASS](../compatibility/22-LEGACY-ADOJOBSTORE-RESULTS.md), naturalny exit 0. Kontrola stanu po inicjalizacji oczekuje wykonania. C09.7 zablokowany do potwierdzenia stanu.

## C09.6.1–C09.7.1
[Kontrola i trwała rejestracja](../compatibility/23-LEGACY-PERSISTENT-REGISTRATION.md): post-init PASS dla przedstawionych wyników, ado-register przygotowany; oczekuje lokalnego testu.

## C09.7.1–2
[Persistent execution](../compatibility/24-LEGACY-PERSISTENT-EXECUTION.md): rejestracja PASS, ado-execute przygotowany.

## C09.7.2–3
[Persistence and cleanup](../compatibility/25-LEGACY-PERSISTENCE-AND-CLEANUP.md): wykonanie PASS, weryfikacja po restarcie i cleanup przygotowane, oczekują lokalnych wyników.

## C09.7.3–C09.8.1
[Cluster check-in](../compatibility/26-LEGACY-CLUSTER-CHECKIN.md): verify/cleanup PASS, trzyprocesowy smoke przygotowany, oczekuje lokalnej walidacji.

## C09.8.1
[Wyniki Cluster Check-in](../compatibility/27-LEGACY-CLUSTER-CHECKIN-RESULTS.md): trzy procesy, advancing check-ins 3/3, exit 0. SQL 12 post-shutdown PENDING; nie ponawiać przed oceną.

## C09.8.1b
[Stan po Shutdown](../compatibility/29-LEGACY-CLUSTER-POST-SHUTDOWN.md): trzy zachowane wpisy state, STATE_ACCESS i TRIGGER_ACCESS. PASS dla dwóch kontroli; jobs/triggers/fired/sessions PENDING.

## C09.8.1b–2
Post-shutdown wszystkie przedstawione kontrole PASS; [clustered jobs](../compatibility/30-LEGACY-CLUSTERED-JOBS.md) przygotowane, oczekują lokalnego testu.

## C09.8.2–3a
[Clustered jobs PASS](../compatibility/31-LEGACY-CLUSTERED-JOBS-RESULTS.md), [idle recovery](../compatibility/32-LEGACY-IDLE-CLUSTER-RECOVERY.md) przygotowany; oczekuje lokalnej walidacji.

## C09.8.3a–b
[Idle recovery PASS](../compatibility/33-LEGACY-IDLE-RECOVERY-RESULTS.md); [running job recovery](../compatibility/34-LEGACY-RUNNING-JOB-RECOVERY.md) przygotowane, oczekuje lokalnego testu.

## C09.8.3b
[Recovery funkcjonalne i anomalia TriggerKey](../compatibility/35-LEGACY-RECOVERY-TRIGGER-KEY-ANOMALY.md): launcher exit 1, poprawka oczekuje regresji, metadane SQL 14 PENDING. Nie ponawiać przed cleanup.

## C09.8.3b.1
Metadane recovery job PASS; [cleanup przed regresją](../compatibility/36-LEGACY-RECOVERY-CLEANUP-AND-RETEST.md) przygotowany. Retest PENDING.

## C09.8.3b.1–2 i C09.8.4
[Cleanup i regresja PASS](../compatibility/37-LEGACY-RECOVERY-REGRESSION-RESULTS.md); pierwszy exit 1 zachowany, regresja exit 0, SQL metadane PASS. Final cleanup przez istniejący launcher i SQL 15 PENDING; zachowujemy state/locks. Phase 01.2.1 nadal IN PROGRESS.

## C09.8.4 — Zamknięcie funkcjonalne
[Raport końcowy i macierz wyników](../compatibility/38-LEGACY-REFERENCE-CLOSURE.md). Final cleanup exit 0, SQL 9/9 pustych tabel, state 2 bez zmiany ticks, locks 3, sessions 0. ADR-013–016 przygotowane jako propozycje, nie zatwierdzone. Phase 01.3 nadal wstrzymana do akceptacji architektury. Misfire, XE i właściwe scenariusze incydentu pozostają otwarte.

## Decyzja GO
2026-12-08: GO Phase 01.3; kierunek ADR zaakceptowany, badania kompatybilności zamknięte w opisanym zakresie. Nie rozszerzam wniosków na produkcję. Phase 01.3.1 rozpoczęta.
