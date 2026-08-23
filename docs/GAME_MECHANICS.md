# Spielmechanik – belegte Formeln und Werte

Einzige Quelle der Wahrheit fuer alles, was die App rechnet. Code darf keine Spielzahl
enthalten, die hier nicht steht. Stand: Spielversion 1.1, geprueft am 2026-08-23 gegen
das offizielle Wiki (`satisfactory.wiki.gg`).

Kennzeichnung: **[belegt]** = direkt aus dem Wiki zitiert, **[plausibel]** = starke
Ableitung aus belegten Werten, **[geraten]** = Luecke, muss noch geprueft werden.

---

## 1. Foerderung (Miner)

### 1.1 Grundformel

```
Rate [Items/min] = Reinheitsfaktor * Grundrate(Miner-Stufe) * (Takt / 100)
```

**[belegt]** Reinheitsfaktoren:

| Reinheit | Faktor |
|---|---|
| unrein (impure) | 0.5 |
| normal | 1.0 |
| rein (pure) | 2.0 |

**[belegt]** Grundraten bei 100 % Takt, Items/min:

| Miner | unrein | normal | rein |
|---|---|---|---|
| Mk.1 | 30 | 60 | 120 |
| Mk.2 | 60 | 120 | 240 |
| Mk.3 | 120 | 240 | 480 |

**[belegt]** Alle Erzarten foerdern gleich schnell – nur die Reinheit zaehlt.

### 1.2 Leistungsaufnahme Miner

**[belegt]** Basis bei 100 %: Mk.1 = 5 MW, Mk.2 = 15 MW, Mk.3 = 45 MW.
Wiki-Tabelle zur Gegenprobe (gerundet):

| Miner | 50 % | 100 % | 150 % | 200 % | 250 % |
|---|---|---|---|---|---|
| Mk.1 | 2.0 | 5.0 | 8.5 | 12.5 | 16.8 |
| Mk.2 | 6.0 | 15.0 | 25.6 | 37.5 | 50.4 |
| Mk.3 | 18.0 | 45.0 | 76.9 | 112.5 | 151.1 |

### 1.3 Wichtiger Engpass

**[belegt]** Jeder Miner hat **genau einen** Bandausgang. Damit ist die real abfliessende
Rate `min(Foerderrate, Banddurchsatz)`. Ein Mk.3 auf einem reinen Node (480/min) braucht
mindestens Band Mk.5 (780/min) – auf Mk.4 (480/min) passt es exakt, auf Mk.3 (270/min)
verliert man 44 % der Foerderung. Die App muss das anzeigen, sonst rechnet sie Luftschloesser.

---

## 2. Takt (Overclock / Underclock)

**[belegt]** Wertebereich 1 % bis 250 %, Eingabe bis 4 Nachkommastellen.
**[belegt]** Maximal 3 Power Shards pro Gebaeude, jeder hebt das Limit um 50 %
(100 % Basis + 3 x 50 % = 250 %).

**[belegt]** Leistungsexponent fuer Produktionsgebaeude und Extraktoren: **1.321928**
(seit Patch 0.7.0.0, vorher 1.6).

**[plausibel]** Der Wert ist `log2(2.5) = 1.3219280948873623`. Das ist kein Zufall: bei
250 % Takt liegt der Verbrauch damit bei exakt `2.5^log2(2.5)`-fach. Im Code als benannte
Konstante fuehren, nicht als Literal.

**[belegt]** **Generatoren sind die Ausnahme** – sie skalieren linear (Exponent 1.0).
Wer Kraftwerke in die App aufnimmt, braucht dafuer einen eigenen Pfad.

---

## 3. Somersloop / Produktionsverstaerkung

**[belegt]** Ausgabemultiplikator:

```
Ausgabe = Basisausgabe * (1 + belegteSlots / GesamtSlots)
```

Der Eingang bleibt unveraendert – Somersloops verdoppeln maximal den Output ohne Mehrverbrauch
an Zutaten.

| Slots im Gebaeude | Zuwachs pro Sloop |
|---|---|
| 1 | +100 % |
| 2 | +50 % |
| 4 | +25 % |

**[belegt]** Leistungsmultiplikator:

```
Leistungsfaktor = (1 + belegteSlots / GesamtSlots)^2
```

**[belegt]** Gesamtformel Leistungsaufnahme:

```
P [MW] = P_basis * (1 + belegteSlots/GesamtSlots)^2 * (Takt/100)^1.321928
```

Voll besloopte Maschine: 2x Output bei 4x Leistung.

**[belegt]** Slots pro Gebaeude:

| Gebaeude | Sloop-Slots |
|---|---|
| Konstruktor, Schmelze | 1 |
| Assembler, Giesserei, Raffinerie, Konverter | 2 |
| Fertiger, Mixer, Teilchenbeschleuniger, Quantenkodierer | 4 |
| Miner, Wasserextraktor, Oelextraktor, Verpacker | 0 (nicht verstaerkbar) |

**[belegt]** Es gibt 106 Somersloops im Spiel – eine endliche Ressource. Die App sollte ein
Sloop-Budget mitfuehren koennen, sonst plant sie mit Bauteilen, die es nicht gibt.

---

## 4. Produktionsgebaeude

Leistung bei 100 % Takt, Slots.

| Gebaeude | P [MW] | Band ein | Band aus | Rohr ein | Rohr aus | Sloops | Beleg |
|---|---|---|---|---|---|---|---|
| Schmelze (Smelter) | 4 | 1 | 1 | 0 | 0 | 1 | [belegt] |
| Konstruktor (Constructor) | 4 | 1 | 1 | 0 | 0 | 1 | [belegt] |
| Assembler | 15 | 2 | 1 | 0 | 0 | 2 | [belegt] |
| Giesserei (Foundry) | 16 | 2 | 1 | 0 | 0 | 2 | [belegt] |
| Fertiger (Manufacturer) | 55 | 4 | 1 | 0 | 0 | 4 | [belegt] |
| Raffinerie (Refinery) | 30 | 1 | 1 | 1 | 1 | 2 | [belegt] |
| Verpacker (Packager) | 10 | 1 | 1 | 1 | 1 | 0 | [plausibel] |
| Mixer (Blender) | 75 | 2 | 1 | 2 | 1 | 4 | [plausibel] |
| Teilchenbeschleuniger | variabel (250–1500) | 2 | 1 | 1 | 0 | 4 | [geraten] |
| Quantenkodierer | variabel | 3 | 1 | 1 | 0 | 4 | [geraten] |
| Konverter | variabel (100–400) | 2 | 1 | 0 | 1 | 2 | [geraten] |

Gegenprobe Giesserei (Wiki-Tabelle): 16 / 27.35 / 40 / 53.72 MW bei 100/150/200/250 %.
Nachrechnen: `16 * 2.5^1.321928 = 53.72` – Formel stimmt. **[belegt]**

Gegenprobe Raffinerie: 30 MW bei 100 %, 100.73 MW bei 250 %. `30 * 2.5^1.321928 = 100.73`. **[belegt]**

**Variable Leistung** (Teilchenbeschleuniger, Quantenkodierer, Konverter) ist rezeptabhaengig
und schwankt im Betrieb. Diese Gebaeude sind fuer v1 **ausgeklammert** – das Datenmodell muss
das Feld aber vorsehen (`powerMW` als `[min max]`-Paar zulassen).

---

## 5. Fluid-Extraktion

**[belegt]** Wasserextraktor: 120 m^3/min bei 100 %, 20 MW, 1 Rohrausgang.
Bei 250 %: 300 m^3/min bei 67.2 MW – genau die Kapazitaet eines Rohrs Mk.1.

**[belegt]** Oelextraktor: 40 MW, Rate nach Reinheit:

| Reinheit | m^3/min |
|---|---|
| unrein | 60 |
| normal | 120 |
| rein | 240 |

Leistungstabelle: 6.4 / 16 / 27.35 / 40 / 68.37 / 100 / 134.31 MW bei 25/50/75/100/150/200/250 %.

**[geraten]** Resource Well Pressurizer und die Satelliten-Extraktoren: Pressurizer ca. 150 MW,
Satelliten je nach Reinheit 30 / 60 / 120 m^3/min. **Noch nicht geprueft** – siehe Offene Punkte.

---

## 6. Logistik-Durchsatz

**[belegt]** Foerderbaender, Items/min:

| Stufe | Mk.1 | Mk.2 | Mk.3 | Mk.4 | Mk.5 | Mk.6 |
|---|---|---|---|---|---|---|
| Durchsatz | 60 | 120 | 270 | 480 | 780 | 1200 |

**[belegt]** Rohre: Mk.1 = 300 m^3/min, Mk.2 = 600 m^3/min.

---

## 7. Ressourcen-Nodes auf der Karte

**[belegt]** Anzahl Nodes je Reinheit und maximale Foerderung (Miner Mk.3 bei 250 %,
Fluide entsprechend):

| Ressource | unrein | normal | rein | max/min |
|---|---|---|---|---|
| Eisenerz | 39 | 42 | 46 | 92 100 |
| Kupfererz | 13 | 29 | 13 | 36 900 |
| Kalkstein | 15 | 50 | 29 | 69 300 |
| Kohle | 15 | 31 | 16 | 42 300 |
| Caterium-Erz | 0 | 9 | 8 | 15 000 |
| Rohquarz | 3 | 7 | 7 | 13 500 |
| Schwefel | 6 | 5 | 5 | 10 800 |
| Bauxit | 5 | 6 | 6 | 12 300 |
| Uran | 3 | 2 | 0 | 2 100 |
| SAM | 10 | 6 | 3 | 10 200 |

**[belegt]** Rohoel: 10 unreine / 12 normale / 8 reine Nodes plus 8 / 6 / 4 Wells,
kombiniert maximal 12 600 m^3/min.

**[belegt]** Geysire: 9 unrein / 13 normal / 9 rein – nur fuer Geothermie, keine Foerderung.

**[belegt]** Alle Nodes sind unendlich, es gibt keine Erschoepfung.

---

## 8. Nebenprodukt-Falle

**[belegt]** Eine Raffinerie **stoppt komplett**, wenn ein Ausgang verstopft ist – auch wenn
nur das Nebenprodukt nicht abfliesst. Das ist der Grund, warum die App Nebenprodukte
ausdruecklich bilanzieren muss und nicht einfach ignorieren darf: eine rechnerisch korrekte
Kette, die Schweres Oelrestprodukt nicht entsorgt, steht im Spiel still.

Konsequenz fuer den Solver: jede Bilanzgleichung braucht eine explizite Senke pro Item,
und die Loesung muss ausweisen, welche Senke wie viel abfuehrt.

---

## 9. Offene Punkte

Werte, die noch geprueft werden muessen, bevor sie in `data/` mit `"verified": true` landen:

- [x] Resource Well Pressurizer und Stickstoff-Wells: geprueft am 2026-08-23.
- [ ] Rohoel-Wells als eigene Eintraege in resources.json (die Node-Zahlen stehen da, die Wells noch nicht).
- [ ] Verpacker und Mixer: Leistung und Slotzahlen direkt auf der jeweiligen Wiki-Seite gegenpruefen.
- [ ] Teilchenbeschleuniger / Quantenkodierer / Konverter: exakte Leistungsspannen je Rezept.
- [x] Rezepte der Grundketten und ihre Alt-Rezepte: 74 Stueck, alle einzeln gegen die Wiki-Itemseite geprueft (2026-08-23).
- [x] Schwefelsaeure, Petrolkoks, verdichtete Kohle und Stickstoff sind erfasst (2026-08-23).
- [ ] Verpackte Fluide (Verpacker) fehlen weiterhin.
- [ ] Kernkette, Ficsonium und Quantentechnik fehlen weiterhin komplett.
- [ ] Konverter- und Teilchenbeschleuniger-Rezepte fehlen (Leistung ist dort rezeptabhaengig).
- [ ] AWESOME-Sink-Punktwerte pro Item (fuer die Zielfunktion "minimiere Rohstoffwert").
- [ ] Foerderband-Lift-Durchsatz (im Wiki nicht in der Bandtabelle enthalten).

## Quellen

- Miner: https://satisfactory.wiki.gg/wiki/Miner
- Taktrate: https://satisfactory.wiki.gg/wiki/Clock_speed
- Produktionsverstaerkung: https://satisfactory.wiki.gg/wiki/Production_amplification
- Ressourcen-Nodes: https://satisfactory.wiki.gg/wiki/Resource_node
- Foerderbaender: https://satisfactory.wiki.gg/wiki/Conveyor_Belt
- Rohre: https://satisfactory.wiki.gg/wiki/Pipeline
- Gebaeudeseiten: Smelter, Constructor, Assembler, Foundry, Manufacturer, Refinery,
  Water_Extractor, Oil_Extractor (jeweils unter https://satisfactory.wiki.gg/wiki/)
