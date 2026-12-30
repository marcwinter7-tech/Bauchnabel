"""Die Musik: ein verschlafenes Wiegenlied, das in Fahrt kommt, wenn die Mühle Schwung hat.
Zwei gleich lange Spuren laufen immer gleichzeitig: 'ruhig' trägt, 'schwung' kommt mit dem Mühlenschwung dazu.
Alles in C-Dur, damit Spieluhr, Plopps und Musik nie gegeneinander klingen. Eigene Komposition.
Aufruf: python3 werkzeuge/klang/musik.py"""
import os, subprocess, sys
from bausteine import *
from klaenge import zinke, lautheit

ZIEL = os.path.join(os.path.dirname(__file__), "../../assets/klaenge")
BPM = 92.0; TAKT = 4 * 60 / BPM; TAKTE = 32
L = int(round(TAKTE * TAKT * SR))
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)
AKK = {"C": (48, [60, 64, 67, 71]), "Am": (45, [57, 60, 64, 67]), "F": (41, [57, 60, 65, 69]), "G": (43, [55, 59, 62, 69]),
       "Em": (40, [55, 59, 64, 71]), "Dm": (38, [57, 62, 65, 69]), "D7": (38, [57, 60, 66, 69]), "G7": (43, [55, 59, 65, 71]), "C6": (48, [60, 64, 67, 69])}
A = ["C", "Am", "F", "G", "C", "Em", "F/G", "C6"]
B = ["F", "C", "Dm", "Am", "F", "C", "D7", "G7"]
FORM = A + A + B + A
MA = [[(0, 1.5, 76), (1.5, .5, 79), (2, 1, 81), (3, 1, 79)], [(0, 1.5, 76), (1.5, .5, 74), (2, 2, 72)], [(0, 1, 69), (1, .5, 72), (1.5, .5, 74), (2, 1, 76), (3, 1, 72)], [(0, 3, 74)],
      [(0, 1.5, 76), (1.5, .5, 79), (2, 1, 84), (3, 1, 83)], [(0, 1.5, 79), (1.5, .5, 76), (2, 2, 71)], [(0, 1, 72), (1, 1, 69), (2, 1, 71), (3, 1, 74)], [(0, 3, 72)]]
MB = [[(0, 1, 81), (1, 1, 79), (2, 1, 77), (3, 1, 72)], [(0, 1.5, 79), (1.5, .5, 76), (2, 2, 72)], [(0, 1, 77), (1, 1, 76), (2, 1, 74), (3, 1, 69)], [(0, 3, 76)],
      [(0, 1, 81), (1, .5, 84), (1.5, .5, 81), (2, 2, 79)], [(0, 1, 76), (1, 1, 79), (2, 2, 84)], [(0, 1, 78), (1, 1, 81), (2, 1, 78), (3, 1, 74)], [(0, 2, 79), (2, 2, 77)]]
GEGEN = {0: [(3.5, .5, 67)], 1: [(2.5, .5, 76), (3, 1, 79)], 3: [(1, .5, 71), (1.5, .5, 74), (2, 1, 79), (3, 1, 77)], 5: [(2.5, .5, 74), (3, 1, 76)], 7: [(1, .5, 76), (1.5, .5, 79), (2, .5, 84), (2.5, .5, 79), (3, 1, 76)]}

def schlag(takt, s):
    """Swing: die Achtel zwischen den Schlägen kommen etwas später."""
    g, r = int(s), s - int(s)
    if abs(r - 0.5) < 0.01: r = 0.60
    return (takt * 4 + g + r) * 60 / BPM + rng.normal(0, 0.004)

def pfeifen(f, d):
    n = int((d + 0.12) * SR); t = np.arange(n) / SR
    v = 1 + 0.007 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t * 4 - 0.6, 0, 1) - 0.03 * np.exp(-t / 0.03)
    y = ton(f * v) + 0.05 * ton(2 * f * v) + resonanz(rng.standard_normal(n), f, 25) * 0.5
    return y * bogen(n, [(0, 0), (min(0.3, 0.05 / d), 1), (0.8, 0.8), (1, 0)])

def summen(f, d):
    """Bruno summt im Schlaf mit: Mmmh mit geschlossenen Lippen."""
    n = int(d * SR); t = np.arange(n) / SR
    v = 1 + 0.006 * np.sin(2 * np.pi * 4.3 * t + rng.random() * 6) + 0.002 * tief(rng.standard_normal(n), 3) * 50
    y = np.zeros(n)
    for k in range(1, 9):
        fk = f * k
        y += np.sin(2 * np.pi * np.cumsum(fk * v) / SR) / k * (np.exp(-((fk - 260) / 170) ** 2) + 0.28 * np.exp(-((fk - 1050) / 200) ** 2) + 0.05)
    return y * bogen(n, [(0, 0), (0.18, 1), (0.75, 0.85), (1, 0)])

def klarinette(f, d):
    n = int((d + 0.1) * SR); t = np.arange(n) / SR
    v = 1 + 0.004 * np.sin(2 * np.pi * 4.8 * t) * np.clip(t * 3 - 0.5, 0, 1)
    y = sum(a * ton(f * k * v) for k, a in ((1, 1), (2, 0.06), (3, 0.34), (5, 0.13), (7, 0.05)))
    y += band(rng.standard_normal(n), 900, 3000) * 0.02
    return tief(y, 2600) * bogen(n, [(0, 0), (min(0.4, 0.06 / d), 1), (0.75, 0.75), (1, 0)])

def setze(st, takt, s, x, g, links=0.5):
    w = schlag(takt, s) if not isinstance(s, tuple) else s[0]
    i = (int(w * SR) + np.arange(len(x))) % L
    np.add.at(st[0], i, x * g * np.cos(links * np.pi / 2)); np.add.at(st[1], i, x * g * np.sin(links * np.pi / 2))

def ruhig():
    st = np.zeros((2, L))
    for t, a in enumerate(FORM):
        haelften = a.split("/") if "/" in a else [a, a]
        for h, name in enumerate(haelften):
            bass, noten = AKK[name]
            if h == 0 or len(set(haelften)) > 1:
                d = TAKT if len(set(haelften)) == 1 else TAKT / 2
                for m, p in ((bass, .5), (noten[1] - 12 if noten[1] > 60 else noten[1], .3), (noten[2] - 12, .7)):
                    setze(st, t, h * 2.0, summen(hz(m), d * 1.08), 0.10 if m == bass else 0.055, p)
            for k, s in enumerate((0, 0.5, 1, 1.5)): # Ukulele, gezupft
                m = noten[(0, 2, 1, 3)[k] if t % 2 == 0 else (0, 1, 3, 2)[k]]
                setze(st, t, h * 2 + s, saite(hz(m), 0.9, 0.35, 0.990) * huelle(int(0.9 * SR), 0.002, 0.8, kurve=3), rng.uniform(0.13, 0.18) * (1.15 if s == 0 else 0.85), 0.32)
    mel = MA + MA + MB + MA
    for t, takt in enumerate(mel):
        teil = t // 8
        for s, d, m in takt:
            dd = d * 60 / BPM
            if teil in (0, 3): setze(st, t, s, zinke(hz(m), 1.6, 0.35), 0.17, 0.62)
            if teil in (1, 3): setze(st, t, s, klarinette(hz(m - 12), dd), 0.085, 0.45)
            if teil == 2: setze(st, t, s, pfeifen(hz(m), dd), 0.045, 0.58); setze(st, t, s, zinke(hz(m - 12), 1.4, 0.25), 0.08, 0.4)
    return st

def schwung():
    st = np.zeros((2, L))
    for t, a in enumerate(FORM):
        haelften = a.split("/") if "/" in a else [a, a]
        for h, name in enumerate(haelften):
            bass, noten = AKK[name]
            quint = bass + 7 if name != "F" else bass + 12
            setze(st, t, h * 2, tief(saite(hz(bass), 0.7, 0.4, 0.992), 900) * huelle(int(0.7 * SR), 0.003, 0.5), 0.6, 0.5)
            setze(st, t, h * 2 + 1, tief(saite(hz(quint if quint < 56 else quint - 12), 0.5, 0.35, 0.988), 900) * huelle(int(0.5 * SR), 0.003, 0.35), 0.42, 0.5)
            if h: setze(st, t, 3.5, tief(saite(hz(bass + 2), 0.3, 0.35, 0.985), 900) * huelle(int(0.3 * SR), 0.003, 0.2), 0.3, 0.5)
            for s in (0.5, 1.5): # Nachschlag der Ukulele
                for k, m in enumerate(noten):
                    setze(st, t, (schlag(t, h * 2 + s) + k * 0.007,), saite(hz(m + 12), 0.22, 0.6, 0.975) * huelle(int(0.22 * SR), 0.001, 0.1), 0.075, 0.68)
        for s in np.arange(0, 4, 0.5): # Besen
            n = int(0.16 * SR); stark = s % 1 == 0
            x = band(rausch(0.16), 2500, 8000) * bogen(n, [(0, 0), (0.25 if stark else 0.12, 1), (1, 0)])
            setze(st, t, s, x, 0.030 if stark else 0.018, 0.72)
        for s in (0, 2): # Filzpauke
            n = int(0.3 * SR); setze(st, t, s, ton(48 + 60 * np.exp(-np.arange(n) / SR / 0.02)) * huelle(n, 0.002, 0.14), 0.30 if s == 0 else 0.2)
        for s in (1, 3): # Schnipsen
            setze(st, t, s, moden(0.12, [(1900, 1, 0.012), (2700, 0.6, 0.009)]) + band(rausch(0.12), 1500, 5000) * huelle(int(0.12 * SR), 0.0005, 0.02) * 0.7, 0.055, 0.3)
        if t % 8 in GEGEN and t // 8 != 2:
            for s, d, m in GEGEN[t % 8]: setze(st, t, s, klarinette(hz(m - 12), d * 60 / BPM * 0.7), 0.075, 0.25)
        if t % 8 == 7: # Holzblock-Auftakt
            for k, s in enumerate((2, 2.5, 3, 3.5)): setze(st, t, s, moden(0.1, [(820 + 90 * k, 1, 0.02), (1900, 0.3, 0.01)]), 0.10, 0.75)
    return st

def hall_rund(st, anteil):
    aus = np.empty_like(st)
    for c in range(2):
        z = np.random.default_rng(40 + c); n = int(1.8 * SR); t = np.arange(n) / SR
        h = tief(hoch(z.standard_normal(n) * np.exp(-6.9 * t / 1.5), 200), 3800); h[:int(0.015 * SR)] = 0; h /= np.sqrt((h * h).sum())
        aus[c] = st[c] + anteil * np.fft.irfft(np.fft.rfft(st[c]) * np.fft.rfft(h, L), L)
    return aus

if __name__ == "__main__":
    for name, fn, pegel in (("musik_ruhig", ruhig, -23.0), ("musik_schwung", schwung, -25.0)):
        saat(5); st = hall_rund(fn(), 0.22); st -= st.mean(axis=1, keepdims=True)
        roh = os.path.join("/tmp", name + ".f32"); 
        g = 10 ** ((pegel - (lautheit(st.sum(axis=0) / np.sqrt(2)) - 3)) / 20); st = np.tanh(st * g * 1.0)
        st.T.astype("<f4").tofile(roh)
        ziel = os.path.join(ZIEL, name + ".ogg")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", roh, "-c:a", "libvorbis", "-q:a", "5", ziel], check=True)
        print(name, f"{L/SR:.2f} s, Spitze {20*np.log10(np.abs(st).max()):.1f} dB, Naht {abs(st[0][0]-st[0][-1])/np.percentile(np.abs(np.diff(st[0])),99):.2f}, {os.path.getsize(ziel)//1024} KB")
        subprocess.run(f"ffmpeg -hide_banner -i {ziel} -af ebur128 -f null - 2>&1 | grep -E 'I:|LRA:' | tail -2", shell=True)
