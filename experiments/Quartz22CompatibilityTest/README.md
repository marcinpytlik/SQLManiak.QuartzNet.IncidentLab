# Quartz22CompatibilityTest

Odtwarzalny eksperyment C01–C07, poza docelowym solution. Wyłącznie Windows, izolowany katalog, bez plików quartz.config, app.config i bez zmiennych konfigurujących zewnętrzny magazyn Quartz. Nie uruchamiać na produkcji. Projekt nie zawiera konfiguracji SQL ani sekretów. Kod jest rekonstrukcją wcześniejszych prób, z parametrami trybu i cleanup w finally; nie jest identycznym plikiem z lokalnego C:\tmp i wymaga ponownego testu.

```powershell
dotnet --info
dotnet restore
dotnet build --no-restore
dotnet run --no-build -- ram-job
$LASTEXITCODE
```

Oczekiwane na podstawie wcześniejszej próby: NU1701 dla Quartz i Common.Logging; PASS start, schedule, execute, następnie TypeLoadException RemotingException i exit 2. Nie wyciszać ostrzeżeń. Nie używać wyników jako dowodu pełnej kompatybilności. Jeżeli proces zawiesi się, zakończyć wyłącznie własny proces testowy; nie zatrzymywać innych procesów dotnet.

## Pozostałe warianty
```powershell
dotnet run --no-build -- default
$LASTEXITCODE
dotnet run --no-build -- start-stop
$LASTEXITCODE
```

Domyślny tryb z ConfigurationManager: oczekiwany błąd HttpContext, exit 1. Start-stop: oczekiwany start i błąd shutdown, exit 2.

Aby odtworzyć pierwszą barierę, w osobnej kopii projektu:
```powershell
dotnet build -p:BaselineWithoutConfigurationManager=true
dotnet run --no-build -- default
$LASTEXITCODE
```

Następnie odbudować zwykłą konfigurację poleceniem dotnet build (bez właściwości). W razie pozostałych artefaktów użyć świeżej kopii. Wersja SDK nie została jeszcze przypięta; zarejestrować dotnet --info oraz dotnet list package --include-transitive.

Kody: 0 — wykonano wymagane kroki i shutdown, 1 — błąd głównej próby, 2 — tylko błąd shutdown, 3 — błąd próby i shutdown, 64 — zły argument. Wymuszone zakończenie procesu jest wyłącznie zabezpieczeniem eksperymentu, nie dowodem poprawnego lifecycle. Szczegóły: [rejestr](../../docs/compatibility/README.md).

## C08.1 — Offline provider-probe

Po zwykłym restore/build uruchom `dotnet run --no-build -- provider-probe`. Tryb czyta osadzony zasób i próbuje utworzyć zamknięte IDbConnection; nie wywołuje Open, nie wymaga SQL i nie tworzy schedulera. Exit 0 = utworzono zamknięte połączenie, command i parameter, 1 = błąd. Dodano System.Data.SqlClient 4.9.1 po zaobserwowanym FileNotFoundException; lokalne próby connection, command i parameter PASS. Tryb nadal offline. Znormalizowana wersja kodu wymaga powtórzenia.

## C08.2 — SQL lab
[Instrukcja izolowanego kontenera](README-SQL-LAB.md). Nie jest to infrastruktura docelowej Phase 02.
