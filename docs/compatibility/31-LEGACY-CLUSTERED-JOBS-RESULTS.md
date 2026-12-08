# C09.8.2 — Wyniki wykonania zadań w klastrze

W przebiegu z 8 grudnia 2026, commit 4623ee6, uzyskałem build PASS (2,8 s), rejestrację 18 zadań, trzy uruchomione instancje i 18 zgodnych par BEGIN/END. Każdy node i launcher zakończył się kodem 0. Podział:

| Node | Job ID | Liczba |
|---|---|---:|
| NODE01 | 02, 06, 09, 12, 15, 18 | 6 |
| NODE02 | 03, 07, 10, 13, 16, 01 | 6 |
| NODE03 | 04, 05, 08, 11, 14, 17 | 6 |

Nie wymuszałem podziału; nie jest to gwarancja fairness ani exactly-once. Logi nie mają timestampów BEGIN/END, więc nie wyznaczam czasu wykonania całej partii. Obserwator odczytał najpierw stare rekordy, następnie aktualizacje po starcie; nie jest to pomiar kolejnego pełnego okresu check-in. SQL po zakończeniu: jobs/triggers/simple/fired/sessions 0, scheduler state 3, locks 3 (cluster STATE_ACCESS i TRIGGER_ACCESS oraz reference TRIGGER_ACCESS). C09.8.2 PASS dla przedstawionych wyników; brak osobnego PRINT SQL. 

W launcherze wykryłem powtórne wypisywanie tych samych logów w finally, po zakończeniu walidacji. Nie są to dodatkowe wykonania. Dodałem cache zapisanych wyników, aby nie powtarzać wydruku i zapisu. Zmiana oczekuje lokalnej regresji.

## Następny etap C09.8.3a — wykrycie utraty instancji bez jobów

Rozdzielam wykrywanie awarii instancji od odzyskiwania wykonywanego zadania. Najpierw trzy schedulery bez zadań, potwierdzenie świeżych check-in wszystkich, kontrolowane zakończenie wyłącznie potomnego NODE03, obserwacja jego rekordu i postępu NODE01/02, naturalne zakończenie pozostałych. Nie usuwam state ręcznie. Dopiero po tym teście przejdę do job recovery z RequestsRecovery. Nie badam jeszcze awarii SQL, sieci ani produkcji.
