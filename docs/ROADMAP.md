# Roadmap

## M0 – Geruest (erledigt)

Ordnerstruktur, CLAUDE.md, dokumentierte Spielmechanik, JSON-Schema, Seed-Datenbasis,
Klassenskelette, Kernformeln implementiert und getestet.

## M1 – Datenbasis und Formeln

- [ ] `data.Database` laedt und cached alle JSON-Dateien, `tools/validateData.m` laeuft gruen
- [ ] `model.Extraction` vollstaendig: Rate, Leistung, Bandengpass
- [ ] `model.ClockSpeed` und `model.Somersloop` vollstaendig
- [ ] Tests decken jeden Wert aus GAME_MECHANICS.md ab

**Fertig, wenn:** eine MATLAB-Zeile die Frage "Miner Mk.2 auf reinem Eisen bei 180 % Takt"
korrekt mit Rate, Leistung und noetiger Bandstufe beantwortet.

## M2 – Vorwaertsmodus ohne UI

- [ ] `solve.ProblemBuilder` baut die Stoechiometriematrix aus der Rezeptdatenbasis
- [ ] `solve.LpSolver` loest das Grundproblem, `exitflag` sauber uebersetzt
- [ ] `solve.SolveResult` mit Gebaeudeliste, Rohstoffbedarf, Gesamtleistung

**Fertig, wenn:** "1 Miner Mk.2, reiner Eisen-Node" die korrekte Zahl Schmelzen liefert
und der Test das gegen eine handgerechnete Kette prueft.

## M3 – Rueckwaertsmodus

- [ ] Zielrate als rechte Seite, mehrstufige Ketten
- [ ] Nebenprodukt-Senken explizit, mit Warnung bei nicht entsorgtem Nebenprodukt
- [ ] Zielfunktion umschaltbar (Rohstoff / Strom / Gebaeudezahl)
- [ ] Node-Kapazitaeten als Obergrenze

**Fertig, wenn:** "60 verstaerkte Eisenplatten/min" die vollstaendige Kette inklusive
Schrauben liefert und die Erzmenge gegen einen bekannten Web-Rechner passt.

## M4 – Takt, Somersloops, Logistik

- [ ] `solve.Clocking` verteilt Maschinen-Aequivalente auf ganze Gebaeude
- [ ] drei Verteilstrategien waehlbar
- [ ] Somersloop-Budget als Nebenbedingung der Nachbearbeitung
- [ ] `model.Logistics` warnt bei Bandueberlauf und schlaegt die noetige Stufe vor

## M5 – UI

- [ ] `ui.MainWindow` mit Grid-Layout und Modusumschaltung
- [ ] `SourcePanel`, `TargetPanel`, `ResultPanel`, `SettingsPanel`
- [ ] Ergebnistabelle sortierbar, Kennzahlenleiste (Strom, Gebaeude, Rohstoffe)
- [ ] Warnungen sichtbar, nicht in der Konsole

## M6 – Alt-Rezepte und Feinschliff

- [ ] Vollstaendige Alt-Rezeptliste in der Datenbasis
- [ ] Freischaltungsprofil speicher- und ladbar
- [ ] Export der Loesung als CSV
- [ ] Deutsche und englische Beschriftung ueber `nameDe` / `name`

## Ausdruecklich spaeter

- Speicherstand-Import (`.sav`)
- Kartenansicht mit Node-Positionen
- Kraftwerks- und Brennstoffplanung
- Docs.json-Importer aus der Spielinstallation (das Schema in `data/` ist bereits so
  gebaut, dass ein Importer es befuellen kann)
