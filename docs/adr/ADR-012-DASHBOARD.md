# ADR-012 — Dashboard diagnostyczny

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Dashboard diagnostyczny
Wizualizacja nie może być zależna od badanego SQL.

## Decyzja
Proponowany lokalny ASP.NET Core dashboard tylko do odczytu ukończonych lub jawnie niekompletnych artefaktów. Wspólna oś UTC, dostępność i pokrycie A/B, opóźnienie jobów, check-in age, blokady, retry, recovery, porównanie z kontrolą. Brak sterowania fault injection z UI, brak bezpośredniego SQL. Walidacja RunId i ścieżek, HTML encoding, bez dowolnego dostępu do plików. Bind loopback.

## Alternatywy
Bezpośredni live dashboard SQL może zniknąć w chwili awarii; zewnętrzny monitoring zwiększa zależności.

## Konsekwencje i ograniczenia
Dashboard nie jest źródłem prawdy; źródłem są artefakty. Brak danych oznacza lukę, nie zero. Wykresy pokazują interwały i niepewność.

## Weryfikacja
R14/R17/R18; test fixture z lukami, uszkodzonym manifestem i próbą wyjścia poza katalog; implementacja po kontrakcie.
