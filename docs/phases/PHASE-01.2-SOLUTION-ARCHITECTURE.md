# Phase 01.2 — Architektura rozwiązania i ADR

Status: przygotowane do przeglądu. Zależność: Phase 01.1 (lokalna walidacja PASS).

## Zakres
R01–R19: decyzje projektowe, nie implementacja. [Topologia i komponenty](../architecture/LAB-ARCHITECTURE.md), [rejestr ADR-001–012](../adr/README.md). Kontrakt Phase 00.2 pozostaje nadrzędny dla wartości pomiarowych.

## Kryteria
- [x] Opis topologii i granic projektów.
- [x] Dwanaście ADR z alternatywami, konsekwencjami i weryfikacją.
- [x] Izolacja A/B/C/D, kontrakt artefaktów i bezpieczeństwo.
- [x] Powiązanie decyzji z wymaganiami i fazami.
- [ ] Przegląd dokumentacji i lokalna walidacja linków/struktury.
- [ ] Akceptacja decyzji przed Phase 01.3.

## Otwarte decyzje
Proponowany dodatkowy projekt Contracts wymaga akceptacji. Nie przypięto jeszcze wersji SDK/pakietów, nie zweryfikowano API Quartz, uprawnień SQL, TLS ani Compose. T13 wymaga dłuższego kontrolowanego jobu; szczegóły w Phase 11. T15 wymaga niezależnego watchdog i pilota zasobów. Progi Phase 00.2 pozostają projektowe. Nie wykonano testów działania architektury.

## Następny etap
Phase 01.3: przypięcie wersji, solution i projekty, minimalne testy offline, bez Docker i bez fault injection.
