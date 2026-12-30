#!/bin/bash
# Mehrere Durchläufe des automatischen Spielers gleichzeitig: normal, langsam, geübt. Ausführlich in /tmp/spielen_*.txt
cd "$(dirname "$0")/.."
lauf() { n=$1; shift; timeout 100 godot --headless --path . --fixed-fps 30 res://tests/durchspielen.tscn -- "$@" > /tmp/spielen_$n.txt 2>&1; echo "$n: $(grep -E 'ERGEBNIS|HÄNGER|SCRIPT ERROR' /tmp/spielen_$n.txt | head -3)"; }
lauf normal dreh=4 pause=2.5 "$@" & lauf langsam dreh=2.2 pause=5 "$@" & lauf geuebt dreh=8 pause=1 "$@" & wait
