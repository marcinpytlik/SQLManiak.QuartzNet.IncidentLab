# ADR-010 — Strategia testów

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Strategia testów
Oddzielamy poprawność kodu od wyniku eksperymentu.

## Decyzja
xUnit: UnitTests bez usług; IntegrationTests z jawnie wskazanym labem; IncidentTests opt-in z preflight i wyłączoną współbieżnością dla wspólnego labu. Minimum trzy niezależne pary kontrola/awaria, zachować wszystkie wyniki; T01/T02 kontrole bez zakłócenia. PASS/FAIL/INCONCLUSIVE według Phase 00.2; ABORTED to stan wykonania. Testy bezpieczeństwa i negatywne obowiązkowe przed fault injection.

## Alternatywy
Uruchamianie wszystkich testów destrukcyjnych w domyślnym dotnet test jest niedopuszczalne.

## Konsekwencje i ograniczenia
Domyślna walidacja nie wymaga SQL/Docker. Brak uprawnień, niedostępny lab lub niewymuszona awaria nie są PASS. Progi i wersje zatwierdzamy przed pomiarami.

## Weryfikacja
R15/R16/R17; Phase 01.3: testy offline; Phase 15: regresja i raport pokrycia T01–T17.
