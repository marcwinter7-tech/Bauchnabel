#!/bin/bash
# Baut das Windows-Programm aus dem jetzigen Stand und legt es mit Startanleitung in den Projektordner (export/).
# Mit ZIEL=/ein/ordner landet es erst woanders, zum Prüfen vor dem Ausliefern.
# Mit TEILE=1 kommen Modelle, Bilder und Klänge in eigene Dateien neben die ZIP (werkzeuge/teilen.py), die ZIP bleibt klein.
# Nur nach bestandenen Tests aufrufen: dort liegt immer der letzte geprüfte Stand.
# An die Spieler geht es erst danach mit werkzeuge/veroeffentlichen.py.
set -e
cd "$(dirname "$0")/.."; Z=${ZIEL:-/mnt/project-files/bauchnabel/export}; mkdir -p bau/Nabelschau $Z
godot --headless --path . --import > /dev/null 2>&1 || true
godot --headless --path . res://werkzeuge/vorab.tscn 2>&1 | grep "^Vorab: .*gespeichert"
python3 -c "import zstandard" 2> /dev/null || pip install -q zstandard
python3 werkzeuge/packen.py # Modelle verlustfrei dichter packen, halbiert ihren Platz
# Nicht --headless: Nur mit (gerechneter) Grafikkarte übersetzt Godot die Shader schon hier. Sonst muss das jeder Rechner beim ersten Start selbst tun
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json} xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --display-driver x11 --rendering-driver vulkan --audio-driver Dummy --export-release Windows bau/Nabelschau/Nabelschau.exe > bau/export.txt 2>&1 || true
grep -E "ERROR|SCRIPT" bau/export.txt | grep -v "p_pass\|p_name.is_empty" || true # die beiden meldet Godot selbst beim Durchsehen der Partikel, harmlos
# Das vorige Programm hilft, das Update klein zu halten
VORIGES=; rm -rf bau/voriges
if [ -n "$TEILE" ] && [ -f $Z/Nabelschau-Windows.zip ]; then python3 -c "import sys,zipfile;zipfile.ZipFile(sys.argv[1]).extract('Nabelschau/Nabelschau.exe','bau/voriges')" $Z/Nabelschau-Windows.zip; VORIGES=bau/voriges/Nabelschau/Nabelschau.exe; fi
[ -z "$TEILE" ] || python3 werkzeuge/teilen.py bau/Nabelschau/Nabelschau.exe $Z $VORIGES
rm -rf bau/voriges
N=$(ls $Z/Nabelschau-Inhalt-*.pck 2> /dev/null | wc -l)
ANFANG=; [ -z "$TEILE" ] || ANFANG="Das machst du nur dieses eine Mal von Hand. Danach holt sich das Spiel alles Neue selbst.

1. Nabelschau-Windows.zip laden.
   Dazu gehören $N große Dateien mit Modellen und Klängen. Hast du sie schon in Downloads, brauchst du sie nicht noch einmal:
$(cd $Z; ls Nabelschau-Inhalt-*.pck | sed 's/^/      /')
   Fehlen sie dir, lade sie einmal dazu. Sie bleiben, wie sie sind, einfach im Ordner Downloads liegen.
2. Nabelschau-Windows.zip mit Rechtsklick entpacken (\"Alle extrahieren\"). Fragt Windows wegen alter Dateien: \"Ersetzen\".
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

AB JETZT GEHT ES VON SELBST
Beim ersten Start legt das Spiel ein Icon "Nabelschau" auf den Desktop. Ab dann reicht ein Doppelklick darauf.
Gibt es etwas Neues, siehst du kurz einen Ladebalken, das Spiel startet neu, und du spielst weiter. Mehr musst du nicht tun.
Keine Lust zu warten: Esc drücken, dann lädt es beim nächsten Mal weiter. Ohne Internet startet es ganz normal.
Dein Spielstand bleibt immer erhalten. Den entpackten Ordner und die großen Dateien bitte liegen lassen und nicht verschieben.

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
Im Nest des Urfussels (Schicht 10) steht jede neue Taste dabei, sobald du sie brauchst.
Alles nach und nach: Das Spiel sagt dir, wenn etwas Neues dazukommt.

DEN GROSSEN NIESER GLEICH ANSEHEN
Grosser-Nieser-ausprobieren.bat doppelklicken. Das Spiel startet kurz davor, dein eigener Spielstand bleibt unberührt.
Die Pfefferkanone steht am Nabelrand: E laden, E zielen, linke Maustaste auf Brunos Nase. Dann E festhalten!

ALLES AUSPROBIEREN (ADMIN-MODUS)
Esc, dann Admin-Modus. Dort kannst du fliegen, in jede Schicht springen und den Skilltree freischalten.
F1 Admin-Menü, F2 fliegen, F4 Anzeige weg. Dein echter Spielstand bleibt dabei unberührt.

F3 zeigt, wie flüssig es läuft: Bilder je Sekunde, Ruckler, Grafikkarte und Prozessor

ZU ZWEIT BIS VIERT
Jeder braucht das Spiel auf seinem PC, am besten über das Desktop-Icon gestartet, damit alle dieselbe Fassung haben.
Einer lädt sein Spiel, drückt Esc und klickt auf "Mit Freunden spielen". Fragt Windows nach der Firewall: "Zulassen".
Im selben WLAN: die erste Adresse kopieren und verschicken.
Übers Internet: auf "Öffnen" klicken, dann die zweite Adresse kopieren und verschicken. Gib sie nur Leuten, die mitspielen sollen.
Die anderen klicken im Hauptmenü auf "Bei Freunden mitspielen" und fügen die Adresse ein.
Klappt das Öffnen nicht, sagt dir das Spiel, warum. Dann kann auch ein anderer von euch sein Spiel öffnen.

RUCKELT ES?
Bitte F3 drücken und ein Bildschirmfoto davon schicken.
In den Einstellungen gibt es fertige Stufen, viele Einzelregler und eine Begrenzung der Bilder je Sekunde.
T
printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" Nabelschau.exe -- probe=nieser\r\n' > bau/Nabelschau/Grosser-Nieser-ausprobieren.bat
cp bau/Nabelschau/LIES-MICH.txt $Z/
(cd bau && rm -f Nabelschau-Windows.zip && python3 -c "import shutil;shutil.make_archive('Nabelschau-Windows','zip','.','Nabelschau')")
cp bau/Nabelschau-Windows.zip $Z/
ls -la $Z
