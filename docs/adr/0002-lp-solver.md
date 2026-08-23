# ADR-0002: Produktionsketten als lineares Programm

- **Status:** angenommen
- **Datum:** 2026-08-23

## Kontext

Die App muss aus einer Zielrate die noetigen Gebaeude ableiten. Die verbreitete Loesung
in Web-Rechnern ist rekursives Aufsplitten des Bedarfs entlang des Rezeptbaums.

## Entscheidung

Die Kette wird als lineares Programm formuliert und mit `linprog` (Optimization Toolbox)
geloest. Der Rekursionsansatz wird nicht implementiert.

## Begruendung

Der Baum bricht an drei Stellen, die in Satisfactory nicht Randfaelle sind:

1. **Zyklen.** Alt-Rezepte fuer Kunststoff und Kautschuk erzeugen einander als Nebenprodukt.
   Aluminium-Scrap gibt Wasser zurueck. Ein Baum laeuft endlos oder rechnet falsch.
2. **Rezeptwahl.** Bei mehreren Wegen zum selben Item muss ein Baum eine Heuristik raten.
   Ein LP waehlt die Kombination, die eine explizite Zielfunktion minimiert.
3. **Knappe Ressourcen.** "Ich habe nur diese drei Kupfer-Nodes" ist eine Ungleichung.
   Ein Baum kennt keine Nebenbedingungen.

Der Preis ist die Abhaengigkeit von der Optimization Toolbox und ein Ergebnis, das nicht
mehr als Baum, sondern als Gebaeudeliste vorliegt. Beides ist akzeptabel: die Toolbox ist
in akademischen Lizenzen enthalten, und eine Gebaeudeliste ist das, was man beim Bauen
tatsaechlich braucht.

## Konsequenzen

- Optimization Toolbox ist harte Voraussetzung. `startup.m` prueft das und meldet es
  verstaendlich, statt spaeter an einem `Undefined function 'linprog'` zu scheitern.
- Zielfunktion ist Nutzerentscheidung, nicht Implementierungsdetail: Rohstoff, Strom
  oder Gebaeudezahl minimieren fuehren zu verschiedenen, alle korrekten Loesungen.
- Nebenprodukte brauchen explizite Senkenvariablen. "Ignorieren" ist keine Option,
  weil eine Raffinerie mit verstopftem Nebenproduktausgang im Spiel komplett stoppt.
- `linprog` liefert reellwertige Loesungen. Ganzzahlige Gebaeudezahlen entstehen erst
  in der Nachbearbeitung – siehe ADR-0003 und ARCHITECTURE.md.
