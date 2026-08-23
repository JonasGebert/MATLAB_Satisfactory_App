# CLAUDE.md

Arbeitsanweisung fuer Claude in diesem Repository. Kurz, verbindlich, keine Hoeflichkeitsfloskeln.

## Was das Projekt ist

MATLAB-Desktop-App zur Produktionsplanung fuer das Spiel Satisfactory (Spielversion 1.1).
Kern ist ein linearer Solver, der aus einem Zielwunsch (Item + Rate) oder einer Quelle
(Ressource + Reinheit + Miner-Stufe) die noetigen Gebaeudezahlen, Rohstoffmengen und
den Stromverbrauch berechnet.

## Harte Regeln

Diese sind nicht verhandelbar. Wenn eine Aufgabe sie zu brechen verlangt, erst nachfragen.

1. **Keine `.mlapp`-Dateien.** Die UI wird programmatisch mit `uifigure`/`uigridlayout`
   in `.m`-Klassen gebaut. Begruendung: [ADR-0001](docs/adr/0001-programmatische-ui.md).
   `.mlapp` ist ein ZIP-Blob – nicht diffbar, nicht mergebar, nicht von Claude editierbar.
2. **Keine Spielzahl im Code.** Jede Rate, jedes Rezept, jede Leistungsaufnahme kommt aus
   `data/*.json`. Findet sich im Code eine Zahl wie `30`, `1.321928` oder `120`, gehoert sie
   entweder in `data/` oder in eine benannte Konstante in `+model/Constants.m` mit Quellenangabe.
   Ausnahme: mathematische Konstanten und Einheitenumrechnung (`60` Sekunden pro Minute).
3. **Einheiten sind immer Items pro Minute.** Fluide in m^3 pro Minute. Rezeptdauern in
   Sekunden stehen ausschliesslich in `data/recipes.json` und werden beim Laden einmal in
   Raten umgerechnet. Nie zwei Einheiten in derselben Variable.
4. **Solver rechnet in Maschinen-Aequivalenten bei 100 % Takt.** Overclock, Power Shards und
   Somersloops sind ein *Nachbearbeitungsschritt*, kein Teil des LP. Wer sie ins LP zieht,
   macht es nichtlinear. Siehe [ARCHITECTURE.md](docs/ARCHITECTURE.md).
5. **Jede Formel braucht einen Beleg.** Neue Spielmechanik wird erst in
   [docs/GAME_MECHANICS.md](docs/GAME_MECHANICS.md) mit Quelle und Datum eingetragen,
   dann implementiert, dann getestet. In dieser Reihenfolge.
6. **Kein Commit ohne gruene Tests.** `run('tests/runAllTests.m')` muss durchlaufen.

## MATLAB-Konventionen

- **Paketstruktur:** aller Produktivcode liegt unter `src/+satisfactory/`. Aufrufe immer
  voll qualifiziert (`satisfactory.model.ClockSpeed.powerFactor(...)`), kein `import` in
  Funktionskoerpern ausser in Tests.
- **Namen:** Klassen `PascalCase`, Funktionen und Methoden `camelCase`, Konstanten
  `UPPER_SNAKE` als `Constant`-Properties. Dateiname = Klassenname.
- **Argumente:** jede oeffentliche Funktion nutzt einen `arguments`-Block mit Typ- und
  Wertebereichspruefung. Kein `nargin`-Gebastel, kein `inputParser`.
- **Fehler:** `error("satisfactory:<modul>:<ursache>", "...")` mit Namespace-ID, damit
  Tests gezielt darauf pruefen koennen. Mehrzeilige Meldungen mit `+` verketten,
  **nie** mit `[ ]`: `["a" "b"]` ist ein String-*Array*, und `error` wirft darauf einen
  ganz anderen Fehler als den beabsichtigten. Bei einfachen Anfuehrungszeichen geht `[ ]`,
  bei doppelten nicht - deshalb hier durchgehend `+`.
- **Keine Skript-Globals.** Kein `global`, kein `evalin`, kein `assignin`. Zustand lebt in
  Objekten (`handle`-Klassen fuer UI und Datenbank, `value`-Klassen fuer Datensaetze).
- **Vektorisieren.** Der Solver arbeitet auf Matrizen. Schleifen ueber Rezepte sind ein
  Code-Smell ausser beim Aufbau der Stoechiometriematrix.
- **Doku:** jede Klasse und oeffentliche Methode hat einen H1-Kommentar plus, wo die Formel
  aus dem Spiel stammt, eine Zeile `% Quelle: docs/GAME_MECHANICS.md#<anker>`.

## Tests

- Framework: `matlab.unittest`, klassenbasiert, Dateien `tests/t<Einheit>.m`.
- Jeder Test gegen einen **belegten** Sollwert aus `docs/GAME_MECHANICS.md`, nicht gegen
  das, was der Code gerade ausrechnet.
- Toleranz fuer Fliesskomma: `AbsTol` 1e-9 bei Raten, 1e-2 bei MW-Werten aus Wiki-Tabellen
  (die sind gerundet).
- Datenvalidierung (`tools/validateData.m`) laeuft als eigener Test mit: jede Item-Referenz
  in `recipes.json` muss in `items.json` existieren, jede `building`-Referenz in `buildings.json`.

## Daten aendern

`data/*.json` ist die Wahrheit. Beim Aendern:

1. `_meta.checkedAgainst` und `_meta.checkedOn` in der Datei aktualisieren.
2. `tools/validateData.m` laufen lassen.
3. Im Commit die Wiki-Seite nennen, gegen die geprueft wurde.

Erfundene Werte sind schlimmer als fehlende. Ein unvollstaendiges Rezeptset ist okay,
ein falsches nicht.

`"verified": false` ist ein **Arbeitszustand, kein Ablagezustand**. Solange ein Eintrag so
markiert ist, faellt `tests/tRecipeRates.m` - und damit darf er nicht auf `main`. Wer einen
Wert nicht belegen kann, laesst ihn weg und traegt ihn in `docs/GAME_MECHANICS.md` unter
"Offene Punkte" ein. Eine fehlende Zeile meldet der Solver als unloesbar; eine falsche Zeile
liefert eine Zahl, der man ansieht, dass sie stimmt.

## Antwortstil in diesem Repo

- Erst der unbequeme Teil: was am Vorschlag nicht funktioniert, welcher Wert unsicher ist,
  wo die Architektur bricht. Danach der Vorschlag.
- Sicherheit kennzeichnen, wenn es um Spielmechanik geht: belegt / plausibel / geraten.
- Keine Zustimmungsfloskeln, keine Zusammenfassung dessen, was gerade getan wurde,
  wenn das Toolergebnis es ohnehin zeigt.
