# ADR-001 — Topologia laboratorium

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Topologia laboratorium
Potrzebujemy niezależnych obserwacji awarii ścieżki klienta.

## Decyzja
Docker Compose: SQL Server 2022 Developer, Toxiproxy, jeden lub trzy procesy Worker, Diagnostics i LoadGenerator. Sieci app (Worker, proxy, B), backend (proxy, SQL, A/D) i control (zarządzanie proxy i eksperymentami). SQL nie jest osiągalny bezpośrednio z sieci app. Dashboard czyta artefakty lokalnie. Porty hosta tylko loopback, o ile potrzebne; konkretne porty w Phase 02.

## Alternatywy
Jedna wspólna sieć upraszcza konfigurację, lecz umożliwia niezamierzony bypass; pełny WSFC wykracza poza POC.

## Konsekwencje i ograniczenia
Niezależna ścieżka to izolacja logiczna, nie fizyczna redundancja. Wspólny host nadal może ulec awarii.

## Weryfikacja
R02/R05; Phase 02: sprawdzić DNS, połączenia A/B i brak bezpośredniej ścieżki Worker–SQL; T10/T14.
