using System.Collections.Specialized;
using System.Data.SqlClient;
using Quartz;
using Quartz.Impl;
using Quartz.Impl.AdoJobStore;

internal static class AdoInitProbe
{
    internal static int Run()
    {
        var password = Environment.GetEnvironmentVariable("QUARTZ22_PROBE_PASSWORD");
        if (string.IsNullOrEmpty(password))
        {
            Console.Error.WriteLine("Missing QUARTZ22_PROBE_PASSWORD");
            return 64;
        }
        IScheduler? scheduler = null;
        var exitCode = 1;
        string stage = "configuration";
        try
        {
            var builder = new SqlConnectionStringBuilder
            {
                DataSource = "tcp:127.0.0.1,15440",
                InitialCatalog = "QuartzCompatibilityLab",
                UserID = "quartz22_probe",
                Password = password,
                Pooling = false,
                ConnectTimeout = 5,
                ConnectRetryCount = 0,
                Encrypt = true,
                TrustServerCertificate = true,
                PersistSecurityInfo = false,
                ApplicationName = "Quartz22AdoInitProbe"
            };
            var properties = new NameValueCollection
            {
                ["quartz.scheduler.instanceName"] = "Quartz22AdoInitLab",
                ["quartz.scheduler.instanceId"] = "NON_CLUSTERED",
                ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
                ["quartz.threadPool.threadCount"] = "3",
                ["quartz.threadPool.threadPriority"] = "Normal",
                ["quartz.jobStore.type"] = "Quartz.Impl.AdoJobStore.JobStoreTX, Quartz",
                ["quartz.jobStore.driverDelegateType"] = "Quartz.Impl.AdoJobStore.SqlServerDelegate, Quartz",
                ["quartz.jobStore.tablePrefix"] = "dbo.QRTZ_",
                ["quartz.jobStore.dataSource"] = "compat",
                ["quartz.jobStore.clustered"] = "false",
                ["quartz.jobStore.useDBLocks"] = "true",
                ["quartz.jobStore.useProperties"] = "true",
                ["quartz.dataSource.compat.provider"] = "SqlServer-20",
                ["quartz.dataSource.compat.connectionString"] = builder.ConnectionString
            };
            stage = "Factory";
            Console.WriteLine("STEP: Factory (JobStoreTX, SQL Server, non-clustered)");
            var factory = new StdSchedulerFactory(properties);
            stage = "GetScheduler";
            Console.WriteLine("STEP: GetScheduler");
            scheduler = factory.GetScheduler();
            if (scheduler.GetMetaData().JobStoreType != typeof(JobStoreTX))
                throw new InvalidOperationException("Unexpected JobStore type");
            Console.WriteLine("PASS: JobStoreTX initialized");
            stage = "Start";
            Console.WriteLine("STEP: Start");
            scheduler.Start();
            if (!scheduler.GetMetaData().Started)
                throw new InvalidOperationException("Scheduler not started");
            Console.WriteLine("PASS: Scheduler started");
            exitCode = 0;
        }
        catch (Exception ex)
        {
            Report(stage, ex);
        }
        finally
        {
            if (scheduler is not null)
            {
                try
                {
                    Console.WriteLine("STEP: Shutdown");
                    scheduler.Shutdown(true);
                    if (!scheduler.GetMetaData().Shutdown)
                        throw new InvalidOperationException("Scheduler not stopped");
                    Console.WriteLine("PASS: Scheduler stopped");
                }
                catch (Exception ex)
                {
                    Report("Shutdown", ex);
                    exitCode = exitCode == 0 ? 2 : 3;
                }
            }
        }
        // Tylko izolowany proces eksperymentalny. Nie oznacza graceful shutdown.
        Console.WriteLine($"RESULT: ExitCode={exitCode}");
        Environment.Exit(exitCode);
        return exitCode;
    }

    private static void Report(string stage, Exception ex)
    {
        Console.Error.WriteLine($"FAIL: {stage}");
        for (Exception? e = ex; e != null; e = e.InnerException)
        {
            Console.Error.WriteLine($"Exception: {e.GetType().FullName}; HResult=0x{e.HResult:X8}");
            // Stack trace bez exception.Message i connection string.
            Console.Error.WriteLine(e.StackTrace);
            if (e is TypeLoadException type)
                Console.Error.WriteLine($"Type: {type.TypeName}");
            if (e is SqlException sql)
                Console.Error.WriteLine($"SQL Number={sql.Number}; State={sql.State}; Class={sql.Class}");
        }
    }
}
