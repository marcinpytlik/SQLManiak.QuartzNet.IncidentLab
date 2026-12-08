# ADR-006 — Konfiguracja i sekrety

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Konfiguracja i sekrety
Repozytorium jest publiczne.

## Decyzja
Wersjonowane ustawienia niesekretne i profile scenariuszy; lokalne sekrety przez zmienne środowiskowe lub pliki montowane tylko do odczytu, poza Git. Fail-fast przy brakach, walidacja zakresów i zgodności endpointów z rolą. Oddzielne tożsamości bootstrap, Worker, Diagnostics. Redakcja connection stringów i wyjątków przed zapisem. Konfiguracja efektywna w manifeście bez sekretów; jawnie ustawić TLS, nie wyłączać weryfikacji bez opisanego wyjątku wyłącznie labowego.

## Alternatywy
Hasła w compose lub appsettings są niedopuszczalne; zewnętrzny vault możliwy później.

## Konsekwencje i ograniczenia
Zmienne środowiskowe nie są sejfem; dostęp administracyjny nadal pozwala je odczytać. .gitignore nie gwarantuje ochrony. Nie publikować surowego docker inspect.

## Weryfikacja
R01/R16/R19; test brakującego sekretu, nieznanego celu, redakcji i uprawnień w Phase 02–06.
