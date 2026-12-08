# ADR-002 — Granice komponentów .NET

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Granice komponentów .NET
Rozdzielamy wykonanie pracy, generowanie obciążenia i obserwację.

## Decyzja
Worker: Quartz i zdarzenia jobów; LoadGenerator: deterministyczne fixture i kontrolowane dodatkowe obciążenie, nie rejestruje równolegle tych samych triggerów; Diagnostics: sondy A/B jako odrębne procesy/role oraz kolektor D; Dashboard: odczyt artefaktów. Proponowana biblioteka IncidentLab.Contracts: DTO i walidacja bez zależności od SQL/Quartz; projekty wykonawcze zależą od niej, nigdy odwrotnie. Orkiestracja PowerShell poza aplikacjami.

## Alternatywy
Monolit utrudnia izolację awarii; mikroserwisy z brokerem wprowadzają zbędne zależności.

## Konsekwencje i ograniczenia
Każdy proces ma osobne ID, log i limit zasobów. Sondy A/B nie współdzielą procesu z workerem; kolektor D niezależny od obu sond.

## Weryfikacja
R01/R03/R05/R14; Phase 01.3: graf referencji, build i testy kontraktów.
