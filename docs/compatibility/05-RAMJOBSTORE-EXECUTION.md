# C07 — Wykonanie zadania RAMJobStore

Programowa konfiguracja jak C05.1, TestJob i TestTrigger, StartNow, oczekiwanie maks. 15 s na sygnał ManualResetEventSlim z Execute.

```text
Runtime: 10.0.15
Quartz: Quartz, Version=2.2.400.0, Culture=neutral, PublicKeyToken=f6b8c98a402cc8a4
PASS: Scheduler started.
PASS: Job scheduled.
JOB EXECUTED: 2026-12-08T13:36:06.7991019Z
Thread ID: 4
PASS: Job executed.
FAIL: Scheduler shutdown: System.TypeLoadException: Could not load type 'System.Runtime.Remoting.RemotingException'
```

Exit 2. PASS dla wykonania ciała jednego zadania, nie dla pełnego cyklu życia, zakończenia wszystkich wewnętrznych operacji triggera ani poprawnego shutdown. Brak SQL, trwałości, klastra i testów obciążenia. Źródło: log właściciela, 2026-12-08; zachowano timestamp UTC podany przez program, nie korygowano zegara.
