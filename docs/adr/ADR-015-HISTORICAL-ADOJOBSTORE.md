# ADR-015 — Historyczny AdoJobStore i semantyka recovery
Status: PROPOSED — do akceptacji. Data: 2026-12-08.

## Kontekst
[Badania](../compatibility/38-LEGACY-REFERENCE-CLOSURE.md) potwierdziły historyczny DDL, check-in 7500 ms, utrzymywanie state, lock rows oraz anomalię RecoveringTriggerKey.

## Decyzja proponowana
Przypiąć historyczny schemat z tagu v2.2, zachować jego semantykę i udokumentować bezpieczną adaptację instalatora. Jeden logiczny scheduler na bazę testową w danym przebiegu. Ustawienia smoke różnią się od przyszłego kontraktu pomiarowego; 10 s check-in z Phase 00.2 pozostaje wymaganiem pomiarowym do potwierdzenia konfiguracją, nie zmieniamy go na 7500 ms milcząco. Logować raw recovery key i jawnie rozpoznawać historyczną anomalię w walidatorze. Recovery joby syntetyczne, bez efektów biznesowych. Cleanup przez API, zachowane state/locks dokumentować; reset osobno i z guardami.

## Alternatywy i weryfikacja
Nie używać nowoczesnego DDL dla starego pakietu, nie usuwać state podczas aktywnych procesów, nie traktować lock rows jako blokad silnika. XE musi potwierdzić SQL emitowane przez właściwe procesy; oddzielić observer. Porównać pełne metadata DDL i hash przed pomiarami. Nie gwarantować exactly-once ani SLA. Rozszerzenie ADR-003/009/010.
