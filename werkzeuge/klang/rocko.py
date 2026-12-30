"""Rockos Welt: Gitarre, Bass, Schlagzeug, seine Stimme, der Refrain, dazu die Musikspuren der Schichten 11 bis 13 (14 bis 16 stehen in rocko_unten.py).
Aufruf: python3 werkzeuge/klang/rocko.py [11 ... 16]   schreibt die Spuren als .ogg
Alle Spuren einer Schicht sind auf den Abtastwert gleich lang, src/oberflaeche/taktuhr.gd spielt sie als ein einziges Stück und liest daran den Schlag ab."""
import os, subprocess, sys
from milben import *
from milben import Spur
from urfussel import gestrichen, blech
from schlote import SCHLOT

# Der Refrain, den zwanzigtausend Leute singen: vier Takte, zwölf Töne. (Schlag 0 bis 16, Länge, Halbtöne über C)
REFRAIN = [(0, 1, 4), (1, 1, 7), (2, 1.5, 9), (3.5, .5, 7), (4, 1, 4), (5, 3, 0), (8, 1, 2), (9, 1, 4), (10, 1.5, 7), (11.5, .5, 4), (12, 1, 2), (13, 3, 0)]

# ---------- Instrumente ----------
def verstaerker(x, dreck=8.0, hell=4200):
    """Röhre und Pappmembran: erst schmal, dann übersteuert, dann der Lautsprecher."""
    x = hoch(x, 110); x = x / (np.max(np.abs(x)) + 1e-9) * dreck; y = np.tanh(x + 0.25) - np.tanh(0.25); y = np.tanh(y * 1.6)
    return hoch(tief(tief(y, hell), hell * 1.15) + 0.35 * resonanz(y, 2300, 2) * (hell > 3000), 75)
def powerchord(f, d, stumm=False, dreck=8.0, toene=(1, 1.5, 2.0), hell=4200):
    x = sum(saite(f * r * v, d, 0.85, 0.972 if stumm else 0.9992) for r in toene for v in (1, 1.002)); n = len(x)
    return verstaerker(x, dreck, 2000 if stumm else hell) * bogen(n, [(0, 0), (0.004, 1), (0.35 if stumm else 0.92, 0.45 if stumm else 0.9), (1, 0)])
def solo(f, d, von=None):
    """Singende Leadgitarre, zieht die Saite in den Ton und zittert am Ende."""
    n = int(d * SR); t = np.arange(n) / SR; z = (von or f * 0.944) + (f - (von or f * 0.944)) * np.clip(t / 0.06, 0, 1) ** 0.6
    v = z * (1 + 0.011 * np.sin(2 * np.pi * 5.8 * t) * np.clip(t * 3 - 0.5, 0, 1)); x = sum(ton(v * k) / k for k in range(1, 9))
    return verstaerker(x + 0.02 * rng.standard_normal(n), 5, 3600) * bogen(n, [(0, 0), (min(.2, .008 / d), 1), (0.85, 0.85), (1, 0)])
def bassgitarre(f, d, knurr=1.8):
    n = int(d * SR); x = saite(f, d, 0.55, 0.9975); x = x / np.max(np.abs(x)); fr = f * (1 + 0.6 * np.exp(-np.arange(n) / SR / 0.012))
    return (tief(saettigen(x * 1.6, knurr), 1500) * 0.75 + ton(fr) * 0.75 + 0.3 * ton(fr * 2)) * bogen(n, [(0, 0), (min(.1, .003 / d), 1), (0.8, 0.6), (1, 0)])
def herz(g=1.0): n = int(0.34 * SR); return saettigen(ton(50 * (1 + 2.2 * np.exp(-np.arange(n) / SR / 0.018))) * huelle(n, 0.001, 0.12), 2) * g + resonanz(rausch(0.34), 230, 2) * huelle(n, 0.0008, 0.02) * 0.5 * g
def trommel(art):
    if art == "kick": n = int(0.3 * SR); return saettigen(ton(47 * (1 + 4.5 * np.exp(-np.arange(n) / SR / 0.011))) * huelle(n, 0.0006, 0.1), 2.4) + 0.6 * band(rausch(0.3), 1800, 5200) * huelle(n, 0.0003, 0.005)
    if art == "snare": n = int(0.32 * SR); return moden(0.32, [(188, 1, 0.055), (283, .6, 0.04)], 0.0004) + band(rausch(0.32), 1300, 9000) * huelle(n, 0.0004, 0.055) * 1.2
    if art == "hut": n = int(0.09 * SR); return hoch(rausch(0.09), 6500) * huelle(n, 0.0003, 0.013)
    if art == "offen": n = int(0.3 * SR); return hoch(rausch(0.3), 5500) * bogen(n, [(0, 0), (0.004, 1), (0.6, 0.35), (0.7, 0), (1, 0)])
    if art == "becken": n = int(2.4 * SR); return weit(lambda: (band(rausch(2.4), 3000, 12000) + sum(resonanz(rausch(2.4), zf(2600, 8000), 30) for _ in range(5)) * 0.5) * huelle(n, 0.0008, 0.7))
    f = float(art); n = int(0.4 * SR); return ton(f * (1 + 0.7 * np.exp(-np.arange(n) / SR / 0.03))) * huelle(n, 0.0008, 0.12) + band(rausch(0.4), 800, 5000) * huelle(n, 0.0004, 0.006) * 0.5
def klatsch(k=7):
    """Viele Hände, jede ein wenig anders groß und nie ganz gleichzeitig."""
    return mische(*[(abs(rng.normal(0, 0.007)), seite((resonanz(rausch(0.09), zf(1000, 2100), 2.2) + 0.5 * band(rausch(0.09), 900, 6000)) * huelle(int(0.09 * SR), 0.0004, zf(0.008, 0.02)), zf(-0.9, 0.9)), zf(0.5, 1)) for _ in range(k)])
def rocko_sagt(w, melo, tempo, dehnen=None, hauch=0.25, gross=1.06):
    """Rauchige Stimme: Kehle mit Schmirgel, ein Hauch Verstärker."""
    a = mund(w, melo, gross, tempo, hauch, 0.008, dehnen, 0.5); n = len(a); rauh = 1 + 0.35 * tief(rng.standard_normal(n), 60) * 12
    return a * np.clip(rauh, 0.3, 1.7) + 0.30 * band(np.tanh(a / (np.std(a) + 1e-9) * 1.5), 500, 3200) * np.std(a) * 2

# ---------- Schicht 11: Stadionrock, 96 Schläge ----------
def s11():
    v = 60 / 96; L = 32 * v; bass, schl, git, kla = (Spur(0, L) for _ in range(4))
    C, Es, F, G, A, B = 65.41, 77.78, 87.31, 98.0, 110.0, 116.54
    grund = [[(0, C), (1, C), (2, Es), (3, F)], [(0, C), (1, C), (2, Es), (3, F)], [(0, B / 2), (1, B / 2), (2, B / 2), (3, C)], [(0, F), (1, F), (2, Es), (3, F)],
             [(0, C), (1, C), (2, C), (3, G)], [(0, A), (1, A), (2, G), (3, A)], [(0, G), (1, G), (2, F), (3, F)], [(0, C), (1, C), (2, Es), (3, G)]]
    for t, takt in enumerate(grund):
        for s, f in takt:
            bass.dazu((t * 4 + s) * v, herz(), 0.9); bass.dazu((t * 4 + s) * v, bassgitarre(f, 0.46 * v * 1.9), 0.8); bass.dazu((t * 4 + s + .5) * v, bassgitarre(f, 0.40 * v), 0.42)
        for s in range(4):
            schl.dazu((t * 4 + s) * v, trommel("snare" if s % 2 else "kick"), 1.0 if s % 2 else 1.1)
            for h in (0, .5): schl.dazu((t * 4 + s + h) * v, trommel("hut"), .5 if h == 0 else .32, .4)
            if s % 2: kla.dazu((t * 4 + s) * v, klatsch(10), 1.0)
        schl.dazu((t * 4 + 2.5) * v, trommel("kick"), 0.85)
        if t % 4 == 0: schl.dazu(t * 4 * v, trommel("becken"), 0.5, 0)
        if t == 3: schl.dazu((t * 4 + 3.5) * v, trommel("snare"), 0.6); kla.dazu((t * 4 + 3.5) * v, klatsch(), 0.7)
        if t == 7:
            for k, f in enumerate((210, 210, 165, 165, 120, 120)): schl.dazu((t * 4 + 2.5 + k * .25) * v, trommel(f), 0.8, -.5 + .2 * k)
            for s in (2, 2.5, 3.5): kla.dazu((t * 4 + s) * v, klatsch(), 0.7)
    for t in range(4): # Riff: zwei Stiche, dann der offene Akkord auf der Drei, damit die Vier Platz hat
        f = [C, C, B / 2, F][t] * 2
        for s, g, d, st in ((0, f, .9, False), (1, f, .4, True), (1.5, f, .4, True), (2, Es * 2 if t < 2 else f, .9, False), (3, F * 2 if t < 3 else G * 2, .85, False)): 
            for p in (-.8, .8): git.dazu((t * 4 + s) * v, powerchord(g, d * v, st), .42 if st else .6, p)
    for t, f in enumerate([C, A / 2, G, C]):
        for h in (0, 2):
            for p in (-.85, .85): git.dazu(((t + 4) * 4 + h) * v, powerchord((f if not (t == 2 and h) else F) * 2, 1.95 * v), .42, p)
    for s, d, h in REFRAIN: git.dazu((16 + s) * v, solo(hz(h), d * v * 0.97), .55, .1)
    return {"bass": (bass.y, -21), "schlagzeug": (schl.y, -20), "gitarre": (git.y, -20), "klatschen": (kla.y, -26)}

# ---------- Schicht 12: warme Disco, 112 Schläge ----------
def s12():
    v = 60 / 112; L = 32 * v; bass, schl, stre, git = (Spur(0, L) for _ in range(4))
    akk = [(0, (0, 4, 7, 11)), (-3, (0, 4, 7, 9)), (-7, (0, 4, 5, 9)), (-5, (2, 5, 7, 11)), (0, (0, 4, 7, 9)), (-3, (0, 4, 7, 9)), (-5, (2, 5, 7, 9)), (0, (0, 4, 7, 9))]
    for t, (g, a) in enumerate(akk):
        for s in range(8): # Oktavbass: tief auf den Schlag, hoch dazwischen, am Taktende ein kleiner Lauf
            h = g - 24 + (12 if s % 2 else 0)
            if s == 7: h = akk[(t + 1) % 8][0] - 24 + (2 if t % 2 else -1 if akk[(t + 1) % 8][0] > -7 else 2)
            bass.dazu((t * 4 + s / 2) * v, bassgitarre(hz(h), 0.42 * v, 1.3), 0.95 if s % 2 == 0 else 0.6)
        for s in range(4):
            bass.dazu((t * 4 + s) * v, herz(0.8), 0.5); schl.dazu((t * 4 + s) * v, trommel("kick"), 1.0); schl.dazu((t * 4 + s + .5) * v, trommel("offen"), .42, .3)
            for h in (0, .25, .75): schl.dazu((t * 4 + s + h) * v, trommel("hut"), .30, .5)
            if s % 2: schl.dazu((t * 4 + s) * v, klatsch(6), .8); schl.dazu((t * 4 + s) * v, trommel("snare"), .4)
        for s in (0, .75, 1.5, 2.25, 2.75, 3.5): # Hackgitarre mit Quak
            n = int(0.13 * SR); x = sum(saite(hz(q + 12), 0.13, .9, .985) for q in a[1:]); x = x + 0.7 * wandernd(x, np.linspace(700, 2300, n) if s % 1 else np.linspace(1900, 800, n), 4)
            git.dazu((t * 4 + s) * v, hoch(x, 350) * huelle(n, 0.0008, 0.05), .5, -.45)
        for s in (1, 3): git.dazu((t * 4 + s) * v, np.tile(np.r_[hoch(rausch(0.02), 1200) * huelle(int(0.02 * SR), .0004, .006)], 2), .12, -.45)
        for q in a: # Streicherteppich
            n = int(4.05 * v * SR); stre.dazu(t * 4 * v, sum(seite(gestrichen(hz(q) * w, n / SR + .001, .7)[:n], p) for w, p in ((1, -.7), (1.004, .7))) * bogen(n, [(0, 0), (.06, 1), (.92, .9), (1, 0)])[:, None], .13)
        if t in (3, 7): # der Lauf nach oben, ohne den keine Disco auskommt
            for k in range(8): n = int(.3 * v * SR); stre.dazu((t * 4 + 2 + k / 4) * v, gestrichen(hz([7, 9, 11, 12, 14, 16, 19, 21][k] if t == 3 else [0, 2, 4, 7, 9, 12, 14, 16][k]), n / SR + .001)[:n] * huelle(n, .006, .12), .55, -.6 + .15 * k)
    for s, d, h in REFRAIN:
        for o, g, p in ((12, .5, -.35), (0, .4, .35)): n = int(d * v * .97 * SR); stre.dazu((16 + s) * v, gestrichen(hz(h + o), n / SR + .001)[:n] * bogen(n, [(0, 0), (min(.3, .03 / (n / SR)), 1), (.85, .85), (1, 0)]), g, p)
    return {"bass": (bass.y, -21), "schlagzeug": (schl.y, -21), "streicher": (stre.y, -22), "gitarre": (git.y, -27)}

# ---------- Schicht 13: Der Ring selbst ist die Musik, er schwingt einmal je Sekunde ----------
def s13():
    s = 16.0; n = int(s * SR); t = np.arange(n) / SR; aus = {}; f = 65.4375 # Grundton C, geht in 16 s genau auf
    schwingt = 0.62 + 0.38 * np.exp(-(t % 1.0) / 0.45) * np.clip((t % 1.0) / 0.03, 0, 1)
    klar = lambda k: sum(a * np.sin(2 * np.pi * round(f * r * s) / s * t + p) * (1 + 0.25 * np.sin(2 * np.pi * z / s * t + p)) for r, a, p, z in ((1, 1, 0, 16), (1.001, .6, 1, 8), (2, .55, 2, 16), (3, .16 + .06 * k, 3, 24), (4, .10 + .07 * k, 1, 16), (5, .02 * k, 2, 32), (6, .025 * k, 4, 16), (8, .02 * k, 5, 40)))
    for k in range(5):
        dreck = (1 - k / 4) ** 1.3; y = np.zeros((n, 2)); rng_ = klar(k) * schwingt
        for c in range(2):
            stumpf = kreis_filter(saettigen(rng_, 1 + 3 * dreck), lambda q: 1 / (1 + (q / (420 + 900 * k)) ** 4))
            schepper = kreis_rausch(s, lambda q: glocke(q, 310, .25) + .8 * glocke(q, 870, .2) + .5 * glocke(q, 1730, .25)) * np.clip(np.sin(2 * np.pi * f / 2 * t), 0, 1) ** 3 * schwingt
            y[:, c] = stumpf + 0.75 * dreck * schepper
        if k > 1: # je blanker, desto mehr singt oben etwas mit
            for r, z, p in ((8, 5, -.6), (12, 7, .6), (16, 11, 0)): y += seite(np.sin(2 * np.pi * round(f * r * s) / s * t) * (0.5 + 0.5 * np.sin(2 * np.pi * z / s * t + r)), p) * 0.03 * (k - 1)
        aus["%d" % k] = (y, -25)
    return aus

def schreibe_ogg(ziel, y, pegel):
    from klaenge import lautheit
    y = y - y.mean(0); y = y * 10 ** ((pegel - lautheit(y)) / 20); sp = np.max(np.abs(y)); y = np.where(np.abs(y) > .8, np.sign(y) * (.8 + .18 * np.tanh((np.abs(y) - .8) / .18)), y)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", ziel], input=y.astype("<f4").tobytes(), check=True)
    print(f"{os.path.basename(ziel):26s} {len(y)/SR:8.4f} s  {pegel:5.1f} LUFS  Spitze {20*np.log10(sp):5.1f}  {os.path.getsize(ziel)//1024} KB")

if __name__ == "__main__":
    z = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/klaenge/")
    from rocko_unten import s14, s15, s16
    for nr, fn, name in (("11", s11, "musik_11_%s"), ("12", s12, "musik_12_%s"), ("13", s13, "ring_brummt_%s"), ("14", s14, "musik_14_%s"), ("15", s15, "musik_15_%s"), ("16", s16, "musik_16_%s")):
        if len(sys.argv) > 1 and nr not in sys.argv: continue
        saat(int(nr))
        for spur, (y, p) in fn().items(): schreibe_ogg(z + name % spur + ".ogg", y, p)
