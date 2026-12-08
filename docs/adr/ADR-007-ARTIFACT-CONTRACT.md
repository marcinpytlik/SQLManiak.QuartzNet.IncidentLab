# ADR-007 — Kontrakt artefaktów

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Kontrakt artefaktów
Każdy wynik musi być powtarzalny i sprawdzalny.

## Decyzja
Zachować strukturę Phase 00.2; manifest, konfiguracja zredagowana, timeline/probes/sql/quartz/dotnet/network NDJSON, summary, report, checksums. Wersja schematu 1 jako projekt; wspólne pola z Phase 00.2 plus processId, sequence i reason dla braków. Każdy producent zapisuje własny plik tymczasowy/spool, orkiestrator scala do docelowych plików po zamknięciu producentów; jeden writer na plik. Manifest finalizowany przed sumami SHA-256, checksum nie obejmuje siebie. Nieukończony run pozostaje rozpoznawalny, bez fałszywego PASS.

## Alternatywy
Wspólny plik zapisywany przez wiele procesów grozi uszkodzeniem; osobna baza telemetryczna może stać się kolejną zależnością.

## Konsekwencje i ograniczenia
NDJSON pozwala odzyskać kompletne linie; brakujące rekordy i uszkodzenia jawnie oznaczone. SHA-256 wykrywa zmianę, nie dowodzi autentyczności. Surowe pliki tylko lokalnie.

## Weryfikacja
R14/R15/R19; Phase 01.3/06: test serializacji, redakcji, częściowego zapisu, ścieżek i sum.
