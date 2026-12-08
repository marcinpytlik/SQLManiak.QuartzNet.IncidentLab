# C08.1b–d — Wyniki offline provider-probe

Data: 2026-12-08. Źródło: logi lokalne właściciela, baza commit 37ce84f oraz dwie lokalne modyfikacje potwierdzone git diff.

| Próba | Wynik | Exit |
|---|---|---:|
| C08.1b bez SqlClient | FAIL: FileNotFoundException System.Data.SqlClient przy mapowaniu connectionType | 1 |
| C08.1c z System.Data.SqlClient 4.9.1 | PASS: DbProvider i zamknięte SqlConnection | 0 |
| C08.1d | PASS: CreateCommand, CreateParameter, kolekcja parametrów | 0 |

Osadzone metadata SqlServer-20 odpowiadają odczytanej definicji tagu v2.2; nie dowodzi to identyczności całego binarium. Assembly SqlClient 4.6.1.6, zależność native SNI 4.4.0. NU1701 nadal występuje dla Quartz i Common.Logging.

```text
PASS: Provider constructed
Connection state: Closed
PASS: Command constructed
Parameter name: @TestValue
Parameter value: 42
Parameter count: 1
PASS: Parameter constructed
PASS: Offline provider probe
```

Zapis repozytorium normalizuje wcięcia, przypina dokładną wersję pakietu i dodaje asercję liczby parametrów oraz zamkniętego połączenia. Wymaga powtórzenia z nowego commitu. Nie wykonano Open ani ExecuteScalar; połączenie SQL, transakcje, AdoJobStore, clustering, serializacja i graceful shutdown pozostają poza tym wynikiem. System.Data.SqlClient tylko do izolowanego eksperymentu historycznego.
