#!/bin/bash
# Zwei Programme spielen 45 s zusammen und vergleichen ihren Stand. `koop.sh tafel`: gemeinsam auf der Knopftafel nähen. `koop.sh rasur schnell=1`: zu zweit den Bauch glatt ziehen. `bruch=1`: Schicht bricht zu zweit durch.
cd "$(dirname "$0")/.."
s=koop; [ "$1" = tafel ] && { s=koop_tafel; shift; }; [ "$1" = rasur ] && { s=rasur; shift; }
[ "$1" = finale ] && { s=finale; shift; }
for r in gastgeber gast; do timeout ${ZEIT:-90} godot --headless --path . --max-fps 60 res://tests/$s.tscn -- rolle=$r "$@" > /tmp/koop_$r.txt 2>&1 & done; wait
grep -hE "ENDE|RASUR|NEU |FINALE|NIES|ERROR|FEHLER|getrennt" /tmp/koop_*.txt | sort | uniq -c | head -20
