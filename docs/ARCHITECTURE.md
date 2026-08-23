# Architektur

## Schichten

```
+------------------------------------------------------+
|  ui        uifigure-Klassen, kennt nur solve + model  |
+------------------------------------------------------+
|  solve     LP-Formulierung, Nachbearbeitung           |
+------------------------------------------------------+
|  model     Spielformeln (Takt, Foerderung, Sloop)     |
+------------------------------------------------------+
|  data      JSON laden, validieren, Objekte bauen      |
+------------------------------------------------------+
|  data/*.json   kuratierte Spieldaten                  |
+------------------------------------------------------+
```

Abhaengigkeiten zeigen **nur nach unten**. `model` kennt kein `ui`. `data` kennt keinen Solver.
Wer das bricht, macht die Formeln untestbar.

## Der Solver

### Warum LP und nicht Rekursion

Der uebliche Ansatz (Bedarf rekursiv aufsplitten) scheitert an drei Stellen in Satisfactory:

1. **Rueckkopplungen.** Kunststoff und Kautschuk erzeugen sich ueber Alt-Rezepte gegenseitig
   als Nebenprodukt. Aluminium-Scrap gibt Wasser zurueck, das wieder in die Kette laeuft.
   Ein Baum laeuft hier in eine Endlosschleife oder rechnet falsch.
2. **Alternative Rezepte.** Bei mehreren Wegen zum selben Item muss ein Baum raten. Ein LP
   waehlt die Kombination, die die Zielfunktion minimiert.
3. **Knappe Nodes.** "Ich habe genau diese 3 Kupfer-Nodes" ist eine Ungleichungsnebenbedingung.
   Ein Baum kann sie nicht beruecksichtigen, ein LP schon.

### Formulierung

Variablen:

- `x_r >= 0` – Maschinen-Aequivalente fuer Rezept `r` bei 100 % Takt (reellwertig)
- `e_i >= 0` – Rohfoerderung von Item `i` in Items/min
- `s_i >= 0` – Senke (Ueberschuss, AWESOME Sink, Entsorgung) fuer Item `i`

Stoechiometriematrix `S` mit `S(i,r)` = Netto-Rate von Item `i` durch eine Maschine
Rezept `r` bei 100 % Takt, in Items/min:

```
S(i,r) = (Ausgabemenge(r,i) - Eingabemenge(r,i)) * 60 / Dauer(r)
```

Bilanzgleichung je Item (Gleichheitsnebenbedingung):

```
S * x  +  e  -  s  =  d
```

`d` = geforderter Nettoausstoss (0 fuer Zwischenprodukte, Zielrate fuer das Zielitem).

Nebenbedingungen:

- `e_i <= Kapazitaet_i` – aus der verfuegbaren Node-Ausstattung (siehe `resources.json`)
- `s_i = 0` fuer Items, die nicht entsorgt werden duerfen (optional pro Item schaltbar)

Zielfunktionen (waehlbar, alle linear):

| Ziel | Vektor `c` |
|---|---|
| `rawMaterial` | Gewicht je Rohstoff auf `e` |
| `power` | `P_basis(r)` auf `x` |
| `buildings` | `1` auf `x` |

Geloest mit `linprog` aus der Optimization Toolbox.

### Was "minimiere Rohstoffeinsatz" heisst

Ohne Gewichtung ist das Ziel bedeutungslos: eine Einheit Uran waere so viel wert wie
eine Einheit Kalkstein, obwohl es auf der Karte 5 Uran-Nodes gibt und 94 Kalkstein-Nodes.

Zwei Gewichtungen stehen zur Wahl:

- `equal` - jede Einheit zaehlt 1. Ehrlich, aber blind.
- `scarcity` (Standard) - Gewicht = groesste Kartenkapazitaet der beteiligten Rohstoffe
  geteilt durch die eigene. Eisen bekommt 1, Kohle 2.18, Rohquarz 6.82, Uran 43.9.
  Rohstoffe ohne Kapazitaetsgrenze, praktisch nur Wasser, zaehlen 0.

Die Gewichtung ist keine Kosmetik: bei Quarzkristall kippt sie die Rezeptwahl. Nach
Knappheit gewinnt das Fused-Rezept, das Rohquarz gegen die reichlichere Kohle tauscht,
gleichgewichtet gewinnt das Standardrezept. `tests/tPlanner.m` haelt beide Faelle fest.

Der Bezugswert ist bewusst die groesste Kapazitaet **der im Problem vorkommenden**
Rohstoffe, nicht die globale. Damit sind die Gewichte innerhalb einer Anfrage
vergleichbar und haengen nicht davon ab, ob irgendwo Uran in der Datenbasis steht.

Was die Gewichtung *nicht* leistet: sie kennt keine Node-Positionen und keine
Transportwege. "Knapp" heisst hier "selten auf der Karte", nicht "weit weg von hier".

### Warum Overclock nicht ins LP gehoert

`(Takt/100)^1.321928` ist nichtlinear. Sobald der Takt Entscheidungsvariable wird, ist es
kein LP mehr. Deshalb:

1. LP loest in **Maschinen-Aequivalenten** (`x_r` darf 4.37 sein).
2. Ein Nachbearbeitungsschritt (`solve.Clocking`) verteilt `x_r` auf ganze Gebaeude:
   - `ceil(x_r)` Gebaeude bei `x_r/ceil(x_r)` Takt (gleichmaessig untertaktet), oder
   - `floor(x_r)` Gebaeude auf 100 % plus eines auf dem Rest, oder
   - `ceil(x_r / 2.5)` Gebaeude uebertaktet (minimale Gebaeudezahl, maximaler Strom).
3. Somersloops werden ebenfalls hier verteilt, nach Sloop-Budget und groesstem Nutzen.

Diese Trennung ist der Grund, warum die App ueberhaupt optimal rechnen kann. Sie aufzuweichen
ist der schnellste Weg, das Projekt in einen nichtlinearen Solver zu verwandeln, den MATLAB
ohne Global Optimization Toolbox nicht loest.

## Klassenuebersicht

### `+data`

| Klasse | Aufgabe |
|---|---|
| `Database` | laedt alle JSON-Dateien, cached sie, liefert Lookups. Einstiegspunkt. |
| `Item` | id, Name, Aggregatzustand, Stapelgroesse, Sink-Punkte |
| `Recipe` | id, Gebaeude, Dauer, Ein-/Ausgaben, `alternate`-Flag; Methode `ratesPerMinute()` |
| `Building` | id, Basisleistung, Slotzahlen, Sloop-Slots |
| `ResourceNode` | Ressource, Reinheit, Anzahl auf der Karte, zustaendiger Extraktor |

### `+model`

| Klasse | Aufgabe |
|---|---|
| `Constants` | `POWER_EXPONENT = 1.321928`, `MAX_CLOCK = 250`, Reinheitsfaktoren |
| `ClockSpeed` | Leistungsfaktor, Ratenfaktor, Taktverteilung auf n Gebaeude |
| `Somersloop` | Ausgabe- und Leistungsmultiplikator, Slotpruefung |
| `Extraction` | Foerderrate aus Reinheit, Miner-Stufe, Takt; Bandengpasspruefung |
| `Logistics` | Band- und Rohrstufen, `requiredBeltTier(rate)` |

### `+solve`

| Klasse | Aufgabe |
|---|---|
| `ProblemBuilder` | baut `S`, `d`, Schranken und Zielvektor aus `Database` und der Anfrage |
| `LpSolver` | ruft `linprog`, uebersetzt `exitflag` in sprechende Fehler |
| `Planner` | orchestriert das Ganze: Datenbasis -> Problem -> Loesung -> `SolveResult` |
| `Clocking` | Nachbearbeitung: Maschinen-Aequivalente zu ganzen Gebaeuden + Takt + Sloops |
| `SolveResult` | Ergebnisobjekt: Gebaeudeliste, Rohstoffe, Strom, Nebenprodukte, Warnungen |

`Planner.plan` ist der einzige Einstiegspunkt, den die UI kennen muss:

```matlab
db = satisfactory.data.Database.instance();
d  = struct("item", "reinforced-iron-plate", "ratePerMinute", 5);
r  = satisfactory.solve.Planner.plan(db, d, "Alternates", "alt-cast-screw");
disp(r.buildingTable())
```

### `+ui`

| Klasse | Aufgabe |
|---|---|
| `MainWindow` | `uifigure` mit `uigridlayout`, haelt `Database` und aktuelles `SolveResult` |
| `panel.SourcePanel` | Ressource, Reinheit, Miner-Stufe, Anzahl Nodes – Vorwaertsmodus |
| `panel.TargetPanel` | Zielitem und Zielrate, Rezeptauswahl – Rueckwaertsmodus |
| `panel.ResultPanel` | `uitable` mit Gebaeuden, Kennzahlenleiste, Warnungen |
| `panel.SettingsPanel` | Alt-Rezepte an/aus, Bandstufe, Sloop-Budget, Zielfunktion |

UI-Klassen erben von `matlab.mixin.SetGet`-freiem `handle`; kein `App Designer`-Code,
keine generierten Callbacks. Jedes Panel bekommt seine Daten per Konstruktor, meldet
Aenderungen ueber ein Event zurueck an `MainWindow`. Kein Panel ruft den Solver selbst.

## Datenfluss einer Anfrage

```
UI-Eingabe
  -> solve.Planner
       -> solve.ProblemBuilder  (Database -> Matrizen)
       -> solve.LpSolver        (linprog -> x, e, s)
       -> solve.SolveResult     (Gebaeude, Rohstoffe, Ueberschuesse, Strom)
  -> solve.Clocking        (x -> ganze Gebaeude, Takt, Sloops)     [M4]
  -> model.Logistics       (Raten -> Bandstufen, Engpasswarnungen) [M4]
  -> ui.panel.ResultPanel                                          [M5]
```

## Bewusst nicht enthalten

- **Kein Speicherstand-Import.** Das Parsen von `.sav` ist ein eigenes Projekt.
- **Keine Kartenansicht.** Node-Positionen sind nicht in der Datenbasis, nur Anzahlen.
- **Keine Kraftwerksplanung in v1.** Generatoren skalieren linear und brauchen einen
  eigenen Pfad – siehe GAME_MECHANICS.md Abschnitt 2.
