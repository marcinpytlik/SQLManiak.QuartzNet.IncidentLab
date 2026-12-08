# C08.2.0 — Preflight SQL lab

2026-12-08, lokalne logi właściciela. C08.1 powtórzony na commit 237e320: restore/build PASS z NU1701, provider-probe exit 0, working tree clean. Synchronizacja przez jawny fetch i merge --ff-only; przyczyna wcześniejszego błędu pull niepotwierdzona.

Docker Desktop 4.101.0, Engine 29.10.1 Linux amd64, Compose 5.8.1, 4 CPU, 20976283648 B RAM. Obraz SQL 2022-CU26-ubuntu-22.04 dostępny lokalnie; RepoDigest sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89. Port 15439 odrzucony (wcześniejsze mapowania). Port 15440 nieobecny w inwentaryzacji mapowań, Get-NetTCPConnection bez wyników i poza zakresami wykluczonymi IPv4. PASS dla obserwacji preflight, nie gwarancja dostępności przy starcie.

C08.2.1: [Compose i instrukcja](../../experiments/Quartz22CompatibilityTest/README-SQL-LAB.md). Dedykowany wolumen, loopback, 2 CPU, 4 GiB, limit SQL Linux 3072 MB; max server memory 2048 MB do ustawienia po starcie. Baza i konto aplikacyjne jeszcze nie utworzone. Brak testu runtime.
