# ADR-004 — Izolacja ścieżek komunikacji

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Izolacja ścieżek komunikacji
Błąd połączenia klienta nie jest dowodem niedostępności instancji.

## Decyzja
A: bezpośredni SELECT 1; B: identyczna sonda przez proxy; C: Worker przez proxy; D: kolektor bezpośredni. A/B osobne niepoolowane połączenia, Application Name, 5 s connect timeout, 30 s command timeout; jedna próba na sekundę bez nakładania. Osobna sonda poolowana T11. Parametry TLS i uwierzytelniania A/B równoważne; jawnie testować nazwę certyfikatu przy proxy. B nie otrzymuje konfiguracji bezpośredniego endpointu.

## Alternatywy
Sonda z jednego procesu lub wspólna pula zaburza rozróżnienie klienta i transportu.

## Konsekwencje i ograniczenia
Różne ścieżki mogą mieć różną latencję bazową. Proxy nie emuluje pakietów fizycznej sieci. Nie stosować automatycznego fallbacku z B/C do A.

## Weryfikacja
R05/R07/R08/R09; T07–T11/T14; test negatywny bypass i porównanie błędów TLS.
