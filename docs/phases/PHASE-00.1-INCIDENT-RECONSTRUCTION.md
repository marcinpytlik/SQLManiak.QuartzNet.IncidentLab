# Phase 00.1 — Rekonstrukcja incydentu i klasyfikacja dowodów

Data: 2026-12-08. Status: PROJEKT DO AKCEPTACJI. Nie wykonano eksperymentów.

## 1. Cel i granice
Odtworzyć zgłoszony incydent komunikacji aplikacji z bazą jako testowalny, zanonimizowany model. Nie utożsamiać laboratorium z produkcją ani nie wnioskować o przyczynie na podstawie nazwy zapytania. Dokumentacja produkcyjna pozostaje poza publicznym repozytorium.

## 2. Rejestr dowodów
O = zgłoszona obserwacja; X = wykluczenie w zakresie przeanalizowanych źródeł; U = niewiadoma; H = hipoteza. Obserwacje pochodzą z wcześniejszej analizy i nie zostały ponownie zweryfikowane na podstawie surowych logów.

| ID | Klasa | Ustalenie | Źródło | Ograniczenie |
|---|---|---|---|---|
| E01 | O | Błędy połączeń aplikacji w około 15-minutowym oknie | Zgłoszenie incydentu | Brak dokładnego etapu błędu, numeru wyjątku i czasu klienta |
| E02 | X | Wykluczono restart SQL Engine we wcześniejszej analizie | Diagnostyka serwera | Zachować prywatnie dowody uptime i error log |
| E03 | X | Wykluczono failover FCI we wcześniejszej analizie | Diagnostyka klastra | Nie wyklucza chwilowej awarii sieci lub zasobów |
| E04 | O | Zaobserwowano połączenia TCP Established i nasłuch | Migawka TCP | Nie dowodzi dostępności dla dotkniętych klientów w całym oknie |
| E05 | O | Próbki SQL User Connections pozostawały liczne | Monitoring | Agregacja ukrywa krótkie zmiany; sesje nie są tożsame z socketami |
| E06 | O | Zaobserwowano zablokowane zadania | Monitoring SQL | Nie ustalono łańcucha blokowania ani zasobów |
| E07 | O | Zidentyfikowano zapytanie do tabeli stanu schedulera | Analiza tekstu i hash zapytania | Niepotwierdzona implementacja Quartz.NET, czas i rola przyczynowa |
| E08 | O | Nie znaleziono wybranych zdarzeń TCP/IP i zapory | Dziennik Windows | Brak zdarzeń nie wyklucza awarii; nieznany zakres audytu |
| E09 | O | Dostępny kumulacyjny licznik batch | Monitoring SQL | Nie jest chwilową wartością requests/sec; obliczać delty z kontrolą resetów |
| E10 | U | Brak dowodów THREADPOOL | Luka monitoringu | Ani potwierdzony, ani wykluczony |

## 3. Względna oś czasu
T0 = zgłoszony początek; T+15 min = zgłoszony koniec. Znaczniki przybliżone, nie stanowią rekonstrukcji pakietowej.

| Okno | Wiadomo | Nie wiadomo |
|---|---|---|
| Przed T0 | Dostępne próbki referencyjne | Dokładne obciążenie, rytm schedulera, zdrowie połączeń klientów |
| T0–T+15 min | Zgłoszone błędy komunikacji | Pierwszy błąd, kolejność blokad i retry, zakres dotkniętych klientów |
| Po T+15 min | Zgłoszony koniec incydentu | Mechanizm odzyskania, backlog, czas powrotu |

Nie przypisywać migawek do osi czasu bez weryfikacji oryginalnych znaczników i strefy czasowej. Prywatnie zachować oryginalny czas, konwersję UTC, przesunięcia zegarów oraz interwały próbkowania.

## 4. Konkurencyjne modele przyczynowe

| ID | Mechanizm | Dowody rozróżniające | Alternatywa |
|---|---|---|---|
| M01 | Przerwanie ścieżki klient–SQL | Błędy sond przez proxy przy zdrowej sondzie bezpośredniej; błędy transportu | Uwierzytelnianie lub zasoby klienta |
| M02 | Blokowanie SQL | Żądania docierają do SQL, lock waits i łańcuch blokowania poprzedzają awarię schedulera | Awaria sieci pozostawia otwarte transakcje |
| M03 | Wyczerpanie puli klienta | Timeout pozyskania połączenia, zajęte połączenia, oczekujące otwarcia; zdrowa sonda bezpośrednia | Presja puli wtórna do wolnego SQL |
| M04 | Wyczerpanie workerów SQL | THREADPOOL, zajętość workerów, degradacja niezależnej sondy | CPU, IO lub inne zasoby |
| M05 | Awaria koordynacji schedulera | Opóźnione check-in, lock waits, misfires lub recovery skorelowane z awarią | Scheduler dotknięty awarią wspólnej zależności |
| M06 | Awaria uwierzytelniania/pre-login | Wyjątki providera i diagnostyka handshake ze wskazaniem etapu | Timeout sieciowy podczas handshake |

Mechanizmy mogą współwystępować. Zdrowa sonda dowodzi wyłącznie poprawności jej ścieżki i operacji w danym momencie.

## 5. Śledzenie hipotez
| Hipoteza | Scenariusze | Kryterium wsparcia | Przeciwdowód |
|---|---|---|---|
| H01 | T07–T10, T14 | Ścieżka klienta zawodzi, sonda niezależna działa, uptime bez zmian | Obie ścieżki zawodzą lub restart |
| H02 | T08–T11 | Awaria poprzedza wzrost zajętości i oczekiwania/błędy puli względem kontroli | Stabilna pula lub wcześniejsze wyczerpanie |
| H03 | T03–T06 | Potwierdzony łańcuch blokad poprzedza opóźnienie schedulera, sonda niezależna działa | Brak łańcucha lub wpływu na scheduler |
| H04 | T09–T10, T16–T17 | Retry i obciążenie po odzyskaniu przekraczają dopasowaną kontrolę | Brak wzrostu lub wyjaśnienie zmianą obciążenia |
| H05 | T01–T05, T16 | Zapytanie stanu występuje normalnie i/lub reaguje na niezależnie wymuszoną awarię | Dowód inicjowania blokad lub presji przez samo zapytanie |

Kryteria wspierają lub osłabiają hipotezy laboratoryjne, nie dowodzą przyczyny produkcyjnej. Progi, powtórzenia i timeouty ustalamy przed eksperymentami.

## 6. Identyfikacja rzeczywistej technologii
Pozyskać za zgodą: runtime Java/.NET, pakiet i wersję lub manifest wdrożenia, konfigurację schedulera, provider, wersję schematu, prefiks tabel, nazwy schedulerów i instancji, clustering, interwał check-in, retry, misfire, ustawienia connection string bez sekretów, obciążenie i współbieżność. Porównać przechwycony SQL wraz z predykatami i typami parametrów z kodem źródłowym właściwego wydania. Sama nazwa tabeli lub tekst SELECT nie identyfikuje implementacji.

## 7. Plan pozyskiwania dowodów
| Warstwa | Dane | Zastrzeżenia |
|---|---|---|
| Aplikacja | Pełny łańcuch wyjątków, numer błędu providera, etap, ID próby, UTC | Rozróżniać DNS, TCP, pre-login, login, pulę i wykonanie według dostępnej instrumentacji |
| SQL | Uptime, error log, XE, sesje, żądania, waits, blokady, workery | Krótkie delty, utrata XE, uprawnienia kolektora |
| Sieć | Sondy z dotkniętego klienta i ścieżki alternatywnej, liczniki TCP, autoryzowane ślady | Oddzielać endpoint, pośrednika i proxy |
| Klaster | Zmiany właścicieli zasobów, zdarzenia | Jeden kontener SQL nie odtwarza WSFC |
| Quartz | ID instancji, SQL, check-in, misfires, recovery | Zachowanie zależne od wersji |
| Zegar | UTC, czas monotoniczny, offset | Korelacja z granicami niepewności |

## 8. Kontrakt dowodów laboratoryjnych
Każdy run zapisuje RunId, ScenarioId, początek/koniec UTC, czasy monotoniczne, topologię, commit, digest obrazów, wersje pakietów, zredagowane ustawienia, seed, baseline, wymuszenie, odzyskanie, cleanup, odnośniki do dowodów i ocenę PASS/FAIL/INCONCLUSIVE. Jawnie rejestrować awarie kolektora. Manifest zawiera ścieżki względne i sumy SHA-256. Nie publikować poświadczeń, identyfikatorów produkcyjnych, surowych logów ani zawartości pakietów.

## 9. Zabezpieczenia
Wyłącznie syntetyczne zadania i izolowany Docker. Bez produkcyjnych endpointów i poświadczeń. Diagnostyka bezpośrednia omija wymuszenie, osobna sonda przechodzi przez ścieżkę awarii. Ograniczony czas próby, cleanup, weryfikacja odzyskania, jawna lista dozwolonych kontenerów i baz. Bez twierdzenia o równoważności z FCI. Toxiproxy modeluje zakłócenia strumienia, nie dowodzi fizycznej awarii sieci.

## 10. Akceptacja i przekazanie
- [x] Projekt zanonimizowanego rejestru i względnej osi czasu.
- [x] Modele przyczynowe i mapowanie hipotez.
- [x] Luki i wymagania pozyskiwania danych.
- [x] Granice prywatności publicznego repozytorium.
- [ ] Prywatna weryfikacja oryginalnych dowodów.
- [ ] Potwierdzenie klasyfikacji i akceptacja nierozstrzygniętych luk.
- [ ] Akceptacja zamknięcia Phase 00.1.

Następnie: Phase 00.2 — Projekt eksperymentów i kontrakt pomiarowy. Ten dokument nie zatwierdza implementacji ani diagnozy produkcyjnej.
