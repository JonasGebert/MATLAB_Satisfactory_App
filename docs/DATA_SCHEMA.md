# Datenschema

Alle Dateien in `data/` sind UTF-8-JSON und tragen einen `_meta`-Block:

```json
"_meta": {
  "gameVersion": "1.1",
  "checkedAgainst": "https://satisfactory.wiki.gg/wiki/...",
  "checkedOn": "2026-08-23",
  "complete": false
}
```

`complete: false` heisst: die Datei ist korrekt, aber nicht vollstaendig. Das ist der
erlaubte Zustand. Falsch befuellt ist es nie.

IDs sind durchgehend `kebab-case` und ueber alle Dateien hinweg stabil. Eine ID wird nie
umbenannt, nur ergaenzt – sonst brechen Rezeptreferenzen still.

---

## items.json

```json
{
  "id": "iron-ore",
  "name": "Iron Ore",
  "nameDe": "Eisenerz",
  "form": "solid",
  "category": "raw",
  "stackSize": 100,
  "sinkPoints": 1,
  "verified": true
}
```

| Feld | Typ | Bedeutung |
|---|---|---|
| `form` | `"solid"` \| `"fluid"` \| `"gas"` | bestimmt Band vs. Rohr |
| `category` | `"raw"` \| `"ingot"` \| `"part"` \| `"fluid"` \| `"nuclear"` \| `"special"` | nur fuer UI-Gruppierung |
| `sinkPoints` | Zahl \| `null` | AWESOME-Sink-Wert, `null` wenn nicht versenkbar |

`form: "fluid"` bedeutet fuer den Solver: Mengen in m^3/min statt Items/min. Die Zahl
ist dieselbe, die Einheit nicht – die UI muss sie unterschiedlich beschriften.

---

## buildings.json

```json
{
  "id": "smelter",
  "name": "Smelter",
  "nameDe": "Schmelze",
  "category": "manufacturer",
  "powerMW": 4,
  "somersloopSlots": 1,
  "ports": { "beltIn": 1, "beltOut": 1, "pipeIn": 0, "pipeOut": 0 },
  "verified": true
}
```

- `powerMW` ist die Aufnahme bei 100 % Takt ohne Somersloops.
  Fuer Gebaeude mit variabler Leistung ist ein Array `[min, max]` erlaubt.
- `category`: `"extractor"` \| `"manufacturer"` \| `"generator"` \| `"logistics"`.
- `ports` begrenzt, wie viele verschiedene Zutaten ein Rezept haben darf.
  `tools/validateData.m` prueft das gegen jedes Rezept.

---

## recipes.json

```json
{
  "id": "iron-ingot",
  "name": "Iron Ingot",
  "nameDe": "Eisenbarren",
  "building": "smelter",
  "durationSec": 2,
  "alternate": false,
  "inputs":  [ { "item": "iron-ore",   "amount": 1 } ],
  "outputs": [ { "item": "iron-ingot", "amount": 1 } ],
  "verified": true
}
```

**`amount` ist die Menge pro Durchlauf, nicht pro Minute.** Die Rate ergibt sich zu
`amount * 60 / durationSec`. Diese Umrechnung passiert **einmal** beim Laden in
`data.Recipe.ratesPerMinute()` und nirgends sonst.

Regeln:

- `id` ist eindeutig ueber alle Rezepte, auch ueber Alt-Rezepte hinweg.
  Alt-Rezepte bekommen das Praefix `alt-` (`alt-pure-iron-ingot`).
- `alternate: true` bedeutet: nur verfuegbar, wenn der Nutzer das Rezept freigeschaltet hat.
  Der Solver bekommt eine Whitelist uebergeben, die Datenbasis filtert nicht selbst.
- Mehrere Ausgaben sind erlaubt und normal (Nebenprodukte). Der erste Eintrag ist das
  Hauptprodukt und bestimmt die Anzeige.

---

## resources.json

```json
{
  "id": "iron-ore",
  "extractor": "miner",
  "nodes": { "impure": 39, "normal": 42, "pure": 46 },
  "maxRatePerMinute": 92100,
  "verified": true
}
```

`nodes` ist die Anzahl auf der Standardkarte. Die App nutzt das zweifach: als
Obergrenze im Solver (`e_i <= Kapazitaet`) und als Realitaetscheck in der Anzeige
("diese Kette braucht 61 % aller Kupfer-Nodes der Karte").

Zusaetzlich enthaelt die Datei die globalen Foerdertabellen:

- `purityFactors` – 0.5 / 1.0 / 2.0
- `miners` – Grundrate und Leistung je Miner-Stufe
- `fluidExtractors` – Wasser- und Oelextraktor mit Raten je Reinheit

Damit steht in `resources.json` alles, was Abschnitt 1 und 5 von GAME_MECHANICS.md
beschreibt – der Code liest es, statt es zu kennen.

---

## logistics.json

Band- und Rohrstufen mit Durchsatz. Getrennt von `buildings.json`, weil Baender keine
Rezepte ausfuehren und im Solver nur als Obergrenze auftauchen.

---

## Validierung

`tools/validateData.m` prueft und bricht bei Verstoss ab:

1. Alle IDs eindeutig innerhalb ihrer Datei.
2. Jede `item`-Referenz in `recipes.json` existiert in `items.json`.
3. Jede `building`-Referenz existiert in `buildings.json`.
4. Kein Rezept hat mehr Eingaben, als das Gebaeude Ports hat (getrennt fest/fluessig).
5. `durationSec > 0`, alle `amount > 0`.
6. Jede Ressource in `resources.json` existiert als Item mit `category: "raw"`.
7. Kein Item ohne Rezept **und** ohne Eintrag in `resources.json` (sonst unerreichbar).

Punkt 7 findet die haeufigste Datenluecke: ein Rezept verweist auf eine Zutat, die
niemand herstellt und die kein Rohstoff ist. Der Solver meldet das sonst nur als
"infeasible", was nichts erklaert.
