#!/bin/bash
# Zwei Programme spielen 45 s zusammen und vergleichen ihren Stand. `koop.sh tafel`: gemeinsam auf der Knopftafel nähen.
cd "$(dirname "$0")/.."
s=koop; [ "$1" = tafel ] && { s=koop_tafel; shift; }
for r in gastgeber gast; do timeout ${ZEIT:-90} godot --headless --path . --max-fps 60 res://tests/$s.tscn -- rolle=$r "$@" > /tmp/koop_$r.txt 2>&1 & done; wait
grep -hE "ENDE|NEU |NIES|ERROR|FEHLER|getrennt" /tmp/koop_*.txt | sort | uniq -c | head -20
