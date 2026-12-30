#!/bin/bash
# Baut das Windows-Programm aus dem jetzigen Stand und legt es mit Startanleitung in den Projektordner (export/).
# Mit ZIEL=/ein/ordner landet es erst woanders, zum Prüfen vor dem Ausliefern.
# Nur nach bestandenen Tests aufrufen: dort liegt immer der letzte geprüfte Stand.
set -e
cd "$(dirname "$0")/.."; Z=${ZIEL:-/mnt/project-files/bauchnabel/export}; mkdir -p bau/Nabelschau $Z
godot --headless --path . --export-release Windows bau/Nabelschau/Nabelschau.exe 2>&1 | grep -E "ERROR|SCRIPT" || true
cat > bau/Nabelschau/LIES-MICH.txt <<T
NABELSCHAU  -  Stand $(date +%d.%m.%Y), $(git rev-parse --short HEAD)

STARTEN
1. Die ZIP-Datei mit Rechtsklick entpacken ("Alle extrahieren").
2. Nabelschau.exe doppelklicken.
3. Zeigt Windows "Der Computer wurde geschützt": auf "Weitere Informationen", dann "Trotzdem ausführen".
   Das kommt, weil das Programm nicht gekauft signiert ist.
Beim ersten Start misst das Spiel im Hauptmenü ein paar Sekunden lang deinen Rechner und stellt die Grafik ein.

STEUERUNG
WASD laufen, Maus umsehen, Leertaste springen
Linke Maustaste: aufheben, saugen, schneiden
Rechte Maustaste: in die Mühle werfen oder schießen
1 Sauger, 2 Schere, Rasierer, Harke oder Hammer (je nach Schicht), E benutzen
Tab Werkstatt (oder zur Tafel im Lager laufen), Esc Pause
R alles zurückkaufen (nach dem Großen Nieser), Q halten und loslassen: klebriges Seil (Rotzrakete)
F Fusseln pressen, T Fangtrichter versetzen, G Sprengbrause werfen, Umschalt auf Wollsocken rutschen
V Tauchpumpe setzen, C kitzeln, 3 Kitzelfeder, 4 Fusselangel (alles ab dem Schlammsee)
C halten: Luft in Klumpen pusten, Umschalt halten: klettern, Umschalt und T: Schleimrutsche, 5 Eislawine (ab der Kaugummihöhle)
Alles nach und nach: Das Spiel sagt dir, wenn etwas Neues dazukommt.
DEN GROSSEN NIESER GLEICH ANSEHEN
Grosser-Nieser-ausprobieren.bat doppelklicken. Das Spiel startet kurz davor, dein eigener Spielstand bleibt unberührt.
Die Pfefferkanone steht am Nabelrand: E laden, E zielen, linke Maustaste auf Brunos Nase. Dann E festhalten!

F3 zeigt die Bilder je Sekunde

ZU ZWEIT BIS VIERT
Einer startet das Spiel, öffnet mit Esc das Menü und gibt die Partie frei. Die anderen tragen im Hauptmenü seine Adresse ein.

RUCKELT ES?
Einstellungen, Grafik auf "Mittel" oder "Niedrig".
T
printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" Nabelschau.exe -- probe=nieser\r\n' > bau/Nabelschau/Grosser-Nieser-ausprobieren.bat
cp bau/Nabelschau/LIES-MICH.txt $Z/
(cd bau && rm -f Nabelschau-Windows.zip && python3 -c "import shutil;shutil.make_archive('Nabelschau-Windows','zip','.','Nabelschau')")
cp bau/Nabelschau-Windows.zip $Z/
ls -la $Z
