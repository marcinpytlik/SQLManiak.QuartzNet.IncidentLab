# SQLManiak.QuartzNet.IncidentLab

## Stan projektu

Phase 00 — zamknięta dokumentacyjnie (PR #1). Phase 01.1 — zamknięta po lokalnej walidacji 49/49. Phase 01.2 — kierunek architektury zaakceptowany (GO). Phase 01.2.1 — walidacja funkcjonalna zakończona: LAB B net10.0 ma bariery Start AdoJobStore i Shutdown; LAB A net481 przeszedł lifecycle, trwałość, klaster, recovery i final cleanup. [Raport końcowy](docs/compatibility/38-LEGACY-REFERENCE-CLOSURE.md). ADR-001–016 zaakceptowane jako kierunek; Phase 01.3.1 statycznie zweryfikowana; Phase 01.3.2 przygotowana. Pomiary incydentu jeszcze niewykonane.

## Jak czytać dokumentację

1. [Phase 00.1 — Rekonstrukcja incydentu](docs/phases/PHASE-00.1-INCIDENT-RECONSTRUCTION.md).
2. [Phase 00.2 — Projekt eksperymentów](docs/phases/PHASE-00.2-EXPERIMENT-DESIGN.md).
3. [Phase 00.3 — Zamknięcie i macierz wymagań](docs/phases/PHASE-00.3-PROJECT-CHARTER-CLOSURE.md).
4. [Phase 01.1 — Fundament repozytorium](docs/phases/PHASE-01.1-REPOSITORY-FOUNDATION.md).
5. [Phase 01.2 — Architektura rozwiązania](docs/phases/PHASE-01.2-SOLUTION-ARCHITECTURE.md), [topologia](docs/architecture/LAB-ARCHITECTURE.md), [rejestr ADR](docs/adr/README.md).
6. [Phase 01.2.1 — Badanie zgodności](docs/phases/PHASE-01.2.1-QUARTZ22-COMPATIBILITY.md), [wyniki](docs/compatibility/README.md), [reproduktor](experiments/Quartz22CompatibilityTest/README.md).
7. [Zasady współpracy](CONTRIBUTING.md), [bezpieczeństwo](SECURITY.md), [historia zmian](CHANGELOG.md).

## Uruchomienie na obecnym etapie

**LAB A — Legacy Reference:** [instrukcja kompilacji i runtime](docs/compatibility/28-LEGACY-BUILD-AND-RUNTIME.md), [instrukcje eksperymentów](experiments/Quartz22LegacyReference/README.md). Kompilujemy własny kod net481 przy użyciu współczesnego SDK .NET 10, bez rekompilacji Quartz 2.2.0. SQL Server działa w lokalnym kontenerze; aplikacja legacy działa na Windows.

Wymagania walidacji szkieletu: Git i PowerShell 7.x. Z katalogu repozytorium uruchom `pwsh -NoProfile -File ./scripts/validation/Test-RepositoryFoundation.ps1`. Dostępny jest izolowany reproduktor zgodności w experiments; docelowe solution są szkieletami, docelowy Compose jeszcze nie powstał. Docelowe wymagania: .NET 10 SDK, Docker Desktop z Compose, SQL Server 2022 Developer w kontenerze oraz PowerShell 7.6. Konkretne wersje i instrukcje uruchomienia pojawią się w Phase 01.3 i 02.

## Cel
Odtworzyć w izolowanym laboratorium zachowanie Quartz.NET z trwałym magazynem SQL Server podczas blokad, awarii komunikacji, presji zasobów i odzyskiwania sprawności. Rozróżnić przyczynę incydentu od skutków. Pytanie badawcze: czy aplikacja może utracić dostęp do bazy mimo działającej instancji SQL Server, bez restartu lub failover?

## Kontekst incydentu
Inspiracją jest rzeczywisty incydent aplikacyjny trwający około 15 minut, z błędami połączeń, przy wykluczonym restarcie i failover SQL Server. Zaobserwowano zapytanie do tabeli QRTZ_SCHEDULER_STATE, co nie dowodzi przyczyny problemu.

```sql
SELECT * FROM QRTZ_SCHEDULER_STATE;
```

Repozytorium jest publiczne, dlatego nie publikujemy nazw produkcyjnych baz, adresów, portów produkcyjnych, identyfikatorów zapytań ani surowej telemetrii incydentu. Dane doświadczalne będą syntetyczne. Właściciel zgłosił Quartz.NET 2.2; dokładny pakiet, runtime i konfiguracja pozostają niezweryfikowane. Wyniki POC nie są dowodem przyczyny incydentu.

## Architektura (pierwotny projekt, w rewizji)
Proponowane profile Legacy Reference, Compatibility Experiment i Modern Reference opisano w Phase 01.2.1; poniższy projekt .NET 10 nie jest już jedynym planowanym wariantem.
Trzy instancje .NET 10 Worker Service z Quartz.NET AdoJobStore i clusteringiem; wspólna baza QuartzLabDB na SQL Server 2022 Developer. Toxiproxy na ścieżce aplikacyjnej; niezależna ścieżka diagnostyczna bez proxy. Docker Desktop/Compose, Microsoft.Data.SqlClient, PowerShell 7.6, Extended Events, Query Store, DMV, xUnit. Port hosta i wersje pakietów ustalimy i przypniemy w kolejnych fazach. Nie przyjmujemy domyślnego interwału check-in bez weryfikacji wersji; ustawienia testowe będą jawne.

## Hipotezy
- H01: SQL Server działa poprawnie, lecz aplikacja nie może otworzyć nowych połączeń.
- H02: Problemy komunikacyjne mogą wtórnie wyczerpać pulę połączeń.
- H03: Blokady tabel Quartz zakłócają scheduler bez awarii całej instancji.
- H04: Ponawianie operacji może zwiększyć obciążenie po odzyskaniu komunikacji.
- H05: Odczyt QRTZ_SCHEDULER_STATE może być symptomem, nie źródłem incydentu.

Każda hipoteza wymaga próby kontrolnej, mierzalnych kryteriów oraz możliwości odrzucenia. Korelacja czasowa nie wystarcza do ustalenia przyczynowości.

## Anatomia AdoJobStore
| Tabela | Zakres analizy |
|---|---|
| QRTZ_SCHEDULER_STATE | Stan instancji i check-in |
| QRTZ_LOCKS | Synchronizacja |
| QRTZ_TRIGGERS | Stan wyzwalaczy |
| QRTZ_FIRED_TRIGGERS | Uruchomione wyzwalacze |
| QRTZ_JOB_DETAILS | Definicje zadań |
| QRTZ_CRON_TRIGGERS | Harmonogramy CRON |
| QRTZ_SIMPLE_TRIGGERS | Proste harmonogramy |
| QRTZ_PAUSED_TRIGGER_GRPS | Wstrzymane grupy |

Porównamy rzeczywiste SQL przechwycone przez XE z kodem źródłowym przypiętej wersji Quartz.NET.

## Scenariusze
| ID | Scenariusz |
|---|---|
| T01 | Jeden scheduler — baseline |
| T02 | Trzy schedulery — baseline |
| T03 | Blokowanie QRTZ_SCHEDULER_STATE |
| T04 | Blokowanie QRTZ_LOCKS |
| T05 | Długotrwała transakcja |
| T06 | SQL Command Timeout |
| T07 | SQL Connection Timeout |
| T08 | Zwiększone opóźnienie |
| T09 | TCP Connection Reset |
| T10 | Utrata komunikacji |
| T11 | Wyczerpanie puli połączeń |
| T12 | Restart aplikacji |
| T13 | Awaria jednego schedulera |
| T14 | Restart SQL Server — kontrola |
| T15 | SQL Server THREADPOOL — presja zasobów |
| T16 | Piętnastominutowy incydent złożony |
| T17 | Powrót do normalnej pracy |

Toxiproxy emuluje wybrane zakłócenia strumienia TCP, a nie wszystkie zachowania routerów i sieci; rzeczywiste retransmisje i utratę pakietów zweryfikujemy oddzielnie. T15 wymaga limitów zasobów i bezpiecznego mechanizmu przerwania. Każdy test ma baseline, fault injection, recovery, cleanup i raport. Wyłącznie izolowane środowisko.

## Telemetria
- SQL Server: wait statistics (delty), blocking chains, Query Store, XE, worker threads, user connections, uptime.
- Sieć: TCP established, retransmisje, reset, latency, timeout, niezależne próby połączeń.
- .NET: connection pool, thread pool, SqlException, retry, OpenAsync duration, logi.
- Quartz: check-in, misfires, trigger acquisition, recovery, execution duration.
- Wspólny czas UTC, RunId i identyfikatory instancji; zapis błędów i luk telemetrycznych. Brak danych nie oznacza braku awarii.

## Roadmap
| Phase | Zakres |
|---|---|
| 00 | Karta projektu i hipotezy incydentu |
| 01 | Fundament repozytorium i architektura |
| 02 | Infrastruktura Docker |
| 03 | Pojedynczy scheduler Quartz.NET |
| 04 | Analiza AdoJobStore |
| 05 | Klastrowanie Quartz.NET |
| 06 | Diagnostyka SQL Server |
| 07 | Pomiary referencyjne |
| 08 | Blokowanie i blokady SQL |
| 09 | Wymuszanie awarii komunikacji |
| 10 | Wyczerpanie puli połączeń |
| 11 | Awaria i odzyskanie schedulera |
| 12 | Współbieżność i presja zasobów |
| 13 | Odtworzenie incydentu złożonego |
| 14 | Analiza przyczyn |
| 15 | Automatyczne testy regresji |
| 16 | Procedury diagnostyczne DBA |
| 17 | Raport i zamknięcie projektu |

## Docelowa struktura (planowana)
```text
README.md
CHANGELOG.md
Directory.Build.props
Directory.Packages.props
SQLManiak.QuartzNet.IncidentLab.slnx
docker-compose.yml
docs/{architecture,incident,phases,scenarios,diagnostics,adr,runbooks}/
src/{IncidentLab.Worker,IncidentLab.LoadGenerator,IncidentLab.Diagnostics,IncidentLab.Dashboard}/
sql/{install,quartz,monitoring,extended-events,scenarios}/
scripts/{infrastructure,scenarios,network,diagnostics}/
tests/{UnitTests,IntegrationTests,IncidentTests}/
artifacts/{baselines,evidence,reports,runs}/
```

## Zamknięcie Phase 00
Karta projektu została scalona do main. Weryfikacja dowodów produkcyjnych oraz wersji schedulera pozostaje otwarta; progi projektowe wymagają walidacji przed pomiarami. Szczegóły w Phase 00.3.

## Rezultaty
Powtarzalny POC, dowody pomiarowe, runbook DBA, raport końcowy i materiał edukacyjny: **Inside Quartz.NET — SQL Server Through the Eyes of a DBA**. Pierwszy proponowany artykuł: *SQL Server Is Up. Why Is My Scheduler Down?*

## Phase 01.3.1
[SDK i wersje pakietów](docs/phases/PHASE-01.3.1-SDK-PACKAGE-BASELINE.md). Uruchom `pwsh -NoProfile -File ./scripts/validation/Test-SdkPackageBaseline.ps1`.

## Phase 01.3.2
[Struktura solution](docs/phases/PHASE-01.3.2-SOLUTION-STRUCTURE.md). Dwa solution: modern i Legacy Windows, dziewięć unikalnych projektów. `pwsh -NoProfile -File ./scripts/validation/Test-SolutionStructure.ps1`.
