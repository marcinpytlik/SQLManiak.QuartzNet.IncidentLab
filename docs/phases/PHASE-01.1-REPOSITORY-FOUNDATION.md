# Phase 01.1 — Fundament repozytorium

Status: przygotowane do walidacji lokalnej. Baza: merge Phase 00 f836c13. Zakres: R01, R19 oraz przygotowanie R14/R16.

## Cel
Utworzyć wersjonowany szkielet bez implementacji .NET i bez uruchamiania infrastruktury. Katalogi są utrzymywane przez README opisujące przeznaczenie lub .gitkeep. Nie tworzymy pustych projektów udających działające komponenty.

## Zakres
.gitignore, .editorconfig, .gitattributes, README, CHANGELOG, CONTRIBUTING, SECURITY; katalogi docs, src, sql, scripts, tests i artifacts. Artefakty pomiarowe nie są śledzone, z wyjątkiem plików opisowych (tylko po przeglądzie). Brak licencji do czasu decyzji właściciela; publiczność repo nie oznacza nadania licencji open source.

## Walidacja
Uruchomić scripts/validation/Test-RepositoryFoundation.ps1 z PowerShell 7. Skrypt nie tworzy plików, nie modyfikuje repo i nie wymaga SQL, Docker ani SDK .NET. Sprawdza śledzone pliki, obecność katalogów, reguły ignorowania i atrybuty Git. Nie jest skanerem sekretów. Uruchomić też git diff --check main...HEAD i git status. Wymagany kod wyjścia 0 i czyste drzewo.

## Kryteria akceptacji
- [x] Zdefiniowano strukturę i konwencje.
- [x] Przygotowano reguły Git i zasady bezpieczeństwa.
- [x] Przygotowano nawigację i historię zmian.
- [ ] Lokalna walidacja PASS i przegląd zmian.
- [ ] Zamknięcie etapu po otrzymaniu dowodów.

Phase 01.2: architektura i ADR. Solution, SDK i pakiety dopiero Phase 01.3; Docker dopiero Phase 02.
