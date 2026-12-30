#!/usr/bin/env python3
"""Packt die eingelesenen Modelle (.godot/imported/*.scn) verlustfrei neu, bevor das Programm gebaut wird.
Godot packt jede Datei in Stücken zu 4 KB und findet darum kaum Wiederholungen. Hier wird jede Datei am Stück gepackt:
gleicher Inhalt, gleiches Format, Godot liest sie ohne Änderung am Spiel. Aus 341 MB werden 184 MB.
python3 werkzeuge/packen.py        (braucht: pip install zstandard)"""
import hashlib, os, struct
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import zstandard as zstd

ordner = Path(__file__).resolve().parent.parent / ".godot/imported"

def auspacken(b: bytes) -> bytes:
    art, block, ganz = struct.unpack("<III", b[4:16])
    assert art == 2, "nicht mit zstd gepackt"
    n = ganz // block + 1
    laengen = struct.unpack("<%dI" % n, b[16:16 + 4 * n])
    ort, teile = 16 + 4 * n, []
    for i, l in enumerate(laengen):
        gross = block if i < n - 1 else ganz % block
        if gross:
            teile.append(zstd.ZstdDecompressor().decompress(b[ort:ort + l], max_output_size=gross))
        ort += l
    r = b"".join(teile)
    assert len(r) == ganz and b[ort:] == b"RSCC"
    return r

def packen(p: Path) -> tuple[int, int]:
    alt = p.read_bytes()
    if alt[:4] != b"RSCC" or struct.unpack("<I", alt[8:12])[0] > 4096: # ungepackt oder schon neu gepackt
        return len(alt), len(alt)
    roh = auspacken(alt)
    werte = zstd.ZstdCompressionParameters.from_level(19, source_size=len(roh))
    dicht = zstd.ZstdCompressor(compression_params=werte).compress(roh)
    neu = b"RSCC" + struct.pack("<IIII", 2, len(roh) + 1, len(roh), len(dicht)) + dicht + b"RSCC"
    assert auspacken(neu) == roh
    if len(neu) >= len(alt):
        return len(alt), len(alt)
    tmp = p.with_suffix(".tmp")
    tmp.write_bytes(neu)
    os.replace(tmp, p)
    md5 = p.with_suffix(".md5") # sonst hält Godot die Datei für beschädigt und liest das Modell neu ein
    if md5.exists():
        md5.write_text(md5.read_text().replace(hashlib.md5(alt).hexdigest(), hashlib.md5(neu).hexdigest()))
    return len(alt), len(neu)

if __name__ == "__main__":
    with ThreadPoolExecutor(os.cpu_count()) as e:
        r = list(e.map(packen, sorted(ordner.glob("*.scn"))))
    print("Modelle neu gepackt: %d Dateien, %.1f auf %.1f MB" % (len(r), sum(a for a, _ in r) / 1e6, sum(b for _, b in r) / 1e6))
