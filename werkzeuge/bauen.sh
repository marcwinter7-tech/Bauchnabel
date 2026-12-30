#!/bin/bash
# Baut das Windows-Programm aus dem jetzigen Stand und legt es mit Startanleitung in den Projektordner (export/).
# Mit ZIEL=/ein/ordner landet es erst woanders, zum Prüfen vor dem Ausliefern.
# Mit TEILE=1 kommen Modelle, Bilder und Klänge in eigene Dateien neben die ZIP (werkzeuge/teilen.py), die ZIP bleibt klein.
# Nur nach bestandenen Tests aufrufen: dort liegt immer der letzte geprüfte Stand.
set -e
cd "$(dirname "$0")/.."; Z=${ZIEL:-/mnt/project-files/bauchnabel/export}; mkdir -p bau/Nabelschau $Z
godot --headless --path . --import > /dev/null 2>&1 || true
godot --headless --path . res://werkzeuge/vorab.tscn 2>&1 | grep "^Vorab: .*gespeichert"
python3 -c "import zstandard" 2> /dev/null || pip install -q zstandard
python3 werkzeuge/packen.py # Modelle verlustfrei dichter packen, halbiert ihren Platz
# Nicht --headless: Nur mit (gerechneter) Grafikkarte übersetzt Godot die Shader schon hier. Sonst muss das jeder Rechner beim ersten Start selbst tun
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --display-driver x11 --rendering-driver vulkan --audio-driver Dummy --export-release Windows bau/Nabelschau/Nabelschau.exe > bau/export.txt 2>&1 || true
grep -E "ERROR|SCRIPT" bau/export.txt | grep -v "p_pass\|p_name.is_empty" || true # die beiden meldet Godot selbst beim Durchsehen der Partikel, harmlos
[ -z "$TEILE" ] || python3 werkzeuge/teilen.py bau/Nabelschau/Nabelschau.exe $Z
N=$(ls $Z/Nabelschau-Inhalt-*.pck 2> /dev/null | wc -l)
ANFANG=; [ -z "$TEILE" ] || ANFANG="Das Spiel besteht jetzt aus $((N + 1)) Dateien: der kleinen ZIP-Datei und $N großen Dateien mit Modellen und Klängen.
Die großen lädst du nur EINMAL. Beim nächsten Stand brauchst du meistens nur die kleine ZIP-Datei neu.

1. Alle $((N + 1)) Dateien laden und im Ordner Downloads liegen lassen:
      Nabelschau-Windows.zip
$(cd $Z; ls Nabelschau-Inhalt-*.pck | sed 's/^/      /')
2. Nabelschau-Windows.zip mit Rechtsklick entpacken (\"Alle extrahieren\"). Die großen Dateien NICHT anfassen, das Spiel findet sie in Downloads.
"
[ -z "$TEILE" ] && ANFANG='1. Die ZIP-Datei mit Rechtsklick entpacken ("Alle extrahieren").
2. Am besten in einen neuen Ordner.
'
cat > bau/Nabelschau/LIES-MICH.txt <<T
NABELSCHAU  -  Stand $(date +%d.%m.%Y), $(git rev-parse --short HEAD)

STARTEN
${ANFANG}3. Im entpackten Ordner Nabelschau.exe doppelklicken.
4. Zeigt Windows "Der Computer wurde geschützt": auf "Weitere Informationen", dann "Trotzdem ausführen".
   Das kommt, weil das Programm nicht gekauft signiert ist.
Fehlt eine Datei, sagt dir das Spiel beim Start genau, welche. Dein alter Spielstand läuft weiter.
Die Grafik steht auf "Hoch". Umstellen kannst nur du, in den Einstellungen.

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
X Röntgenbrille, Y halten: Angelhaken, B Schwungfeder, H Fund versteigern (ab der Fundgrube)
6 Milbenpfeife, N Reitmilbe rufen und aufsteigen, K beim Feilschen einschlagen (ab der Milbenstadt)
2 Gasballon, rechte Maustaste Funken werfen, E Laufsauger und Bohnenkanone am Trichter (ab den Pupsschloten)
2 Laserpointer, noch einmal 2 Taschenspiegel, E Laser auf den Ständer stellen, Leertaste in der Luft halten: segeln (ab dem Kristallsalz)
5 umgebautes Werkzeug (Umbaubank im Lager), mittlere Maustaste: Überdruck am Sauger
Alles nach und nach: Das Spiel sagt dir, wenn etwas Neues dazukommt.

DEN GROSSEN NIESER GLEICH ANSEHEN
Grosser-Nieser-ausprobieren.bat doppelklicken. Das Spiel startet kurz davor, dein eigener Spielstand bleibt unberührt.
Die Pfefferkanone steht am Nabelrand: E laden, E zielen, linke Maustaste auf Brunos Nase. Dann E festhalten!

ALLES AUSPROBIEREN (ADMIN-MODUS)
Esc, dann Admin-Modus. Dort kannst du fliegen, in jede Schicht springen und den Skilltree freischalten.
F1 Admin-Menü, F2 fliegen, F4 Anzeige weg. Dein echter Spielstand bleibt dabei unberührt.
Ab Schicht 11 wartet Rocko. Er ist noch im Bau, darum geht es dort nur im Admin-Modus hin, manche Sachen sind Platzhalter.

F3 zeigt, wie flüssig es läuft: Bilder je Sekunde, Ruckler, Grafikkarte und Prozessor

ZU ZWEIT BIS VIERT
Einer startet das Spiel, öffnet mit Esc das Menü und gibt die Partie frei. Die anderen tragen im Hauptmenü seine Adresse ein.

RUCKELT ES?
Bitte F3 drücken und ein Bildschirmfoto davon schicken.
In den Einstellungen gibt es fertige Stufen, viele Einzelregler und eine Begrenzung der Bilder je Sekunde.
T
printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" Nabelschau.exe -- probe=nieser\r\n' > bau/Nabelschau/Grosser-Nieser-ausprobieren.bat
cp bau/Nabelschau/LIES-MICH.txt $Z/
(cd bau && rm -f Nabelschau-Windows.zip && python3 -c "import shutil;shutil.make_archive('Nabelschau-Windows','zip','.','Nabelschau')")
cp bau/Nabelschau-Windows.zip $Z/
ls -la $Z
