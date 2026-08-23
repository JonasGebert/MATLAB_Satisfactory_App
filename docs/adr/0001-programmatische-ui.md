# ADR-0001: Programmatische UI statt App Designer

- **Status:** angenommen
- **Datum:** 2026-08-23

## Kontext

Die App braucht eine Desktop-Oberflaeche in MATLAB. Zwei Wege stehen zur Verfuegung:
App Designer mit `.mlapp`-Dateien oder programmatisch erzeugte `uifigure`-Klassen in `.m`.

Das Projekt liegt in Git und wird gemeinsam mit einem KI-Assistenten weiterentwickelt.

## Entscheidung

Die UI wird ausschliesslich programmatisch in `.m`-Klassen gebaut. `.mlapp` ist im Repo
verboten und in `.gitattributes` als binary markiert, falls doch eine Datei hereinrutscht.

## Begruendung

`.mlapp` ist ein ZIP-Container mit XML und serialisiertem Code darin. Konsequenzen:

- Git speichert bei jeder Aenderung einen neuen Blob. Ein Ein-Zeilen-Fix am Callback
  erzeugt denselben Diff wie ein Komplettumbau: keinen lesbaren.
- Merges sind unmoeglich. Zwei parallele Aenderungen bedeuten, dass eine verworfen wird.
- Ein Assistent kann die Datei nicht editieren. Jede UI-Aenderung muesste manuell im
  App Designer nachgebaut werden – der Flaschenhals des gesamten Projekts.
- Code-Review am UI-Verhalten faellt aus.

Programmatische UI kostet dafuer: mehr Tipparbeit fuer Layout, kein visuelles Editieren.
Mit `uigridlayout` ist der Layoutcode aber kompakt und liest sich besser als der
absolut positionierte Code, den App Designer erzeugt.

## Konsequenzen

- Layout ueber `uigridlayout` mit `RowHeight`/`ColumnWidth`, nie absolute Pixelpositionen.
- Jedes Panel ist eine eigene Klasse mit klarer Konstruktorschnittstelle, damit sie
  einzeln instanziiert und getestet werden kann.
- Kein visuelles WYSIWYG. Wer ein Layout sehen will, startet die App.
- Callbacks sind normale Methoden, keine generierten Stubs – damit testbar.
