# ADR-005 — Zbieranie telemetrii

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Zbieranie telemetrii
Kolektor nie powinien zmieniać badanego zjawiska.

## Decyzja
DMV 1 s; delty waits/liczników, zasoby i stan Quartz co 5 s; stan Quartz timeout 2 s; XE/logi zdarzeniowo; Query Store agregacja 1 min. Ograniczone zapytania i oddzielne pętle, niezależne konto diagnostyczne o minimalnych uprawnieniach. Bufor ograniczony, jawne liczniki dropped/skipped; przerwanie przy utracie krytycznej telemetrii według kontraktu. Dane procesowe SqlClient nie są automatycznie przypisywane pojedynczej puli.

## Alternatywy
Jedna centralna pętla blokuje wszystkie pomiary przy timeout; nieograniczone kolejki ukrywają awarię.

## Konsekwencje i ograniczenia
Koszt kolektora mierzymy z/bez; obserwacje nie mogą zmieniać stanu jobów. Resety liczników unieważniają delty. Dostępność A nie oznacza dostępności każdej operacji.

## Weryfikacja
R05/R06/R14; Phase 06–07: test narzutu, utraty XE, resetu liczników i timeout kolektora.
