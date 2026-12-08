# Historia zmian

## [Unreleased]

### C09 — Legacy Reference
- Funkcjonalna walidacja net481, AdoJobStore, trzyprocesowego klastra i recovery zakończona; final cleanup PASS.
- Udokumentowano historyczną anomalię RecoveringTriggerKey i regresję walidatora.
- Raport 38 oraz proponowane ADR-013–016; akceptacja architektury PENDING.

### C08.2.0–1 — Izolowany SQL lab
- Zapis powtórzenia offline i preflight; Compose z przypiętym digestem, portem 15440 i osobnym wolumenem.
- Uruchomienie, SQL readiness i login oczekują lokalnej walidacji.

### C08.1b–d — Wyniki providera offline
- Udokumentowano brak zależności i PASS po dodaniu System.Data.SqlClient 4.9.1.
- Rozszerzono probe o command i parameter; bez Open i bez SQL.

### C08.1 — Historyczny SQL Provider
- Powtarzalność reproduktora 3/3; analiza tagu v2.2, provider SqlServer-20 i ścieżka check-in.
- Offline provider-probe, oczekuje lokalnej walidacji; bez połączenia SQL.

### Phase 01.2.1 — Badanie zgodności Quartz 2.2
- Zapis lokalnych wyników C01–C07: start i wykonanie jednego zadania RAMJobStore PASS, shutdown FAIL.
- Reproduktor net10.0 z trzema trybami i zachowanym NU1701.
- Proponowana rewizja architektury: Legacy, Compatibility, Modern; AdoJobStore nadal NOT TESTED.

### Phase 01.2 — Architektura rozwiązania
- Topologia, granice komponentów oraz ADR-001–012.
- Zamknięcie Phase 01.1: lokalny wynik 49/49, exit code 0.
- Architektura oczekuje akceptacji; brak implementacji i testów runtime.

### Phase 01.1 — Fundament repozytorium
- Struktura katalogów i reguły Git.
- Polskie zasady współpracy i bezpieczeństwa.
- Nawigacja po dokumentacji i procedura walidacji.
- Bez projektów .NET, infrastruktury Docker i testów wykonawczych.

### Phase 00 — 2026-12-08
- Karta projektu, rekonstrukcja incydentu i kontrakt pomiarowy.
- Macierz wymagań R01–R19, scenariusze T01–T17, ryzyka G01–G12.
- Decyzja GO dla budowy laboratorium; PR #1, merge f836c13.
- Kwestie produkcyjne pozostają otwarte.
