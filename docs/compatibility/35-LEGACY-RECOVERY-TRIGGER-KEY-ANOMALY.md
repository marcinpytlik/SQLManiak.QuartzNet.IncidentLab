# C09.8.3b — Wynik recovery i anomalia RecoveringTriggerKey

W przebiegu c551753 (2026-12-08) uzyskałem build PASS 1,5 s, preflight PASS, dwie sondy EXECUTING/REQUESTS_RECOVERY=1 na NODE03, postęp check-in wszystkich trzech instancji, kontrolowany Kill NODE03 (exit -1). NODE01/02 zakończyły się naturalnie z kodem 0 (launcher sprawdza te kody przed walidacją zdarzeń). Launcher exit 1: Recovery execution evidence mismatch.

| Zdarzenie | UTC |
|---|---|
| ORIGINAL BEGIN NODE03 | 21:27:54.3423662 |
| Kill command | 21:28:04.3096809 |
| RECOVERED BEGIN NODE01 | 21:28:18.6388143 |
| Pierwsza próbka bez NODE03 | 21:28:19.0238097 |
| RECOVERED END NODE01 | 21:28:19.6493126 |

Od Kill do recovered BEGIN 14,3291334 s; recovered execution 1,0104983 s. Jeden ORIGINAL BEGIN bez END, jeden RECOVERED BEGIN/END, nowy FireInstanceId. Nie jest to SLA. SQL: state NODE01/02, trzy lock rows, Jobs=1, triggers/simple/fired/sessions=0. Wynik SQL ma kolumnę Jobs zamiast metadanych z SQL 14, więc nie potwierdziłem jeszcze IS_DURABLE i REQUESTS_RECOVERY niezależnym odczytem.

## Analiza błędu

Oczekiwałem RECOVERY_ORIGINAL_TRIGGER|RecoveryTrigger|RecoveryLab, otrzymałem RECOVERY_ORIGINAL_TRIGGER|RecoveryLab|RecoveryTrigger. Zweryfikowałem historyczny tag v2.2:

- [JobStoreSupport.cs, linie 3159–3160](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/AdoJobStore/JobStoreSupport.cs#L3159-L3160): zapisuje oryginalną nazwę i grupę do odpowiednich kluczy JobDataMap.
- [JobExecutionContextImpl.cs, linie 149–156](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Impl/JobExecutionContextImpl.cs#L149-L156): RecoveringTriggerKey tworzy TriggerKey z grupą jako pierwszym argumentem i nazwą jako drugim.
- [TriggerKey.cs, linia 48](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/TriggerKey.cs#L48): konstruktor oczekuje (string name, string group).
- [Key.cs](https://github.com/quartznet/quartznet/blob/v2.2/src/Quartz/Util/Key.cs): bazowy konstruktor zachowuje semantykę name, group.

Zachowanie binarium jest zgodne z błędem kolejności argumentów w źródle. Nie dowiodłem identyczności całego binarium z tagiem. Nie modyfikuję Quartz.dll ani nie normalizuję wyniku w aplikacji. Zmieniam oczekiwanie walidatora na historyczne zachowanie. Poprzedniego exit 1 nie zmieniam retrospektywnie na 0.

## Bramka

Funkcjonalne recovery potwierdzone; pierwotny automatyczny test FAIL z powodu rozbieżności klucza. Poprawka oczekuje walidacji. Nie ponawiam eksperymentu na istniejącym jobie. Najpierw wykonam właściwy SQL 14 i potwierdzę metadane retained joba; następnie przygotuję kontrolowany cleanup i powtórzenie testu. Nie kasuję danych w tym commicie.

## Uzupełnienie metadanych
Potwierdziłem jeden rekord Quartz22LegacyCluster/RecoveryLab/RecoveryJob, JOB_CLASS_NAME=LegacyRecoverableJob, Quartz22LegacyReference, IS_DURABLE=1, REQUESTS_RECOVERY=1. Łącznie z wcześniejszymi odczytami SQL potwierdzam stan po odzyskaniu. Nie otrzymałem osobnego PRINT SQL 14. Pierwotny exit 1 pozostaje, retest wymagany.
