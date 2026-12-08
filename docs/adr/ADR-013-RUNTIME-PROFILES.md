# ADR-013 — Profile runtime i wersje Quartz
Status: PROPOSED — do akceptacji. Data: 2026-12-08.

## Kontekst
[Wyniki C01–C09](../compatibility/38-LEGACY-REFERENCE-CLOSURE.md) pokazują częściową zgodność net10.0, lecz bariery Start/Shutdown.

## Decyzja proponowana
LAB A: Windows x64, net481, Quartz [2.2.0], systemowy SqlClient; własny kod kompilowany współczesnym SDK. LAB B: zachowany izolowany reproduktor net10.0, bez dalszej normalnej orkiestracji. LAB C: nowoczesny Quartz i net10.0, dokładne pakiety do weryfikacji w Phase 01.3. Nie modyfikować DLL ani nie wyłączać DB locks dla uzyskania PASS. Rozszerzenie ADR-002/003.

## Alternatywy
Shimy, fork i migracja historycznej biblioteki zmieniają przedmiot badania; wyłącznie modern stack nie odtwarza historycznego API.

## Konsekwencje i weryfikacja
Przypiąć SDK, zależności i hash binariów. Kontrakty wspólne muszą mieć zweryfikowany target zgodny z net481 (kandydat netstandard2.0) albo wymianę przez wersjonowany format plików. Nie wymuszać referencji do net10.0 z net481. Testy build i kontraktów przed Phase 02. Nie deklarować wsparcia produkcyjnego.
