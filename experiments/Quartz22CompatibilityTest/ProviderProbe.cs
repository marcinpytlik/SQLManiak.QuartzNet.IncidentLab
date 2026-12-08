using System.Reflection;
using System.IO;
using Quartz;
using Quartz.Impl.AdoJobStore.Common;

internal static class ProviderProbe
{
    internal static int Run()
    {
        try
        {
            var assembly = typeof(IScheduler).Assembly;
            var resource = assembly.GetManifestResourceNames()
                .Single(x => x.EndsWith("dbproviders.properties", StringComparison.Ordinal));
            using var stream = assembly.GetManifestResourceStream(resource)
                ?? throw new InvalidOperationException("Missing provider resource");
            using var reader = new StreamReader(stream);
            Console.WriteLine($"RESOURCE: {resource}");
            while (reader.ReadLine() is { } line)
                if (line.StartsWith("quartz.dbprovider.SqlServer-20.", StringComparison.Ordinal))
                    Console.WriteLine(line);

            Console.WriteLine("STEP: DbProvider constructor");
            var provider = new DbProvider("SqlServer-20",
                "Server=127.0.0.1,1;Database=QuartzCompatibilityLab;Integrated Security=true;Connect Timeout=1");
            Console.WriteLine("PASS: Provider constructed");
            Console.WriteLine("STEP: CreateConnection (no Open)");
            using var connection = provider.CreateConnection();
            Console.WriteLine($"Connection type: {connection.GetType().AssemblyQualifiedName}");
            Console.WriteLine($"Connection state: {connection.State}");
            if (connection.State != System.Data.ConnectionState.Closed)
                throw new InvalidOperationException("Expected closed connection");
            Console.WriteLine("PASS: Offline provider probe");
            return 0;
        }
        catch (Exception ex)
        {
            Console.WriteLine($"FAIL: {ex}");
            return 1;
        }
    }
}
