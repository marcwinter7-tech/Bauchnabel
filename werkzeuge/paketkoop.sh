#!/bin/bash
# paketkoop.sh <Ordner mit Nabelschau.x86_64 und .pck> <Spielstand.json>: zwei fertige Pakete zu zweit, mähen und Neues am Lager (paketkoop.gd).
# Alle Zeilen ZUGLEICH müssen bei beiden gleich sein. koop.gd geht dort nicht: assert() fehlt im fertigen Paket.
# PROBE_ADRESSE=127.0.0.1:24600 mit python3 werkzeuge/fernleitung.py daneben: wie übers Internet.
hier=$(cd "$(dirname "$0")" && pwd); cd "$1" || exit 1
printf '[autoload]\nProbe="*%s/paketkoop.gd"\n' "$hier" > override.cfg
trap 'rm -f override.cfg' EXIT # darf nie in ein Paket geraten
for r in gastgeber gast; do
	d=$(mktemp -d); mkdir -p "$d/Nabelschau/spielstaende"; [ $r = gastgeber ] && cp "$2" "$d/Nabelschau/spielstaende/platz0.json"
	PROBE_ROLLE=$r PROBE_AB=${AB:-15} XDG_DATA_HOME=$d XDG_CACHE_HOME=$d XDG_CONFIG_HOME=$d timeout ${ZEIT:-200} ./Nabelschau.x86_64 --headless --max-fps 60 -- ohne_update > /tmp/paketkoop_$r.txt 2>&1 &
done; wait
grep -hE "PROBE|SCRIPT|FEHLER" -A1 /tmp/paketkoop_gastgeber.txt /tmp/paketkoop_gast.txt | grep -v "^--"
echo "Was nicht bei beiden gleich ist:"; grep -hoE "ZUGLEICH.*" /tmp/paketkoop_*.txt | sort | uniq -c | awk '$1 != 2'
