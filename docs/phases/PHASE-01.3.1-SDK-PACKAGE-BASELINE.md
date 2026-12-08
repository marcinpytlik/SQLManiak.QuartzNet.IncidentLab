# Phase 01.3.1 — SDK and Package Version Baseline

Status: CLOSED w zakresie walidacji statycznej (236be02, exit 0). Decyzja właściciela: GO Phase 01.3, 2026-12-08. Na af7a3d8 lokalny validator 49/49, exit 0; 16 ADR. Akceptuję kierunek ADR-001–016 z otwartymi kontrolami implementacyjnymi, nie potwierdzam jeszcze izolacji docelowej ani wszystkich linków.

## Wersje
Przypinam SDK 10.0.115 (wcześniej lokalnie potwierdzony), rollForward disable. Nie wybieram automatycznie najnowszego SDK. Pakiety nowoczesne wybrałem jako konkretną bazę do testu, nie deklaruję najnowszości ani braku podatności.

| Pakiet | Wersja | Źródło |
|---|---|---|
| Quartz | 4.0.1 | https://www.nuget.org/packages/Quartz/4.0.1 |
| Microsoft.Data.SqlClient | 7.1.2 | https://www.nuget.org/packages/Microsoft.Data.SqlClient/7.1.2 |
| Microsoft.Extensions.Hosting | 10.0.15 | https://www.nuget.org/packages/Microsoft.Extensions.Hosting/10.0.15 |
| xunit.v3 | 4.0.0 | https://www.nuget.org/packages/xunit.v3/4.0.0 |
| xunit.runner.visualstudio | 4.0.1 | https://www.nuget.org/packages/xunit.runner.visualstudio/4.0.1 |
| Microsoft.NET.Test.Sdk | 18.10.0 | https://www.nuget.org/packages/Microsoft.NET.Test.Sdk/18.10.0 |

Quartz.Extensions.Hosting 4.0.1 to deprecated shim, funkcjonalność w Quartz 4: https://www.nuget.org/packages/Quartz.Extensions.Hosting/4.0.1. Nie dodaję shima. Test SDK 18.12.0 jest unlisted, dlatego wybieram 18.10.0 do walidacji. xunit.v3 4.0.0 korzysta z MTP v2; integrację VSTest i dotnet test potwierdzę w Phase 01.3.5, nie zakładam zgodności na podstawie samych metadanych. Wersje bezpośrednie są exact ranges, zależności przechodnie dopiero po restore i lockfile. Nie tworzę sztucznych lockfile. Nullable i implicit usings ustawiam w nowoczesnych projektach, nie globalnie dla net481. Deterministic i lockfiles dla docelowych projektów; osobne Directory.Build.props i Directory.Packages.props chronią eksperymenty przed dziedziczeniem. global.json dotyczy także eksperymentów, celowo przypina używany SDK. Nie zmieniam ich csproj ani kodu.

## Plan
01.3.2: solution slnx; Contracts netstandard2.0, nowoczesny Worker/LoadGenerator/Diagnostics/Dashboard net10.0, trzy projekty testowe net10.0. Osobny Legacy Worker net481 planuję jako dziewiąty projekt lub odrębne solution Windows po sprawdzeniu buildów i kontraktu; nie mieszam Quartz 2 i 4 w jednym procesie. 01.3.3: kontrakty, 01.3.4: minimalne executable, 01.3.5: restore/build/test i audit bez uruchamiania SQL. Nie instaluję infrastruktury. Przed pomiarami osobna walidacja historycznego adaptera.

## Walidacja 01.3.1
Uruchamiam Test-SdkPackageBaseline.ps1 z root. Weryfikuję SDK, XML, dokładne wersje, izolację props eksperymentów i dotychczasowy validator. Nie wykonuję restore pakietów przed utworzeniem projektów. Nie potwierdzam jeszcze zgodności grafu zależności ani audytu.

## Wynik
SDK 10.0.115, sześć pinów, izolacja props i 49/49 kontroli repozytorium PASS; exit 0. Restore, audit i lockfiles nadal do wykonania. [Phase 01.3.2](PHASE-01.3.2-SOLUTION-STRUCTURE.md).
