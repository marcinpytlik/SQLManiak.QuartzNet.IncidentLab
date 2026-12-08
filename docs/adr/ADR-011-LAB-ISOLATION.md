# ADR-011 — Bezpieczeństwo i izolacja

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Bezpieczeństwo i izolacja
Testy mogą wpływać na dostępność i zasoby hosta.

## Decyzja
Dedykowany projekt Compose, kontenery z etykietą projektu, allowlista endpointów i QuartzLabDB, weryfikacja rzeczywistej tożsamości celu przed zmianami. Brak host networking, privileged i montowania docker.sock w workerach. Porty tylko loopback; kontroler hosta ma ograniczone operacje. Limity CPU/RAM, watchdog niezależny, progi zatrzymania z Phase 00.2; przed T15 pilot pojemności. Nie usuwać obcych kontenerów, wolumenów ani sieci.

## Alternatywy
Uruchamianie na produkcji lub współdzielonej instancji SQL odrzucone.

## Konsekwencje i ograniczenia
Etykieta i nazwa bazy to nie jedyne zabezpieczenie; sprawdzać project ID, endpoint i identyfikator uruchomienia. Izolacja kontenerowa nie chroni przed każdą awarią hosta.

## Weryfikacja
R02/R12/R16/R19; Phase 02/12: test negatywny obcego celu, brak bypassu, limitów i cleanup.
