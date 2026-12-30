"""Klänge der Milbenstadt (Schicht 7): Pfiffe, Chor, Murmelsprache, Trappeln, Häuser, die Milbenband, Bitte lüften. Wird von klaenge.py geladen.
Die Milben reden mit einem kleinen gerechneten Mund (`mund`): Lautfolge plus Melodie, einmal für winzige Kehlen, einmal für die Königin.
Band und Arbeitslied laufen mit 125 Schlägen in der Minute: zwei Schläge sind 0,96 s, genau eine Runde der Tanzbewegung."""
import numpy as np
from bausteine import *

C5 = 523.25
STUFEN = [0, 2, 4, 7, 9]
def hz(h): return C5 * 2 ** (h / 12)
def penta(k): return hz(STUFEN[k % 5] + 12 * (k // 5))
def zf(a, b): return rng.uniform(a, b)
def norm(x): return x / (np.max(np.abs(x)) + 1e-9)

# ---------- Der kleine Mund ----------
# Laut: (F1, F2, F3, Stimme, Luft, Farbe der Luft in Hz, Länge in s)
LAUT = {"a": (760, 1300, 2500, 1, .05, 2000, .11), "e": (480, 1700, 2500, 1, .05, 2200, .10), "i": (290, 2250, 3000, .9, .05, 2600, .10), "o": (450, 850, 2400, 1, .05, 1800, .11),
        "u": (320, 780, 2300, .95, .05, 1500, .11), "ü": (330, 1650, 2250, .9, .05, 2200, .11), "I": (390, 2000, 2650, 1, .05, 2300, .085), "ə": (450, 1500, 2450, .8, .05, 2000, .085), "Y": (400, 1500, 2250, 1, .05, 2000, .10),
        "m": (270, 1050, 2200, .38, .0, 1000, .07), "n": (270, 1600, 2600, .38, .0, 1000, .06), "l": (350, 1250, 2700, .6, .0, 1500, .055), "w": (300, 700, 2200, .55, .03, 900, .05), "j": (290, 2150, 2900, .7, .05, 2600, .045),
        "h": (600, 1300, 2500, .0, .55, 1500, .06), "f": (400, 1300, 2400, .0, .16, 5200, .085), "s": (400, 1700, 2600, .0, .6, 6200, .08), "T": (400, 1700, 2600, .0, .34, 4300, .028), "P": (300, 800, 2200, .0, .4, 1300, .014),
        "b": (260, 800, 2200, .16, .0, 1000, .045), "g": (270, 1900, 2300, .16, .0, 1000, .04), "k": (270, 1900, 2300, .0, .9, 2300, .022), "S": (380, 1500, 2300, .0, .42, 2700, .11), "E": (560, 1750, 2500, 1, .05, 2000, .11), "R": (480, 1150, 2300, .6, .10, 1300, .05),
        "d": (270, 1700, 2600, .18, .0, 1000, .04), "N": (280, 2000, 2600, .38, .0, 1000, .06), "C": (380, 2000, 2900, .0, .34, 4000, .075), "x": (520, 1250, 2400, .0, .45, 1500, .075), "-": (400, 1400, 2400, .0, .0, 1500, .05)}

def mund(laute, melodie, gross=1.55, tempo=1.0, rauh=0.10, zittern=0.012, dehnen=None, zisch=1.0):
    """laute: Zeichenkette aus LAUT. melodie: [(0..1, Hz)]. gross: 1 = Erwachsener, größer = kleinere Kehle. dehnen: {Stelle: Faktor}. zisch: Lautheit der Zischlaute."""
    d = [LAUT[c][6] / tempo * (dehnen or {}).get(i, 1.0) for i, c in enumerate(laute)]
    n = int((sum(d) + 0.05) * SR); spur = np.zeros((6, n)); a = 0
    for c, l in zip(laute, d):
        e = min(n, a + int(l * SR)); spur[:, a:e] = np.array(LAUT[c][:6])[:, None]; a = e
    spur[:3, a:] = spur[:3, a - 1:a]; spur[5, a:] = spur[5, a - 1]
    def weich(x, s): # Zunge und Lippen brauchen einen Moment
        w = max(3, int(s * SR)); return np.convolve(np.pad(x, (w // 2, w - w // 2 - 1), "edge"), np.hanning(w + 2)[1:-1] / np.hanning(w + 2).sum(), "valid")
    F = [np.clip(weich(spur[k], 0.040) * gross, 100, 6900) for k in range(3)]; st = weich(spur[3], 0.016); lu = weich(spur[4], 0.007); farbe = np.clip(weich(spur[5], 0.02) * min(gross, 1.25), 200, 6900)
    f0 = bogen(n, melodie) * (1 + zittern * ton(np.full(n, 6.3), zf(0, 6)) + 0.004 * tief(rng.standard_normal(n), 25) * 18)
    p = (np.cumsum(f0) / SR) % 1.0
    puls = np.where(p < 0.6, np.sin(np.pi * (p / 0.6) ** 1.4) ** 2, 0) - 0.3; puls = np.diff(puls, prepend=puls[0]) * SR / 6000 + 0.4 * puls + rauh * rng.standard_normal(n) * (p < 0.4)
    q = puls * st
    y = wandernd(q, F[0], 5) + 0.62 * wandernd(q, F[1], 8) + 0.40 * wandernd(q, F[2], 9) + 0.10 * q
    r = rng.standard_normal(n) * lu * zisch
    y = y / (np.std(y) + 1e-9) * 0.2 + wandernd(r, farbe, 1.4) * 0.55 + 0.25 * wandernd(r, F[1], 4)
    return ende(y, 0.03)

def chor(laute, noten, zahl, streu, gross=(1.45, 1.75), tempo=1.0, dehnen=None, rauh=0.1, zisch=1.0):
    """Viele Kehlchen, jede ein wenig zu früh, zu spät, zu hoch, zu tief. noten: Liste von Melodien, reihum verteilt."""
    teile = []
    for k in range(zahl):
        v = 2 ** (zf(-0.35, 0.35) / 12); m = [(t, f * v) for t, f in noten[k % len(noten)]]
        teile.append((abs(rng.normal(0, streu)), seite(mund(laute, m, zf(*gross), tempo * zf(0.93, 1.07), rauh, dehnen=dehnen, zisch=zisch), zf(-0.95, 0.95)), zf(0.6, 1.0)))
    return mische(*teile)

def erbse(n, tempo, tief_=0.55):
    """Die Erbse in der Trillerpfeife: schnelles, nie ganz gleiches Flattern."""
    return 1 - tief_ * (0.5 + 0.5 * ton(tempo * (1 + 0.06 * tief(rng.standard_normal(n), 9) * 30)))

def holz(f, s=0.12, hell=1.0): return moden(s, [(f, 1, 0.022), (f * 2.6, 0.5 * hell, 0.010), (f * 4.9, 0.25 * hell, 0.005)], 0.0002)
def tupf(f, ab=0.006): return moden(0.05, [(f, 1, ab), (f * 2.3, 0.4, ab * 0.5)], 0.0003)
def knack(lo, hi, ab): return band(rausch(0.05), lo, hi) * huelle(int(0.05 * SR), 0.0002, ab)

# ---------- Die Band: acht Takte, alle gleich lang ----------
VIERTEL = 0.48; BAND_S = 8 * 4 * VIERTEL
# Takt 1 bis 4 ist die Melodie der Fusselmühle (src/welt/muehle.gd), Takt 5 bis 8 die Antwort
LIED = [0, 7, 4, 7, 9, 7, 4, 2, 0, 4, 7, 12, 11, 7, 9, 7, 5, 9, 12, 9, 7, 4, 7, 2, 4, 5, 2, -1, 0, 4, 2, 0,
        9, 12, 9, 7, 5, 9, 7, 5, 4, 7, 12, 7, 4, 7, 4, 2, 2, 5, 9, 5, 7, 9, 11, 7, 12, None, 7, None, 0, None, None, None]
AKKORD = [[0, 4, 7], [0, 4, 7], [5, 9, 12], [7, 11, 14], [5, 9, 12], [0, 4, 7], [2, 5, 9], [7, 11, 14]]; GRUND = [0, 0, 5, 7, 5, 0, 2, 0]

def wann(achtel, viertel=VIERTEL):
    """Achtel mit einem Hauch Swing."""
    return (achtel // 2 + (0.56 if achtel % 2 else 0.0)) * viertel

class Spur:
    def __init__(self, platz=0.0, lang=BAND_S): self.y = np.zeros((int(round(lang * SR)), 2)); self.p = platz; self.lang = lang
    def dazu(self, wo, x, g=1.0, p=None):
        z = seite(x, self.p if p is None else p) if x.ndim == 1 else x
        i = (int((wo % self.lang + zf(0, 0.006)) * SR) + np.arange(len(z))) % len(self.y); np.add.at(self.y, i, z * g)

def kamm(f, d):
    """Kamm mit Butterbrotpapier: Summen, das im Papier schnarrt."""
    n = int((d + 0.05) * SR); v = 1 + 0.010 * ton(np.full(n, 5.6)) * np.linspace(0, 1, n) - 0.04 * np.exp(-np.arange(n) / SR / 0.02)
    y = saettigen(ton(f * v) + 0.35 * ton(f * 2 * v), 5) ; y = np.sign(y) * np.abs(y) ** 0.7
    y = resonanz(y, 1250, 2) + 0.8 * resonanz(y, 2500, 3) + 0.35 * resonanz(y, 4200, 4) + 0.10 * hoch(rng.standard_normal(n), 3000) * (0.5 + 0.5 * ton(f * v))
    return norm(y) * bogen(n, [(0, 0), (min(0.25, 0.02 / d), 1), (0.8, 0.75), (1, 0)])

def band_kamm():
    s = Spur(-0.15); k = 0
    while k < 64:
        if LIED[k] is None: k += 1; continue
        l = 1
        while k + l < 64 and LIED[k + l] is None: l += 1
        s.dazu(wann(k), kamm(hz(LIED[k] - 12), (wann(k + l) if k + l < 64 else BAND_S) - wann(k) - 0.05), 1.0 if k % 2 == 0 else 0.8); k += l
    return s.y
def band_glas():
    s = Spur()
    for t in range(8):
        a = AKKORD[t]
        for k, w in enumerate((1, 3, 4, 7)):
            f = hz(a[(k + t) % 3] + 12); s.dazu(wann(t * 8 + w), moden(0.9, [(f, 1, 0.22), (f * 1.004, 0.5, 0.2), (f * 2.32, 0.4, 0.09), (f * 4.2, 0.2, 0.04)], 0.0004) + 0, 0.8, [-0.7, 0.6, -0.3, 0.8][k])
    return s.y
def band_gummi():
    s = Spur(0.05)
    def boing(h, d):
        n = int(d * SR); f = hz(h - 24); fr = f * (1 + 0.35 * np.exp(-np.arange(n) / SR / 0.018)) * (1 + 0.02 * ton(np.full(n, 11.0)) * huelle(n, 0.001, 0.2))
        return (saettigen(ton(fr) + 0.5 * ton(fr * 2) + 0.3 * ton(fr * 3), 1.8) + 0.25 * ton(fr * 6)) * huelle(n, 0.001, 0.24)
    for t in range(8):
        g = GRUND[t]; q = g + 7 if g < 5 else g - 5
        for w, h, l in ((0, g, .4), (3, g, .2), (4, q, .4), (6, g + 12 if g < 3 else g, .22)): s.dazu(wann(t * 8 + w), boing(h, l + 0.1), 1.0 if w in (0, 4) else 0.6)
    return s.y
def band_dose():
    s = Spur(0.35)
    def dose(g): return mische((0, moden(0.25, [(410, 1, 0.03), (930, 0.8, 0.035), (1740, 0.6, 0.025), (3150, 0.4, 0.015)], 0.0002), g), (0, weit(lambda: band(rausch(0.2), 1800, 7500) * huelle(int(0.2 * SR), 0.0005, 0.045)), 0.7 * g), (0.03, koernig(0.12, 120, lambda u: tupf(zf(2500, 5500), 0.002) * 0.4, lambda u: 1 - u), g))
    for t in range(8):
        for w, g in ((2, 1), (6, 1), (5, .25), (7, .35)): s.dazu(wann(t * 8 + w), dose(g))
        if t in (3, 7):
            for k in range(4): s.dazu((t * 4 + 3) * VIERTEL + k * VIERTEL / 4, dose(0.3 + 0.18 * k))
    return s.y
def band_loeffel():
    s = Spur(-0.55)
    def klapp(h): return moden(0.12, [(2350 * h, 1, 0.012), (3700 * h, 0.7, 0.009), (5900 * h, 0.4, 0.006), (1150 * h, 0.5, 0.01)], 0.0002)
    for v in range(32):
        muster = [(0, .9), (.5, .45), (.75, .6)] if v % 4 != 3 else [(0, .8), (.25, .5), (.5, .6), (.75, .9)]
        for w, g in muster: s.dazu((v + w) * VIERTEL, klapp(zf(0.97, 1.03)), g); s.dazu((v + w) * VIERTEL + 0.012, klapp(1.12), g * 0.5)
    return s.y
def band_flasche():
    s = Spur()
    def huu(f, d):
        n = int(d * SR); luft = wandernd(rausch(d)[:n], np.full(n, f), 14)
        return (ton(f * (1 - 0.03 * np.exp(-np.arange(n) / SR / 0.03))) * 0.7 + 0.08 * ton(np.full(n, f * 3.0)) + luft * 2.2) * bogen(n, [(0, 0), (0.18, 1), (0.6, 0.6), (1, 0)]) + band(rausch(d)[:n], 1500, 6000) * huelle(n, 0.002, 0.02) * 0.25
    for t in range(8):
        for w in (1, 3, 5, 7):
            for k, h in enumerate(AKKORD[t]): s.dazu(wann(t * 8 + w), huu(hz(h - 12 if h > 8 else h), 0.17 if w != 7 else 0.24), 0.6, (-0.6, 0.0, 0.6)[k])
    return s.y
def band_saege():
    # Singende Säge: ein einziger langer Ton, der von Note zu Note rutscht
    n = int(round(BAND_S * SR)); ziel = [12, 7, 9, 11, 12, 16, 14, 11]; t = np.arange(n) / SR / (4 * VIERTEL); i = np.floor(t).astype(int) % 8; u = t % 1
    z = np.array(ziel, float); gleit = np.clip((u - 0.80) / 0.20, 0, 1); gleit = gleit * gleit * (3 - 2 * gleit)
    h = z[i] + (z[(i + 1) % 8] - z[i]) * gleit; f = hz(h) * (1 + 0.013 * np.sin(2 * np.pi * np.round(5.6 * BAND_S) / BAND_S * np.arange(n) / SR))
    ph = np.cumsum(f) / SR; ph = ph * np.round(ph[-1]) / ph[-1] # geht am Ende der Schleife genau auf
    a = 0.55 + 0.45 * np.sin(np.pi * u) ** 0.6
    y = (np.sin(2 * np.pi * ph) + 0.10 * np.sin(4 * np.pi * ph) + 0.05 * np.sin(6 * np.pi * ph)) * a + kreis_rausch(BAND_S, lambda f: glocke(f, 2600, 0.5))[:n] * 0.012 * a
    return seite(y, 0.45 + 0.2 * np.sin(2 * np.pi * np.arange(n) / n * 2))
def band_pauke():
    s = Spur(0.0)
    def bumm(h, g=1.0):
        n = int(0.6 * SR); f = hz(h - 36 if h > 4 else h - 24)
        return (saettigen(ton(f * (1 + 1.2 * np.exp(-np.arange(n) / SR / 0.012))) * huelle(n, 0.001, 0.2), 2.2) + 0.5 * resonanz(rausch(0.6), f * 3.2, 3) * huelle(n, 0.0006, 0.05) + 0.4 * band(rausch(0.6), 900, 4500) * huelle(n, 0.0003, 0.005)) * g
    for t in range(8):
        s.dazu(wann(t * 8), bumm(GRUND[t])); s.dazu(wann(t * 8 + 4), bumm(GRUND[t] + 7 if GRUND[t] < 5 else GRUND[t] - 5), 0.75)
        if t % 2: s.dazu(wann(t * 8 + 7), bumm(GRUND[t]), 0.45)
    return s.y
BAND = [("kamm", band_kamm, -22), ("glas", band_glas, -26), ("gummi", band_gummi, -22), ("dose", band_dose, -26), ("löffel", band_loeffel, -28), ("flasche", band_flasche, -25), ("säge", band_saege, -28), ("pauke", band_pauke, -22)]

def anmelden(klang):
    # ---------- Pfeife ----------
    def pfeife(f, laut, tempo):
        n = len(f); a = erbse(n, tempo) * laut
        y = ton(f) + 0.10 * ton(f * 2) + 0.42 * ton(f * 1.012 + 21)            # zwei Kammern, die gegeneinander schweben
        return y * a * 0.6 + wandernd(rng.standard_normal(n), f, 7) * a * 1.3 + band(rng.standard_normal(n), 2500, 7500) * a * 0.10

    @klang("pfiff_kurz", 3, -17, 0.0, bus="Hand")
    def _(i):
        s = 0.30; n = int(s * SR); f0 = [1567.98, 1760.0, 2093.0][i]
        f = f0 * bogen(n, [(0, 0.86), (0.12, 1.0), (0.75, 1.015), (1, 0.93)])
        return raum2(mische((0, pfeife(f, bogen(n, [(0, 0), (0.07, 1), (0.8, 0.9), (1, 0)]), np.full(n, 31.0)), 1), (0, knack(1500, 6000, 0.004), 0.25)), 0.7, 0.12, 5600)

    @klang("pfiff_lang", 1, -19, 0, True, bus="Hand")
    def _(i):
        s = 2.0; n = int(s * SR); t = np.arange(n) / SR; f = 1760.0
        a = 0.72 + 0.28 * np.sin(2 * np.pi * 27 * t + 0.8 * np.sin(2 * np.pi * 1.5 * t)); w = 5.0 * np.sin(2 * np.pi * 2 * t)
        y = np.sin(2 * np.pi * f * t + w) + 0.1 * np.sin(4 * np.pi * f * t + 2 * w) + 0.4 * np.sin(2 * np.pi * (f + 27) * t + w)
        return (y * 0.6 + kreis_rausch(s, lambda q: glocke(q, f, 0.10)) * 0.3 + kreis_rausch(s, lambda q: glocke(q, 4500, 0.5)) * 0.05) * a

    @klang("pfiff_triller", 1, -16, 0.0, bus="Hand")
    def _(i):
        # Trrr-tü-tüüü: drei Stufen hinauf, die Erbse rast
        t = []
        for a, d, f0 in ((0, 0.17, 1046.5), (0.20, 0.17, 1318.5), (0.40, 0.46, 1567.98)):
            n = int(d * SR); t.append((a, pfeife(f0 * bogen(n, [(0, 0.9), (0.15, 1), (0.8, 1.01), (1, 0.95)]), bogen(n, [(0, 0), (0.08, 1), (0.8, 0.9), (1, 0)]), np.linspace(30, 40, n)), 1))
        return raum2(mische(*t), 0.8, 0.13, 5600)

    # ---------- Stimmen ----------
    @klang("chor_antwort", 5, -14, 0.0)
    def _(i):
        # "Hujuuu!" aus zwanzig Kehlchen, gemeinsam, aber nie genau gemeinsam
        a, b = [(0, 7), (2, 9), (4, 12), (0, 9), (4, 9)][i]
        def m(h): return [(0, hz(a + h) * 0.85), (0.18, hz(a + h)), (0.32, hz(b + h)), (0.9, hz(b + h)), (1, hz(b + h) * 0.9)]
        n2 = [m(0), m(0), [(t, f * 2 ** ((-5 if (b in (12, 7, 9)) else -4) / 12)) for t, f in m(0)], m(-12)]
        return raum2(chor("hujuuu", n2, 20, 0.035, dehnen={1: 1.0, 3: 1.5, 4: 1.8, 5: 2.2}), 1.1, 0.16, 5600)

    @klang("chor_jubel", 3, -12, 0.0)
    def _(i):
        # Juhuuu, Klatschen, ein paar Vorwitzige quietschen dazwischen
        g = [0, 4, 7][i]
        def m(h, e): return [(0, hz(g + h)), (0.3, hz(g + h) * 1.05), (0.45, hz(g + h + e)), (0.8, hz(g + h + e) * 1.02), (1, hz(g + h) * 0.9)]
        j = chor(["juhuuu", "jiheeie", "huwaaa"][i], [m(0, 5), m(4, 5), m(-5, 5), m(0, 12)], 26, 0.10, dehnen={3: 1.6, 4: 1.8, 5: 1.4})
        klatschen = koernig(1.5, 85, lambda u: knack(900, 5200, zf(0.003, 0.007)) * zf(0.2, 0.7), lambda u: min(1, u * 5) * (1 - u) ** 0.7, 1.0)
        wuff = [(zf(0.25, 1.0), seite(mund("wiii", [(0, zf(700, 900)), (0.5, zf(1200, 1700)), (1, zf(800, 1100))], 1.8), zf(-0.9, 0.9)), 0.45) for _ in range(5)]
        return raum2(mische((0, j, 1.0), (0.15, klatschen, 0.55), *wuff), 1.2, 0.16, 5600)

    REDE = ["hama", "nu-nu", "mimami", "bolaba", "wIwa", "omnomi", "lüla", "gab-bi", "bubuma", "ejala", "mamomü", "ni-hoi"]
    @klang("milbe_murmelt", 12, -21, 0.03)
    def _(i):
        w = REDE[i]; g = penta(3 + (i * 3) % 5) * 0.72; e = [1.35, 0.8, 1.1, 0.75, 1.4, 1.15][i % 6] # Frage hoch, Feststellung runter
        return schlauch(mund(w, [(0, g), (0.3, g * zf(1.1, 1.3)), (0.65, g * zf(0.85, 1.0)), (1, g * e)], zf(1.5, 1.75), zf(0.95, 1.15)), 0.18, 1.6)

    @klang("milbe_nein", 1, -17, 0.01)
    def _(i):
        # Strenges "Nt-nt": zwei trockene Schnalzer, dahinter ein kurzes Brummeln
        def nt(f): return mische((0, blase(f, 0.09, 0.006, 0.6, 0, 0.03, 1.4, 0.1, 0.9), 1.0), (0, moden(0.05, [(f * 2.4, 1, 0.006), (f * 4.1, 0.5, 0.003)], 0.0002), 0.6))
        return schlauch(mische((0, nt(880), 1.0), (0.17, nt(740), 1.0), (0.36, mund("mm", [(0, 420), (1, 330)], 1.6), 0.7)), 0.2, 1.5)

    @klang("milbe_kichert", 4, -20, 0.02)
    def _(i):
        k = [5, 4, 6, 4][i]; g = penta(4 + i) * 0.75
        return schlauch(mische(*[(0.095 * j * (1 + 0.04 * j), mund(["hi", "he", "hI", "ha"][i], [(0, g * (1.18 - 0.07 * j) * 1.1), (1, g * (1.12 - 0.07 * j))], 1.7, 1.7), 1.0 - 0.1 * j) for j in range(k)]), 0.18, 1.6)

    @klang("feilschen", 3, -18, 0.01)
    def _(i):
        # Zahlen in Murmelsprache, jede Fassung bietet höher
        w = ["bIbI-baba", "nama-nu-nI", "gogobi-ja"][i]; g = penta(2 + i * 2) * 0.72
        return schlauch(mund(w, [(0, g), (0.4, g * 1.12), (0.7, g), (1, g * 1.5)], 1.55, 1.25), 0.2, 1.6)

    @klang("handschlag", 1, -15, 0.02)
    def _(i):
        # Klatsch, und in der Hand klingelt schon die Münze
        kl = weit(lambda: band(rausch(0.08), 900, 6500) * huelle(int(0.08 * SR), 0.0003, 0.010))
        return raum2(mische((0, kl, 1.1), (0, ton(np.linspace(330, 150, 3000)) * huelle(3000, 0.0008, 0.02), 0.9), (0.07, kalimba(1046.5, 0.7), 0.35), (0.13, moden(0.5, [(2093, 1, 0.12), (2105, 0.6, 0.1), (4860, 0.4, 0.05)], 0.0002), 0.3)), 0.6, 0.12, 5600)

    @klang("eimerkette", 1, -23, 0, True)
    def _(i):
        # Arbeitslied ohne Worte: vier Takte, unten brummen die Dicken, oben antworten die Kleinen, der Eimer geht im Takt weiter
        n = int(round(BAND_S / 2 * SR)); y = np.zeros((n, 2))
        def dazu(wo, x, g):
            x = x if x.ndim == 2 else seite(x); np.add.at(y, (int(wo * SR) + np.arange(len(x))) % n, x * g)
        for t in range(4):
            a = [0, 0, -3, 2][t]; b = [7, 9, 4, 7][t]
            dazu(t * 4 * VIERTEL, chor("homm", [[(0, hz(a - 12)), (1, hz(a - 12))], [(0, hz(a - 5)), (1, hz(a - 5))]], 6, 0.02, (1.2, 1.35), dehnen={1: 2.2, 2: 1.6}), 0.8)
            dazu((t * 4 + 2) * VIERTEL, chor("hejo", [[(0, hz(b - 3)), (0.4, hz(b)), (1, hz(b))], [(0, hz(b - 7)), (0.4, hz(b - 5)), (1, hz(b - 5))]], 7, 0.025, (1.5, 1.7), dehnen={1: 1.0, 3: 2.0}), 0.8)
            for k in range(4): dazu((t * 4 + k) * VIERTEL + 0.02, mische((0, holz(330 if k % 2 else 262), 0.7), (0.02, knack(800, 3500, 0.006), 0.4)), 0.30)
        return y

    # ---------- Füße ----------
    @klang("trappeln", 1, -29, 0, True)
    def _(i):
        # Acht Füßchen auf Holz: vier und vier, wie Fingerspitzen auf der Tischplatte
        s = 1.6; y = np.zeros(int(s * SR))
        for r in range(4):
            for k in range(8):
                wo = r * 0.4 + (0.030 * k if k < 4 else 0.2 + 0.030 * (k - 4)); kreis_dazu(y, wo + zf(0, 0.004), holz([620, 700, 560, 780][k % 4] * zf(0.95, 1.05), 0.05, 0.8) + tupf(zf(1800, 2600), 0.002) * 0.4, zf(0.5, 1.0) * (1.2 if k % 4 == 0 else 0.8))
        return y

    @klang("trappeln_viele", 1, -32, 0, True)
    def _(i):
        # Dreihundert Füßchenpaare: Regen auf einem Zeltdach
        s = 4.0; y = np.zeros(int(s * SR))
        for _ in range(620): kreis_dazu(y, zf(0, s), tupf(zf(420, 1500), zf(0.003, 0.009)), zf(0.1, 1) ** 1.5)
        for _ in range(160): kreis_dazu(y, zf(0, s), tupf(zf(2000, 4200), 0.002), zf(0.05, 0.4))
        return y + kreis_rausch(s, lambda f: glocke(f, 260, 0.7)) * (0.7 + 0.3 * kreis_welle(s, 10)) * 0.05

    # ---------- Kruste und Haus ----------
    @klang("kruste_klopf", 5, -17, 0.03)
    def _(i):
        # Trockener Lehm, warm: Tock mit hohlem Bauch, zwei Bröckchen kullern nach
        f = [262, 294, 330, 247, 311][i]
        tock = moden(0.2, [(f, 1, 0.035), (f * 1.62, 0.7, 0.024), (f * 2.9, 0.5, 0.012), (f * 5.3, 0.35, 0.006)], 0.0002)
        return raum2(mische((0, tock, 1.0), (0, knack(1000, 6000, 0.005), 0.8), (0, ton(np.linspace(210, 90, 4000)) * huelle(4000, 0.0009, 0.035), 0.8), (0.03, koernig(0.28, 60, lambda u: tupf(zf(900, 2800), 0.004) * zf(0.1, 0.6), lambda u: (1 - u) ** 1.2, 0.9), 0.55)), 0.5, 0.10, 5000)

    @klang("kruste_faellt", 3, -13, 0.03)
    def _(i):
        # Riss läuft, die Platte löst sich, fällt wie ein Blumentopf auf Teppich und zerbröselt
        f = [196, 175, 220][i]
        riss = koernig(0.24, 130, lambda u: tupf(zf(1200, 4200), 0.003) * zf(0.2, 0.9), lambda u: u ** 1.2, 0.8)
        topf = moden(0.35, [(f * 2, 1, 0.05), (f * 3.3, 0.8, 0.035), (f * 5.7, 0.6, 0.02), (f * 9.6, 0.4, 0.010)], 0.0002)
        teppich = saettigen(ton(np.linspace(240, 58, 9000)) * huelle(9000, 0.001, 0.09), 2) + tief(rausch(9000 / SR), 900)[:9000] * huelle(9000, 0.001, 0.03) * 0.8
        krumen = koernig(0.8, 85, lambda u: tupf(zf(600, 2600), zf(0.003, 0.008)) * zf(0.1, 0.8), lambda u: (1 - u) ** 1.6, 0.95)
        return raum2(dicht(mische((0, riss, 0.7), (0.23, knack(900, 7000, 0.007), 1.1), (0.23, topf, 0.9), (0.232, teppich, 1.2), (0.27, krumen, 0.8)), 1.5), 0.7, 0.11, 5000)

    @klang("haus_schuettelt", 1, -14, 0.0)
    def _(i):
        # Nasser Hund: das Schütteln nimmt Fahrt auf, Schindeln klappern mit, Staub fliegt nach beiden Seiten, ein letzter Ruck
        s = 0.95; n = int(s * SR); tempo = bogen(n, [(0, 9), (0.4, 17), (0.8, 15), (1, 8)]); ph = 2 * np.pi * np.cumsum(tempo) / SR
        klatsch = np.clip(np.sin(ph), 0, 1) ** 3; hue = bogen(n, [(0, 0.2), (0.35, 1), (0.8, 0.9), (1, 0)])
        fell = weit(lambda: (wandernd(rausch(s), 700 + 1500 * klatsch, 1.4) + 0.4 * wandernd(rausch(s), 3500 + 1500 * klatsch, 1.6)) * (0.15 + 0.85 * klatsch) * hue)
        fell[:, 0] *= 0.6 + 0.4 * np.sin(ph / 2); fell[:, 1] *= 0.6 - 0.4 * np.sin(ph / 2)
        schindeln = []; a = 0.0
        while a < 0.9: schindeln.append((a, seite(holz(zf(380, 900), 0.08), zf(-0.8, 0.8)), 0.45 * hue[int(a * SR)])); a += 0.5 / tempo[int(a * SR)]
        bauch = ton(70 + 25 * klatsch) * hue * (0.3 + 0.7 * klatsch)
        return raum2(mische((0, fell, 1.2), *schindeln, (0, bauch, 0.33), (0.96, mische((0, holz(262, 0.2), 1), (0, ton(np.linspace(190, 80, 4500)) * huelle(4500, 0.001, 0.04), 1)), 0.7)), 0.6, 0.10, 5000)

    @klang("haus_licht", 1, -18, 0.0)
    def _(i):
        # Klick-klack, und das warme Licht hat einen Ton
        schalter = mische((0, moden(0.06, [(2300, 1, 0.005), (4100, 0.6, 0.003), (820, 0.7, 0.008)], 0.0002), 1), (0.035, moden(0.06, [(1700, 1, 0.006), (3300, 0.5, 0.003), (620, 0.8, 0.010)], 0.0002), 1.1))
        n = int(1.1 * SR); glimm = [(0.05, seite(ton(np.full(n, f)) * bogen(n, [(0, 0), (0.12, 1), (1, 0)]), p), g) for f, p, g in ((523.25, 0, 0.16), (659.25, -0.6, 0.10), (783.99, 0.6, 0.10), (1569.5, 0.2, 0.03))]
        return raum2(mische((0, schalter, 1.0), *glimm), 0.8, 0.12, 5600)

    @klang("haus_tuer", 3, -15, 0.0, duckt=0.65)
    def _(i):
        # Türchen auf, Glöckchen dran. Immer C, das Spiel stimmt jedes weitere Haus höher
        s = 0.16; n = int(s * SR); quietsch = norm(wandernd(rausch(s), bogen(n, [(0, 900 + 90 * i), (0.6, 1500), (1, 1250)]), 18)) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])
        glock = mische(*[(k * [0.085, 0.075, 0.095][i], moden(1.1, [(1046.5, 1, 0.24), (1049, 0.5, 0.22), (2093, 0.35, 0.14), (2890, 0.3, 0.06), (5650, 0.12, 0.025)], 0.0003), [0.75, 0.42, 0.24, 0.12][k]) for k in range(4)])
        return raum2(mische((0, holz(523.25, 0.08), 0.5), (0.01, quietsch, 0.28), (0.13, kalimba(523.25, 1.0), 0.9), (0.13, glock, 0.55), (0.20, holz(392, 0.1), 0.4)), 0.9, 0.13, 6200)

    # ---------- Reitmilbe ----------
    def pfote(f=130, g=1.0): return mische((0, ton(np.linspace(f * 1.8, f, 3200)) * huelle(3200, 0.002, 0.03), 1.0 * g), (0, tief(hoch(rausch(0.07), 250), 1600) * huelle(int(0.07 * SR), 0.003, 0.014), 1.0 * g))

    @klang("reitmilbe_kommt", 1, -15, 0.0)
    def _(i):
        # Galopp auf Watte kommt näher, rutscht heran und schnaubt fröhlich
        t = []; a = 0.0
        for k in range(12): t.append((a, seite(pfote(120 + 12 * (k % 4)), 0.8 - 0.07 * k), 0.25 + 0.065 * k)); a += 0.05 if k % 4 != 3 else 0.12
        n = int(0.3 * SR); rutsch = wandernd(rausch(0.3), bogen(n, [(0, 1800), (1, 700)]), 1.6) * bogen(n, [(0, 0), (0.2, 1), (1, 0)])
        return raum2(mische(*t, (a, rutsch, 0.6), (a + 0.25, mund("mhü", [(0, 262), (0.5, 523), (1, 659)], 1.15, 0.7, 0.3), 0.9), (a + 0.3, wandernd(rausch(0.2), np.linspace(900, 2600, int(0.2 * SR)), 2) * huelle(int(0.2 * SR), 0.02, 0.05) * (0.6 + 0.4 * ton(np.full(int(0.2 * SR), 34.0))), 0.7)), 0.7, 0.12, 4600)

    @klang("reitmilbe_trab", 1, -24, 0, True)
    def _(i):
        s = 2.0; y = np.zeros(int(s * SR))
        for r in range(4):
            for k, w in enumerate((0, 0.06, 0.12, 0.25, 0.31, 0.37)): kreis_dazu(y, r * 0.5 + w, pfote([131, 147, 165][k % 3], 1.0 if k in (0, 3) else 0.6))
            kreis_dazu(y, r * 0.5 + 0.2, moden(0.2, [(3136, 0.5, 0.04), (4700, 0.3, 0.02)]), 0.10) # das Zaumzeug klimpert
        return y

    @klang("reitmilbe_frisst", 3, -18, 0.04)
    def _(i):
        # Happ und zweimal Mampf
        def mampf(f): n = int(0.13 * SR); return wandernd(rausch(0.13), bogen(n, [(0, f), (0.5, f * 2.4), (1, f * 1.2)]), 3) * bogen(n, [(0, 0), (0.2, 1), (0.6, 0.5), (1, 0)]) * 1.3
        return schlauch(mische((0, blase(330 + 40 * i, 0.14, 0.012, 0.5, 0, 0.07, 0.8, 0.7, 0.8), 1.1), (0.11, mampf(620), 0.8), (0.15, koernig(0.1, 90, lambda u: tupf(zf(1500, 3800), 0.002) * 0.4), 0.6), (0.25, mampf(540), 0.7)), 0.2, 1.4)

    @klang("reitmilbe_schnurrt", 1, -17, 0.0)
    def _(i):
        s = 2.4; n = int(s * SR); f = bogen(n, [(0, 23), (0.45, 27), (0.5, 21), (1, 24)]); p = (np.cumsum(f) / SR) % 1; puls = np.exp(-p / 0.10) * bogen(n, [(0, 0), (0.12, 1), (0.44, 0.9), (0.49, 0.25), (0.56, 1), (0.9, 0.8), (1, 0)])
        def seite_(): r = rausch(s) * puls; return resonanz(r, 190, 2) + 0.8 * resonanz(r, 420, 3) + 0.4 * resonanz(r, 1250, 3)
        return raum2(weit(seite_), 0.4, 0.06, 4000)

    # ---------- Maschinen ----------
    @klang("bahn_laeuft", 1, -27, 0, True)
    def _(i):
        # Nähmaschine: Nadel auf, Nadel ab, das Schwungrad surrt in C
        s = 2.0; y = np.zeros(int(s * SR))
        for k in range(18):
            kreis_dazu(y, k * s / 18, moden(0.05, [(1650, 1, 0.005), (3300, 0.5, 0.003), (520, 0.8, 0.010)], 0.0002), 0.9); kreis_dazu(y, k * s / 18 + 0.045, moden(0.05, [(1250, 1, 0.005), (2700, 0.4, 0.003)], 0.0002), 0.55)
        surr = sum(a * kreis_welle(s, round(f * s), q) for f, a, q in ((130.5, 1, 0), (261.5, 0.5, 1), (523.5, 0.25, 2), (1046.5, 0.08, 0.4)))
        return y + surr * 0.045 * (0.85 + 0.15 * kreis_welle(s, 18)) + kreis_rausch(s, lambda f: glocke(f, 2200, 0.8)) * 0.03 * (0.6 + 0.4 * kreis_welle(s, 18))

    @klang("laufrad", 1, -27, 0, True)
    def _(i):
        # Hamsterrad: Sprossen rattern, einmal je Umdrehung quietscht die Achse, sieben Paar Füßchen trippeln
        s = 2.4; y = np.zeros(int(s * SR))
        for k in range(48): kreis_dazu(y, k * s / 48, holz(480 if k % 2 else 540, 0.05, 1.2), 0.55 + 0.25 * (k % 4 == 0))
        for u in range(4):
            n = int(0.16 * SR); kreis_dazu(y, u * 0.6 + 0.1, norm(ton(bogen(n, [(0, 1318), (0.5, 1568), (1, 1400)])) + 0.4 * ton(bogen(n, [(0, 2636), (0.5, 3136), (1, 2800)]))) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.13)
        for _ in range(90): kreis_dazu(y, zf(0, s), tupf(zf(1200, 2600), 0.003), zf(0.05, 0.3))
        return y

    @klang("muehle_klein", 1, -26, 0, True)
    def _(i):
        # Pfeffermühle, eine Umdrehung in 0,8 s: grobes Mahlen mit Zähnen
        s = 3.2; n = int(s * SR); y = np.zeros(n); dreh = 0.6 + 0.4 * kreis_welle(s, 4)
        for k in range(112): kreis_dazu(y, k * s / 112, moden(0.03, [(900 + 60 * (k % 7), 1, 0.004), (2300, 0.5, 0.002)], 0.0002), 0.5 * dreh[int(k * n / 112)] + 0.1)
        for _ in range(420): a = zf(0, s); kreis_dazu(y, a, tupf(zf(1400, 5200), 0.0025), zf(0.05, 0.7) ** 1.5 * dreh[int(a * SR) % n])
        for k in range(4): kreis_dazu(y, k * 0.8 + 0.5, kalimba([523.25, 587.33, 659.25, 783.99][k], 0.5, 0.5), 0.16)
        return y

    # ---------- Mineure ----------
    @klang("mineure_kreischen", 1, -15, 0.02)
    def _(i):
        # Fünf Milben fliegen los und finden es großartig: "Wiiiii", wird kleiner und tiefer
        t = []
        for k in range(6):
            g = zf(850, 1250); x = mund("wiiiiiiii", [(0, g * 0.8), (0.15, g * 1.25), (0.5, g * 1.05), (1, g * 0.62)], zf(1.6, 1.85), 0.62, zittern=0.03); n = len(x)
            t.append((0.05 * k, seite(tief(x, 5500, 1) * bogen(n, [(0, 0), (0.08, 1), (0.45, 0.5), (1, 0.02)]), np.linspace(zf(-0.3, 0.3), zf(-0.9, 0.9), n)), 0.8))
        n = int(1.2 * SR)
        return raum2(mische(*t, (0, weit(lambda: wandernd(rausch(1.2), bogen(n, [(0, 900), (0.15, 3000), (1, 600)]), 1.5) * huelle(n, 0.02, 0.35)), 0.4)), 1.4, 0.2, 5000)

    @klang("mineure_fump", 2, -11, 0.03)
    def _(i):
        # Dumpfes Fump unter der Kruste, dann rieselt es überall
        n = int(0.8 * SR); f = [58, 65][i]
        fump = saettigen(ton(bogen(n, [(0, f * 4.5), (0.05, f * 1.3), (1, f * 0.8)])) * huelle(n, 0.0015, 0.2), 2.4) + 0.7 * resonanz(rausch(0.8), 260, 2) * huelle(n, 0.001, 0.05)
        staub = weit(lambda: wandernd(rausch(0.8), bogen(n, [(0, 2400), (1, 500)]), 0.9) * bogen(n, [(0, 0), (0.05, 1), (1, 0)]))
        return raum2(dicht(mische((0, fump, 1.4), (0, knack(500, 4000, 0.01), 0.7), (0.01, staub, 0.55), (0.06, koernig(1.0, 100, lambda u: tupf(zf(600, 3200), zf(0.003, 0.007)) * zf(0.1, 0.8), lambda u: (1 - u) ** 1.4, 0.95), 0.6)), 1.8), 1.0, 0.13, 4600)

    # ---------- Stadt und Wetter ----------
    @klang("seufzer", 1, -14, 0.0)
    def _(i):
        # Bruno atmet aus: warmer Wind durch enge Gassen, in den Schornsteinen pfeift ein Akkord
        s = 5.0; n = int(s * SR); h = bogen(n, [(0, 0), (0.18, 1), (0.5, 0.75), (1, 0)])
        def ohr(): return (wandernd(rausch(s), bogen(n, [(0, 380), (0.25, 900), (1, 320)]), 1.0) + 0.45 * wandernd(rausch(s), bogen(n, [(0, 1400), (0.25, 2900), (1, 1100)]), 1.4)) * h
        kamine = [(0.5 + 0.25 * k, seite(wandernd(rausch(3.4), np.full(int(3.4 * SR), f), 60) * bogen(int(3.4 * SR), [(0, 0), (0.3, 1), (1, 0)]), p), 1.5) for k, (f, p) in enumerate(((392, -0.7), (523.25, 0.6), (659.25, -0.2)))]
        from nieser import stimme, A_LAUT
        aah = norm(stimme(bogen(n, [(0, 98), (0.3, 82), (1, 58)]), A_LAUT, 0.6)) * bogen(n, [(0, 0), (0.1, 1), (0.4, 0.4), (0.7, 0), (1, 0)])
        return raum2(mische((0, weit(ohr), 1.0), *kamine, (0, aah, 0.22)), 1.8, 0.16, 4200)

    @klang("flattern", 1, -26, 0, True)
    def _(i):
        # Dreihundert Fähnchen und Milben am Laternenpfahl: lauter kleine Stoffschläge
        s = 3.0; y = np.zeros(int(s * SR))
        for k in range(22):
            z = int(round(zf(9, 17) * s)); f = zf(700, 2300); ph = zf(0, 1) / 1.0
            for j in range(z): kreis_dazu(y, (j + ph) * s / z + zf(-0.006, 0.006), band(rausch(0.03), f, f * 2.2) * huelle(int(0.03 * SR), 0.002, 0.006), zf(0.3, 1.0) * 0.5)
        return y + kreis_rausch(s, lambda f: glocke(f, 600, 0.8)) * 0.10 * (0.7 + 0.3 * kreis_welle(s, 4))

    @klang("glocke", 1, -14, 0.0)
    def _(i):
        # Feierabend: Fingerhut am Löffel, dreimal ding, das letzte darf ausklingen
        def ding(f): return moden(2.2, [(f, 1, 0.5), (f * 1.004, 0.6, 0.46), (f * 2.71, 0.55, 0.22), (f * 5.15, 0.3, 0.09), (f * 8.4, 0.15, 0.035)], 0.0002)
        return raum2(mische((0, ding(1046.5), 0.8), (0.32, ding(783.99), 0.75), (0.64, ding(1046.5), 1.0), *[(w, holz(1900, 0.03), 0.3) for w in (0, 0.32, 0.64)]), 1.6, 0.18, 6500)

    @klang("sirene", 1, -14, 0.0)
    def _(i):
        # Eine Milbe heult durch ein Rohr: hinauf, hinunter, hinauf, und muss am Ende Luft holen
        s = 3.4; f = [(0, 392), (0.16, 784), (0.34, 440), (0.54, 830), (0.72, 440), (0.92, 784), (1, 587)]
        x = mund("u" * 30, f, 1.3, 30 * 0.11 / s, 0.12, 0.004); n = len(x)
        rohr = x + 0.9 * resonanz(x, 620, 6) + 0.6 * resonanz(x, 1240, 8) + 0.4 * resonanz(x, 1860, 9)
        return raum2(mische((0, saettigen(norm(rohr), 1.6) * bogen(n, [(0, 0), (0.05, 1), (0.95, 1), (1, 0)]), 1.0), (s + 0.12, mund("hah", [(0, 600), (1, 420)], 1.6, 0.9), 0.4)), 1.6, 0.24, 4600)

    # ---------- Die Band ----------
    for nr, (_n, spielen, pegel) in enumerate(BAND):
        @klang("band_%d" % nr, 1, pegel, 0.0, schleife=True, gruppe="band", duckt=0.0)
        def _(i, spielen=spielen): return spielen()

    # ---------- Königin, Schlüssel, Luke ----------
    @klang("koenigin_spricht", 1, -12, 0.0, duckt=0.2)
    def _(i):
        # Der einzige verständliche Satz der Stadt: "Bitte lüften."
        w = "bPI-Tə-lüf-Tənn"
        x = mund(w, [(0, 330), (0.12, 392), (0.36, 294), (0.45, 349), (0.62, 392), (0.80, 262), (1, 208)], 1.18, 0.62, 0.14, 0.016, {2: 1.1, 5: 1.1, 6: 1.6, 8: 1.7, 12: 1.2, 14: 1.3})
        raeuspern = [(0, mund("hm", [(0, 240), (1, 220)], 1.2, 1.1, 0.7), 0.35), (0.17, mund("hm", [(0, 250), (1, 215)], 1.2, 1.0, 0.7), 0.4)]
        return raum2(mische(*raeuspern, (0.62, x, 1.0)), 1.8, 0.2, 5200)

    @klang("schluessel_dreht", 1, -14, 0.0)
    def _(i):
        # Rostiges Knarzen in drei Rucken, dann fällt der Riegel
        def knarz(f, s):
            n = int(s * SR); fr = bogen(n, [(0, f), (0.6, f * 1.5), (1, f * 1.25)]); p = (np.cumsum(fr) / SR) % 1; r = np.exp(-p / 0.05) - 0.05
            return (resonanz(r, 640, 6) + 0.9 * resonanz(r, 1430, 9) + 0.7 * resonanz(r, 2650, 10) + 0.4 * resonanz(r, 330, 4)) * bogen(n, [(0, 0), (0.1, 1), (0.85, 0.9), (1, 0)])
        riegel = mische((0, knack(1000, 7000, 0.006), 1.0), (0, moden(1.0, [(131, 1, 0.16), (330, 0.8, 0.12), (784, 0.6, 0.08), (1870, 0.4, 0.04)], 0.0002), 1.0), (0, ton(np.linspace(260, 62, 9000)) * huelle(9000, 0.001, 0.08), 1.3))
        return raum2(mische((0, norm(knarz(38, 0.42)), 0.55), (0.52, norm(knarz(46, 0.42)), 0.6), (1.04, norm(knarz(56, 0.62)), 0.7), (1.72, riegel, 1.0), (1.86, moden(0.4, [(392, 1, 0.06), (1046, 0.5, 0.03)], 0.0002), 0.35)), 1.6, 0.2, 4600)

    @klang("luke_auf", 1, -9, 0.0, duckt=0.35)
    def _(i):
        # Der Korken springt, warmer Wind schießt hoch, dreihundert Hüte fliegen, und ganz unten ahnt man schon Schicht 8
        n = int(3.2 * SR); m = int(0.5 * SR)
        plopp = blase(196, 0.5, 0.024, 0.3, 0.1, 0.24, 1.3, 0.3, 1.1); druck = saettigen(ton(bogen(m, [(0, 380), (0.05, 100), (1, 42)])) * huelle(m, 0.0008, 0.15), 2.5)
        wind = weit(lambda: (wandernd(rausch(3.2), bogen(n, [(0, 500), (0.12, 1700), (0.5, 900), (1, 260)]), 1.0) + 0.35 * wandernd(rausch(3.2), bogen(n, [(0, 1500), (0.12, 4200), (1, 900)]), 1.4)) * bogen(n, [(0, 0), (0.06, 1), (0.5, 0.6), (1, 0)]))
        huete = [(0.15 + 0.045 * k, seite(blase(penta(k % 11) * 0.75, 0.10, 0.008, 0.55, 0.2, 0.05, 0.4, 0.3, 0.4), zf(-0.95, 0.95)), 0.42 * (1 - k / 45)) for k in range(34)]
        q = int(1.0 * SR); pups = saettigen(ton(bogen(q, [(0, 62), (0.5, 78), (1, 55)])) * (0.5 + 0.5 * np.sign(ton(bogen(q, [(0, 24), (1, 15)])))), 2) * bogen(q, [(0, 0), (0.1, 1), (0.7, 0.7), (1, 0)])
        return raum2(mische((0, dicht(mische((0, plopp, 1.5), (0, druck, 1.2), (0, knack(900, 8000, 0.006), 0.8)), 2.0), 1.6), (0.04, wind, 0.42), *huete, (2.2, resonanz(pups, 210, 1.5) + pups * 0.3, 0.25)), 1.8, 0.16, 4600)
