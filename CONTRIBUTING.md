# Zasady pracy

Dokumentacja i komentarze objaśniające po polsku; identyfikatory kodu i nazwy plików technicznych po angielsku. UTF-8, LF, PowerShell 7.x (nie Windows PowerShell 5.1). Nazwy faz: PHASE-XX.Y-TEMAT.md. Identyfikatory E/H/M/T/R/G pozostają stabilne; zmiany kontraktu zapisujemy jawnie.

Gałęzie feature/phase-XX-temat, krótkie commity o jednym celu, PR do main po przeglądzie i lokalnej walidacji. Nie wymuszamy push ani nie przepisujemy historii bez uzgodnienia. Wersjonowanie SemVer po utworzeniu pierwszego wydania; na razie Unreleased, bez sztucznego tagu. Każda faza dokumentuje zakres, dowody, ograniczenia i kryteria zamknięcia. PASS tylko po wykonaniu testu. Nie publikujemy danych z produkcji. Zobacz SECURITY.md.
