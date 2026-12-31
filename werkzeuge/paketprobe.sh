#!/bin/bash
# paketprobe.sh <Ordner mit Nabelschau.x86_64 und .pck> <Spielstand.json> <Durchbrüche> [Durchbrüche nach Neuladen]
# Mit PROBE_BILD=/tmp/x_ davor läuft es mit Bild und legt je Schicht zwei Bilder ab (über 13 GB Speicher, mehrere Minuten, nichts daneben).
# PROBE_PRESSEN=1 presst nach dem Laden einen gemischten Tank (darf nicht zerkrümeln).
# PROBE_ORDNER=<Ordner> benutzt Einstellungen und fertige Shader von dort weiter, sonst dauert der Start mit Bild viel länger.
# Arbeitet auf einer Kopie des Spielstands. "LEER" heißt: Die neue Schicht ist kaputt (in Schicht 10 normal, dort folgt das Finale).
set -e
hier=$(cd "$(dirname "$0")" && pwd); ordner=$(cd "$1" && pwd)
export XDG_DATA_HOME=${PROBE_ORDNER:-$(mktemp -d)}; export XDG_CACHE_HOME=$XDG_DATA_HOME XDG_CONFIG_HOME=$XDG_DATA_HOME; mkdir -p "$XDG_DATA_HOME/Nabelschau/spielstaende"
cp "$2" "$XDG_DATA_HOME/Nabelschau/spielstaende/platz0.json"
printf '[autoload]\nProbe="*%s/paketprobe.gd"\n' "$hier" > "$ordner/override.cfg"
trap 'rm -f "$ordner/override.cfg"' EXIT # darf nie in ein Paket geraten
cd "$ordner"
wie=(--headless); davor=(); dauer=120
if [ -n "$PROBE_BILD" ]; then
	wie=(--rendering-driver vulkan --audio-driver Dummy --resolution 640x360 --windowed); davor=(xvfb-run -a -s "-screen 0 640x360x24"); dauer=2700
fi
for n in "${@:3}"; do
	PROBE_BRUECHE=$n timeout $dauer "${davor[@]}" ./Nabelschau.x86_64 "${wie[@]}" -- ohne_update 2>&1 | grep --line-buffered -E "PROBE|SCRIPT|Parse" || true
done
