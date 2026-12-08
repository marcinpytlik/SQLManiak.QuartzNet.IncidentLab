# Phase 00.2 — Projekt eksperymentów i kontrakt pomiarowy

Data: 2026-12-08. Status: PROJEKT DO AKCEPTACJI. Zależność: Phase 00.1. Nie wykonano testów; progi są propozycją laboratoryjną, nie produkcyjnym SLA.

## 1. Cel
Odróżnić awarię ścieżki komunikacyjnej, blokowanie SQL, wyczerpanie puli połączeń, presję workerów i błędy koordynacji Quartz.NET. Każda próba ma kontrolę bez awarii, jawne wymuszenie zakłócenia oraz potwierdzony powrót do stanu początkowego.

## 2. Konfiguracja referencyjna
| Parametr | Wartość projektowa |
|---|---|
| SQL | SQL Server 2022 Developer, obraz przypięty digestem w Phase 02 |
| Runtime | .NET 10; wersje Quartz.NET i SqlClient przypięte przed pomiarami |
| Topologia | 1 lub 3 schedulery, odrębne identyfikatory, jedna baza |
| Zadania | 20 syntetycznych zadań co 10 s, rozłożone równomiernie, czas pracy 100 ms |
| Współbieżność Quartz | 10 na instancję |
| Check-in | 10 s, jawnie skonfigurowany; właściwość zweryfikować w wybranej wersji |
| Misfire threshold | 60 s |
| Connect Timeout | 5 s |
| Command Timeout | 30 s dla własnych sond; timeout AdoJobStore zweryfikować oddzielnie |
| Max Pool Size | 100 w bazowej konfiguracji klienta; 5 w T11 |
| Retry | Jawnie zapisane ustawienia Quartz i SqlClient; bez dodatkowej pętli retry w sondzie |
| Izolacja SQL | READ COMMITTED; RCSI OFF w profilu bazowym, osobna próba RCSI ON |
| Czas | UTC do korelacji; zegar monotoniczny do pomiaru czasu trwania |

Nie zakładamy, że ustawienia sondy obowiązują wewnętrzny provider Quartz. Jeżeli wybrana wersja nie obsługuje parametru, dokumentujemy faktyczną wartość i zatwierdzamy nową rewizję kontraktu przed testami.

## 3. Topologia pomiarowa
A: sonda bezpośrednia do SQL z niezależnym połączeniem, bez proxy. B: sonda przez proxy, ta sama operacja i parametry. C: rzeczywisty scheduler przez proxy. D: kolektor SQL bez proxy. Sondy A/B wykonują SELECT 1 na osobnym, niepoolowanym połączeniu (pomiar otwarcia oraz polecenia oddzielnie). Dodatkowa sonda poolowana w T11. Oddzielny identyfikator aplikacji dla każdej roli. Dostępność A nie jest dowodem dostępności wszystkich klientów ani wszystkich operacji SQL.

## 4. Przebieg pojedynczego eksperymentu
| Okno | Czas | Działanie |
|---|---:|---|
| Rozgrzewka | 120 s | Start aplikacji, stabilizacja, bez zaliczania do baseline |
| Baseline | 180 s | Pomiar bez zakłócenia |
| Zakłócenie | 90 s | Jedno kontrolowane wymuszenie |
| Recovery | 180 s | Usunięcie wymuszenia i obserwacja |
| Cleanup | maks. 60 s | Weryfikacja braku pozostałych blokad i toksyn, reset labu |

T16: zakłócenie 900 s, recovery 300 s. T01/T02: identyczne okna bez zakłócenia. Kontrole mają ten sam czas, konfigurację, seed i obciążenie co odpowiadający im eksperyment. Minimum 3 niezależne pary kontrola/awaria dla każdego scenariusza; kolejność par ustalona seedem i zapisana. Odtworzenie danych z deterministycznego fixture między próbami. Nie zastępujemy nieudanych prób kolejnymi bez zachowania wyników.

## 5. Częstotliwość telemetrii
| Pomiar | Interwał |
|---|---|
| Sondy A i B | 1 s, niezależne pętle, maks. jedna trwająca próba na sondę |
| DMV requests, sessions, locks, worker usage | 1 s |
| Wait stats, liczniki SQL i .NET | 5 s; delty z faktycznego odstępu |
| Stan schedulerów i triggerów | 5 s; zapytania ograniczone, timeout 2 s |
| XE, logi aplikacji, zdarzenia jobów, proxy | zdarzeniowo |
| Query Store | interwał agregacji 1 min w labie, weryfikacja flush po próbie |
| Zasoby hosta/kontenerów | 5 s |

Sonda nie uruchamia nowych prób równolegle przy timeout; pominięte sloty zapisuje jako SKIPPED, a nie sukces. Oddzielamy timeout otwarcia, timeout polecenia i timeout pozyskania połączenia z puli w zakresie dostępnym z diagnostyki providera. Liczniki puli agregowane procesowo nie są automatycznie przypisywane pojedynczej puli. Kolektor ma własne ograniczenia; jego zapytania nie mogą same powodować badanego blokowania. Rejestrować utratę zdarzeń XE i resety liczników.

## 6. Metryki i sposób obliczania
- Dostępność sondy = sukcesy / rozpoczęte próby; pokrycie = rozpoczęte próby / planowane sloty; oba wskaźniki raportujemy obok siebie.
- Latencja otwarcia, polecenia i wykonania jobu: p50/p95/p99 metodą nearest-rank; liczba próbek jawna; p99 przy mniej niż 100 próbkach oznaczyć jako mało stabilny.
- Opóźnienie jobu = rzeczywisty start minus planowany start, niezależnie od czasu wykonania.
- Check-in age = czas obserwacji UTC minus LAST_CHECKIN_TIME przeliczony zgodnie ze schematem przypiętej wersji.
- Batch Requests/sec = delta licznika kumulacyjnego / rzeczywisty czas; reset oznacza brak poprawnej delty.
- Lock waits, THREADPOOL, aktywne workery, długości kolejek, połączenia fizyczne oraz sesje raportujemy oddzielnie.
- Retry rate = liczba udokumentowanych ponowień / czas; nie utożsamiać wszystkich nowych zapytań z retry.
- Recovery time = od potwierdzonego usunięcia zakłócenia do początku pierwszego pełnego 30-sekundowego okna stabilności.
- Dla zadań: liczba planowanych, rozpoczętych, ukończonych, błędnych, pominiętych, powtórzonych i odzyskanych. Klucz logiczny wykonania służy wykrywaniu duplikatów, nie gwarantuje exactly-once.

## 7. Progi wspólne
Baseline: co najmniej 99% sukcesów sond A/B i 95% pokrycia slotów; brak nieplanowanych błędów jobów; brak utraty krytycznych zdarzeń. W czasie awarii A uznajemy za zdrową, gdy sukcesy >=99%, pokrycie >=95%, p95 otwarcia i polecenia osobno <= max(100 ms, 2 x p95 kontroli). Próg degradacji B: przynajmniej 3 kolejne nieudane próby albo p95 >= max(500 ms, 3 x p95 kontroli). Próg zakłócenia schedulera: opóźnienie jobu > 20 s, check-in age > 30 s lub udokumentowany błąd koordynacji; nie utożsamiać wieku check-in z decyzją algorytmu recovery. Powrót: przez 30 s sondy i scheduler spełniają progi zdrowia, brak aktywnego wymuszenia i nieplanowanych błędów; backlog raportowany osobno. Wyjątki dla scenariuszy SQL restart i presji zasobów poniżej.

## 8. Macierz scenariuszy
| ID | Wymuszenie / kontrola | Oczekiwany, mierzalny wynik |
|---|---|---|
| T01 | Jeden scheduler, bez awarii | Baseline spełnia progi, brak nieplanowanych błędów |
| T02 | Trzy schedulery, bez awarii | Baseline spełnia progi, trzy aktywne identyfikatory, brak nieplanowanych duplikatów |
| T03 | Transakcja z blokadą zasobu scheduler state przez 90 s | Potwierdzony blocker i oczekiwanie LCK na badanym zasobie; scheduler zdegradowany, A zdrowa |
| T04 | Blokada właściwego zasobu QRTZ_LOCKS przez 90 s | Potwierdzona blokada operacji koordynacyjnej; A zdrowa |
| T05 | Otwarta transakcja na kontrolowanym zasobie jobu przez 90 s | Oczekiwanie lock i jego ustąpienie po rollback; korelacja z jobem |
| T06 | Własna sonda SQL z WAITFOR 45 s, timeout 30 s | Timeout wykonania polecenia, a nie otwarcia połączenia; A niezależna zdrowa |
| T07 | Blackhole połączenia lub handshake w izolowanej ścieżce | >=3 timeouty otwarcia B, etap awarii zapisany, A zdrowa; natychmiastowy reset nie spełnia tego kryterium |
| T08 | Toxiproxy: 500 ms opóźnienia w jednym kierunku | B p95 >= max(500 ms, 3 x kontrola), A zdrowa |
| T09 | Reset TCP w proxy po nawiązaniu połączenia | Zarejestrowany błąd transportu aktywnego połączenia; A zdrowa |
| T10 | Wyłączenie proxy na 90 s | >=3 błędy B, A zdrowa, uptime SQL bez zmian |
| T11 | Osobny klient, Max Pool Size=5, 5 zajętych połączeń, szóste otwarcie | Timeout pozyskania z puli przy zdrowej sondzie A; wariant z awarią sieciową oddzielnie bada H02 |
| T12 | Kontrolowany restart workera | Zmiana identyfikatora procesu, wznowienie check-in i jobów; SQL uptime bez zmian |
| T13 | Zatrzymanie procesu jednego z 3 workerów w trakcie jobu | Pozostałe instancje działają, obserwowana detekcja utraty i recovery według jawnej konfiguracji RequestsRecovery; brak obietnicy exactly-once |
| T14 | Restart kontenera SQL | Obie ścieżki dotknięte, zmiana SQL start time, odzyskanie dostępności po restarcie |
| T15 | Stopniowa, ograniczona presja workerów SQL | Udokumentowany THREADPOOL i wzrost obciążenia workerów; w razie braku wyczerpania wynik INCONCLUSIVE, bez nieograniczonej eskalacji |
| T16 | 900 s: kontrolowana awaria ścieżki i obciążenie retry/puli, warianty jednoczynnikowe jako kontrola | Oś czasu pozwala odróżnić kolejność symptomów; A zdrowa, B zdegradowana, SQL bez restartu; brak twierdzenia o identyczności z produkcją |
| T17 | Usunięcie zakłócenia z wcześniejszej próby | 30 s stabilności, sprawdzenie backlogu, toksyn, blokad i stanu jobów w 180 s (300 s po T16) |

Dokładne polecenia blokujące i konfiguracje proxy będą dopracowane na podstawie rzeczywistego SQL wersji Quartz. Niepowodzenie wymuszenia blokady lub timeoutu nie dowodzi braku podatności.

## 9. Ocena
PASS: prawidłowy baseline, udokumentowane wymuszenie, oczekiwany wynik i wymagane odzyskanie. FAIL: poprawna próba z kompletną telemetrią, lecz wynik sprzeczny z kryterium albo brak wymaganego odzyskania. INCONCLUSIVE: brak wymuszenia, wadliwa kontrola, istotna luka telemetryczna, niezgodność konfiguracji lub przerwanie bezpieczeństwa uniemożliwiające ocenę. ABORTED jest stanem wykonania, nie osobnym wynikiem naukowym. Raportować każdy run; scenariusz uznawać za powtarzalny dopiero po 3 PASS w 3 ważnych próbach, każda rozbieżność wymaga opisu. Wynik testu i ocena hipotezy (wsparta/osłabiona/nierozstrzygnięta) są odrębne. Nie zmieniamy progów po obejrzeniu wyników bez nowej wersji kontraktu i ponownej próby.

## 10. Kontrakt artefaktów
```text
artifacts/runs/<RunId>/
  manifest.json
  configuration.redacted.json
  timeline.ndjson
  probes.ndjson
  sql-samples.ndjson
  quartz-events.ndjson
  dotnet-metrics.ndjson
  network-events.ndjson
  summary.json
  report.md
  checksums.sha256
```

Każde zdarzenie: schemaVersion, runId, scenarioId, source, timestampUtc (ISO 8601), monotonicElapsedMs (lokalny proces), instanceId, eventType, outcome, durationMs (jeżeli dotyczy), errorType/errorNumber (jeżeli dotyczy). Brak pomiaru = null z uzasadnieniem; nie zero. Manifest: commit, wersje, digest obrazów, seed, kontrola powiązana, faktyczne okna, status, liczba próbek, utracone zdarzenia. Checksums nie obejmuje własnego pliku. Przed publikacją walidacja braku sekretów i identyfikatorów produkcyjnych.

## 11. Bezpieczeństwo i przerwanie
Wyłącznie kontenery z etykietą projektu oraz QuartzLabDB; blokada startu testów na nieznanym celu. Przed T15 ustalić limity hosta; proponowany profil pilota 4 CPU/8 GiB dla SQL, stop przy RAM hosta >90% przez 10 s, zajętości dysku >85%, utracie kolektora >15 s (z wyjątkiem jawnie oczekiwanego restartu SQL) lub naruszeniu limitu czasu. T15 ograniczony do maks. 90 s wymuszenia, z niezależnym watchdogiem. Jeżeli host nie pozwala bezpiecznie uruchomić profilu, nie uruchamiać. Cleanup w finally, niezależny watchdog na wypadek awarii procesu; rollback transakcji testowych, usunięcie toksyn, zatrzymanie generatora, przywrócenie kontenerów i weryfikacja sond. Nie wykonujemy zmian globalnej konfiguracji produkcyjnej.

## 12. Akceptacja i dalsze kroki
- [x] Proponowane parametry, czasy, powtórzenia i metryki.
- [x] Macierz T01–T17, reguły oceny i kontroli.
- [x] Kontrakt artefaktów i zabezpieczenia.
- [ ] Akceptacja wartości progowych przez właściciela projektu.
- [ ] Walidacja wykonalności konfiguracji po przypięciu wersji i zasobów.
- [ ] Zamknięcie Phase 00.1 i formalna akceptacja Phase 00.2.

Następny etap: Phase 00.3 — zamknięcie karty projektu i macierzy śledzenia wymagań, a następnie Phase 01 — fundament repozytorium i architektura. Dokumentacja polska; nazwy kodu, metryk i identyfikatorów pozostają techniczne.
