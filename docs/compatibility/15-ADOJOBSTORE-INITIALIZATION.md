# C08.3d i C08.4 — Pierwsza inicjalizacja AdoJobStore

Wyniki właściciela: 44/44 efektywne DML, sześć kontroli szerokich praw = 0; GRANT PASS. Nie przekazano exit code sqlcmd, ale wyniki kontroli są zgodne. C08.3d PASS dla tych kontroli.

## C08.4
Konfiguracja oparta na źródłach tagu v2.2: JobStoreSupport.cs (blob 1b854e7bb3208bda5f090f7373507189abec1141), StdSchedulerFactory.cs (0a95359b19dbfef7b2bcc884e44c7d265538e086), SqlServerDelegate.cs i SchedulerMetaData.cs. JobStoreSupport.Initialize wybiera StdRowLockSemaphore przy UseDBLocks=true i SQL Server lock SQL z UPDLOCK,ROWLOCK. SchedulerStarted w trybie nonclustered wykonuje RecoverJobs i inicjalizuje misfire handler. GetScheduler i Start to osobne bramki. Ustawiamy useDBLocks=true celowo mimo braku clusteringu, useProperties=true, bez podmiany domyślnego serializera i bez jobów. Nie gwarantuje to braku problemów z serializacją. Nie seedujemy ręcznie locków. Oddzielna nazwa Quartz22AdoInitLab; wyłącznie dedykowany lab, bez równoległych schedulerów.

Watchdog 60 s obejmuje tylko nowy proces dotnet. Exit 0: init/start/shutdown PASS; 1: init/start FAIL; 2: init/start PASS, shutdown FAIL; 3: oba FAIL; 64: brak hasła; 124: ABORTED. Znany błąd RemotingException przy shutdown może wystąpić ponownie. Wymuszone zakończenie procesu nie jest graceful shutdown; przed następnym testem sprawdzić stan tabel i brak aktywnej sesji probe. Nie wypisujemy pełnego connection string ani exception.Message. Domyślne logowanie biblioteki pozostaje niezmienione; przed udostępnieniem logu sprawdzić brak sekretów.

Po teście odczytać QRTZ_LOCKS, QRTZ_SCHEDULER_STATE, liczby jobów i triggerów. Brak wierszy scheduler state jest spodziewany w trybie nonclustered. Nie zakładamy liczby locków. Brak kompilacji i testu nowego kodu przez autora. C08.5 pozostaje zablokowany do oceny wyników C08.4.
