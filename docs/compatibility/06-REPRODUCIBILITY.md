# Powtórzenie C01–C07 z repozytorium

2026-12-08, commit ad4eca7, Windows x64 build 26300, SDK 10.0.115, MSBuild 18.0.37, runtime 10.0.15. Restore i build PASS z NU1701 (Quartz 2.2.0 i Common.Logging 2.1.2). Brak global.json.

| Tryb | Oczekiwany exit | Zaobserwowany exit | Wynik |
|---|---:|---:|---|
| default | 1 | 1 | Odtworzono TypeLoadException HttpContext |
| start-stop | 2 | 2 | Start PASS, shutdown FAIL RemotingException |
| ram-job | 2 | 2 | Job executed, shutdown FAIL RemotingException |

Job wykonał ciało Execute na wątku 4; log UTC 2026-12-08T13:43:45.0643571Z. Working tree clean po próbach. Źródło: log właściciela, nie niezależne wykonanie. Powtarzalność 3/3 nie oznacza zgodności cyklu życia. Wariant bez ConfigurationManager nie był ponownie wykonywany.
