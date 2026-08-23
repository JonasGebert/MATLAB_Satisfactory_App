# ADR-0003: Der Takt bleibt ausserhalb des LP

- **Status:** angenommen, am 2026-08-23 korrigiert
- **Datum:** 2026-08-23

## Kontext

Overclocking (1–250 %) und Somersloop-Verstaerkung veraendern Durchsatz und Leistung.
Es liegt nahe, sie als Entscheidungsvariablen in den Solver zu geben, damit dieser
"die beste Konfiguration" findet.

## Entscheidung

Das LP rechnet ausschliesslich in Maschinen-Aequivalenten bei 100 % Takt ohne Somersloops.
Takt, Power Shards und Somersloops werden in einem nachgelagerten Schritt (`solve.Clocking`)
auf die Loesung verteilt.

## Begruendung

Die Leistungsformel ist `P = P_basis * (1 + Slots)^2 * (Takt/100)^1.321928`. Beide Faktoren
sind nichtlinear in der Entscheidungsvariablen. Sobald der Takt frei waehlbar wird, ist das
Problem kein LP mehr, und MATLAB braucht `fmincon` oder die Global Optimization Toolbox –
mit deutlich schlechterer Laufzeit, ohne Optimalitaetsgarantie und mit einer weiteren
Toolbox-Abhaengigkeit.

Zugleich ist die Trennung sachlich sauber: der **Durchsatz** einer Kette ist unabhaengig
davon, ob man ihn mit 4 Maschinen auf 100 % oder 2 auf 200 % erzeugt. Nur Leistung und
Gebaeudezahl unterscheiden sich – genau das, was der Nachbearbeitungsschritt abwaegt.

## Konsequenzen

- `x_r` aus dem LP ist reellwertig und darf 4.37 sein. Das ist kein Fehler, sondern die
  Eingabe des naechsten Schritts.
- `solve.Clocking` bietet mindestens drei Strategien: gleichmaessig untertakten,
  volle Maschinen plus Rest, oder minimale Gebaeudezahl durch Uebertakten.
- Die Leistungszahl im Ergebnis kommt immer aus dem Nachbearbeitungsschritt, nie aus dem LP.

## Korrektur vom 2026-08-23: Somersloops gehoeren doch ins LP

Die erste Fassung dieses ADR hat Takt und Somersloops in einen Topf geworfen. Das war falsch.

Untertakten aendert **nur** Maschinenzahl und Leistung. Der Materialdurchsatz pro Minute
bleibt gleich, die Rohstoffbilanz aendert sich nicht. Deshalb ist der Takt sauber
nachgelagert.

Somersloops verdoppeln den **Ausgang bei unveraendertem Eingang**. Damit aendert sich die
Stoechiometrie: eine besloopte Schmelze macht aus 30 Erz 60 Barren statt 30. Das ist keine
Umverteilung derselben Kette, sondern eine andere Kette mit anderem Rohstoffbedarf. Ein
Nachbearbeitungsschritt kann das nicht nachtraeglich einrechnen, ohne die Loesung zu
verfaelschen.

Richtig waere: jede Kombination aus Rezept und Sloop-Zahl wird eine **eigene Spalte** im
LP. Ein Rezept mit 2 Slots ergibt drei Spalten (0, 1, 2 Sloops) mit entsprechend
skalierten Ausgaben und Leistungen. Das Sloop-Budget wird eine lineare Nebenbedingung
`sum(sloopsProMaschine * x) <= Budget`. Das bleibt ein LP, und der Solver entscheidet
selbst, wo sich Sloops lohnen.

Umgesetzt am 2026-08-23. `ProblemBuilder` spannt je Rezept eine Spalte pro moeglicher
Sloop-Zahl auf, `solve.Clocking` verteilt nur noch den Takt.

Ein Rest bleibt und wird gemeldet statt versteckt: das LP rechnet mit gebrochenen
Maschinen, ein Somersloop ist aber unteilbar. Wenn das LP 0.25 Maschinen mit einem Sloop
bestueckt, steckt nach dem Aufrunden auf ein Gebaeude ein ganzer Sloop drin. `Clocking`
zaehlt den tatsaechlichen Verbrauch nach und warnt, sobald er ueber dem Budget liegt.
Sauber loesen liesse sich das nur mit ganzzahligen Maschinenzahlen, also `intlinprog`
statt `linprog` - deutlich teurer und fuer den Nutzen nicht noetig, solange die
Abweichung sichtbar ist.
- Die Leistungszahl im Ergebnis kommt immer aus dem Nachbearbeitungsschritt, nie aus dem LP.
