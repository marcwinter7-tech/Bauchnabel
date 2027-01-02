#!/bin/bash
# Öffnen fürs Internet gegen einen nachgebauten Router (router.py): jede Art Router einmal, am Ende darf nirgends ein Port offen bleiben
cd "$(dirname "$0")/.."; ip=$(hostname -I | cut -d' ' -f1)
probe() { r=; [ $1 != keiner ] && { python3 werkzeuge/router.py $1 $ip > /tmp/router.txt & r=$!; sleep 0.7; }; echo "== $1"
  XDG_DATA_HOME=/tmp/internet timeout 60 godot --headless --path . --max-fps 60 res://tests/internet.tscn -- "soll=$2" $3 2>&1 | grep -E "^ok|FEHLER|ERROR|wieder|at:"
  [ -n "$r" ] && { kill $r; wait $r 2>/dev/null; grep -v bereit /tmp/router.txt; }; }
for a in ${1:-gut zumenue nein dslite frist belegt belegt2 langsam keiner}; do case $a in
  zumenue) probe gut OFFEN,84.123.45.67 zumenue;; nein) probe $a ABGELEHNT,;; dslite) probe $a KEINE_ADRESSE,;; belegt) probe $a OFFEN,84.123.45.67:24518;; keiner) probe $a KEIN_ROUTER,;;
  *) probe $a OFFEN,84.123.45.67;; esac; done
