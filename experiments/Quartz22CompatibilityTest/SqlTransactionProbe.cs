using System.Data;
using Quartz.Impl.AdoJobStore.Common;

internal static class SqlTransactionProbe
{
    internal static void Run(DbProvider provider, IDbConnection connection)
    {
        // Lokalna tabela tymczasowa istnieje wyłącznie w tej sesji.
        using (var setup = provider.CreateCommand())
        {
            setup.Connection = connection;
            setup.CommandTimeout = 30;
            setup.CommandText = "CREATE TABLE #Quartz22TransactionProbe (Id int NOT NULL PRIMARY KEY, TestValue int NOT NULL);";
            setup.ExecuteNonQuery();
        }
        Console.WriteLine("PASS: Temporary table created");

        using (var transaction = connection.BeginTransaction(IsolationLevel.ReadCommitted))
        {
            if (transaction.IsolationLevel != IsolationLevel.ReadCommitted)
                throw new InvalidOperationException("Unexpected isolation level");
            Console.WriteLine("PASS: BeginTransaction ReadCommitted (commit case)");
            Insert(provider, connection, transaction, 1, 42);
            transaction.Commit();
            Console.WriteLine("PASS: Commit");
        }
        CheckState(provider, connection, 1, 42);
        Console.WriteLine("PASS: Committed row verified");

        using (var transaction = connection.BeginTransaction(IsolationLevel.ReadCommitted))
        {
            Console.WriteLine("PASS: BeginTransaction ReadCommitted (rollback case)");
            Insert(provider, connection, transaction, 2, 99);
            using (var check = provider.CreateCommand())
            {
                check.Connection = connection;
                check.Transaction = transaction;
                check.CommandTimeout = 30;
                check.CommandText = "SELECT COUNT(*) FROM #Quartz22TransactionProbe WHERE Id=2 AND TestValue=99;";
                if (check.ExecuteScalar() is not int count || count != 1)
                    throw new InvalidOperationException("Rollback candidate not visible inside transaction");
            }
            Console.WriteLine("PASS: Uncommitted row verified inside transaction");
            transaction.Rollback();
            Console.WriteLine("PASS: Rollback");
        }
        CheckState(provider, connection, 1, 42);
        Console.WriteLine("PASS: Rolled back row absent; committed row retained");

        using var cleanup = provider.CreateCommand();
        cleanup.Connection = connection;
        cleanup.CommandTimeout = 30;
        cleanup.CommandText = "DROP TABLE #Quartz22TransactionProbe;";
        cleanup.ExecuteNonQuery();
        Console.WriteLine("PASS: Temporary table dropped");
    }

    private static void Insert(DbProvider provider, IDbConnection connection,
        IDbTransaction transaction, int id, int value)
    {
        using var command = provider.CreateCommand();
        command.Connection = connection;
        command.Transaction = transaction;
        command.CommandTimeout = 30;
        command.CommandText = "INSERT INTO #Quartz22TransactionProbe (Id, TestValue) VALUES (@Id, @Value);";
        foreach (var pair in new[] { (Name: "@Id", Value: id), (Name: "@Value", Value: value) })
        {
            var parameter = provider.CreateParameter();
            parameter.ParameterName = pair.Name;
            parameter.DbType = DbType.Int32;
            parameter.Value = pair.Value;
            command.Parameters.Add(parameter);
        }
        if (command.ExecuteNonQuery() != 1)
            throw new InvalidOperationException("Expected one inserted row");
    }

    private static void CheckState(DbProvider provider, IDbConnection connection,
        int expectedId, int expectedValue)
    {
        using var command = provider.CreateCommand();
        command.Connection = connection;
        command.CommandTimeout = 30;
        command.CommandText = "SELECT Id, TestValue FROM #Quartz22TransactionProbe;";
        using var reader = command.ExecuteReader();
        if (!reader.Read() || reader.GetInt32(0) != expectedId ||
            reader.GetInt32(1) != expectedValue || reader.Read())
            throw new InvalidOperationException("Unexpected persisted temporary table state");
    }
}
