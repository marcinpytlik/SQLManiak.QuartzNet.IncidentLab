using System;
using System.Collections.Specialized;
using System.Threading;
using Quartz;
using Quartz.Impl;

internal static class Program
{
    private static int Main(string[] args)
    {
        if (args.Length == 1 && args[0] == "cluster-cleanup-recovery-job")
            return LegacyClusterSmoke.CleanupRecoveryJob();
        if (args.Length == 2 && args[0] == "cluster-running-recovery-node")
            return LegacyClusterSmoke.RunNode(args[1], runningRecovery: true);
        if (args.Length == 1 && args[0] == "cluster-observe-running-job")
            return LegacyClusterSmoke.ObserveRunningJob();
        if (args.Length == 2 && args[0] == "cluster-recovery-node")
            return LegacyClusterSmoke.RunNode(args[1], recovery: true);
        if (args.Length == 1 && args[0] == "cluster-observe-recovery")
            return LegacyClusterSmoke.ObserveRecovery();
        if (args.Length == 2 && args[0] == "cluster-job-node")
            return LegacyClusterSmoke.RunNode(args[1], jobs: true);
        if (args.Length == 1 && args[0] == "cluster-register-jobs")
            return LegacyClusterSmoke.RegisterJobs();
        if (args.Length == 1 && args[0] == "cluster-retained-preflight")
            return LegacyClusterSmoke.Observe(true, retained: true);
        if (args.Length == 2 && args[0] == "cluster-node")
            return LegacyClusterSmoke.RunNode(args[1]);
        if (args.Length == 1 && args[0] == "cluster-preflight")
            return LegacyClusterSmoke.Observe(true);
        if (args.Length == 1 && args[0] == "cluster-observe")
            return LegacyClusterSmoke.Observe(false);
        if (args.Length == 1 && args[0] == "ado-verify")
            return LegacyAdoInit.Run(verify: true);
        if (args.Length == 1 && args[0] == "ado-cleanup")
            return LegacyAdoInit.Run(cleanup: true);
        if (args.Length == 1 && args[0] == "ado-execute")
            return LegacyAdoInit.Run(execute: true);
        if (args.Length == 1 && args[0] == "ado-register")
            return LegacyAdoInit.Run(register: true);
        if (args.Length == 1 && args[0] == "ado-init")
            return LegacyAdoInit.Run();
        if (args.Length != 1 || (args[0] != "start-stop" && args[0] != "ram-job"))
        {
            Console.Error.WriteLine("Usage: start-stop | ram-job | ado-init | ado-register | ado-execute | ado-verify | ado-cleanup");
            return 64;
        }

        Console.WriteLine("CLR: " + Environment.Version);
        Console.WriteLine("64-bit process: " + Environment.Is64BitProcess);
        Console.WriteLine("Quartz: " + typeof(IScheduler).Assembly.FullName);
        Console.WriteLine("HttpContext: " + typeof(System.Web.HttpContext).Assembly.FullName);
        Console.WriteLine("RemotingException: " + typeof(System.Runtime.Remoting.RemotingException).Assembly.FullName);
        IScheduler scheduler = null;
        int code = 1;
        try
        {
            var properties = new NameValueCollection
            {
                ["quartz.scheduler.instanceName"] = "Quartz22LegacyReference",
                ["quartz.scheduler.instanceId"] = "NON_CLUSTERED",
                ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
                ["quartz.threadPool.threadCount"] = "3",
                ["quartz.threadPool.threadPriority"] = "Normal",
                ["quartz.jobStore.type"] = "Quartz.Simpl.RAMJobStore, Quartz"
            };
            Console.WriteLine("STEP: Factory");
            var factory = new StdSchedulerFactory(properties);
            Console.WriteLine("STEP: GetScheduler");
            scheduler = factory.GetScheduler();
            if (scheduler.GetMetaData().JobStoreType != typeof(Quartz.Simpl.RAMJobStore))
                throw new InvalidOperationException("Unexpected JobStore");
            Console.WriteLine("PASS: RAMJobStore initialized");
            scheduler.Start();
            if (!scheduler.GetMetaData().Started)
                throw new InvalidOperationException("Scheduler not started");
            Console.WriteLine("PASS: Scheduler started");
            if (args[0] == "ram-job")
            {
                var job = JobBuilder.Create<LegacyTestJob>()
                    .WithIdentity("TestJob", "Compatibility").Build();
                var trigger = TriggerBuilder.Create()
                    .WithIdentity("TestTrigger", "Compatibility").StartNow().Build();
                scheduler.ScheduleJob(job, trigger);
                Console.WriteLine("PASS: Job scheduled");
                if (!LegacyTestJob.Completed.Wait(TimeSpan.FromSeconds(15)))
                    throw new TimeoutException("Job execution timeout");
                Console.WriteLine("PASS: Job executed");
            }
            code = 0;
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine(ex);
        }
        finally
        {
            if (scheduler != null)
            {
                try
                {
                    scheduler.Shutdown(true);
                    if (!scheduler.GetMetaData().Shutdown)
                        throw new InvalidOperationException("Scheduler not stopped");
                    Console.WriteLine("PASS: Scheduler stopped");
                    if (args[0] == "ram-job" && code == 0)
                    {
                        if (LegacyTestJob.ExecutionCount != 1)
                        {
                            Console.Error.WriteLine("FAIL: Expected exactly one observed execution");
                            code = 1;
                        }
                        else
                            Console.WriteLine("PASS: Execution count=1");
                    }
                }
                catch (Exception ex)
                {
                    Console.Error.WriteLine(ex);
                    code = code == 0 ? 2 : 3;
                }
            }
        }
        Console.WriteLine("RESULT: ExitCode=" + code);
        return code;
    }
}

public class LegacyTestJob : IJob
{
    public static readonly ManualResetEventSlim Completed = new ManualResetEventSlim(false);
    private static int executionCount;
    public static int ExecutionCount { get { return Volatile.Read(ref executionCount); } }

    public void Execute(IJobExecutionContext context)
    {
        Interlocked.Increment(ref executionCount);
        Console.WriteLine("JOB EXECUTED: " + DateTime.UtcNow.ToString("O"));
        Console.WriteLine("Thread ID: " + Environment.CurrentManagedThreadId);
        Completed.Set();
    }
}
