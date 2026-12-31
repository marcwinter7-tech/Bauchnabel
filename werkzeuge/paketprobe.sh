#!/bin/bash
# paketprobe.sh <Ordner mit Nabelschau.x86_64 und .pck> <Spielstand.json> <Durchbrüche> [Durchbrüche nach Neuladen]
# Arbeitet auf einer Kopie des Spielstands. "LEER" heißt: Die neue Schicht ist kaputt (in Schicht 10 normal, dort folgt das Finale).
set -e
hier=$(cd "$(dirname "$0")" && pwd); ordner=$(cd "$1" && pwd)
export XDG_DATA_HOME=$(mktemp -d); mkdir -p "$XDG_DATA_HOME/Nabelschau/spielstaende"
cp "$2" "$XDG_DATA_HOME/Nabelschau/spielstaende/platz0.json"
printf '[autoload]\nProbe="*%s/paketprobe.gd"\n' "$hier" > "$ordner/override.cfg"
trap 'rm -f "$ordner/override.cfg"' EXIT # darf nie in ein Paket geraten
cd "$ordner"
for n in "${@:3}"; do
	PROBE_BRUECHE=$n timeout 120 ./Nabelschau.x86_64 --headless 2>&1 | grep -E "PROBE|SCRIPT|Parse" || true
done
