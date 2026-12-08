# C05 — ConfigurationManager

Jedyna jawna zmiana projektu: dodano System.Configuration.ConfigurationManager 10.0.15; zależność przechodnia System.Security.Cryptography.ProtectedData 10.0.15. Restore/build PASS z NU1701. Runtime:

```text
FAIL: System.TypeLoadException: Could not load type 'System.Web.HttpContext' from assembly 'System.Web, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b03f5f7f11d50a3a'.
   at Quartz.Util.FileUtil.ResolveFile(String fName)
   at Quartz.Impl.StdSchedulerFactory.Initialize()
   at Quartz.Impl.StdSchedulerFactory.GetScheduler()
```

Exit 1. Pierwsza bariera usunięta; fabryka domyślna nadal FAIL. Historyczne System.Web.HttpContext nie jest ASP.NET Core HttpContext. Źródło: log właściciela, 2026-12-08.
