using System;
using System.Collections.Specialized;
using System.Data.SqlClient;
using Quartz;
using Quartz.Impl;
using Quartz.Impl.AdoJobStore;

internal static class LegacyAdoInit
{
    internal static int Run(bool register = false, bool execute = false, bool verify = false, bool cleanup = false)
    {
        var password = Environment.GetEnvironmentVariable("QUARTZ22_LEGACY_PASSWORD");
        if (string.IsNullOrEmpty(password))
        {
            Console.Error.WriteLine("Missing QUARTZ22_LEGACY_PASSWORD");
            return 64;
        }
        IScheduler scheduler = null;
        var exitCode = 1;
        string stage = "configuration";
        try
        {
            var builder = new SqlConnectionStringBuilder
            {
                DataSource = "tcp:127.0.0.1,15440",
                InitialCatalog = "Quartz22LegacyLab",
                UserID = "quartz22_legacy",
                Password = password,
                Pooling = false,
                ConnectTimeout = 5,
                ConnectRetryCount = 0,
                Encrypt = true,
                TrustServerCertificate = true,
                PersistSecurityInfo = false,
                ApplicationName = cleanup ? "Quartz22LegacyAdoCleanup" : verify ? "Quartz22LegacyAdoVerify" : execute ? "Quartz22LegacyAdoExecute" : register ? "Quartz22LegacyAdoRegister" : "Quartz22LegacyAdoInit"
            };
            var properties = new NameValueCollection
            {
                ["quartz.scheduler.instanceName"] = "Quartz22LegacyReference",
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
            stage = "Direct provider control";
            var provider = new Quartz.Impl.AdoJobStore.Common.DbProvider("SqlServer-20", builder.ConnectionString);
            using (var connection = provider.CreateConnection())
            {
                connection.Open();
                if (connection.Database != "Quartz22LegacyLab")
                    throw new InvalidOperationException("Unexpected database");
                using (var command = provider.CreateCommand())
                {
                    command.Connection = connection;
                    command.CommandTimeout = 30;
                    command.CommandText = "SELECT CAST(1 AS int)";
                    if (!object.Equals(command.ExecuteScalar(), 1))
                        throw new InvalidOperationException("Unexpected scalar result");
                }
                Console.WriteLine("PASS: Direct provider Open and SELECT 1");
                Console.WriteLine("Connection type: " + connection.GetType().AssemblyQualifiedName);
                connection.Close();
            }
            stage = "Factory";
            Console.WriteLine("STEP: Factory (JobStoreTX, SQL Server, non-clustered)");
            var factory = new StdSchedulerFactory(properties);
            stage = "GetScheduler";
            Console.WriteLine("STEP: GetScheduler");
            scheduler = factory.GetScheduler();
            if (scheduler.GetMetaData().JobStoreType != typeof(JobStoreTX))
                throw new InvalidOperationException("Unexpected JobStore type");
            Console.WriteLine("PASS: JobStoreTX initialized");
            if (verify || cleanup)
            {
                stage = "Verify retained durable job";
                var jobKey = new JobKey("PersistentTestJob", "LegacyLab");
                var job = scheduler.GetJobDetail(jobKey);
                if (job == null || !job.Durable || job.JobType != typeof(LegacyTestJob)
                    || scheduler.GetTriggersOfJob(jobKey).Count != 0 || scheduler.IsStarted
                    || LegacyTestJob.ExecutionCount != 0)
                    throw new InvalidOperationException("Unexpected retained job state");
                Console.WriteLine("PASS: Retained durable job loaded in new process");
                Console.WriteLine("PASS: No triggers; scheduler not started");
                if (cleanup)
                {
                    stage = "Delete dedicated test job";
                    if (!scheduler.DeleteJob(jobKey) || scheduler.CheckExists(jobKey))
                        throw new InvalidOperationException("Dedicated job cleanup failed");
                    Console.WriteLine("PASS: Dedicated test job deleted");
                }
            }
            else if (register)
            {
                stage = "Persistent registration";
                if (scheduler.IsStarted)
                    throw new InvalidOperationException("Scheduler unexpectedly started");
                var jobKey = new JobKey("PersistentTestJob", "LegacyLab");
                var triggerKey = new TriggerKey("PersistentTestTrigger", "LegacyLab");
                if (scheduler.CheckExists(jobKey) || scheduler.CheckExists(triggerKey))
                    throw new InvalidOperationException("Existing test identity; inspect before retry");
                var job = JobBuilder.Create<LegacyTestJob>()
                    .WithIdentity(jobKey).StoreDurably().Build();
                // Odległy termin zapobiega przypadkowemu wykonaniu przy kolejnym starcie.
                var trigger = TriggerBuilder.Create()
                    .WithIdentity(triggerKey)
                    .ForJob(jobKey)
                    .StartAt(DateTimeOffset.UtcNow.AddDays(7))
                    .Build();
                var firstFire = scheduler.ScheduleJob(job, trigger);
                if (!scheduler.CheckExists(jobKey) || !scheduler.CheckExists(triggerKey)
                    || scheduler.IsStarted || LegacyTestJob.ExecutionCount != 0)
                    throw new InvalidOperationException("Registration validation failed");
                Console.WriteLine("PASS: Persistent job and trigger registered");
                Console.WriteLine("First fire UTC: " + firstFire.UtcDateTime.ToString("O"));
                Console.WriteLine("PASS: Scheduler not started; execution count=0");
            }
            else
            {
                if (execute)
                {
                    stage = "Read persisted registration";
                    var jobKey = new JobKey("PersistentTestJob", "LegacyLab");
                    var triggerKey = new TriggerKey("PersistentTestTrigger", "LegacyLab");
                    var existingJob = scheduler.GetJobDetail(jobKey);
                    var existingTrigger = scheduler.GetTrigger(triggerKey);
                    if (existingJob == null || !existingJob.Durable ||
                        existingJob.JobType != typeof(LegacyTestJob) ||
                        existingTrigger == null || !existingTrigger.JobKey.Equals(jobKey) ||
                        scheduler.IsStarted || LegacyTestJob.ExecutionCount != 0)
                        throw new InvalidOperationException("Expected persisted registration not found");
                    Console.WriteLine("PASS: Existing durable job and trigger loaded");
                    stage = "Reschedule existing trigger";
                    var replacement = TriggerBuilder.Create()
                        .WithIdentity(triggerKey).ForJob(jobKey).StartNow().Build();
                    var next = scheduler.RescheduleJob(triggerKey, replacement);
                    if (!next.HasValue)
                        throw new InvalidOperationException("Existing trigger disappeared");
                    Console.WriteLine("PASS: Existing trigger rescheduled");
                    Console.WriteLine("First fire UTC: " + next.Value.UtcDateTime.ToString("O"));
                }
                stage = "Start";
                Console.WriteLine("STEP: Start");
                scheduler.Start();
                if (!scheduler.GetMetaData().Started)
                    throw new InvalidOperationException("Scheduler not started");
                Console.WriteLine("PASS: Scheduler started");
                if (execute)
                {
                    stage = "Wait for persistent execution";
                    if (!LegacyTestJob.Completed.Wait(TimeSpan.FromSeconds(15)))
                        throw new TimeoutException("Persistent job execution timeout");
                    Console.WriteLine("PASS: Persistent job executed");
                }
            }
            exitCode = 0;
        }
        catch (Exception ex)
        {
            Report(stage, ex);
        }
        finally
        {
            if (scheduler != null)
            {
                try
                {
                    Console.WriteLine("STEP: Shutdown");
                    scheduler.Shutdown(true);
                    if (!scheduler.GetMetaData().Shutdown)
                        throw new InvalidOperationException("Scheduler not stopped");
                    Console.WriteLine("PASS: Scheduler stopped");
                    if ((register || verify || cleanup) && LegacyTestJob.ExecutionCount != 0)
                        throw new InvalidOperationException("Unexpected execution");
                    if (execute && exitCode == 0)
                    {
                        if (LegacyTestJob.ExecutionCount != 1)
                        {
                            Console.Error.WriteLine("FAIL: Expected exactly one observed execution");
                            exitCode = 1;
                        }
                        else
                            Console.WriteLine("PASS: Execution count=1");
                    }
                }
                catch (Exception ex)
                {
                    Report("Shutdown", ex);
                    exitCode = exitCode == 0 ? 2 : 3;
                }
            }
        }
        Console.WriteLine($"RESULT: ExitCode={exitCode}");
        return exitCode;
    }

    private static void Report(string stage, Exception ex)
    {
        Console.Error.WriteLine($"FAIL: {stage}");
        for (Exception e = ex; e != null; e = e.InnerException)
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
