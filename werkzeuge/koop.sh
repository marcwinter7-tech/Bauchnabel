#!/bin/bash
# Zwei Programme spielen 45 s zusammen und vergleichen ihren Stand.
cd "$(dirname "$0")/.."
for r in gastgeber gast; do timeout 90 godot --headless --path . --max-fps 60 res://tests/koop.tscn -- rolle=$r "$@" > /tmp/koop_$r.txt 2>&1 & done; wait
grep -hE "ENDE|ERROR|getrennt" /tmp/koop_*.txt | sort | uniq -c | head -20
