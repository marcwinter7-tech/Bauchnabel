#!/usr/bin/env python3
"""Veröffentlicht das Paket aus export als Update. Die Spiele holen es sich beim nächsten Start selbst (src/speichern/update.gd).
python3 werkzeuge/veroeffentlichen.py <export-Ordner> <Klon von nabelschau-updates> [hoch]
Ohne "hoch" wird nur im Klon geschrieben, zum Prüfen. Erst nach allen Tests aufrufen: Das hier geht sofort an alle Spieler.
Das allererste Mal legt nur die Grundlage fest: Dieses Paket muss jeder einmal von Hand laden, ab dann läuft es von selbst.

stand.json     neueste Fassung, unterschrieben
plan-<nr>.bin  aus welchen Stücken jede Datei besteht (zstd-JSON)
paket-*.bin    die neuen Stücke, nie ändern oder löschen: Wer länger nicht gespielt hat, braucht auch die alten
bestand.json   Fingerabdruck -> [Paket, Ort, Länge] aller Stücke, nur für dieses Skript"""
import base64, hashlib, json, os, subprocess, sys, tempfile, zipfile
from pathlib import Path
try: import zstandard
except ImportError: subprocess.run([sys.executable, "-m", "pip", "install", "-q", "zstandard"], check=True); import zstandard
sys.path.insert(0, str(Path(__file__).parent))
from teilen import anfang, ende, lesen

SCHLUESSEL = Path(os.environ.get("SCHLUESSEL", "/mnt/project-files/bauchnabel/schluessel/update.key"))
KOPF, SCHEIBE, PAKET = 4096, 8 << 20, 90 << 20 # wie in update.gd; GitHub nimmt keine Datei über 100 MB

def stuecke(datei: Path) -> list:
    """[Ort, Länge]: Programme und Inhalte entlang ihrer Paketdaten, damit Gleiches gleich bleibt, alles andere in Scheiben."""
    gross = datei.stat().st_size
    if datei.suffix not in (".exe", ".pck"): return [(o, min(SCHEIBE, gross - o)) for o in range(0, gross, SCHEIBE)]
    start = anfang(datei); kopf, inhalt = lesen(datei)
    l = ([(0, KOPF)] if start else []) + [(o, min(SCHEIBE, start - o)) for o in range(KOPF, start, SCHEIBE)] + [(start, 112)]
    l += sorted((ort, n) for _, ort, n, _, _ in inhalt.values() if n) + [(start + kopf[7], gross - start - kopf[7])]
    return l

def main(export: Path, klon: Path, hoch: bool) -> None:
    git = lambda *a: subprocess.run(["git", "-C", str(klon), *a], check=True, capture_output=True, text=True).stdout.strip()
    bestand = json.loads((klon / "bestand.json").read_text()) if (klon / "bestand.json").exists() else None
    erstes = bestand is None
    if erstes: bestand = {"stuecke": {}, "inhalte": [p.name for p in export.glob("Nabelschau-Inhalt-*.pck")]}
    with tempfile.TemporaryDirectory() as tmp:
        with zipfile.ZipFile(export / "Nabelschau-Windows.zip") as z:
            namen = [n for n in z.namelist() if not n.endswith("/")]
            z.extractall(tmp)
        dateien = [Path(tmp) / n for n in namen]
        exe = next(p for p in dateien if p.name == "Nabelschau.exe")
        q, ort, n = lesen(exe)[1]["fassung.json"][:3]
        with open(q, "rb") as f: f.seek(ort); fassung = json.loads(f.read(n))
        nr = fassung["nr"]
        if not erstes:
            vorige = json.loads(json.loads((klon / "stand.json").read_text())["daten"])["nr"]
            assert nr > vorige, "dieses Paket (%d) ist nicht neuer als das veröffentlichte (%d)" % (nr, vorige)
        dateien += sorted(p for p in export.glob("Nabelschau-Inhalt-*.pck") if p.name not in bestand["inhalte"])
        packer, pakete, plan, puffer, neu = zstandard.ZstdCompressor(level=12), [], [], bytearray(), 0
        def ablegen() -> None:
            if puffer: (klon / ("paket-%d-%d.bin" % (nr, len(pakete_neu)))).write_bytes(puffer); puffer.clear()
        pakete_neu = []
        def nummer(name: str) -> int:
            if name not in pakete: pakete.append(name)
            return pakete.index(name)
        for d in dateien:
            summe, l, bis = hashlib.sha256(), [], 0
            with open(d, "rb") as f:
                for ort, n in stuecke(d):
                    f.seek(bis); luecke = f.read(ort - bis); assert ort >= bis and not any(luecke), "unerwartete Daten zwischen den Stücken"
                    b = f.read(n); bis = ort + n; summe.update(luecke + b); m = hashlib.md5(b).hexdigest()
                    if m not in bestand["stuecke"]:
                        if erstes and d == exe: bestand["stuecke"][m] = None # das hat jeder schon. Die kleinen Dateien daneben könnten fehlen
                        else:
                            k = packer.compress(b); k = k if len(k) < 0.97 * n else b; assert len(k) < PAKET
                            if not pakete_neu or len(puffer) + len(k) > PAKET:
                                ablegen(); pakete_neu.append("paket-%d-%d.bin" % (nr, len(pakete_neu) + 1))
                            bestand["stuecke"][m] = [pakete_neu[-1], len(puffer), len(k)]; puffer += k; neu += len(k)
                    wo = bestand["stuecke"][m]
                    l.append([ort, n, m, nummer(wo[0]), wo[1], wo[2]] if wo else [ort, n, m, -1, 0, 0])
            assert bis == d.stat().st_size, d.name
            plan.append({"name": d.name, "groesse": bis, "sha256": summe.hexdigest(), "stuecke": l, **({"ende": ende(d)} if d.suffix == ".pck" else {})})
        ablegen()
    text = json.dumps({"dateien": plan, "pakete": pakete}, separators=(",", ":")).encode(); gepackt = zstandard.ZstdCompressor(level=19).compress(text)
    for alt in klon.glob("plan-*.bin"): alt.unlink()
    (klon / ("plan-%d.bin" % nr)).write_bytes(gepackt)
    daten = json.dumps({"nr": nr, "name": fassung["name"], "plan": "plan-%d.bin" % nr, "plan_sha256": hashlib.sha256(gepackt).hexdigest(), "plan_bytes": len(text)})
    unterschrift = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(SCHLUESSEL)], input=daten.encode(), capture_output=True, check=True).stdout
    (klon / "stand.json").write_text(json.dumps({"daten": daten, "unterschrift": base64.b64encode(unterschrift).decode()}))
    (klon / "bestand.json").write_text(json.dumps(bestand, separators=(",", ":")))
    (klon / "README.md").write_text("# Nabelschau\n\nUpdate-Dateien für das Spiel \"Nabelschau\". Das Spiel holt sie sich beim Start selbst, hier muss niemand etwas herunterladen.\n")
    print("%s: %s, neu zu laden %.1f MB in %d Paketen" % ("Grundlage" if erstes else "Update", fassung["name"], neu / 1e6, len(pakete_neu)))
    if hoch:
        git("add", "-A"); git("commit", "-q", "-m", "Stand " + fassung["name"]); git("push", "-q", "origin", "HEAD:main")
        print("Veröffentlicht. Bis zu fünf Minuten später sehen es die Spiele.")

if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]), "hoch" in sys.argv[3:])
