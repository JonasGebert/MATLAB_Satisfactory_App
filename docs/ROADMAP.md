# Roadmap

## M0 – Geruest (erledigt)

Ordnerstruktur, CLAUDE.md, dokumentierte Spielmechanik, JSON-Schema, Seed-Datenbasis,
Klassenskelette, Kernformeln implementiert und getestet.

## M1 - Datenbasis und Formeln (erledigt)

`data.Database` laedt und cached alle JSON-Dateien, `tools/validateData.m` laeuft gruen,
`model.Extraction`, `model.ClockSpeed`, `model.Somersloop` und `model.Logistics` sind
implementiert und gegen die belegten Wiki-Werte getestet.

## M2 - Solverkern (erledigt)

`solve.ProblemBuilder` baut die Stoechiometriematrix, den Zielvektor und die Schranken.
`solve.LpSolver` loest und uebersetzt `exitflag`. `solve.Planner` setzt beides zu einem
`SolveResult` zusammen.

Nachgerechnete Probe: 5 verstaerkte Eisenplatten/min ergeben 60 Erz/min ueber 7
Maschinen-Aequivalente bei 39 MW.

## M3 - Rueckwaertsmodus (erledigt bis auf die Oberflaeche)

- [x] Zielrate als rechte Seite, mehrstufige Ketten
- [x] Nebenprodukt-Senken explizit, mit Warnung bei nicht entsorgtem Ueberschuss
- [x] Zielfunktion umschaltbar (`rawMaterial` / `power` / `buildings`)
- [x] Rohstoffgewichtung nach Knappheit, umschaltbar auf Gleichgewichtung
- [x] Alt-Rezepte als Freischaltliste, Node-Kapazitaeten als Obergrenze
- [ ] Bedienung ueber die UI statt ueber die Kommandozeile - kommt mit M5

## M4 - Takt, Somersloops, Logistik (erledigt)

- [x] `solve.Clocking` verteilt Maschinen-Aequivalente auf ganze Gebaeude
- [x] drei Verteilstrategien waehlbar, Durchsatz bleibt in allen erhalten
- [x] Somersloops als eigene LP-Spalten je Rezept, Budget als Nebenbedingung
- [x] tatsaechlicher Sloop-Verbrauch nach dem Aufrunden wird nachgezaehlt und gemeldet
- [x] Warnung, wenn ein Gebaeude mehr aus einem Ausgang schiebt als das schnellste Band traegt

## M5 - UI (erledigt)

- [x] `ui.MainWindow` mit Grid-Layout, Vorwaerts- und Rueckwaertsmodus verbunden
- [x] `SourcePanel` beantwortet die Ausgangsfrage direkt: "dieser Miner speist N Schmelzen"
- [x] Node-Ausstattung als Obergrenze fuer den Ketten-Solver uebernehmbar
- [x] `TargetPanel` mit Zielrate, Sloop-Budget, Zielfunktion, Gewichtung, Verteilstrategie, Alt-Rezepten
- [x] `ResultPanel` mit Gebaeudetabelle, Kennzahlen, Warnungen
- [x] Warnungen und Fehler landen im Fenster, nicht in der Konsole
- [x] Excel-Export mit vier Blaettern (Gebaeude, Rohstoffe, Nebenprodukte, Hinweise)

## M6 - Feinschliff

- [ ] Freischaltungsprofil fuer Alt-Rezepte speichern und laden
- [ ] Ergebnistabelle sortierbar, Spaltenbreiten sinnvoll
- [ ] Rohstoffe als eigene Tabelle statt als Textzeile
- [ ] Kernkette, Ficsonium, Quantentechnik und verpackte Fluide in die Datenbasis
- [ ] Rezeptabhaengige Leistungsspannen (Konverter, Teilchenbeschleuniger)

## Ausdruecklich spaeter

- Speicherstand-Import (`.sav`)
- Kartenansicht mit Node-Positionen
- Kraftwerks- und Brennstoffplanung
- Docs.json-Importer aus der Spielinstallation (das Schema in `data/` ist bereits so
  gebaut, dass ein Importer es befuellen kann)
