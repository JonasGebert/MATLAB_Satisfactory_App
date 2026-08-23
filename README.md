# MATLAB Satisfactory App

Ein Produktionsplaner fuer das Spiel **Satisfactory**, gebaut als MATLAB-Desktop-App.

Die App beantwortet zwei Fragen:

1. **Vorwaerts:** "Ich habe einen Eisenerz-Node mit Reinheit *rein* und einen Miner Mk.2 –
   wie viele Schmelzen und Konstruktoren speist der, und was kostet das an Strom?"
2. **Rueckwaerts:** "Ich will 60 verstaerkte Eisenplatten pro Minute –
   welche Gebaeude in welcher Anzahl, wie viel Erz, wie viel Strom?"

## Schnellstart

```matlab
cd <repo>
run('scripts/startup.m')     % Pfade setzen
satisfactory.ui.MainWindow   % App starten
```

Tests:

```matlab
run('tests/runAllTests.m')
```

## Anforderungen

| Komponente | Version | Pflicht |
|---|---|---|
| MATLAB | R2021b oder neuer (`uigridlayout`, `arguments`-Block) | ja |
| Optimization Toolbox | fuer `linprog` im Ketten-Solver | ja |
| Weitere Toolboxen | keine | – |

## Aufbau

```
data/    Kuratierte Spieldaten als JSON (items, buildings, recipes, resources)
docs/    Spielmechanik, Architektur, Datenschema, Roadmap, ADRs
src/     MATLAB-Paket +satisfactory (data / model / solve / ui / util)
tests/   Unit-Tests gegen die in docs/GAME_MECHANICS.md belegten Sollwerte
scripts/ startup.m, launchApp.m
tools/   Wartungsskripte (Datenvalidierung)
```

Die verbindlichen Regeln fuer Beitraege stehen in [CLAUDE.md](CLAUDE.md),
die Spielformeln mit Quellenangabe in [docs/GAME_MECHANICS.md](docs/GAME_MECHANICS.md).

## Stand

Geruest steht, Kernformeln (Takt, Foerderung, Somersloop) sind implementiert und getestet.
Solver und UI sind als Skelett angelegt - siehe [docs/ROADMAP.md](docs/ROADMAP.md).

## Datenstand

Spielversion **1.1**. 112 Rezepte (48 Standard, 64 Alt-Rezepte), 60 Items, 18 Gebaeude -
jeder Eintrag einzeln gegen die Wiki-Seite des jeweiligen Items geprueft, Stand 2026-08-23.
Jede Datei nennt in `_meta` ihre Quellen und ihren Pruefstand.

Abgedeckt sind die Ketten von Erz bis Turbomotor, Supercomputer und schwerem modularem
Rahmen, einschliesslich Schwefelsaeure, Petrolkoks, Aluminium und Stickstoff aus
Resource Wells.

Was fehlt: Kernkette, Ficsonium und Quantentechnik, verpackte Fluide sowie die Rezepte
von Konverter und Teilchenbeschleuniger. Die Liste steht in
[docs/GAME_MECHANICS.md](docs/GAME_MECHANICS.md) unter "Offene Punkte".
