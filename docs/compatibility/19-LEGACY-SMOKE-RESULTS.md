# C09.3–4 — Legacy Reference

Log właściciela, commit e3d3c63: restore PASS, build net481 win-x64 2,9 s, brak zgłoszonych ostrzeżeń. CLR 4.0.30319.42000, x64, Quartz assembly 2.2.400.0, HttpContext System.Web 4.0.0.0, RemotingException mscorlib 4.0.0.0. Factory, GetScheduler, RAMJobStore init, Start, Shutdown PASS; naturalny exit 0, bez watchdog timeout; working tree clean. C09.3 PASS. C09.1–2 potwierdzone kompilacją i wykonaniem. W LAB B Shutdown FAIL; w LAB A smoke PASS. Nie testowano jeszcze SQL i AdoJobStore.

C09.4: tryb ram-job, TestJob/Compatibility i TestTrigger/Compatibility, StartNow, 15 s oczekiwania na sygnał, licznik wykonania Interlocked, Shutdown(true), licznik=1 po zatrzymaniu, naturalny exit 0. Nie dowodzi exactly-once w systemie rozproszonym. Watchdog 60 s. Brak SQL. Tryb start-stop zachowany. Kod oczekuje lokalnej kompilacji i testu.
