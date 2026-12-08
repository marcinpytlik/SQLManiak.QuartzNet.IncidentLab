# ADR-009 — Wymuszanie awarii i odzyskiwanie

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Wymuszanie awarii i odzyskiwanie
Eksperyment wymaga kontrolowanej zmiany i niezależnego przerwania.

## Decyzja
PowerShell orkiestruje stany Preflight → Warmup → Baseline → Inject → Observe → Restore → Recovery → Cleanup → Finalize. Jeden aktywny run na izolowany lab; jawny RunId, seed, kontrola, potwierdzenie efektu. finally i niezależny watchdog z limitem czasu; operacje cleanup idempotentne, ograniczone do zasobów danego runu. T16 900 s, T15 maks. 90 s; pozostałe okna według Phase 00.2. Błąd cleanup blokuje kolejny run do ręcznej naprawy.

## Alternatywy
Ręczne włączanie toksyn utrudnia powtarzalność; fault injection wewnątrz workera nie przeżyje jego awarii.

## Konsekwencje i ograniczenia
Nie utożsamiać wysłania żądania proxy z potwierdzeniem zakłócenia; restart SQL jest osobną kontrolą. Nie uruchamiać destructive testów przed preflight.

## Weryfikacja
R08/R12/R13/R16; Phase 09–13: test awarii orkiestratora, watchdog, idempotencja cleanup i kontrola T14.
