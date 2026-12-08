# LAB A — Quartz 2.2 Legacy Reference

Windows, net481, Quartz 2.2.0 bez modyfikacji, platforma x64. Kompilacja SDK-style przez dotnet SDK 10.0.115, wykonanie zarządzanego EXE (IL, x64) na CLR .NET Framework. Nie używamy pakietów kompatybilności z LAB B. Pierwszy test RAMJobStore, bez SQL, bez zadań, bez sekretów. Uruchom w PowerShell 7 z VS Code:
```powershell
pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1
```
Exit 0: init/start/shutdown oraz naturalne zakończenie procesu. 1: init/start FAIL; 2: shutdown FAIL; 3: oba FAIL; 64: argument; 124: watchdog. Brak Environment.Exit w aplikacji, watchdog jest zewnętrzny. Nie uruchamiać równolegle. Kolejny etap: wykonanie zadania, potem oddzielna baza i login. C09.3: build i start-stop PASS, exit 0 w lokalnym logu właściciela.

## Kompilacja i runtime
[Pełna instrukcja kompilacji net481 przy użyciu .NET SDK 10](../../docs/compatibility/28-LEGACY-BUILD-AND-RUNTIME.md).

## C09.4
`pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode ram-job` — pojedynczy trigger StartNow, oczekiwanie 15 s, licznik wykonania sprawdzony po Shutdown(true). Watchdog 60 s. Bez SQL. Tryb start-stop pozostaje regresją. Nowy tryb jeszcze niekompilowany lokalnie.

## C09.5 — SQL
Po sprawdzeniu kontekstu desktop-linux, etykiety, obrazu, stanu i mapowania portu kontenera quartz22-compat-sql uruchom sql/01, następnie 02 w niezapisanym oknie MSSQL VS Code (hasło tylko lokalnie), następnie 03–07 przez sqlcmd w kontenerze z -b. Stop przy każdym błędzie. Nie powtarzaj 01–03 na istniejących obiektach. Oczekuj 11 tabel, 44/44 DML, sześć kontroli szerokich praw=0 i PASS cross-lab access denied. Baza i login niezależne od LAB B. Nie używaj produkcji.

## C09.6
`pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode ado-init` — wyłącznie po potwierdzeniu braku równoległych schedulerów LAB A. Kontrola kontenera, hasło przekazane tylko do procesu potomnego, direct provider Open/SELECT 1, JobStoreTX init/start/shutdown. Bez rejestracji jobów; watchdog 60 s. Po próbie sprawdzić tabele i sesje. Nie uruchamiać ponownie przed oceną wyniku.

## C09.6.1
C09.6: direct provider, init/start/shutdown PASS (ecf983a), exit 0. Przed kolejnym eksperymentem uruchom sql/08-validate-ado-init-state.sql jako administrator w labie. Nie usuwaj wierszy QRTZ_LOCKS. Oczekujemy braku sesji i zadań/triggerów/state. Szczegóły w dokumencie 22.

## C09.7.1
Po C09.6.1 PASS: `pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode ado-register`. Następnie sql/09-validate-persistent-registration.sql jako administrator. Nie uruchamiać żadnego schedulera LAB A do dalszej procedury, nie powtarzać rejestracji. Trigger ma termin UTC +7 dni, nie jest bezterminowo wstrzymany. Szczegóły dokument 23.

## C09.7.2
Po C09.7.1 PASS uruchom `pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode ado-execute` dokładnie raz, bez równoległych schedulerów. Potem sql/10-validate-persistent-execution.sql jako administrator. Przy błędzie zatrzymaj się, nie ponawiaj ani nie usuwaj danych. Dokument 24.

## C09.7.3
Po C09.7.2 PASS: `pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1 -Mode ado-verify`, następnie SQL 10. Dopiero po potwierdzeniu wyników: `-Mode ado-cleanup` i SQL 11. Nie uruchamiać równolegle. Tryb cleanup usuwa tylko dedykowany job przez API Quartz. Dokument 25.

## C09.8.1
Po C09.7.3 PASS: `pwsh -NoProfile -File ./Invoke-LegacyClusterSmoke.ps1`. Jeden przebieg, bez innych schedulerów. Potem SQL 12 jako administrator. Nie ponawiać przed oceną zachowanych wpisów state. Dokument 26.

## C09.8.2
Po C09.8.1b PASS i sprawdzeniu braku sesji: `pwsh -NoProfile -File ./Invoke-LegacyClusterJobs.ps1`. Po zakończeniu SQL 13 jako administrator. Jeden przebieg; logi w katalogu tymczasowym. Nie usuwać state i nie ponawiać przed oceną. Dokument 30.

## C09.8.3a
Po C09.8.2 PASS oraz SQL 13 bez sesji: `pwsh -NoProfile -File ./Invoke-LegacyClusterRecovery.ps1`. Kontrolowana utrata potomnego NODE03 bez zadań. Następnie SQL 13; nie ponawiać przed oceną. Dokument 32.

## C09.8.3b
Po PASS idle recovery i SQL 13: `pwsh -NoProfile -File ./Invoke-LegacyRunningJobRecovery.ps1` jeden raz, bez równoległych schedulerów. Potem SQL 14 jako administrator. Zachować durable job i state do cleanup. Dokument 34.

## C09.8.3b.1
Po potwierdzeniu metadanych SQL 14 i braku sesji: `pwsh -NoProfile -File ./Invoke-LegacyRecoveryJobCleanup.ps1`. Następnie SQL 15 jako administrator. Dopiero po PASS ponowić running recovery i SQL 14. Dokument 36.

## C09.8.4
Regresja PASS, exit 0. Po potwierdzeniu braku sesji ponownie uruchomić `pwsh -NoProfile -File ./Invoke-LegacyRecoveryJobCleanup.ps1`, następnie SQL 15. Zachować state/locks i logi. Dokument 37. Nie uruchamiać ponownie recovery przed decyzją o kolejnym eksperymencie.

## Stan końcowy
C09.8.4 CLOSED: dziewięć pustych tabel, state 2, locks 3, sessions 0. [Raport](../../docs/compatibility/38-LEGACY-REFERENCE-CLOSURE.md). Nie ponawiać cleanup na pustym job store ani empty-preflight na zachowanym state. Kolejne pomiary po akceptacji ADR.
