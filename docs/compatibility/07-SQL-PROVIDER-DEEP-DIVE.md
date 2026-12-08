# C08.1 — Historyczny provider i check-in Quartz.NET 2.2

Status: analiza źródła PASS; test binarnej zgodności providera oczekuje. Tag upstream v2.2 (nie v2.2.0). Zgodność źródła z pakietem NuGet 2.2.0 nie została dowiedziona binarnie. Wersja produkcyjna 2.2 zgłoszona przez właściciela; dokładny build i konfiguracja nieznane.

## Źródła odczytane
- [dbproviders.properties](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/Common/dbproviders.properties), blob d789d2f3453e9f181132769cbeb8e836964ddc29.
- [DbProvider.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/Common/DbProvider.cs), blob 3fad8507f046da40e7117a393f2a40b41cce0674.
- [DBConnectionManager.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Util/DBConnectionManager.cs), blob f02ea1ea3c266e38cc798c25e341192da10c4208.
- [JobStoreSupport.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/JobStoreSupport.cs), blob 1b854e7bb3208bda5f090f7373507189abec1141.
- [StdAdoConstants.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/StdAdoConstants.cs), blob b9e62f1f017dd5e46e57f07175da528cd91a9f0d.
- [StdAdoDelegate.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/StdAdoDelegate.cs), blob a9603a2663c26fe47b8faca02750ce8bf404b242.
- [Quartz 2.2.0 NuGet](https://www.nuget.org/packages/Quartz/2.2.0): wydanie wymaga zmiany schematu (SCHED_TIME w QRTZ_FIRED_TRIGGERS). Pełny skrypt historyczny do osobnej weryfikacji C08.3.

## Provider
SqlServer-20 wskazuje typy System.Data.SqlClient.SqlConnection, SqlCommand, SqlParameter, SqlCommandBuilder i SqlException w System.Data 2.0.0.0. Typ binarny Image, prefiks @. DbProvider czyta osadzone metadata, ObjectUtils ustawia właściwości, metadata.Init i rejestracja; CreateConnection tworzy IDbConnection i ustawia connection string. DBConnectionManager.GetConnection przekazuje do CreateConnection. Nie jest to własna pula fizycznych połączeń; oczekujemy poolingu ADO.NET zgodnie z providerem i konfiguracją. Potwierdzenie runtime osobno.

## Transakcje
JobStoreSupport.GetConnection (352–389) pobiera połączenie, Open, BeginTransaction (ReadCommitted lub Serializable według ustawienia); błędy otwarcia opakowuje JobPersistenceException, przy błędzie rozpoczęcia transakcji zamyka połączenie. CommitConnection i RollbackConnection wykonują operacje transakcyjne; CleanupConnection zamyka połączenie. Nie dowodzi to konkretnej konfiguracji produkcji ani fizycznego zamknięcia TCP przy poolingu.

## Check-in
DoCheckin -> ClusterCheckIn -> FindFailedInstances -> Delegate.SelectSchedulerStateRecords(conn, null) -> SqlSelectSchedulerStates (StdAdoConstants 324–325). Dla prefiksu QRTZ_ SQL ma postać SELECT * FROM QRTZ_SCHEDULER_STATE, bez filtra SCHED_NAME. Dla instanceName != null delegate wybiera odrębne zapytanie. Następnie ClusterCheckIn aktualizuje własny LAST_CHECKIN_TIME, a jeżeli brak wiersza, wstawia stan. DoCheckin przy kolejnych iteracjach wykonuje check-in przed blokadą STATE_ACCESS i zatwierdza transakcję; przy pierwszej iteracji lub wykryciu awarii uzyskuje blokadę stanu, a przy potrzebie recovery także TRIGGER_ACCESS. finally zwalnia blokady i czyści połączenie. To nie oznacza, że każdy SELECT jest wykonywany pod blokadą STATE_ACCESS.

Domyślny ClusterCheckinInterval w konstruktorze 7500 ms, DbRetryInterval 15 s. CalcFailedIfAfter używa timestampu rekordu + max(interwał rekordu, czas od lokalnego lastCheckin) + 7500 ms. Nie utożsamiać progu diagnostycznego 30 s z decyzją recovery. W pętlach obsługi błędów występuje DbRetryInterval; nie jest to dowód retry każdego Open ani burzy retry w produkcji.

## Znaczenie
Tekst zapytania jest zgodny z obserwowanym wzorcem, ale nie identyfikuje jednoznacznie klienta ani przyczyny. Hipotezy: normalny check-in, blokada odczytu/aktualizacji, problem otwarcia połączenia, recovery. Rozstrzygnięcie przez XE, Application Name, blocking chain, czasy Open/Execute, stan instancji i niezależną sondę.

## Następny test
Offline: odczytać osadzony zasób z dokładnej lokalnej Quartz.dll i wykonać new DbProvider("SqlServer-20", syntetyczny connection string), CreateConnection bez Open. Zarejestrować typ i assembly, wyjątek wraz z InnerException. Dopiero po wyniku rozważyć dodatkowy pakiet System.Data.SqlClient; nie zamieniać na Microsoft.Data.SqlClient. Następnie C08.2 na dedykowanym SQL lab z preflight. Historyczny schemat C08.3 nadal niezweryfikowany.
