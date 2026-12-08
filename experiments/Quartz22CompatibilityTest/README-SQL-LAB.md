# C08.2.1 — Izolowany kontener SQL

Wyłącznie lokalny Docker Desktop Linux. Port 15440, obraz przypięty digestem z lokalnej inwentaryzacji, pull_policy never. 2 CPU, limit kontenera 4 GiB, MSSQL_MEMORY_LIMIT_MB 3072 (limit pamięci SQL na Linux, nie to samo co max server memory). Max server memory 2048 MB ustawimy i zweryfikujemy oddzielnie po starcie. Nie współdzielić wolumenu z innymi projektami.

## Preflight i start
W katalogu eksperymentu, w PowerShell 7:
```powershell
docker context show
docker ps -a --filter name=quartz22-compat-sql
docker volume ls --filter name=quartz22-compat-sql-data
Get-NetTCPConnection -LocalPort 15440 -ErrorAction SilentlyContinue
docker image inspect mcr.microsoft.com/mssql/server@sha256:ba4c8329f48fb8f02e1416be6a930ebfd71268caee78aa985f3af4315e457c89 --format '{{.Id}}'
```
Przy istniejącym kontenerze lub wolumenie zatrzymać procedurę i zweryfikować własność; nie usuwać cudzych zasobów. Oczekiwany context desktop-linux; brak zajętego portu. Obraz musi istnieć lokalnie.
```powershell
$env:QUARTZ22_SA_PASSWORD = Read-Host 'Nowe silne hasło SA tylko dla tego labu' -MaskInput
docker compose config --quiet
if ($LASTEXITCODE -ne 0) { throw 'Compose validation failed' }
docker compose up -d --no-build
if ($LASTEXITCODE -ne 0) { throw 'Compose startup failed' }
docker compose ps
docker logs --tail 60 quartz22-compat-sql
```
Nie publikować hasła, pełnego docker inspect ani wyniku docker compose config bez --quiet. Zmienna środowiskowa kontenera jest widoczna dla administratorów Docker; to wyłącznie sekret syntetycznego labu. Nie zapisywać do repo. SA password musi spełniać wymagania SQL Server. Zachować bezpiecznie do kolejnego etapu; nie podawać w czacie. Po pracy usunąć zmienną sesji.
 
## Kontrola
```powershell
docker inspect quartz22-compat-sql --format 'Image={{.Image}} Memory={{.HostConfig.Memory}} NanoCPUs={{.HostConfig.NanoCpus}} Status={{.State.Status}}'
docker port quartz22-compat-sql
Test-NetConnection 127.0.0.1 -Port 15440
```
TCP nie dowodzi gotowości SQL. C08.2.2: osobne uwierzytelnione SELECT 1, wersja, edycja, konfiguracja pamięci; C08.2.3: baza i dedykowany login quartz22_probe. Nie wykonujemy ich automatycznie w Compose. Nie uruchamiać fault injection. Stop bez usuwania danych: docker stop quartz22-compat-sql. Nie używać down -v.

## Stan
Konfiguracja przygotowana, brak wykonania przez autora. Preflight właściciela 2026-12-08: Docker Engine 29.10.1 linux/amd64, Compose 5.8.1, 4 CPU, 20976283648 bajtów RAM; port 15440 bez aktywnego połączenia i poza wykluczeniami IPv4. Digest potwierdzony przez image inspect. Port 15439 odrzucono z uwagi na mapowania zatrzymanych kontenerów. Dostępność portu jest chwilowa; start może ujawnić konflikt. Wersję SQL potwierdzimy zapytaniem.

## C08.2.3–4
Skrypty odtworzeniowe w sql/01–04, wyłącznie dedykowany kontener, nie trzeba powtarzać już wykonanej inicjalizacji. Nowy test z katalogu eksperymentu:
```powershell
$env:QUARTZ22_PROBE_PASSWORD = Read-Host 'Hasło quartz22_probe' -MaskInput
try {
    dotnet build
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    dotnet run --no-build -- sql-connection-probe
    Write-Host "Exit code: $LASTEXITCODE"
} finally {
    Remove-Item Env:QUARTZ22_PROBE_PASSWORD -ErrorAction SilentlyContinue
}
```
Przed testem zweryfikuj etykietę kontenera sqlmaniak.lab=quartz22-compat, stan running i mapowanie portu. Nie przekazuj sekretu w logach. Test bez schedulera i SQL commands.

## C08.2.5
Po sprawdzeniu tożsamości kontenera uruchom analogicznie do poprzedniego testu, z hasłem w QUARTZ22_PROBE_PASSWORD, `dotnet run --no-build -- sql-command-probe` po udanym build. Oczekiwane SELECT 1 = 1, SELECT @TestValue = 42, Close, exit 0. Bez zapisu do bazy. Usuń zmienną hasła po teście.

## C08.2.6 — Transakcje
Po kontroli kontenera, z QUARTZ22_PROBE_PASSWORD i udanym build: `dotnet run --no-build -- sql-transaction-probe`. Oczekuj COMMIT, ROLLBACK, weryfikacji stanu tabeli tymczasowej, DROP, Close i exit 0. Nie wymaga trwałych tabel ani dodatkowych grantów. Usuń sekret z sesji po teście.

## C08.3 — Schemat historyczny
Po ręcznej kontroli kontenera i połączenia SSMS jako sa do 127.0.0.1,15440, włącz Query > SQLCMD Mode i wykonaj sql/05-install-quartz22-schema.sql w nowej sesji. Skrypt nie nadpisuje istniejących tabel. W razie błędu zamknij sesję instalacyjną (rollback). Następnie wykonaj sql/06-validate-quartz22-schema.sql. Bez dodatkowych grantów dla probe i bez danych startowych. Zobacz dokument 13.

## C08.3d — VS Code / PowerShell / sqlcmd
Preferowany tryb pracy właściciela: VS Code, PowerShell 7, Docker i sqlcmd wewnątrz kontenera (bez SSMS). Po kontroli etykiety, obrazu, stanu i mapowania portu skopiuj pliki 07 i 08 z sql/ do /tmp kontenera przez docker cp; wykonuj kolejno przez docker exec -it quartz22-compat-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C -b -d QuartzCompatibilityLab -i /tmp/<nazwa>.sql. Hasło wpisuj na monit, nie w argumentach. W razie błędu zatrzymaj procedurę. Oczekuj exit 0 i 44/44 efektywnych uprawnień, sześć wartości 0 w kontroli szerokich praw. Nie uruchamiaj ponownie instalatora 05 na istniejących tabelach. Analogicznie można wykonywać skrypty 05–06 na świeżym labie; SQLCMD obsługuje GO i :ON ERROR EXIT.

## C08.4
Po potwierdzeniu braku innych schedulerów w tym labie: `pwsh -NoProfile -File ./Invoke-AdoInitProbe.ps1`. Watchdog 60 s, hasło maskowane. Nie uruchamiać ponownie przed oceną wyniku i stanu tabel. Szczegóły w dokumencie 15.
