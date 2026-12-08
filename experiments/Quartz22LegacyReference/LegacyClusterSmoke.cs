using System;
using System.Collections.Generic;
using System.Collections.Specialized;
using System.Data.SqlClient;
using System.Threading;
using Quartz;
using Quartz.Impl;
using Quartz.Impl.AdoJobStore;

internal static class LegacyClusterSmoke
{
    private const string Name = "Quartz22LegacyCluster";
    private static SqlConnectionStringBuilder Builder(string app)
    {
        var password = Environment.GetEnvironmentVariable("QUARTZ22_LEGACY_PASSWORD");
        if (string.IsNullOrEmpty(password)) throw new InvalidOperationException("Missing lab password");
        return new SqlConnectionStringBuilder {
            DataSource = "tcp:127.0.0.1,15440", InitialCatalog = "Quartz22LegacyLab",
            UserID = "quartz22_legacy", Password = password, Pooling = false,
            ConnectTimeout = 5, ConnectRetryCount = 0, Encrypt = true,
            TrustServerCertificate = true, PersistSecurityInfo = false, ApplicationName = app
        };
    }

    internal static int RunNode(string id, bool jobs = false, bool recovery = false, bool runningRecovery = false)
    {
        if (id != "NODE01" && id != "NODE02" && id != "NODE03") return 64;
        IScheduler scheduler = null;
        int code = 1;
        try {
            var builder = Builder("Quartz22Cluster-" + id);
            var props = new NameValueCollection {
                ["quartz.scheduler.instanceName"] = Name,
                ["quartz.scheduler.instanceId"] = id,
                ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
                ["quartz.threadPool.threadCount"] = "3",
                ["quartz.threadPool.threadPriority"] = "Normal",
                ["quartz.jobStore.type"] = "Quartz.Impl.AdoJobStore.JobStoreTX, Quartz",
                ["quartz.jobStore.driverDelegateType"] = "Quartz.Impl.AdoJobStore.SqlServerDelegate, Quartz",
                ["quartz.jobStore.tablePrefix"] = "dbo.QRTZ_",
                ["quartz.jobStore.dataSource"] = "cluster",
                ["quartz.jobStore.clustered"] = "true",
                ["quartz.jobStore.useDBLocks"] = "true",
                ["quartz.jobStore.useProperties"] = "true",
                ["quartz.dataSource.cluster.provider"] = "SqlServer-20",
                ["quartz.dataSource.cluster.connectionString"] = builder.ConnectionString
            };
            scheduler = new StdSchedulerFactory(props).GetScheduler();
            var meta = scheduler.GetMetaData();
            if (meta.JobStoreType != typeof(JobStoreTX) || !meta.JobStoreClustered ||
                meta.SchedulerInstanceId != id || meta.SchedulerName != Name)
                throw new InvalidOperationException("Unexpected scheduler metadata");
            scheduler.Start();
            if (!scheduler.IsStarted) throw new InvalidOperationException("Start failed");
            Console.WriteLine(id + " START " + DateTime.UtcNow.ToString("O"));
            if (runningRecovery && id == "NODE03") {
                var job = JobBuilder.Create<LegacyRecoverableJob>()
                    .WithIdentity("RecoveryJob", "RecoveryLab").StoreDurably().RequestRecovery(true).Build();
                var trigger = TriggerBuilder.Create().WithIdentity("RecoveryTrigger", "RecoveryLab")
                    .ForJob(job.Key).StartNow().Build();
                if (scheduler.CheckExists(job.Key) || scheduler.CheckExists(trigger.Key))
                    throw new InvalidOperationException("Recovery identity already exists");
                scheduler.ScheduleJob(job, trigger);
            }
            Thread.Sleep(TimeSpan.FromSeconds(runningRecovery ? 100 : recovery ? 75 : jobs ? 60 : 40));
            code = 0;
        } catch (Exception e) { Report(e); }
        finally {
            if (scheduler != null) {
                try {
                    scheduler.Shutdown(true);
                    if (!scheduler.GetMetaData().Shutdown) throw new InvalidOperationException("Shutdown failed");
                    Console.WriteLine(id + " SHUTDOWN " + DateTime.UtcNow.ToString("O"));
                } catch (Exception e) { Report(e); code = code == 0 ? 2 : 3; }
            }
        }
        return code;
    }

    internal static int RegisterJobs()
    {
        IScheduler scheduler = null;
        int code = 1;
        try {
            var builder = Builder("Quartz22ClusterRegistrar");
            var props = new NameValueCollection {
                ["quartz.scheduler.instanceName"] = Name,
                ["quartz.scheduler.instanceId"] = "REGISTRAR",
                ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
                ["quartz.threadPool.threadCount"] = "3",
                ["quartz.threadPool.threadPriority"] = "Normal",
                ["quartz.jobStore.type"] = "Quartz.Impl.AdoJobStore.JobStoreTX, Quartz",
                ["quartz.jobStore.driverDelegateType"] = "Quartz.Impl.AdoJobStore.SqlServerDelegate, Quartz",
                ["quartz.jobStore.tablePrefix"] = "dbo.QRTZ_",
                ["quartz.jobStore.dataSource"] = "cluster",
                ["quartz.jobStore.clustered"] = "true",
                ["quartz.jobStore.useDBLocks"] = "true",
                ["quartz.jobStore.useProperties"] = "true",
                ["quartz.dataSource.cluster.provider"] = "SqlServer-20",
                ["quartz.dataSource.cluster.connectionString"] = builder.ConnectionString
            };
            scheduler = new StdSchedulerFactory(props).GetScheduler();
            if (scheduler.IsStarted || !scheduler.GetMetaData().JobStoreClustered)
                throw new InvalidOperationException("Unexpected registrar state");
            var due = DateTimeOffset.UtcNow.AddSeconds(25);
            for (int i = 1; i <= 18; i++) {
                string key = "Job" + i.ToString("D2");
                var job = JobBuilder.Create<LegacyClusterJob>().WithIdentity(key, "ClusterJobs").Build();
                var trigger = TriggerBuilder.Create().WithIdentity("Trigger" + i.ToString("D2"), "ClusterJobs")
                    .ForJob(job.Key).StartAt(due).Build();
                if (scheduler.CheckExists(job.Key) || scheduler.CheckExists(trigger.Key))
                    throw new InvalidOperationException("Existing job or trigger; inspect before retry");
                scheduler.ScheduleJob(job, trigger);
            }
            if (due <= DateTimeOffset.UtcNow.AddSeconds(10))
                throw new InvalidOperationException("Insufficient time before scheduled fire");
            Console.WriteLine("PASS: 18 jobs registered; due UTC=" + due.UtcDateTime.ToString("O"));
            code = 0;
        } catch (Exception e) { Report(e); }
        finally {
            if (scheduler != null) {
                try { scheduler.Shutdown(true); }
                catch (Exception e) { Report(e); code = code == 0 ? 2 : 3; }
            }
        }
        return code;
    }

    internal static int CleanupRecoveryJob()
    {
        IScheduler scheduler = null;
        int code = 1;
        try {
            using (var cn = new SqlConnection(Builder("Quartz22RecoveryCleanupGuard").ConnectionString)) {
                cn.Open();
                using (var cmd = cn.CreateCommand()) {
                    cmd.CommandTimeout = 5;
                    cmd.CommandText = @"SELECT CASE WHEN DB_NAME()=N'Quartz22LegacyLab'
                        AND CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128))=N'16.0.4265.3'
                        AND (SELECT COUNT(*) FROM dbo.QRTZ_JOB_DETAILS)=1
                        AND EXISTS(SELECT 1 FROM dbo.QRTZ_JOB_DETAILS WHERE SCHED_NAME=N'Quartz22LegacyCluster'
                            AND JOB_NAME=N'RecoveryJob' AND JOB_GROUP=N'RecoveryLab'
                            AND JOB_CLASS_NAME=N'LegacyRecoverableJob, Quartz22LegacyReference'
                            AND IS_DURABLE=1 AND REQUESTS_RECOVERY=1)
                        AND NOT EXISTS(SELECT 1 FROM dbo.QRTZ_TRIGGERS)
                        AND NOT EXISTS(SELECT 1 FROM dbo.QRTZ_SIMPLE_TRIGGERS)
                        AND NOT EXISTS(SELECT 1 FROM dbo.QRTZ_FIRED_TRIGGERS)
                        AND (SELECT COUNT(*) FROM dbo.QRTZ_SCHEDULER_STATE)=2
                        AND NOT EXISTS(SELECT 1 FROM dbo.QRTZ_SCHEDULER_STATE WHERE SCHED_NAME<>N'Quartz22LegacyCluster'
                            OR INSTANCE_NAME NOT IN(N'NODE01',N'NODE02') OR CHECKIN_INTERVAL<>7500)
                        THEN 1 ELSE 0 END";
                    if ((int)cmd.ExecuteScalar() != 1)
                        throw new InvalidOperationException("Unexpected lab state; refusing cleanup");
                }
            }
            Console.WriteLine("PASS: Scoped recovery cleanup guard");
            var builder = Builder("Quartz22RecoveryCleanup");
            var props = new NameValueCollection {
                ["quartz.scheduler.instanceName"] = Name,
                ["quartz.scheduler.instanceId"] = "CLEANUP",
                ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
                ["quartz.threadPool.threadCount"] = "3",
                ["quartz.threadPool.threadPriority"] = "Normal",
                ["quartz.jobStore.type"] = "Quartz.Impl.AdoJobStore.JobStoreTX, Quartz",
                ["quartz.jobStore.driverDelegateType"] = "Quartz.Impl.AdoJobStore.SqlServerDelegate, Quartz",
                ["quartz.jobStore.tablePrefix"] = "dbo.QRTZ_",
                ["quartz.jobStore.dataSource"] = "cluster",
                ["quartz.jobStore.clustered"] = "true",
                ["quartz.jobStore.useDBLocks"] = "true",
                ["quartz.jobStore.useProperties"] = "true",
                ["quartz.dataSource.cluster.provider"] = "SqlServer-20",
                ["quartz.dataSource.cluster.connectionString"] = builder.ConnectionString
            };
            scheduler = new StdSchedulerFactory(props).GetScheduler();

            var meta = scheduler.GetMetaData();
            if (scheduler.IsStarted || !meta.JobStoreClustered || meta.JobStoreType != typeof(JobStoreTX)
                || meta.SchedulerName != Name || meta.SchedulerInstanceId != "CLEANUP")
                throw new InvalidOperationException("Unexpected cleanup scheduler");
            var key = new JobKey("RecoveryJob", "RecoveryLab");
            var job = scheduler.GetJobDetail(key);
            if (job == null || !job.Durable || !job.RequestsRecovery || job.JobType != typeof(LegacyRecoverableJob)
                || scheduler.GetTriggersOfJob(key).Count != 0)
                throw new InvalidOperationException("Unexpected job; refusing cleanup");
            if (!scheduler.DeleteJob(key) || scheduler.CheckExists(key))
                throw new InvalidOperationException("Scoped DeleteJob failed");
            Console.WriteLine("PASS: RecoveryJob deleted via Quartz API; scheduler not started");
            code = 0;
        } catch (Exception e) { Report(e); }
        finally {
            if (scheduler != null) {
                try {
                    scheduler.Shutdown(true);
                    if (!scheduler.GetMetaData().Shutdown) throw new InvalidOperationException("Shutdown failed");
                    Console.WriteLine("PASS: Cleanup scheduler stopped");
                } catch (Exception e) { Report(e); code = code == 0 ? 2 : 3; }
            }
        }
        return code;
    }

    internal static int Observe(bool preflight, bool retained = false)
    {
        try {
            Dictionary<string,long> first = null;
            var until = DateTime.UtcNow.AddSeconds(25);
            do {
                var rows = new Dictionary<string,long>();
                using (var cn = new SqlConnection(Builder("Quartz22ClusterObserver").ConnectionString)) {
                    cn.Open();
                    using (var cmd = cn.CreateCommand()) {
                        cmd.CommandTimeout = 5;
                        if (preflight) {
                            cmd.CommandText = retained
                                ? "SELECT (SELECT COUNT(*) FROM dbo.QRTZ_SCHEDULER_STATE WHERE SCHED_NAME<>N'Quartz22LegacyCluster' OR INSTANCE_NAME NOT IN (N'NODE01',N'NODE02',N'NODE03') OR CHECKIN_INTERVAL<>7500)+(SELECT COUNT(*) FROM dbo.QRTZ_JOB_DETAILS)+(SELECT COUNT(*) FROM dbo.QRTZ_TRIGGERS)+(SELECT COUNT(*) FROM dbo.QRTZ_FIRED_TRIGGERS)"
                                : "SELECT (SELECT COUNT(*) FROM dbo.QRTZ_SCHEDULER_STATE)+(SELECT COUNT(*) FROM dbo.QRTZ_JOB_DETAILS)+(SELECT COUNT(*) FROM dbo.QRTZ_TRIGGERS)+(SELECT COUNT(*) FROM dbo.QRTZ_FIRED_TRIGGERS)";
                            if ((int)cmd.ExecuteScalar() != 0) throw new InvalidOperationException("Lab is not empty; inspect before retry");
                            Console.WriteLine(retained ? "PASS: No jobs or unexpected state identities" : "PASS: Empty preflight state");
                            return 0;
                        }
                        cmd.CommandText = "SELECT SCHED_NAME, INSTANCE_NAME, LAST_CHECKIN_TIME, CHECKIN_INTERVAL FROM dbo.QRTZ_SCHEDULER_STATE ORDER BY INSTANCE_NAME";
                        using (var reader = cmd.ExecuteReader()) {
                            while (reader.Read()) {
                                var name = reader.GetString(0); var id = reader.GetString(1);
                                var ticks = reader.GetInt64(2); var interval = reader.GetInt64(3);
                                Console.WriteLine(DateTime.UtcNow.ToString("O") + " " + name + " " + id +
                                    " lastCheckin=" + new DateTime(ticks, DateTimeKind.Utc).ToString("O") + " intervalMs=" + interval);
                                if (name != Name || (id != "NODE01" && id != "NODE02" && id != "NODE03"))
                                    throw new InvalidOperationException("Unexpected scheduler identity");
                                if (interval != 7500) throw new InvalidOperationException("Unexpected check-in interval");
                                rows.Add(id, ticks);
                            }
                        }
                    }
                }
                if (rows.Count == 3) {
                    if (first == null) first = rows;
                    else if (rows["NODE01"] > first["NODE01"] && rows["NODE02"] > first["NODE02"] && rows["NODE03"] > first["NODE03"]) {
                        Console.WriteLine("PASS: Three distinct nodes and advancing check-ins");
                        return 0;
                    }
                }
                Thread.Sleep(1000);
            } while (DateTime.UtcNow < until);
            Console.Error.WriteLine("FAIL: Check-in observation deadline");
            return 1;
        } catch (Exception e) { Report(e); return 1; }
    }

    internal static int ObserveRecovery()
    {
        try {
            var until = DateTime.UtcNow.AddSeconds(35);
            Dictionary<string,long> first = null;
            do {
                var rows = new Dictionary<string,long>();
                using (var cn = new SqlConnection(Builder("Quartz22ClusterRecoveryObserver").ConnectionString)) {
                    cn.Open();
                    using (var cmd = cn.CreateCommand()) {
                        cmd.CommandTimeout = 5;
                        cmd.CommandText = "SELECT SCHED_NAME, INSTANCE_NAME, LAST_CHECKIN_TIME, CHECKIN_INTERVAL FROM dbo.QRTZ_SCHEDULER_STATE";
                        using (var rd = cmd.ExecuteReader()) {
                            while (rd.Read()) {
                                var id = rd.GetString(1);
                                if (rd.GetString(0) != Name || (id != "NODE01" && id != "NODE02" && id != "NODE03") || rd.GetInt64(3) != 7500)
                                    throw new InvalidOperationException("Unexpected state");
                                rows.Add(id, rd.GetInt64(2));
                                Console.WriteLine(DateTime.UtcNow.ToString("O") + " " + id + " " + new DateTime(rd.GetInt64(2), DateTimeKind.Utc).ToString("O"));
                            }
                        }
                    }
                }
                if (rows.ContainsKey("NODE01") && rows.ContainsKey("NODE02")) {
                    if (first == null) first = rows;
                    else if (!rows.ContainsKey("NODE03") && rows["NODE01"] > first["NODE01"] && rows["NODE02"] > first["NODE02"]) {
                        Console.WriteLine("PASS: NODE03 state removed and surviving check-ins advanced");
                        return 0;
                    }
                }
                Thread.Sleep(1000);
            } while (DateTime.UtcNow < until);
            Console.Error.WriteLine("FAIL: Recovery observation deadline");
            return 1;
        } catch (Exception e) { Report(e); return 1; }
    }

    internal static int ObserveRunningJob()
    {
        try {
            var until = DateTime.UtcNow.AddSeconds(20);
            do {
                using (var cn = new SqlConnection(Builder("Quartz22ClusterRecoveryObserver").ConnectionString)) {
                    cn.Open();
                    using (var cmd = cn.CreateCommand()) {
                        cmd.CommandTimeout = 5;
                        cmd.CommandText = "SELECT COUNT(*) FROM dbo.QRTZ_FIRED_TRIGGERS WHERE SCHED_NAME=N'Quartz22LegacyCluster' AND INSTANCE_NAME=N'NODE03' AND JOB_NAME=N'RecoveryJob' AND JOB_GROUP=N'RecoveryLab' AND STATE=N'EXECUTING' AND REQUESTS_RECOVERY=1";
                        if ((int)cmd.ExecuteScalar() == 1) {
                            Console.WriteLine("PASS: NODE03 executing recoverable job " + DateTime.UtcNow.ToString("O"));
                            return 0;
                        }
                    }
                }
                Thread.Sleep(500);
            } while (DateTime.UtcNow < until);
            return 1;
        } catch (Exception e) { Report(e); return 1; }
    }

    private static void Report(Exception e)
    {
        for (; e != null; e = e.InnerException) {
            Console.Error.WriteLine(e.GetType().FullName + " HResult=" + e.HResult.ToString("X8"));
            Console.Error.WriteLine(e.StackTrace);
            var sql = e as SqlException;
            if (sql != null) Console.Error.WriteLine("SQL Number=" + sql.Number + " State=" + sql.State);
        }
    }
}

public class LegacyClusterJob : IJob
{
    public void Execute(IJobExecutionContext context)
    {
        string node = context.Scheduler.SchedulerInstanceId;
        string job = context.JobDetail.Key.Name;
        Console.WriteLine("CLUSTER_JOB_BEGIN|" + node + "|" + job + "|" + context.FireInstanceId);
        Thread.Sleep(1500);
        Console.WriteLine("CLUSTER_JOB_END|" + node + "|" + job + "|" + context.FireInstanceId);
    }
}

public class LegacyRecoverableJob : IJob
{
    public void Execute(IJobExecutionContext context)
    {
        string node = context.Scheduler.SchedulerInstanceId;
        string mode = context.Recovering ? "RECOVERED" : "ORIGINAL";
        Console.WriteLine("RECOVERY_BEGIN|" + node + "|" + mode + "|" + context.FireInstanceId + "|" + DateTime.UtcNow.ToString("O"));
        if (context.Recovering)
            Console.WriteLine("RECOVERY_ORIGINAL_TRIGGER|" + context.RecoveringTriggerKey.Name + "|" + context.RecoveringTriggerKey.Group);
        Thread.Sleep(context.Recovering ? 1000 : 180000);
        Console.WriteLine("RECOVERY_END|" + node + "|" + mode + "|" + context.FireInstanceId + "|" + DateTime.UtcNow.ToString("O"));
    }
}
