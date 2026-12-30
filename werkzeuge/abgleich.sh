#!/bin/bash
# Holt fremde Teile (Modelle, Balancing, Plan) aus dem Projektordner und sichert den eigenen Stand dorthin.
# Aufruf: werkzeuge/abgleich.sh holen | sichern
set -e
P=/mnt/project-files/bauchnabel; H=$(cd "$(dirname "$0")/.." && pwd); mkdir -p $P/assets
case "$1" in
 holen)
  for d in modelle texturen shader; do [ -d $P/assets/$d ] && mkdir -p $H/assets/$d && rsync -rt $P/assets/$d/ $H/assets/$d/; done
  cp -p $P/assets/LIESMICH.md $P/look.gd $H/assets/
  # Werte kommen vom Plan. Schlüssel, die es nur hier gibt, bleiben stehen (zum Beispiel nieswurz.startgeld_anteil).
  python3 - $P/daten/balancing.json $H/daten/balancing.json <<'PY'
import json,sys
neu,hier=(json.load(open(p)) for p in sys.argv[1:3])
def ergaenzen(a,b):
    for k,v in b.items():
        if k not in a: a[k]=v
        elif isinstance(v,dict) and isinstance(a[k],dict): ergaenzen(a[k],v)
ergaenzen(neu,hier)
json.dump(neu,open(sys.argv[2],"w"),ensure_ascii=False,indent=1)
PY
  rsync -rt --exclude IDEEN.md --exclude ENTSCHEIDUNGEN.md $P/docs/ $H/docs/; cp $P/tests/*.py $H/tests/ ;;
 sichern)
  rsync -rt --delete $H/src/ $P/src/; rsync -rt $H/tests/ $P/tests/; rsync -rt $H/werkzeuge/ $P/werkzeuge/
  rsync -rt $H/assets/schriften $H/assets/klaenge $P/assets/
  cp $H/project.godot $H/export_presets.cfg $H/CLAUDE.md $H/.gitignore $P/ 2>/dev/null || true
  for f in IDEEN.md ENTSCHEIDUNGEN.md; do [ -f $H/docs/$f ] && cp $H/docs/$f $P/docs/; done
  true ;;
esac
