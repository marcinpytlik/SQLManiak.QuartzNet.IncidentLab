# C01–C04 — Restore, build i pierwsza inicjalizacja

Projekt console net10.0, dotnet add package Quartz --version 2.2.0. NuGet przywrócił także Common.Logging 2.1.2. Restore: PASS z dwoma NU1701. Build: PASS; cztery wystąpienia ostrzeżeń w podsumowaniu (powtórzenia tych samych dwóch pakietów).

```text
Runtime: 10.0.15
Quartz: Quartz, Version=2.2.400.0, Culture=neutral, PublicKeyToken=f6b8c98a402cc8a4
FAIL: System.IO.FileNotFoundException: Could not load file or assembly 'System.Configuration.ConfigurationManager, Version=0.0.0.0, Culture=neutral, PublicKeyToken=cc7b13ffcd2ddd51'.
   at Quartz.Impl.StdSchedulerFactory.Initialize()
   at Quartz.Impl.StdSchedulerFactory.GetScheduler()
```

C01–C03 PASS, C04 FAIL. Wersja assembly nie jest wersją NuGet. Kompilacja nie dowodzi kompatybilności runtime. Źródło: lokalny log właściciela, 2026-12-08.
