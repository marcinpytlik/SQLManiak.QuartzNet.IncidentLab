# Kompilacja historycznego Quartz.NET 2.2 współczesnym .NET SDK

## 1. Cel

LAB A przygotowałem jako środowisko referencyjne do badania oryginalnego Quartz.NET 2.2.0 na .NET Framework 4.8.1. Nie rekompiluję ani nie modyfikuję Quartz.dll. Kompiluję własny kod eksperymentów przy użyciu współczesnego SDK. LAB B zachowuję jako eksperyment zgodności z .NET 10, a nie wspierany zamiennik LAB A.

## 2. Rozdzielenie narzędzi, platformy i środowiska wykonawczego

| Warstwa | LAB A | LAB B |
|---|---|---|
| Narzędzia | VS Code, PowerShell 7, dotnet SDK 10.0.115 | Te same |
| Projekt | SDK-style, Microsoft.NET.Sdk | SDK-style |
| Target Framework | net481 | net10.0 |
| Język | C# 7.3 jawnie | Domyślna wersja SDK dla targetu |
| Architektura | x64 jawnie | Brak jawnego PlatformTarget w csproj |
| Runtime | CLR .NET Framework 4.8.1 | CoreCLR .NET 10 |
| Quartz NuGet | dokładnie 2.2.0 | dokładnie 2.2.0 |
| SQL provider | System.Data.SqlClient z System.Data | System.Data.SqlClient NuGet 4.9.1 |
| ConfigurationManager | System.Configuration z Framework | NuGet 10.0.15 (warunkowo) |

Wersje narzędzi ustaliłem na podstawie wyników z mojego lokalnego środowiska. SDK 10.0.115 nie jest jeszcze przypięte przez global.json; instalacja kilku SDK nie gwarantuje wyboru konkretnego SDK. Przed kompilacją sprawdzam faktyczny wybór.

```mermaid
flowchart TD
    A["VS Code / PowerShell 7"] --> B["dotnet SDK 10 / MSBuild"]
    B --> C["NuGet restore"]
    C --> D["Roslyn: własny kod C# 7.3"]
    E["Reference assemblies net481"] --> D
    F["Gotowe Quartz.dll / Common.Logging.dll"] --> D
    D --> G["Quartz22LegacyReference.exe: managed IL, x64"]
    G --> H["Windows CLR .NET Framework 4.8.1 / JIT"]
    F --> H
    H --> I["SQL Server 2022 w Dockerze"]
```

Reference assemblies opisują kontrakt API w czasie kompilacji, a implementacje runtime dostarcza zainstalowany Framework. EXE jest zarządzanym plikiem PE zawierającym IL i metadane; nie jest Native AOT. JIT tłumaczy IL na kod maszynowy podczas wykonywania. Pakiety NuGet są gotowymi zależnościami binarnymi, nie kompiluję ich źródeł.

## 3. Jak skonfigurowałem projekt LAB A

Źródło: [Quartz22LegacyReference.csproj](../../experiments/Quartz22LegacyReference/Quartz22LegacyReference.csproj), stan 751a77e.

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>net481</TargetFramework>
    <LangVersion>7.3</LangVersion>
    <PlatformTarget>x64</PlatformTarget>
    <ManagePackageVersionsCentrally>false</ManagePackageVersionsCentrally>
    <AutoGenerateBindingRedirects>true</AutoGenerateBindingRedirects>
    <GenerateBindingRedirectsOutputType>true</GenerateBindingRedirectsOutputType>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Quartz" Version="[2.2.0]" />
    <Reference Include="System.Configuration" />
    <Reference Include="System.Web" />
    <Reference Include="System.Data" />
  </ItemGroup>
</Project>
```

TargetFramework wybiera kontrakt API net481, LangVersion ogranicza składnię do C# 7.3, PlatformTarget wymaga procesu x64, OutputType tworzy EXE. Nawiasy [2.2.0] wymagają dokładnej wersji pakietu. ManagePackageVersionsCentrally=false izoluje historyczny projekt od przyszłego centralnego zarządzania pakietami. Binding redirects są generowane dla zależności .NET Framework, jeśli potrzebne; nie zastępują nieistniejących API. Jawne using System jest konieczne tam, gdzie używam typów System bez kwalifikacji (projekt nie włącza ImplicitUsings).

## 4. Wymagania i kontrola środowiska

Windows x64, PowerShell 7, VS Code, .NET SDK 10.0.115 jako wersja obserwowana, .NET Framework 4.8.1 runtime i reference assemblies v4.8.1. Docker/SQL nie są potrzebne do samej kompilacji ani RAMJobStore; wymagane dla testów SQL. Nie instaluję starego Visual Studio.

Z katalogu repozytorium sprawdzam środowisko:

```powershell
dotnet --list-sdks
dotnet --version
dotnet --info
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' |
    Select-Object Version, Release, Install
Test-Path (Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies/Microsoft/Framework/.NETFramework/v4.8.1/mscorlib.dll')
```

W moim środowisku odczytałem Version=4.8.10008, Release=534296, Install=1 oraz uzyskałem udane buildy net481. Samego CLR 4.0.30319.42000 nie interpretuję jako dokładnej wersji produktu Framework.

## 5. Jak kompiluję LAB A krok po kroku

```powershell
Push-Location ./experiments/Quartz22LegacyReference
try {
    dotnet --version
    dotnet msbuild -getProperty:TargetFramework,LangVersion,PlatformTarget,NETCoreSdkVersion
    dotnet restore
    if ($LASTEXITCODE -ne 0) { throw 'Restore failed' }
    dotnet build -c Debug --no-restore
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    Get-ChildItem ./bin/Debug/net481
    dotnet list package --include-transitive
} finally {
    Pop-Location
}
```

Oczekiwane właściwości: net481, 7.3, x64, SDK 10.0.115 (jeśli wybrane lokalnie). Nie zarejestrowałem jeszcze wyników msbuild -getProperty i list package; uwzględniam te polecenia jako dodatkową weryfikację. Przykładowy wynik wcześniejszego builda: Quartz22LegacyReference net481 win-x64, 1,4 s, bez zgłoszonych ostrzeżeń (ffda94c).

Typowe artefakty: Quartz22LegacyReference.exe, .exe.config (konfiguracja/binding redirects), .pdb (symbole), Quartz.dll i Common.Logging.dll. Faktyczną listę sprawdza Get-ChildItem. Nie kopiuję ręcznie reference assemblies do katalogu wynikowego.

## 6. Weryfikacja metadanych i uruchomienie

```powershell
Push-Location ./experiments/Quartz22LegacyReference
try {
    $out = Resolve-Path ./bin/Debug/net481
    [Reflection.AssemblyName]::GetAssemblyName((Join-Path $out 'Quartz22LegacyReference.exe')).FullName
    [Reflection.AssemblyName]::GetAssemblyName((Join-Path $out 'Quartz.dll')).FullName
    Get-FileHash (Join-Path $out 'Quartz.dll') -Algorithm SHA256
    pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode start-stop
    if ($LASTEXITCODE -ne 0) { throw 'Smoke failed' }
} finally {
    Pop-Location
}
```

Odczyt metadanych nie uruchamia assembly. Hash wykorzystam do przyszłej weryfikacji identyczności binariów; nie zarejestrowałem go jeszcze. Launcher ponownie kompiluje aplikację i uruchamia EXE jako osobny proces Windows z watchdogiem. Nie używam dotnet Quartz22LegacyReference.exe: aplikacja ma działać na CLR Framework, a nie być uruchamiana jako aplikacja .NET 10.

W logach C09.3 potwierdziłem: CLR 4.0.30319.42000, x64 True, Quartz assembly 2.2.400.0, System.Web 4.0.0.0 i mscorlib 4.0.0.0, RAMJobStore init/start/shutdown PASS, naturalny exit 0. W C09.6 potwierdziłem systemowy SqlClient z System.Data 4.0.0.0 oraz JobStoreTX start/shutdown. W C09.7 potwierdziłem trwałe zadania; w C09.8.1 potwierdziłem check-in trzech procesów (SQL post-shutdown nadal oczekuje walidacji).

## 7. Jak mogę przeprowadzić diagnostykę MSBuild

```powershell
Push-Location ./experiments/Quartz22LegacyReference
try {
    $log = Join-Path ([IO.Path]::GetTempPath()) 'Quartz22LegacyReference-build.binlog'
    dotnet build -c Debug "-bl:$log"
    if ($LASTEXITCODE -ne 0) { throw 'Build failed' }
    Write-Host $log
} finally {
    Pop-Location
}
```

Binlog pozwala zbadać wybór SDK, zadanie Csc, referencje, resolve assembly i NuGet. Log zapisuję poza repozytorium i nie publikuję go bez przeglądu, ponieważ może zawierać ścieżki, zmienne i dane środowiska. Nie generowałem ani nie analizowałem jeszcze binlogu.

## 8. Dlaczego LAB B nie zastępuje LAB A

[Projekt LAB B](../../experiments/Quartz22CompatibilityTest/Quartz22CompatibilityTest.csproj) targetuje net10.0, włącza ImplicitUsings i Nullable oraz zachowuje ostrzeżenie NU1701. Restore/build działały z fallbackiem historycznej biblioteki, lecz dostępność IL nie gwarantuje zgodności API runtime. Na .NET 10 potwierdziłem bariery System.Web.HttpContext (AdoJobStore Start) oraz System.Runtime.Remoting.RemotingException (Shutdown). Dodatkowe pakiety umożliwiły połączenie SQL, ale nie rozwiązały tych barier. W LAB A oryginalny pakiet działa w dotychczas wykonanych testach. Nie oznacza to formalnego wsparcia producenta dla całej kombinacji ani identyczności z niezweryfikowanym środowiskiem produkcyjnym.

## 9. Granice powtarzalności

W ramach dokumentowania kompilacji nie zmieniam konfiguracji, kodu ani pakietów. Nie wymusiłem jeszcze dokładnej wersji SDK, nie zatwierdziłem lockfile/hash wszystkich zależności i nie wykazałem bitowej powtarzalności buildów. Nie uruchamiam ponownie cluster smoke przed kontrolą SQL 12. Kompilacja Debug służy dotychczasowym eksperymentom, nie stanowi rekomendacji wdrożenia produkcyjnego.


## 10. Dlaczego rozpocząłem ten projekt — moja droga od incydentu do net481

Punktem wyjścia była moja analiza incydentu aplikacyjnego, podczas której zaobserwowałem wzorzec SELECT * FROM QRTZ_SCHEDULER_STATE. Otrzymałem informację o Quartz.NET 2.2, lecz bez potwierdzenia dokładnego pakietu, runtime i konfiguracji produkcyjnej. Pierwotnie planowałem aplikację .NET 10. Zamiast założyć, że historyczna biblioteka będzie z nią zgodna, rozbiłem problem na małe próby. Poniżej odtwarzam kolejność moich decyzji na podstawie zapisanych logów, a nie hipotetycznego przebiegu.

| Etap | Co sprawdziłem | Wynik i następna decyzja |
|---|---|---|
| C01–04 | Quartz NuGet 2.2.0 w net10.0, runtime 10.0.15 | Restore/build PASS z NU1701; GetScheduler FAIL — brak ConfigurationManager |
| C05 | ConfigurationManager 10.0.15 | Pierwsza bariera usunięta; FileUtil.ResolveFile FAIL — HttpContext |
| C05.1–07 | NameValueCollection, RAMJobStore, trzy wątki, pojedynczy job | Start i Execute PASS; Shutdown FAIL — RemotingException |
| C08.1 | Odczyt historycznych metadanych SqlServer-20, próba offline | Brak System.Data.SqlClient; pakiet 4.9.1 pozwolił utworzyć connection, command i parameter |
| C08.2 | Open, SELECT 1, parametry, transakcje ReadCommitted | PASS; potwierdziłem podstawową komunikację, nie pełny AdoJobStore |
| C08.3 | Historyczny DDL v2.2 i uprawnienia | 11 tabel, 79 kolumn, 10 PK, 4 FK, 18 dodatkowych indeksów; 44 kontrole DML |
| C08.4 | JobStoreTX, useDBLocks=true, nonclustered | Init PASS, Start i Shutdown FAIL; stos potwierdził barierę LogicalThreadContext |
| C09.1–3 | Inwentaryzacja Framework i targeting pack, projekt net481 | Wybór dostępnego v4.8.1 zamiast net48; RAMJobStore Start/Shutdown PASS, naturalny exit 0 |
| C09.4–6 | RAM job, osobna baza/login, systemowy SqlClient, AdoJobStore | PASS; bez shimów i zmian Quartz.dll |
| C09.7 | Rejestracja, odczyt przez nowy proces, wykonanie, trwałość i cleanup | PASS; durable job zachowany po usunięciu jednorazowego triggera, następnie usunięty przez API |
| C09.8.1a | Trzy procesy i niezależna obserwacja check-in | PASS, wszystkie procesy exit 0; SQL post-shutdown nadal PENDING |

Dokumenty źródłowe przebiegu: [01](01-RESTORE-AND-BUILD.md), [02](02-CONFIGURATION-MANAGER.md), [03](03-PROGRAMMATIC-CONFIGURATION.md), [04](04-SCHEDULER-SHUTDOWN.md), [05](05-RAMJOBSTORE-EXECUTION.md), [08](08-OFFLINE-PROVIDER-RESULTS.md), [13](13-TRANSACTIONS-AND-HISTORICAL-SCHEMA.md), [16](16-ADOJOBSTORE-RUNTIME-BARRIERS.md), [17](17-CONFIRMED-RUNTIME-BARRIERS.md), [18](18-LEGACY-REFERENCE-PREFLIGHT.md), [22](22-LEGACY-ADOJOBSTORE-RESULTS.md), [25](25-LEGACY-PERSISTENCE-AND-CLEANUP.md), [27](27-LEGACY-CLUSTER-CHECKIN-RESULTS.md).

### 10.1. Najważniejsze punkty zwrotne

Pierwszy sukces kompilacji nie był sukcesem wykonania. NU1701 informował o wyborze zasobów pakietu spoza docelowego frameworka. Dodanie ConfigurationManager pozwoliło przejść dalej, lecz nie dostarczyło historycznego System.Web.HttpContext. Konfiguracja programowa ominęła ścieżkę rozwiązywania pliku konfiguracji, ale nie usunęła zależności z innych części biblioteki.

Nie poprzestałem na pierwszym błędzie SQL 18456. SQL error log wskazywał state 8; powtórzenie z jednym hasłem dla sondy i schedulera wykazało poprawne Open oraz niezależną barierę TypeLoadException w AdoJobStore. Źródła wcześniejszego błędnego hasła nie ustaliłem. Dzięki rozdzieleniu Open/Execute od Start nie przypisałem błędu runtime serwerowi SQL.

Po potwierdzeniu bariery w mechanizmie blokad świadomie odrzuciłem wyłączenie DB locks oraz zastępowanie klas przez shimy. Uzyskałbym być może działający reproduktor innego mechanizmu niż ten, który chcę badać. Zmieniłem platformę aplikacji, nie badaną bibliotekę. Projekt net481 powstał w commicie [e3d3c63](https://github.com/marcinpytlik/SQLManiak.QuartzNet.IncidentLab/commit/e3d3c63acd9a38a90e7ade30e7afe4f41840b55f); pierwszy smoke został zapisany w 0801771. To doprowadziło do instrukcji w rozdziałach 1–9 tego dokumentu.

## 11. Co odczytałem z kodu źródłowego Quartz.NET

Analizowałem historyczny tag **v2.2** w repozytorium quartznet/quartznet, a nie współczesny kod Quartz. Linki prowadzą do odpowiednich plików. Nie dowiodłem identyczności źródła i binarium z NuGet przez powtarzalny build/hash; zgodność wybranych metadanych i ścieżek potwierdziłem empirycznie.

### 11.1. Konfiguracja i zależności od .NET Framework

[FileUtil.cs, v2.2](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Util/FileUtil.cs#L51-L54), blob 16fbe0fc77360e0cbdc51e068f6e5a5ac9d83594: metoda ResolveFile sprawdza HttpContext.Current, a dla kontekstu web używa Server.MapPath. Nie wymaga to faktycznego uruchomienia aplikacji ASP.NET, aby zależność typu stała się istotna dla runtime. Log C05 potwierdził TypeLoadException właśnie w ResolveFile. Przekazanie NameValueCollection do StdSchedulerFactory ominęło obserwowaną ścieżkę.

[LogicalThreadContext.cs, v2.2](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Util/LogicalThreadContext.cs#L36-L89), blob 625f86c90861224ded088cb59ab406bde780b4b4: GetData, SetData i FreeNamedDataSlot wybierają HttpContext.Current.Items albo CallContext. To historyczny mechanizm przechowywania kontekstu, a nie ASP.NET Core HttpContext.

[DBSemaphore.cs, v2.2](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/DBSemaphore.cs#L78-L79), blob b16a08205be8f77bfeefc15c2ea3e8037a8a71e8: właściwość LockOwners korzysta z LogicalThreadContext dla zbioru nazw posiadanych blokad. Zależność od System.Web nie dotyczy więc tylko konfiguracji aplikacji, ale także mechanizmu koordynacji AdoJobStore.

Potwierdzony stos z C08.4.2 (uproszczony):

```mermaid
flowchart TD
    A["QuartzScheduler.Start"] --> B["JobStoreSupport.SchedulerStarted"]
    B --> C["RecoverJobs"]
    C --> D["ExecuteInNonManagedTXLock"]
    D --> E["DBSemaphore.ObtainLock"]
    E --> F["IsLockOwner / ThreadLocks / LockOwners"]
    F --> G["LogicalThreadContext.GetData"]
    G --> H["System.Web.HttpContext: TypeLoadException"]
```

Błąd wystąpił podczas sprawdzania własności blokady; nie dowodzi wykonania ani zablokowania konkretnego zapytania SQL. Shutdown w logach C06/C08 kończył się TypeLoadException System.Runtime.Remoting.RemotingException w QuartzScheduler.Shutdown(bool). Są to dwie niezależne bariery. Nie utożsamiam przerwania procesu z graceful shutdown.

### 11.2. Historyczny SQL provider i transakcje

[dbproviders.properties](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/Common/dbproviders.properties) definiuje SqlServer-20: System.Data 2.0.0.0, typy System.Data.SqlClient.SqlConnection, SqlCommand, SqlParameter, SqlCommandBuilder i SqlException, prefiks @, typ binarny Image. Osadzone metadane odczytane w eksperymencie odpowiadały tej definicji. W LAB A faktyczny typ połączenia pochodził z System.Data 4.0.0.0; nie należy mylić deklaracji historycznego providera z wersją assembly załadowaną przez CLR.

[DbProvider.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/Common/DbProvider.cs) tworzy obiekty ADO.NET z metadanych i przypisuje connection string. [DBConnectionManager.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Util/DBConnectionManager.cs) przekazuje żądanie utworzenia połączenia do providera. Nie jest to dowód istnienia własnej fizycznej puli Quartz.

[JobStoreSupport.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/JobStoreSupport.cs#L352-L389) pobiera połączenie, otwiera je i rozpoczyna transakcję ReadCommitted albo Serializable zależnie od konfiguracji. Obsługa obejmuje commit, rollback i cleanup. Close nie musi oznaczać fizycznego zamknięcia TCP, jeśli ADO.NET pooling jest włączony. W smoke celowo użyłem Pooling=false, dlatego nie badałem jeszcze wyczerpania puli.

### 11.3. Skąd pochodzi SELECT do QRTZ_SCHEDULER_STATE

[StdAdoConstants.cs, linie 324–325](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/StdAdoConstants.cs#L324-L325), blob b9e62f1f017dd5e46e57f07175da528cd91a9f0d, zawiera szablon odczytu wszystkich stanów schedulera. [StdAdoDelegate.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/StdAdoDelegate.cs) wybiera go dla instanceName=null; dla konkretnej instancji stosuje inne zapytanie. Dla prefiksu QRTZ_ otrzymujemy wzorzec:

```sql
SELECT * FROM QRTZ_SCHEDULER_STATE;
```

W moim labie używam dbo.QRTZ_, więc oczekuję kwalifikacji schematu. W historycznym szablonie odczytu wszystkich stanów nie ma warunku SCHED_NAME. Nie przypisuję jednak zaobserwowanego w incydencie tekstu konkretnemu klientowi bez telemetrii.

```mermaid
flowchart TD
    A["ClusterManager.Manage"] --> B["DoCheckin"]
    B --> C["ClusterCheckIn"]
    C --> D["FindFailedInstances"]
    D --> E["SelectSchedulerStateRecords(conn, null)"]
    E --> F["Odczyt QRTZ_SCHEDULER_STATE"]
    C --> G["UPDATE własnego LAST_CHECKIN_TIME"]
    G --> H["INSERT jeśli brak wiersza"]
```

Źródło: [JobStoreSupport.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/JobStoreSupport.cs), blob 1b854e7bb3208bda5f090f7373507189abec1141. DoCheckin przy kolejnych iteracjach może wykonać check-in i commit przed uzyskaniem STATE_ACCESS; przy pierwszej iteracji albo wykryciu awarii uzyskuje blokadę stanu, a recovery może dodatkowo wymagać TRIGGER_ACCESS. Nie każdy SELECT jest wykonywany pod STATE_ACCESS.

### 11.4. Interwały, wykrywanie awarii i shutdown

Konstruktor JobStoreSupport ustawia ClusterCheckinInterval=7500 ms i DbRetryInterval=15 s. CalcFailedIfAfter (okolice linii 3061) oblicza granicę jako timestamp zdalnego rekordu + maksimum z interwału rekordu i czasu od lokalnego lastCheckin + 7500 ms. Nie jest to prosty timeout równy jednemu check-in. ClusterManager.Manage przechwytuje błędy i zwiększa licznik niepowodzeń; pętla może wydłużyć oczekiwanie zgodnie z DbRetryInterval. Nie dowodzi to burzy retry podczas rzeczywistego incydentu.

JobStoreSupport.Shutdown (586–620) zatrzymuje misfire handler i cluster manager, oczekuje na ich wątki oraz zamyka datasource. ClusterManager.Shutdown ustawia flagę i przerywa oczekiwanie. Nie ma w tych ścieżkach bezpośredniego usunięcia własnego rekordu stanu. Cluster recovery może usunąć wpis innej instancji (okolice linii 3222). Dlatego post-shutdown SQL 12 nie wymaga zera w QRTZ_SCHEDULER_STATE. Nadal oczekuję na rzeczywisty wynik tej kontroli.

### 11.5. Schemat SQL jako część badanego mechanizmu

Odczytałem [oryginalny tables_sqlServer.sql](https://github.com/quartznet/quartznet/blob/v2.2/database/tables/tables_sqlServer.sql), blob 3323ed54ce4af18fd9784742960ea5d955ca1b3f. Zachowałem historyczny DDL, usuwając destrukcyjny początek instalatora i dodając zabezpieczenia labu. Nie zastosowałem schematu współczesnej wersji Quartz.

| Tabela | Istotne cechy źródła |
|---|---|
| QRTZ_SCHEDULER_STATE | PK clustered (SCHED_NAME, INSTANCE_NAME), LAST_CHECKIN_TIME i CHECKIN_INTERVAL bigint |
| QRTZ_LOCKS | PK clustered (SCHED_NAME, LOCK_NAME), trwałe rekordy koordynacyjne, nie bieżące blokady silnika |
| QRTZ_FIRED_TRIGGERS | SCHED_TIME bigint NOT NULL, istotne dla historycznego schematu |
| QRTZ_JOB_DETAILS | definicja joba i właściwość trwałości |
| QRTZ_BLOB_TRIGGERS | historyczny brak PK/FK w skrypcie |

W testach zobaczyłem samodzielnie utworzony TRIGGER_ACCESS, durable job, jednorazowy SIMPLE trigger i usunięcie triggera po wykonaniu. NEXT_FIRE_TIME zapisany w ticks odpowiadał czasowi UTC wypisanemu przez aplikację. Nie jest to kompletna walidacja całej semantyki schematu.

## 12. Jak na podstawie źródła i pomiarów uzasadniłem wybór architektury LAB A

| Ustalenie | Dowód | Decyzja |
|---|---|---|
| Kompilacja nie gwarantuje zgodności runtime | NU1701 i TypeLoadException | Zachowuję LAB B jako eksperyment |
| System.Web i Remoting są istotne dla badanego kodu | FileUtil, LogicalThreadContext, stos Start/Shutdown | Windows .NET Framework, bez shimów |
| Historyczny provider działa z systemowym SqlClient | C09.6 Open i SELECT 1, System.Data 4.0.0.0 | Nie zastępuję providera nowoczesnym w LAB A |
| Dostępny targeting pack v4.8.1 | Inwentaryzacja i udane buildy | net481, SDK-style, C# 7.3, x64 |
| Trwały JobStore działa | C09.7, odczyt w osobnych procesach i SQL | Kontynuuję badania historycznego AdoJobStore |
| Check-in trzech instancji działa | C09.8.1a, dwa odczyty na node | Trzy procesy, wspólna baza i nazwa, różne ID |

Zaobserwowane interwały: NODE01 7526,3204 ms, NODE02 7518,7682 ms, NODE03 7528,5263 ms; średnia 7524,5383 ms. To zgodne z historycznym defaultem 7500 ms, ale nie jest jeszcze baseline. Sam obserwator czyta tabelę scheduler state, więc nie dowodzi dokładnego tekstu SQL wykonywanego przez Quartz. W XE rozdzielę Quartz22Cluster-NODE* od Quartz22ClusterObserver, a następnie skoreluję SQL z check-in, blokadami i niezależnym testem połączenia.

**Wniosek:** plik projektu net481 nie jest przypadkowym obejściem błędu kompilacji. Jest wynikiem kolejnych prób, analizy historycznego źródła, potwierdzenia barier runtime i świadomego zachowania mechanizmu, który chcę badać. Nie znam dokładnego środowiska produkcji, nie udowodniłem przyczyny incydentu, nie przetestowałem jeszcze recovery ani awarii sieci. Dalsze eksperymenty wymagają walidacji SQL 12. 
