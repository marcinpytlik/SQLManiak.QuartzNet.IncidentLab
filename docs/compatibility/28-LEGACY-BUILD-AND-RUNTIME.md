# Kompilacja historycznego Quartz.NET 2.2 współczesnym .NET SDK

## 1. Cel

LAB A jest środowiskiem referencyjnym do badania oryginalnego Quartz.NET 2.2.0 na .NET Framework 4.8.1. Nie rekompilujemy ani nie modyfikujemy Quartz.dll. Kompilujemy własny kod eksperymentów przy użyciu współczesnego SDK. LAB B zachowujemy jako eksperyment zgodności z .NET 10, a nie wspierany zamiennik LAB A.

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

Wersje narzędzi pochodzą z przekazanych lokalnych wyników. SDK 10.0.115 nie jest jeszcze przypięte przez global.json; instalacja kilku SDK nie gwarantuje wyboru konkretnego SDK. Przed kompilacją sprawdzamy faktyczny wybór.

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

Reference assemblies opisują kontrakt API w czasie kompilacji, a implementacje runtime dostarcza zainstalowany Framework. EXE jest zarządzanym plikiem PE zawierającym IL i metadane; nie jest Native AOT. JIT tłumaczy IL na kod maszynowy podczas wykonywania. Pakiety NuGet są gotowymi zależnościami binarnymi, nie kompilujemy ich źródeł.

## 3. Rzeczywisty plik projektu LAB A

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

TargetFramework wybiera kontrakt API net481, LangVersion ogranicza składnię do C# 7.3, PlatformTarget wymaga procesu x64, OutputType tworzy EXE. Nawiasy [2.2.0] wymagają dokładnej wersji pakietu. ManagePackageVersionsCentrally=false izoluje historyczny projekt od przyszłego centralnego zarządzania pakietami. Binding redirects są generowane dla zależności .NET Framework, jeśli potrzebne; nie zastępują nieistniejących API. Jawne using System jest konieczne tam, gdzie używamy typów System bez kwalifikacji (projekt nie włącza ImplicitUsings).

## 4. Wymagania i kontrola środowiska

Windows x64, PowerShell 7, VS Code, .NET SDK 10.0.115 jako wersja obserwowana, .NET Framework 4.8.1 runtime i reference assemblies v4.8.1. Docker/SQL nie są potrzebne do samej kompilacji ani RAMJobStore; wymagane dla testów SQL. Nie instalujemy starego Visual Studio.

Z katalogu repozytorium:

```powershell
dotnet --list-sdks
dotnet --version
dotnet --info
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' |
    Select-Object Version, Release, Install
Test-Path (Join-Path ${env:ProgramFiles(x86)} 'Reference Assemblies/Microsoft/Framework/.NETFramework/v4.8.1/mscorlib.dll')
```

Właściciel zgłosił Version=4.8.10008, Release=534296, Install=1 oraz udane buildy net481. Nie należy interpretować samego CLR 4.0.30319.42000 jako dokładnej wersji produktu Framework.

## 5. Kompilacja LAB A krok po kroku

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

Oczekiwane właściwości: net481, 7.3, x64, SDK 10.0.115 (jeśli wybrane lokalnie). Wyniki msbuild -getProperty i list package nie zostały jeszcze przekazane; są to instrukcje dodatkowej weryfikacji. Przykładowy wynik wcześniejszego builda: Quartz22LegacyReference net481 win-x64, 1,4 s, bez zgłoszonych ostrzeżeń (ffda94c).

Typowe artefakty: Quartz22LegacyReference.exe, .exe.config (konfiguracja/binding redirects), .pdb (symbole), Quartz.dll i Common.Logging.dll. Faktyczną listę sprawdza Get-ChildItem. Nie kopiujemy ręcznie reference assemblies do katalogu wynikowego.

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

Odczyt metadanych nie uruchamia assembly. Hash służy przyszłej weryfikacji identyczności binariów, nie jest jeszcze zarejestrowany. Launcher ponownie kompiluje aplikację i uruchamia EXE jako osobny proces Windows z watchdogiem. Nie używamy dotnet Quartz22LegacyReference.exe: aplikacja ma działać na CLR Framework, a nie być uruchamiana jako aplikacja .NET 10.

Potwierdzone logi C09.3: CLR 4.0.30319.42000, x64 True, Quartz assembly 2.2.400.0, System.Web 4.0.0.0 i mscorlib 4.0.0.0, RAMJobStore init/start/shutdown PASS, naturalny exit 0. C09.6 potwierdził systemowy SqlClient z System.Data 4.0.0.0 oraz JobStoreTX start/shutdown. C09.7 potwierdził trwałe zadania; C09.8.1 potwierdził check-in trzech procesów (SQL post-shutdown nadal oczekuje walidacji).

## 7. Diagnostyka MSBuild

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

Binlog pozwala zbadać wybór SDK, zadanie Csc, referencje, resolve assembly i NuGet. Zapis poza repozytorium; nie publikować bez przeglądu, ponieważ może zawierać ścieżki, zmienne i dane środowiska. Nie generowaliśmy ani nie analizowaliśmy jeszcze binlogu.

## 8. Dlaczego LAB B nie zastępuje LAB A

[Projekt LAB B](../../experiments/Quartz22CompatibilityTest/Quartz22CompatibilityTest.csproj) targetuje net10.0, włącza ImplicitUsings i Nullable oraz zachowuje ostrzeżenie NU1701. Restore/build działały z fallbackiem historycznej biblioteki, lecz dostępność IL nie gwarantuje zgodności API runtime. Na .NET 10 potwierdziliśmy bariery System.Web.HttpContext (AdoJobStore Start) oraz System.Runtime.Remoting.RemotingException (Shutdown). Dodatkowe pakiety umożliwiły połączenie SQL, ale nie rozwiązały tych barier. W LAB A oryginalny pakiet działa w dotychczas wykonanych testach. Nie oznacza to formalnego wsparcia producenta dla całej kombinacji ani identyczności z niezweryfikowanym środowiskiem produkcyjnym.

## 9. Granice powtarzalności

Nie zmieniamy konfiguracji, kodu ani pakietów w ramach dokumentowania kompilacji. Dokładna wersja SDK nie jest jeszcze wymuszona, nie zatwierdzono lockfile/hash wszystkich zależności i nie wykazano bitowej powtarzalności buildów. Nie uruchamiać ponownie cluster smoke przed kontrolą SQL 12. Kompilacja Debug służy dotychczasowym eksperymentom, nie stanowi rekomendacji wdrożenia produkcyjnego.
