# Phase 00.3 — Zamknięcie karty projektu i macierz śledzenia wymagań

Data: 2026-12-08. Status: GO dla Phase 01 — zamknięcie dokumentacyjne po scaleniu PR. Nie wykonano testów ani nie potwierdzono przyczyny produkcyjnej.

## 1. Decyzja projektowa
Budujemy izolowany POC Quartz.NET z SQL Server 2022, którego celem jest rozróżnianie awarii ścieżki klienta, blokowania, presji zasobów, problemów puli połączeń oraz koordynacji schedulera. Nie odtwarzamy infrastruktury produkcyjnej 1:1. Przyjęcie zakresu POC nie oznacza zatwierdzenia rekonstrukcji incydentu ani stwierdzenia, że produkcja używa Quartz.NET.

## 2. Dokumenty bazowe
- [Karta projektu i roadmap](../../README.md).
- [Phase 00.1 — Rekonstrukcja incydentu i klasyfikacja dowodów](PHASE-00.1-INCIDENT-RECONSTRUCTION.md).
- [Phase 00.2 — Projekt eksperymentów i kontrakt pomiarowy](PHASE-00.2-EXPERIMENT-DESIGN.md).
- Niniejsza macierz stanowi punkt odniesienia do weryfikacji wymagań. W razie sprzeczności progi i parametry eksperymentów po ich akceptacji określa wersjonowany kontrakt Phase 00.2.

## 3. Zakres i wyłączenia
W zakresie: syntetyczne zadania, AdoJobStore, jeden i trzy schedulery, SQL Server 2022 Developer, niezależne sondy, Toxiproxy, diagnostyka SQL i .NET, automatyzacja, powtarzalne raporty, runbook DBA. Poza zakresem: dostęp do produkcji, rzeczywiste dane biznesowe, odtwarzanie WSFC/FCI w pojedynczym kontenerze, pełna emulacja fizycznej sieci, gwarancja exactly-once, dowodzenie przyczyny historycznego incydentu bez oryginalnych danych.

## 4. Macierz śledzenia wymagań
Każdy wiersz ma identyfikator stabilny w kolejnych fazach. Status początkowy wszystkich wymagań: PLANNED. Dowód oznacza oczekiwany artefakt, nie istniejący wynik.

| ID | Wymaganie | Faza realizacji | Test / weryfikacja | Oczekiwany dowód |
|---|---|---|---|---|
| R01 | Powtarzalna struktura repozytorium i przypięte zależności | 01–02 | Przegląd, build, smoke | ADR, manifest wersji, log build |
| R02 | Izolowany SQL i baza QuartzLabDB | 02 | Smoke infrastruktury | Compose, healthcheck, manifest |
| R03 | Jeden scheduler z trwałym magazynem | 03–04 | T01 | Log jobów, stan tabel, XE |
| R04 | Trzy instancje o unikalnych ID i wspólnym magazynie | 05 | T02, T13 | Check-in, zdarzenia jobów, recovery |
| R05 | Niezależne sondy A/B i kolektor | 06–07 | T01–T02, T10, T14 | Próby otwarcia/polecenia i pokrycie |
| R06 | Identyfikacja zapytań i blokad AdoJobStore | 04, 06, 08 | T03–T05 | SQL, XE, łańcuch blokowania, kod właściwej wersji |
| R07 | Rozróżnienie timeout polecenia i otwarcia | 08–09 | T06–T07 | Wyjątki, etap, czas trwania |
| R08 | Kontrolowane zakłócenia transportu | 09 | T08–T10 | Zdarzenia proxy, sondy A/B |
| R09 | Izolacja i obserwacja puli | 10 | T11 i wariant sieciowy | Zajęte połączenia, oczekujące otwarcia, wyjątki |
| R10 | Restart i awaria workera | 11 | T12–T13 | ID procesu, recovery, duplikaty |
| R11 | Restart SQL jako kontrola dodatnia | 11 | T14 | SQL start time, sondy A/B |
| R12 | Ograniczona presja workerów | 12 | T15 | THREADPOOL, worker usage, watchdog |
| R13 | Incydent złożony i powrót | 13 | T16–T17 | Wspólna oś czasu, backlog, recovery |
| R14 | Kontrakt dowodów i integralność artefaktów | 06–15 | Walidacja schematu i sum | manifest.json, checksums.sha256, raport |
| R15 | Powtarzalność i kontrola eksperymentów | 07–15 | 3 pary na scenariusz, zgodnie z kontraktem | Wyniki wszystkich prób, seed, kontrola |
| R16 | Bezpieczny cleanup i ograniczenia celu | 02, 08–15 | Testy negatywne, watchdog, awaria procesu | Log odrzuconych celów i przywrócenia |
| R17 | Ocena hipotez niezależnie od PASS/FAIL testu | 14 | H01–H05 | Macierz dowodów i przeciwdowodów |
| R18 | Runbook DBA i raport końcowy | 16–17 | Przegląd dokumentacji | Runbook, raport, ograniczenia wniosków |
| R19 | Prywatność i dokumentacja po polsku | 01–17 | Przegląd sekretów i treści | Raport kontroli, polskie dokumenty |

## 5. Śledzenie hipotez
| Hipoteza | Scenariusze główne | Kontrola / warunek rozróżniający | Wymagania |
|---|---|---|---|
| H01 | T07–T10, T16 | T14: obie ścieżki mogą zawieść przy restarcie; T01/T02 bez awarii | R05, R07–R08, R11, R13 |
| H02 | T08–T11, T16 | T11 izolowane wyczerpanie puli nie dowodzi jego sieciowej przyczyny; wymagany wariant sieciowy | R08–R09, R13 |
| H03 | T03–T05 | T06 rozróżnia timeout polecenia; kontrola bez blokady | R05–R07 |
| H04 | T09–T10, T16–T17 | Dopasowana kontrola bez awarii i jawne retry | R08, R13–R15 |
| H05 | T01–T05, T16 | Normalny SQL schedulera oraz niezależnie wymuszone awarie | R03–R06, R13, R17 |

Hipotezy pozostają nierozstrzygnięte. M06 (uwierzytelnianie/pre-login) pozostaje konkurencyjnym modelem diagnostycznym; T07 bada timeout ścieżki/handshake, nie dowodzi błędu uwierzytelniania. Osobny test błędnych poświadczeń lub certyfikatu wymaga rozszerzenia macierzy przed realizacją, jeśli okaże się potrzebny.

## 6. Rejestr otwartych ryzyk i decyzji
| ID | Ryzyko / niewiadoma | Działanie | Bramka |
|---|---|---|---|
| G01 | Nieznana implementacja i wersja produkcyjna | Prywatna inwentaryzacja runtime i pakietów | Przed porównaniem z produkcją |
| G02 | Brak ponownej weryfikacji surowych dowodów | Prywatny przegląd E01–E10 i osi czasu | Przed wnioskiem o produkcji |
| G03 | Niepotwierdzone ustawienia Quartz i SqlClient | Przypiąć wersje, zweryfikować API i efektywne ustawienia | Przed baseline Phase 07 |
| G04 | Progi są projektowe | Akceptacja właściciela, pilot wykonalności, wersjonowanie zmian | Przed pomiarami właściwymi |
| G05 | Narzut kolektorów i utrata zdarzeń | Próba z/bez kolektora, jawny pomiar utraty | Phase 06–07 |
| G06 | Proxy nie emuluje całej sieci ani WSFC | Jawne ograniczenia interpretacji | Phase 09, 14 |
| G07 | Presja workerów może destabilizować host | Limity, watchdog, próba przerwania i cleanup | Przed T15 |
| G08 | Ryzyko duplikatów po recovery | Logiczny ID wykonania, jawna polityka recovery/misfire | Phase 05, 11 |
| G09 | Wyciek danych w publicznym repo | Syntetyczne fixture, redakcja, kontrola sekretów | Każdy commit |
| G10 | Rozbieżne zegary i interwały | UTC, monotoniczne czasy lokalne, pomiar offsetu | Phase 06 |
| G11 | Nieskuteczne wymuszenie zakłócenia | Potwierdzić efekt niezależnie; INCONCLUSIVE przy braku dowodu | Każdy scenariusz |
| G12 | Niepełne pokrycie modelu M06 | Decyzja o dodatkowym scenariuszu po identyfikacji technologii | Przed Phase 09 |

## 7. Bramka zamknięcia Phase 00
- [x] Cel, zakres i wyłączenia opisane.
- [x] Rejestr dowodów, konkurencyjne modele i hipotezy udokumentowane.
- [x] Projekt kontraktu pomiarowego i macierz T01–T17 przygotowane.
- [x] Macierz wymagań R01–R19 i rejestr ryzyk G01–G12 przygotowane.
- [x] Dokumenty Phase 00.1–00.3 w języku polskim.
- [x] Właściciel zatwierdził scalenie Phase 00; progi pozostają projektowe do walidacji przed pomiarami.
- [x] Formalny zapis decyzji GO; scalenie potwierdza historia PR na GitHub.

Decyzja: GO dla Phase 01; G01/G02 można pozostawić otwarte dla budowy syntetycznego labu, lecz nie wolno oznaczać ich jako rozwiązanych ani zamykać przeglądu dowodów produkcyjnych. G03/G04 muszą zostać zweryfikowane przed właściwymi pomiarami. Nie ma jeszcze zgody na fault injection w działającym środowisku.

## 8. Przekazanie do Phase 01
Phase 01.1: szkielet repozytorium, .gitignore, .editorconfig, konwencje, dokumentacja polska i struktura solution.
Phase 01.2: ADR topologii, granice komponentów, model konfiguracji i sekretów, kontrakt artefaktów.
Phase 01.3: przypięcie SDK/pakietów po weryfikacji kompatybilności, projekty .NET, minimalny build i testy.
Phase 01.4: przegląd, walidacja lokalna i formalne zamknięcie przed Compose w Phase 02.

## 9. Zapis decyzji właściciela
2026-12-08: właściciel polecił scalić Phase 00 do main. Przyjęto GO dla budowy syntetycznego laboratorium (Phase 01). G01/G02 pozostają otwarte, G03/G04 wymagają walidacji przed pomiarami; nie zmieniono progów ani nie potwierdzono ich empirycznie. Prywatna weryfikacja dowodów nie została wykonana. Żaden scenariusz nie ma statusu PASS. Zamknięcie dotyczy dokumentacji projektowej, nie diagnozy produkcyjnej.
