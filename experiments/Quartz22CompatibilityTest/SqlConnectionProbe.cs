using System.Data;
using System.Data.SqlClient;
using System.Diagnostics;
using Quartz.Impl.AdoJobStore.Common;

internal static class SqlConnectionProbe
{
    internal static int Run()
    {
        var password = Environment.GetEnvironmentVariable("QUARTZ22_PROBE_PASSWORD");
        if (string.IsNullOrEmpty(password))
        {
            Console.Error.WriteLine("Missing QUARTZ22_PROBE_PASSWORD");
            return 64;
        }

        string stage = "configuration";
        try
        {
            var builder = new SqlConnectionStringBuilder
            {
                DataSource = "tcp:127.0.0.1,15440",
                InitialCatalog = "QuartzCompatibilityLab",
                UserID = "quartz22_probe",
                Password = password,
                IntegratedSecurity = false,
                Pooling = false,
                ConnectTimeout = 5,
                Encrypt = true,
                TrustServerCertificate = true,
                PersistSecurityInfo = false,
                ConnectRetryCount = 0,
                ApplicationName = "Quartz22CompatibilityTest"
            };
            Console.WriteLine("Target: tcp:127.0.0.1,15440 / QuartzCompatibilityLab");
            Console.WriteLine("Pooling=False; Encrypt=True; TrustServerCertificate=True; ConnectRetryCount=0");
            stage = "provider";
            var provider = new DbProvider("SqlServer-20", builder.ConnectionString);
            using var connection = provider.CreateConnection();
            Console.WriteLine($"Connection type: {connection.GetType().AssemblyQualifiedName}");
            stage = "Open";
            var clock = Stopwatch.StartNew();
            connection.Open();
            clock.Stop();
            if (connection.State != ConnectionState.Open ||
                connection.Database != "QuartzCompatibilityLab")
                throw new InvalidOperationException("Unexpected connection state or database");
            Console.WriteLine($"PASS: Open; elapsedMs={clock.Elapsed.TotalMilliseconds:F2}; database={connection.Database}");
            stage = "Close";
            connection.Close();
            if (connection.State != ConnectionState.Closed)
                throw new InvalidOperationException("Expected closed connection");
            Console.WriteLine("PASS: Close");
            return 0;
        }
        catch (Exception ex)
        {
            // Nie wypisujemy connection string ani komunikatów mogących zawierać sekret.
            Console.Error.WriteLine($"FAIL: {stage}");
            for (Exception? e = ex; e != null; e = e.InnerException)
            {
                Console.Error.WriteLine($"Exception: {e.GetType().FullName}; HResult=0x{e.HResult:X8}");
                if (e is SqlException sql)
                    Console.Error.WriteLine($"SQL Number={sql.Number}; State={sql.State}; Class={sql.Class}");
            }
            return 1;
        }
    }
}
