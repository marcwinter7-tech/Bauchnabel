#!/usr/bin/env python3
"""Teilt die Paketdaten: Modelle, Bilder und Klänge wandern in Nabelschau-Inhalt-1.pck, -2.pck ..., Code und Shader bleiben beim Programm.
Ein fertiger Inhalt wird nie mehr geändert, Marc lädt ihn also nur einmal. Neues und Geändertes liegt beim Programm und gilt vor dem Inhalt.
Wird das Programm dadurch zu groß (NEU_AB), entsteht der nächste Inhalt. Im Spiel hängt src/speichern/inhalt.gd die Dateien ein.
Mit dem vorigen Programm als drittem Wort übernimmt es von dort alles, dessen Quelle gleich blieb: Dann lädt ein Update nur, was wirklich neu ist.
python3 werkzeuge/teilen.py bau/Nabelschau/Nabelschau.exe <Ordner mit den Inhalten> [voriges Programm]"""
import hashlib, json, os, re, shutil, struct, subprocess, sys, time
from pathlib import Path

NEU_AB, HOECHSTENS = 300e6, 480e6 # der Projektordner nimmt höchstens 524 MB je Datei. Bei 300 bleibt die ZIP unter 450 MB, und Marc lädt nur sie neu
ENDEN = (".scn", ".ctex", ".sample", ".oggvorbisstr")

def anfang(pfad: Path) -> int:
    """Wo die Paketdaten beginnen: in einer Inhaltsdatei vorn, im Programm hängen sie hinten an, dahinter ihre Länge und "GDPC"."""
    if pfad.suffix != ".exe": return 0
    with open(pfad, "rb") as f:
        f.seek(-12, 2); laenge, zeichen = struct.unpack("<Q4s", f.read(12))
    assert zeichen == b"GDPC", "im Programm stecken keine Paketdaten"
    return pfad.stat().st_size - 12 - laenge

def anhaengen(programm: Path, start: int, daten: Path) -> None:
    """Tauscht die Paketdaten im Programm aus und trägt die neue Länge in dessen Kopf ein, sonst startet Windows es nicht."""
    with open(programm, "r+b") as f:
        f.truncate(start); f.seek(start)
        with open(daten, "rb") as q: shutil.copyfileobj(q, f)
        laenge = f.tell() - start
        f.write(bytes(-(laenge + 12) % 8)); laenge = f.tell() - start
        f.write(struct.pack("<Q4s", laenge, b"GDPC")); ende = f.tell()
        f.seek(0x3C); pe = struct.unpack("<I", f.read(4))[0]
        f.seek(pe); k = f.read(24); assert k[:4] == b"PE\0\0"
        for i in range(struct.unpack("<H", k[6:8])[0]):
            ort = pe + 24 + struct.unpack("<H", k[20:22])[0] + 40 * i
            f.seek(ort); a = f.read(40)
            if a[:8] == b"pck\0\0\0\0\0":
                assert struct.unpack("<I", a[20:24])[0] == start
                f.seek(ort + 16); f.write(struct.pack("<I", ende - start)); break
        else: raise AssertionError("Abschnitt pck fehlt im Programm")
    daten.unlink()

def lesen(pfad: Path) -> tuple[tuple, dict]:
    start = anfang(pfad)
    with open(pfad, "rb") as f:
        f.seek(start); kopf = struct.unpack("<6I2Q", f.read(40))
        assert kopf[0] == 0x43504447 and kopf[5] == 2, "unbekannte Paketart"
        f.seek(start + kopf[7])
        inhalt = {}
        for _ in range(struct.unpack("<I", f.read(4))[0]):
            name = f.read(struct.unpack("<I", f.read(4))[0]).rstrip(b"\0").decode()
            ort, gross = struct.unpack("<QQ", f.read(16))
            inhalt[name] = (pfad, start + kopf[6] + ort, gross, f.read(16), struct.unpack("<I", f.read(4))[0])
    return kopf, inhalt

def schreiben(pfad: Path, kopf: tuple, inhalt: dict) -> None:
    tmp = pfad.with_suffix(".tmp")
    with open(tmp, "wb") as z:
        z.write(bytes(112))
        liste = []
        for name, (quelle, ort, gross, md5, art) in sorted(inhalt.items()):
            z.write(bytes(-z.tell() % 16))
            liste.append((name, z.tell() - 112, gross, md5, art))
            if isinstance(quelle, bytes): z.write(quelle); continue
            with open(quelle, "rb") as q:
                q.seek(ort); b = q.read(gross)
            assert hashlib.md5(b).digest() == md5, name
            z.write(b)
        z.write(bytes(-z.tell() % 16)); verzeichnis = z.tell()
        z.write(struct.pack("<I", len(liste)))
        for name, ort, gross, md5, art in liste:
            n = name.encode() + b"\0"; n += bytes(-len(n) % 4)
            z.write(struct.pack("<I", len(n)) + n + struct.pack("<QQ", ort, gross) + md5 + struct.pack("<I", art))
        z.seek(0); z.write(struct.pack("<6I2Q", *kopf[:6], 112, verzeichnis))
    os.replace(tmp, pfad)

def eintrag(daten: dict) -> tuple:
    b = json.dumps(daten).encode()
    return (b, 0, len(b), hashlib.md5(b).digest(), 0)

def ende(teil: Path) -> str:
    """Fingerabdruck der letzten 64 KB. Dort steht das Verzeichnis, es ändert sich mit jeder Datei darin."""
    with open(teil, "rb") as f:
        f.seek(-65536, 2); return hashlib.md5(f.read()).hexdigest()

def herkunft() -> dict:
    """Eingelesene Datei -> Fingerabdruck von Quelle und Einlese-Einstellungen. Godot würfelt in Modellen bei jedem Einlesen neue Kennungen,
    der Inhalt selbst taugt also nicht zum Vergleichen."""
    wurzel = Path(__file__).resolve().parent.parent
    ergebnis = {}
    for p in (wurzel / "assets").rglob("*.import"):
        quelle = p.with_suffix("")
        text = p.read_text()
        if not quelle.exists() or "dest_files" not in text: continue
        abdruck = hashlib.md5(quelle.read_bytes() + text[text.index("[params]"):].encode()).hexdigest()
        for n in re.findall(r'"res://([^"]+)"', re.search(r"dest_files=.*", text)[0]): ergebnis[n] = abdruck
    return ergebnis

def inhaltsliste(teil: Path) -> dict:
    ort, gross = lesen(teil)[1]["liste-%s.json" % teil.stem.split("-")[-1]][1:3]
    with open(teil, "rb") as f:
        f.seek(ort); return json.loads(f.read(gross))

UPDATES = "https://raw.githubusercontent.com/marcwinter7-tech/nabelschau-updates/main/" # hier sieht das Spiel beim Start nach (src/speichern/update.gd)

def fassung() -> dict:
    """Die Nummer muss immer wachsen, darum ist sie einfach die Uhrzeit des Bauens."""
    stand = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=Path(__file__).parent, capture_output=True, text=True).stdout.strip()
    return {"nr": int(time.strftime("%Y%m%d%H%M", time.gmtime())), "name": time.strftime("%d.%m.%Y, ") + stand, "ort": os.environ.get("UPDATES", UPDATES)}

def vom_vorigen(vorher: Path, neu: dict, jetzt: dict) -> dict:
    alt = lesen(vorher)[1]
    if "herkunft.json" not in alt: return {}
    q, ort, gross = alt["herkunft.json"][:3]
    with open(q, "rb") as f:
        f.seek(ort); woher = json.loads(f.read(gross))
    return {n: alt[n] for n in neu if n in alt and woher.get(n) == jetzt[n]}

def main(programm: Path, ordner: Path, vorher: Path | None = None) -> None:
    kopf, alles = lesen(programm)
    teile = sorted(ordner.glob("Nabelschau-Inhalt-*.pck"), key=lambda p: int(p.stem.split("-")[-1]))
    da, fertig, jetzt = {}, {}, herkunft()
    for t in teile: da.update(inhaltsliste(t)); fertig.update({n: e[3] for n, e in lesen(t)[1].items()}) # der neuere Teil gilt
    raus = {n for n in alles if n in da and (da[n] == jetzt.get(n) or fertig[n] == alles[n][3])} # gleiches Ergebnis genügt: Manches Bild wird nur neu gespeichert
    neu = {n: e for n, e in alles.items() if n.startswith(".godot/imported/") and n.endswith(ENDEN) and n in jetzt and n not in raus}
    if sum(e[2] for e in neu.values()) > NEU_AB:
        stapel, gross = [{}], 0
        for n, e in sorted(neu.items()):
            if gross + e[2] > HOECHSTENS: stapel.append({}); gross = 0
            stapel[-1][n] = e; gross += e[2]
        for s in stapel:
            nr = len(teile) + 1
            t = ordner / ("Nabelschau-Inhalt-%d.pck" % nr)
            schreiben(t, kopf, {**s, "liste-%d.json" % nr: eintrag({n: jetzt[n] for n in s})}); teile.append(t); raus |= set(s)
            print("NEU:", t.name, round(t.stat().st_size / 1e6), "MB")
    rest = {n: e for n, e in alles.items() if n not in raus}
    im_programm = {n: e for n, e in rest.items() if n in neu}
    if vorher:
        gleich = vom_vorigen(vorher, im_programm, jetzt); rest.update(gleich)
        print("Aus dem vorigen Programm übernommen: %d von %d Modellen, Bildern und Klängen" % (len(gleich), len(im_programm)))
    rest["herkunft.json"] = eintrag({n: jetzt[n] for n in im_programm})
    rest["fassung.json"] = eintrag(fassung())
    rest["inhalt.json"] = eintrag({"teile": [{"datei": t.name, "bytes": t.stat().st_size, "ende": ende(t)} for t in teile]})
    daten, start = programm.with_suffix(".daten"), anfang(programm)
    schreiben(daten, kopf, rest); anhaengen(programm, start, daten)
    print("Programm %d MB, dazu %d Inhalte mit zusammen %d MB" % (programm.stat().st_size / 1e6, len(teile), sum(t.stat().st_size for t in teile) / 1e6))

if __name__ == "__main__":
    main(*map(Path, sys.argv[1:4]))
