# C06.2 — Shutdown

```text
FAIL: System.TypeLoadException: Could not load type 'System.Runtime.Remoting.RemotingException' from assembly 'mscorlib, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089'.
   at Quartz.Core.QuartzScheduler.Shutdown(Boolean waitForJobsToComplete)
   at Quartz.Impl.StdScheduler.Shutdown(Boolean waitForJobsToComplete)
```

Pierwszy przebieg: exit -1073741510 (0xC000013A), zgodny z przerwaniem Ctrl+C; pozostające wątki są hipotezą, nie potwierdzonym pomiarem. C07: ponownie ten sam błąd, exit 2 nadany przez kod eksperymentu. .NET Remoting nie jest obsługiwane w nowoczesnym .NET. Nie wprowadzamy shimów ani zmian w Quartz.dll. Environment.Exit w izolowanym RAMJobStore kończy proces, nie zapewnia cleanup. C06.2 FAIL. Źródło: logi właściciela, 2026-12-08.
