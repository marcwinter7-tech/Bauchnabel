#!/bin/bash
# Holt fremde Teile (Modelle, Balancing, Plan) aus dem Projektordner und sichert den eigenen Stand dorthin.
# Aufruf: werkzeuge/abgleich.sh holen | sichern
set -e
P=/mnt/project-files/bauchnabel; H=$(cd "$(dirname "$0")/.." && pwd); mkdir -p $P/assets
case "$1" in
 holen)
  for d in modelle texturen shader; do [ -d $P/assets/$d ] && mkdir -p $H/assets/$d && rsync -rt $P/assets/$d/ $H/assets/$d/; done
  cp -p $P/assets/LIESMICH.md $P/look.gd $H/assets/
  python3 -c "import json;json.load(open('$P/daten/balancing.json'))" && cp $P/daten/balancing.json $H/daten/
  rsync -rt --exclude IDEEN.md --exclude ENTSCHEIDUNGEN.md $P/docs/ $H/docs/; cp $P/tests/*.py $H/tests/ ;;
 sichern)
  rsync -rt --delete $H/src/ $P/src/; rsync -rt $H/tests/ $P/tests/; rsync -rt $H/werkzeuge/ $P/werkzeuge/
  rsync -rt $H/assets/schriften $H/assets/klaenge $P/assets/
  cp $H/project.godot $H/export_presets.cfg $H/CLAUDE.md $H/.gitignore $P/ 2>/dev/null || true
  for f in IDEEN.md ENTSCHEIDUNGEN.md; do [ -f $H/docs/$f ] && cp $H/docs/$f $P/docs/; done
  true ;;
esac
