# ADR-008 — Synchronizacja czasu i korelacja

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Synchronizacja czasu i korelacja
Zegary procesów nie są wspólnym zegarem monotonicznym.

## Decyzja
UTC ISO 8601 do korelacji, Stopwatch do lokalnych czasów trwania; monotonicElapsedMs względem startu procesu, processId i sequence rozróżniają restart. Orkiestrator zapisuje potwierdzone znaczniki injection/restoration, offsety i niepewność zegarów; próbki SQL z SYSUTCDATETIME oraz czasem przed/po zapytaniu. Nie porównywać bezpośrednio monotonicznych wartości różnych procesów. Konwersję LAST_CHECKIN_TIME zweryfikować w wersji schematu.

## Alternatywy
Wyłącznie czas ścienny nie chroni przed zmianami zegara; globalny porządek po samym timestampie jest pozorny.

## Konsekwencje i ograniczenia
Zdarzenia w granicach niepewności traktować jako nieuporządkowane; korelacja nie dowodzi przyczynowości. Brak synchronizacji może dać INCONCLUSIVE.

## Weryfikacja
R14/R17; test przesunięcia czasu, restartu procesu, opóźnionych próbek w Phase 06.
