# Bezpieczeństwo laboratorium

Repozytorium jest publiczne. Używamy wyłącznie syntetycznych danych i izolowanych usług. Nigdy nie commitujemy poświadczeń, produkcyjnych connection stringów, nazw baz i hostów, surowych logów, zrzutów pamięci ani śladów sieciowych. Pliki .env i artefakty pozostają lokalne; .env.example może zawierać wyłącznie fikcyjne wartości. Reguły .gitignore nie są kontrolą bezpieczeństwa: przed commitem sprawdzić git diff --cached, nie stosować git add -f do danych wrażliwych. Ujawniony sekret należy unieważnić/zmienić; samo usunięcie pliku nie usuwa go z historii.

Przed testami awarii wymagane są jawna lista celów, ograniczenia zasobów i czasu, niezależny watchdog, cleanup i weryfikacja odzyskania. Nie wykonywać skryptów fault injection na produkcji. Nie publikować szczegółów podatności lub sekretów w publicznym issue; zgłaszać prywatnie właścicielowi przez uzgodniony kanał. Nie ustanowiono jeszcze automatycznej kontroli sekretów ani polityki ochrony gałęzi.
