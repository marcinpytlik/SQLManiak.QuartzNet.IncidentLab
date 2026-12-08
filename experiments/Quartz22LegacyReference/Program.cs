using System;
using System.Collections.Specialized;
using Quartz;
using Quartz.Impl;

internal static class Program
{
    private static int Main(string[] args)
    {
        if (args.Length != 1 || args[0] != "start-stop")
        {
            Console.Error.WriteLine("Usage: start-stop");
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
