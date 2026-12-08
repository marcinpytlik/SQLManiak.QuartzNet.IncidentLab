# LAB A — Quartz 2.2 Legacy Reference

Windows, net481, Quartz 2.2.0 bez modyfikacji, platforma x64. Kompilacja SDK-style przez dotnet SDK 10.0.115, wykonanie natywnego EXE na CLR .NET Framework. Nie używamy pakietów kompatybilności z LAB B. Pierwszy test RAMJobStore, bez SQL, bez zadań, bez sekretów. Uruchom w PowerShell 7 z VS Code:
```powershell
pwsh -NoProfile -File ./Invoke-LegacySmoke.ps1
```
Exit 0: init/start/shutdown oraz naturalne zakończenie procesu. 1: init/start FAIL; 2: shutdown FAIL; 3: oba FAIL; 64: argument; 124: watchdog. Brak Environment.Exit w aplikacji, watchdog jest zewnętrzny. Nie uruchamiać równolegle. Kolejny etap: wykonanie zadania, potem oddzielna baza i login. Kod nie został jeszcze skompilowany ani uruchomiony.
