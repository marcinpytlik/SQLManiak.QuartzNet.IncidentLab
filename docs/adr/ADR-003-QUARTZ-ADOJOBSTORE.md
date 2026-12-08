# ADR-003 — Konfiguracja Quartz.NET i AdoJobStore

Status: proponowany do akceptacji w Phase 01.2. Data: 2026-12-08.

## Kontekst
Konfiguracja Quartz.NET i AdoJobStore
Zachowanie zależy od wersji i konfiguracji schedulera.

## Decyzja
Przypiąć wersję Quartz.NET/SqlClient i oficjalny schemat SQL z odpowiadającego wydania, zapisać źródło i SHA-256. Jeden logiczny scheduler, unikalne instanceId w klastrze, spójne ustawienia i wspólna QuartzLabDB; profil single i cluster rozdzielone fixture. Parametry z Phase 00.2: 20 jobów co 10 s, 100 ms pracy, concurrency 10, check-in 10 s (cluster), misfire threshold 60 s. Jawna polityka misfire/recovery per scenariusz, jeden inicjalizator schematu i zadań. Nie uruchamiać jednocześnie profili o sprzecznej konfiguracji.

## Alternatywy
RAMJobStore jako kontrola opcjonalna, nie zastępuje AdoJobStore; automatyczna inicjalizacja z każdego workera grozi wyścigiem.

## Konsekwencje i ograniczenia
Nie zakładamy API ani jednostek czasu przed weryfikacją wersji. Brak gwarancji exactly-once; recovery może powtórzyć pracę. T13 wymaga specjalnego dłuższego jobu i potwierdzenia jego startu przed zatrzymaniem procesu.

## Weryfikacja
R03/R04/R06/R10; Phase 03–05: porównać schemat, SQL z XE, check-in i rzeczywiste parametry; T01/T02/T13.
