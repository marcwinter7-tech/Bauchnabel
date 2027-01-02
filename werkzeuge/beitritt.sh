#!/bin/bash
# beitritt.sh <Spielstand.json> <Sekunde je Gast …>: Gäste treten vom Hauptmenü aus bei, über die nachgestellte Internetleitung (fernleitung.py).
# GROESSE=1300: Die Leitung verschluckt alles, was größer ist. BREMSE=8: Der letzte Gast rechnet achtmal langsamer. KENNUNG=gleich: kopierter Ordner. DAUER=60
cd "$(dirname "$0")/.."
printf '[autoload]\nProbe="*res://werkzeuge/beitritt.gd"\n' > override.cfg; python3 werkzeuge/fernleitung.py ${GROESSE:-0} > /tmp/fernleitung.txt & l=$!
trap 'rm -f override.cfg; kill $l' EXIT; rm -f /tmp/beitritt_*.txt; laufen=; n=0; stand=$1; shift
eins() { d=/tmp/beitritt_$1; rm -rf $d; mkdir -p $d/Nabelschau/spielstaende; [ $1 = gastgeber ] && cp "$stand" $d/Nabelschau/spielstaende/platz0.json; [ "$KENNUNG" ] && printf 0123456789abcdef > $d/Nabelschau/kennung
  PROBE_WER=$1 PROBE_AB=$2 PROBE_ADRESSE=${ADRESSE:-127.0.0.1:24600} XDG_DATA_HOME=$d timeout ${DAUER:-60} godot --headless --path . --max-fps 60 > /tmp/beitritt_$1.txt 2>&1 & laufen="$laufen $!"; }
eins gastgeber 0; for t in "$@"; do n=$((n+1)); eins gast$n $t; done
[ "$BREMSE" ] && { p=${laufen##* }; (while kill -0 $p 2>/dev/null; do q=$(pgrep -P $p | head -1); kill -STOP $q; sleep 0.$BREMSE; kill -CONT $q; sleep 0.1; done) 2>/dev/null & }
wait $laufen; grep -hE "^BEITRITT|SCRIPT ERROR|^ERROR" -A0 /tmp/beitritt_gast*.txt | grep -v "leaked\|still in use"
