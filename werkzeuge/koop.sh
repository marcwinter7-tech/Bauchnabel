#!/bin/bash
# Zwei Programme spielen 45 s zusammen und vergleichen ihren Stand. `koop.sh tafel`: gemeinsam auf der Knopftafel nähen. `koop.sh rasur schnell=1`: zu zweit den Bauch glatt ziehen. `koop.sh admin`: Admin-Modus zu zweit. `finger=1` (ZEILEN=60): Bruno kratzt sich bei beiden gleich. `bruch=1`: Schicht bricht zu zweit durch.
cd "$(dirname "$0")/.."
s=koop; [ "$1" = tafel ] && { s=koop_tafel; shift; }; [ "$1" = rasur ] && { s=rasur; shift; }
case "$1" in finale|finale_rocko) s=$1; shift;; esac
if [ "$1" = admin ]; then # jeder mit eigenem Ordner für Spielstände
  for r in gastgeber gast; do XDG_DATA_HOME=/tmp/admin_$r timeout ${ZEIT:-150} godot --headless --path . --max-fps 60 res://tests/admin.tscn -- teil=koop rolle=$r > /tmp/koop_$r.txt 2>&1 & done; wait
  grep -hE "^ok|FEHLER|ADMIN|SCRIPT ERROR" -A1 /tmp/koop_gastgeber.txt /tmp/koop_gast.txt; exit
fi
for r in gastgeber gast; do timeout ${ZEIT:-90} godot --headless --path . --max-fps 60 res://tests/$s.tscn -- rolle=$r "$@" > /tmp/koop_$r.txt 2>&1 & done; wait
grep -hE "ENDE|RASUR|NEU |FINALE|NIES|FINGER|ERROR|FEHLER|getrennt" /tmp/koop_*.txt | sort | uniq -c | head -${ZEILEN:-20}
