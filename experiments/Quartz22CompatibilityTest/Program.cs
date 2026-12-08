using System.Collections.Specialized;
using Quartz;
using Quartz.Impl;

var mode = args.Length == 0 ? "ram-job" : args[0];
if (args.Length == 1 && mode == "provider-probe")
    return ProviderProbe.Run();
if (args.Length == 1 && mode == "sql-connection-probe")
    return SqlConnectionProbe.Run();
if (args.Length == 1 && mode == "sql-command-probe")
    return SqlConnectionProbe.Run(executeCommand: true);
if (args.Length == 1 && mode == "sql-transaction-probe")
    return SqlConnectionProbe.Run(executeTransaction: true);
if (args.Length == 1 && mode == "ado-init-probe")
    return AdoInitProbe.Run();
if (args.Length > 1 || (mode != "default" && mode != "start-stop" && mode != "ram-job"))
{
    Console.Error.WriteLine("Usage: default | start-stop | ram-job | provider-probe | sql-connection-probe | sql-command-probe | sql-transaction-probe | ado-init-probe");
    return 64;
}

Console.WriteLine($"Runtime: {Environment.Version}");
Console.WriteLine($"Quartz: {typeof(IScheduler).Assembly.FullName}");
Console.WriteLine($"Mode: {mode}");

var exitCode = 1;
IScheduler? scheduler = null;
try
{
    var properties = new NameValueCollection
    {
        ["quartz.scheduler.instanceName"] = "Quartz22CompatibilityTest",
        ["quartz.scheduler.instanceId"] = "NON_CLUSTERED",
        ["quartz.threadPool.type"] = "Quartz.Simpl.SimpleThreadPool, Quartz",
        ["quartz.threadPool.threadCount"] = "3",
        ["quartz.threadPool.threadPriority"] = "Normal",
        ["quartz.jobStore.type"] = "Quartz.Simpl.RAMJobStore, Quartz"
    };

    Console.WriteLine("STEP 01: Creating factory");
    var factory = mode == "default"
        ? new StdSchedulerFactory()
        : new StdSchedulerFactory(properties);
    Console.WriteLine("STEP 02: Getting scheduler");
    scheduler = factory.GetScheduler();

    Console.WriteLine("STEP 03: Starting scheduler");
    scheduler.Start();
    Console.WriteLine("PASS: Scheduler started.");

    if (mode == "ram-job")
    {
        var job = JobBuilder.Create<TestJob>()
            .WithIdentity("TestJob", "Compatibility").Build();
        var trigger = TriggerBuilder.Create()
            .WithIdentity("TestTrigger", "Compatibility").StartNow().Build();
        scheduler.ScheduleJob(job, trigger);
        Console.WriteLine("PASS: Job scheduled.");
        if (!TestJob.Completed.Wait(TimeSpan.FromSeconds(15)))
            throw new TimeoutException("Job execution timeout.");
        Console.WriteLine("PASS: Job executed.");
    }
    exitCode = 0;
}
catch (Exception ex)
{
    Console.WriteLine($"FAIL: {ex}");
}
finally
{
    if (scheduler is not null)
    {
        try
        {
            scheduler.Shutdown(true);
            Console.WriteLine("PASS: Scheduler stopped.");
        }
        catch (Exception ex)
        {
            Console.WriteLine($"FAIL: Scheduler shutdown: {ex}");
            exitCode = exitCode == 0 ? 2 : 3;
        }
    }
}

// Wyłącznie izolowany eksperyment RAMJobStore; nie zastępuje poprawnego shutdown.
Environment.Exit(exitCode);
return exitCode;

public class TestJob : IJob
{
    public static readonly ManualResetEventSlim Completed = new(false);

    public void Execute(IJobExecutionContext context)
    {
        Console.WriteLine($"JOB EXECUTED: {DateTime.UtcNow:O}");
        Console.WriteLine($"Thread ID: {Environment.CurrentManagedThreadId}");
        Completed.Set();
    }
}
