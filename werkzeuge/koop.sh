#!/bin/bash
# Zwei Programme spielen 45 s zusammen und vergleichen ihren Stand. `koop.sh tafel`: gemeinsam auf der Knopftafel nähen. `koop.sh rasur schnell=1`: zu zweit den Bauch glatt ziehen. `koop.sh admin`: Admin-Modus zu zweit. `finger=1` (ZEILEN=60): Bruno kratzt sich bei beiden gleich. `bruch=1`: Schicht bricht zu zweit durch. `ende=1 schicht=2`: gemeinsam das Schlussrätsel lösen.
cd "$(dirname "$0")/.."
s=koop; [ "$1" = tafel ] && { s=koop_tafel; shift; }; [ "$1" = rasur ] && { s=rasur; shift; }
[ "$1" = finale ] && { s=finale; shift; }
if [ "$1" = admin ]; then # jeder mit eigenem Ordner für Spielstände
  for r in gastgeber gast; do XDG_DATA_HOME=/tmp/admin_$r timeout ${ZEIT:-150} godot --headless --path . --max-fps 60 res://tests/admin.tscn -- teil=koop rolle=$r > /tmp/koop_$r.txt 2>&1 & done; wait
  grep -hE "^ok|FEHLER|ADMIN|SCRIPT ERROR" -A1 /tmp/koop_gastgeber.txt /tmp/koop_gast.txt; exit
fi
gaeste=$(printf '%s\n' "$@" | sed -n 's/^gaeste=//p') # gaeste="3 3.2 20 45/geht=30": Jeder Gast tritt nach so vielen Sekunden bei, hinter dem Strich seine eigenen Angaben
rm -f /tmp/koop_gast*.txt
# versatz=-1.5 (auch je Gast): Der Große Nieser läuft dort so viele Sekunden nach, die neue Welt kommt also zu früh an.
# ordner=1: derselbe Rechner wie Gast 1, kommt also als alter Freund wieder
start() { o=$(printf '%s\n' "${@:2}" | sed -n 's/^ordner=/gast/p' | tail -1); XDG_DATA_HOME=/tmp/koop_${o:-$1} timeout ${ZEIT:-90} godot --headless --path . --max-fps ${FPS:-60} res://tests/$s.tscn -- "${@:2}" > /tmp/koop_$1.txt 2>&1 & laufen="$laufen $!"; }
# fern=1: wie übers Internet, 30 ms je Weg mit Schwankung und 2 % verlorene Pakete, danach steht da, wie viel die Leitung trägt
[[ " $* " = *" fern=1 "* ]] && { python3 werkzeuge/fernleitung.py > /tmp/fernleitung.txt & trap "kill $!; cat /tmp/fernleitung.txt | tail -${ZEILEN:-4}" EXIT; set -- "$@" adresse=127.0.0.1:24600; }
start gastgeber rolle=gastgeber "$@"
if [ -z "$gaeste" ]; then start gast rolle=gast "$@"; else
  n=0; for g in $gaeste; do n=$((n+1)); start gast$n "$@" rolle=gast nr=$n ab=${g%%/*} $(echo "$g/" | cut -d/ -f2 | tr , ' '); done
fi; wait $laufen
[ -n "$gaeste" ] && { echo "Was nicht bei allen gleich ist:"; grep -h ^GLEICH /tmp/koop_*.txt | sort | uniq -c | awk -v n=$(grep -l ^GLEICH /tmp/koop_*.txt | wc -l) '$1 != n'; echo "Ende erreicht: $(grep -l ^GLEICH /tmp/koop_*.txt | tr '\n' ' ')"; }
grep -hE "ENDE|ZUGLEICH|RASUR|NEU |NIES|FINGER|FINALE|ERROR|FEHLER|getrennt" /tmp/koop_*.txt | sort | uniq -c | head -${ZEILEN:-20}
