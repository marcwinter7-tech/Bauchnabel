#!/usr/bin/env python3
"""Welche Modelle, Klänge und Bilder ruft das Programm noch gar nicht auf (Teile späterer Schichten)?
python3 werkzeuge/ungenutzt.py            Übersicht mit Größen
python3 werkzeuge/ungenutzt.py filter     trägt sie als Ausnahme in export_presets.cfg ein (nur im Paketzweig, vor bauen.sh)
Ein Name gilt als benutzt, wenn er in src, assets/*.gd, Shadern, Szenen als Text vorkommt (Bilder und Klänge auch über balancing.json), auch mit angehängter Nummer.
Im Zweifel bleibt eine Datei drin."""
import re, sys
from pathlib import Path

wurzel = Path(__file__).resolve().parent.parent
texte = []
for muster in ("src/**/*.gd", "src/**/*.tscn", "src/**/*.gdshader*", "assets/**/*.gd", "assets/**/*.gdshader*", "assets/**/*.tres", "project.godot"):
    texte += [p.read_text(errors="ignore") for p in wurzel.glob(muster)]
genau, anfang, ende, muster = set(), set(), set(), []
kennungen = set(re.findall(r'"([^"\n]{2,80})"', (wurzel / "daten/balancing.json").read_text()))
for t in texte:
    for w in re.findall(r'"([^"\n]{2,160})"', t):
        w = re.sub(r"\.(glb|wav|ogg|png|webp|gltf)$", "", w.rsplit("/", 1)[-1])
        if "%" in w or "{" in w:
            teile = re.split(r"%[0-9.]*[a-z]|\{[^}]*\}", w)
            if len(teile[0]) >= 3 or len(teile[-1]) >= 4:
                muster.append(re.compile(".*".join(map(re.escape, teile)) + "$"))
        else:
            genau.add(w)
            if w[:1] == "_" and len(w) >= 4: ende.add(w) # etwa datei + "_fern"
            if w.endswith("_") and len(w) >= 4:
                anfang.add(w)

letzte = int(re.search(r"LETZTE_SCHICHT := (\d+)", (wurzel / "src/logik/spiel.gd").read_text())[1])

def benutzt(name: str, ordner: str) -> bool:
    lied = re.match(r"musik_(\d+)_", name) # musik_19_floete gehört zu Schicht 19
    if lied and int(lied[1]) > letzte: return False
    if ordner != "modelle" and (name in kennungen or re.sub(r"(_?\d+)+$", "", name) in kennungen): return True
    kern = re.sub(r"(_?\d+)+$", "", name)
    if any(name.endswith(e) and name[:-len(e)] in genau for e in ende): return True
    return name in genau or kern in genau or any(name.startswith(a) for a in anfang) or any(m.match(name) for m in muster)

aus = []
for ordner, enden in (("modelle", ("glb",)), ("klaenge", ("wav", "ogg")), ("texturen", ("png", "webp")), ("tafel", ("png", "webp"))):
    alle, weg = 0, []
    for p in sorted((wurzel / "assets" / ordner).rglob("*")):
        if p.suffix[1:] not in enden: continue
        gross = sum(q.stat().st_size for q in (wurzel / ".godot/imported").glob(p.name.replace("[", "") + "-*") if q.suffix != ".md5")
        alle += gross
        if not benutzt(p.stem, ordner): weg.append((gross, p))
    print("%-9s %6.1f MB, davon ungenutzt %6.1f MB in %d Dateien" % (ordner, alle / 1e6, sum(g for g, _ in weg) / 1e6, len(weg)))
    if len(sys.argv) < 2: print("   ", ", ".join(p.stem for _, p in sorted(weg, reverse=True)))
    aus += [p.relative_to(wurzel).as_posix() for _, p in weg]
if sys.argv[1:] == ["filter"]:
    cfg = wurzel / "export_presets.cfg"
    s = cfg.read_text()
    s = re.sub(r'exclude_filter="[^"]*"', 'exclude_filter="%s"' % ", ".join(["tests/*", "werkzeuge/*", "docs/*"] + aus), s, count=1)
    cfg.write_text(s)
