# Architektura laboratorium

Status: projekt Phase 01.2. Nie jest opisem działającego wdrożenia.

```mermaid
flowchart LR
  subgraph APP["Sieć aplikacyjna"]
    W["Worker 1–3"]
    B["Sonda B"]
    L["LoadGenerator"]
  end
  subgraph BACK["Sieć backend"]
    P["Toxiproxy"]
    S["SQL Server / QuartzLabDB"]
    A["Sonda A"]
    D["Kolektor D"]
  end
  W --> P
  B --> P
  L --> P
  P --> S
  A --> S
  D --> S
  O["Orkiestrator PowerShell / control"] -.-> P
  W -.-> F["Artefakty lokalne"]
  B -.-> F
  A -.-> F
  D -.-> F
  O -.-> F
  F --> UI["Dashboard read-only"]
```

Proxy jest członkiem obu sieci; Worker i B tylko app, SQL i A/D tylko backend (poza osobnymi kanałami sterowania nieumożliwiającymi obejścia). Zarządzanie proxy przez odrębny kanał control; nie udostępniać SQL przez control. LoadGenerator rejestruje fixture przez osobną kontrolowaną rolę bootstrap przed próbą, obciążenie podczas prób idzie przez proxy. Sondy i kolektory są osobnymi procesami/rolami tego samego projektu Diagnostics. UI nie ma dostępu do SQL ani sterowania. Porty i profile Compose ustalimy w Phase 02.

## Graf zależności
Worker, LoadGenerator, Diagnostics i Dashboard → IncidentLab.Contracts (proponowany nowy projekt); Contracts nie zależy od projektów wykonawczych. Worker używa Quartz.NET; Worker/LoadGenerator/Diagnostics używają SqlClient według potrzeb, Dashboard nie. Orkiestrator nie jest częścią workerów. Testy jednostkowe mogą odwoływać się do testowanego projektu, integracyjne wymagają jawnego opt-in.

## Przepływ eksperymentu
Preflight, deterministyczny fixture, rozgrzewka, baseline, wymuszenie i niezależne potwierdzenie, recovery, cleanup i finalizacja. A/B/D monitorują równolegle; utrata danych jest raportowana. Finalizacja scala spool producentów i tworzy manifest/sumy. Szczegóły: [ADR](../adr/README.md), [kontrakt](../phases/PHASE-00.2-EXPERIMENT-DESIGN.md).

## Granice
Nie odtwarzamy FCI, nie dowodzimy przyczyny produkcyjnej, nie gwarantujemy exactly-once. Wersje pakietów, SQL schemat, ustawienia efektywne, porty, uprawnienia i progi do walidacji w kolejnych fazach.

## Rewizja po badaniu zgodności (proponowana)
LAB A net481 na Windows, LAB B net10.0 jako reproduktor negatywny, LAB C nowoczesny net10.0. Dotychczasowy smoke używa SQL w Docker i bezpośredniego loopback. Docelowy podział A/B/C/D nadal obowiązuje; izolacja Windows wymaga osobnego sprawdzenia. Schemat i baza odrębne per profil, docelowo izolowane zasoby. Graf Contracts wymaga zgodności targetów. [ADR-013–016](../adr/README.md), [wyniki](../compatibility/38-LEGACY-REFERENCE-CLOSURE.md). Nie zmieniono progów Phase 00.2. Akceptacja i implementacja PENDING.
