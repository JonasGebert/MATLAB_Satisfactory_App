# ADR-0003: Takt und Somersloops bleiben ausserhalb des LP

- **Status:** angenommen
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
- Somersloop-Verteilung ist ein Rucksackproblem auf dem Sloop-Budget (106 Stueck im Spiel).
  Fuer v1 genuegt eine gierige Heuristik "grosse Basisleistung zuerst"; wenn das nicht
  reicht, ist das ein *eigenes* kleines ILP, nicht Teil des Kettenproblems.
- Die Leistungszahl im Ergebnis kommt immer aus dem Nachbearbeitungsschritt, nie aus dem LP.
