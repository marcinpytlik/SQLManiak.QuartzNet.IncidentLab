# C08.4.2 — Potwierdzenie barier runtime

Log właściciela 2026-12-08, commit eb6dad0, working tree clean przed próbą. Build PASS z NU1701 i CS0618. Factory oraz GetScheduler/JobStoreTX PASS. Start FAIL, Shutdown FAIL, exit 3; watchdog nie zgłosił timeoutu.

## Start — potwierdzona ścieżka

SchedulerConfigException -> JobPersistenceException -> TypeLoadException (0x80131522), System.Web.HttpContext.

```text
Quartz.Core.QuartzScheduler.Start()
Quartz.Impl.AdoJobStore.JobStoreSupport.SchedulerStarted()
Quartz.Impl.AdoJobStore.JobStoreSupport.RecoverJobs()
Quartz.Impl.AdoJobStore.JobStoreSupport.ExecuteInNonManagedTXLock
Quartz.Impl.AdoJobStore.DBSemaphore.ObtainLock
Quartz.Impl.AdoJobStore.DBSemaphore.IsLockOwner
Quartz.Impl.AdoJobStore.DBSemaphore.get_ThreadLocks
Quartz.Impl.AdoJobStore.DBSemaphore.get_LockOwners
Quartz.Util.LogicalThreadContext.GetData
System.Web.HttpContext — TypeLoadException
```

Ścieżka zrekonstruowana z ramek stosu i zgodna z analizą źródła v2.2 w dokumencie 16. Nie dowodzi wykonania zapytania blokującego; błąd wystąpił w sprawdzeniu własności blokady. Nie wyklucza innych operacji SQL przed błędem.

## Shutdown

Quartz.Core.QuartzScheduler.Shutdown(Boolean) -> TypeLoadException System.Runtime.Remoting.RemotingException (0x80131522). Exit 3 oznacza obie porażki. Nie traktować wymuszonego zakończenia procesu jako poprawnego shutdown.

## Decyzja techniczna proponowana

C08.4.2 PASS jako diagnostyka, C08.4 Start i Shutdown FAIL. LAB B (.NET 10, oryginalny Quartz 2.2) pozostaje eksperymentem kompatybilności; C08.5–8 zablokowane w tej konfiguracji. Nie wyłączamy blokad i nie wprowadzamy shimów ani zmian w bibliotece, ponieważ zmieniłyby badany mechanizm. Nie jest to dowód przyczyny incydentu produkcyjnego. Przed kolejnymi testami potwierdzić brak sesji Quartz22AdoInitProbe i sprawdzić stan tabel. Brak przekazanego wyniku kontroli po próbie.

LAB A: Windows .NET Framework 4.8 (runtime 4.8.1 może obsługiwać aplikację targetującą net48), Quartz 2.2.0, systemowy System.Data.SqlClient, oddzielna baza i login. Najpierw inwentaryzacja runtime i reference assemblies, następnie projekt i RAMJobStore smoke. Brak jeszcze potwierdzonego środowiska net48 oraz dokładnej wersji produkcyjnej. Nie zmieniamy main ani istniejącej bazy LAB B.
