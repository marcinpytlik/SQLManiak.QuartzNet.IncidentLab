# C05.1 i C06.1 — Konfiguracja programowa

Zamiast domyślnej fabryki przekazano NameValueCollection: instanceName Quartz22CompatibilityTest, instanceId NON_CLUSTERED, SimpleThreadPool, threadCount 3, priority Normal, RAMJobStore. Zachowano ConfigurationManager 10.0.15.

```text
STEP 01: Creating factory
STEP 02: Getting scheduler
STEP 03: Starting scheduler
PASS: Scheduler started.
```

PASS dla konfiguracji i startu. Ominięto obserwowaną ścieżkę FileUtil; nie dowiedziono, że pozostałe ścieżki System.Web są kompatybilne. Shutdown opisano osobno. Źródło: log właściciela, 2026-12-08.
