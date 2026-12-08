# ADR-014 — Izolacja Windows Legacy i ścieżek SQL
Status: PROPOSED — do akceptacji. Data: 2026-12-08.

## Kontekst
LAB A działa na Windows, SQL w Linux Docker. Dotychczasowe smoke używa loopback i odrębnych baz/loginów dla A/B w jednej instancji. To nie jest izolacja sieciowa ani zasobowa.

## Decyzja proponowana
Zachować smoke jako reproduktor. Dla docelowych pomiarów osobny cel SQL i wersjonowany schemat per profil; nie współdzielić tabel AdoJobStore między wersjami ani sprzecznymi profilami. Wariant legacy: Windows VM lub host z egzekwowaną regułą sieciową uniemożliwiającą obejście proxy przez Worker/B. A/D niezależne, bezpośrednie; C/B przez proxy, bez fallback. Rozszerza ADR-001/004/011; nie zmienia kontraktu Phase 00.2.

## Alternatywy
Bezpośredni loopback dla wszystkich nadaje się tylko do smoke; sama sieć Compose nie izoluje Windows hosta.

## Weryfikacja
Przed T01–T17 udowodnić osiągalność A/D, B/C przez proxy, brak bypassu, równoważność TLS i niezależność procesów. Jeśli niemożliwe, oznaczyć ograniczenie i nie uznawać T10 za rozstrzygający. Bez produkcji.
