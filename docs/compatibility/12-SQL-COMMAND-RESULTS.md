# C08.2.5 — Wyniki poleceń SQL

2026-12-08, lokalny log właściciela, commit 66ea1f9, working tree clean przed i po. Restore/build PASS, NU1701 i CS0618 pozostają widoczne.

| Operacja | Wynik | Czas ms |
|---|---|---:|
| Open | PASS | 67,64 |
| SELECT 1 | 1 | 24,53 |
| SELECT @TestValue | 42 | 13,32 |
| Close | PASS | — |

Exit 0. Pojedyncze pomiary, nie baseline. C08.2.5 PASS. Wcześniejszy Open 83,45 ms (C08.2.4).

## C08.2.6 — Transakcje
Nowy tryb sql-transaction-probe korzysta z tego samego połączenia i historycznych CreateCommand/CreateParameter. Lokalna tabela #Quartz22TransactionProbe w tempdb, bez trwałych tabel i dodatkowych grantów. Dwie transakcje ReadCommitted: INSERT (1,42), COMMIT i odczyt dokładnie jednego wiersza; INSERT (2,99), weryfikacja wewnątrz transakcji, ROLLBACK i ponowna weryfikacja dokładnie (1,42). DROP TABLE i Close. ExecuteNonQuery oraz ExecuteReader również objęte próbą. Przy wyjątku transakcja i połączenie są zwalniane przez using; tabela tymczasowa znika po zamknięciu fizycznej sesji (pooling off). Exit 0 wyłącznie po wszystkich kontrolach. Test jednej sesji nie dowodzi trwałości danych po restarcie, blokowania między sesjami, pełnej zgodności AdoJobStore ani clusteringu. Nie kompilowano i nie uruchamiano nowego kodu lokalnie.
