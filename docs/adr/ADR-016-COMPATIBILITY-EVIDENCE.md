# ADR-016 — Dowody zgodności i bramka pomiarowa
Status: PROPOSED — do akceptacji. Data: 2026-12-08.

## Decyzja proponowana
Zachować wszystkie wyniki PASS, FAIL, BLOCKED i ograniczenia wraz z commitami. Nie nadpisywać pierwotnego exit 1 regresją. Oddzielić smoke od prób kontrolnych/fault, walidować artefakty i czasy UTC, nie przeliczać próbek na dokładne czasy commit. C09.8.4 kończy walidację funkcjonalną, nie projekt incydentu. Utrzymać plan Phase 00.2, T01–17, G01–12 i bramki. Dalsze testy na LAB A/C dopiero po weryfikacji izolacji i telemetrii. Rozszerzenie ADR-005/007/008/010.

## Konsekwencje
Nie publikować danych produkcyjnych ani surowych sekretów. Lokalny smoke nie zastępuje automatycznych testów, powtarzalności ani pomiarów. Brak dowodu przyczynowości produkcyjnej. Rewizja ADR wymaga akceptacji właściciela.
