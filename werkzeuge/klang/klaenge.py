"""Erzeugt alle Geräusche nach assets/klaenge und die Tabelle klaenge.json.
Aufruf: python3 werkzeuge/klang/klaenge.py [name ...]
Grundidee: Der Riese ist das Instrument, die Mühle ist eine Spieluhr. Alles Stimmhafte liegt in C-Dur."""
import json, sys, os, wave
from bausteine import *

ZIEL = os.path.join(os.path.dirname(__file__), "../../assets/klaenge")
C5 = 523.25
K = {}      # Name -> (Funktion, Anzahl Varianten, Zielpegel LUFS-artig in dB, Streuung der Tonhöhe, Schleife)

def klang(name, n=1, pegel=-20.0, streuung=0.04, schleife=False, bus="Effekte"):
    def f(fn): K[name] = (fn, n, pegel, streuung, schleife, bus); return fn
    return f

# ---------- Fusseln: weich, rund, wie Lippenplopp ----------

@klang("plopp_klein", 7, -25, 0.012)
def _(i):
    s = 0.11; n = int(s * SR); t = np.arange(n) / SR
    f = C5 * (0.52 + 0.48 * (1 - np.exp(-t / 0.011))) * (1 + rng.uniform(-0.004, 0.004))
    blase = ton(f) * huelle(n, 0.0015, 0.05 + 0.01 * rng.random())
    ober = ton(f * 2.02) * huelle(n, 0.001, 0.02) * 0.22
    lippe = band(rausch(s), 700, 2600) * huelle(n, 0.0006, 0.009) * 0.5
    filz = tief(rausch(s), 420) * huelle(n, 0.002, 0.03) * 0.9
    return blase + ober + lippe + filz

@klang("aufheben", 4, -27, 0.06)
def _(i):
    s = 0.2; n = int(s * SR)
    griff = band(rausch(s), 300, 1500) * huelle(n, 0.012, 0.07)
    druck = ton(np.linspace(170, 105, n)) * huelle(n, 0.006, 0.07) * 0.9
    faser = hoch(rausch(s), 3500) * huelle(n, 0.02, 0.05) * 0.12
    return griff + druck + faser

@klang("werfen", 4, -27, 0.07)
def _(i):
    s = 0.24; n = int(s * SR)
    f = bogen(n, [(0, 500), (0.35, 1500 + 200 * i), (1, 420)])
    return wandernd(rausch(s), f, 2.2) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]) + ton(np.linspace(150, 90, n)) * huelle(n, 0.003, 0.05) * 0.25

@klang("fussel_faellt", 4, -32, 0.08)
def _(i):
    s = 0.13; n = int(s * SR)
    return tief(rausch(s), 650) * huelle(n, 0.003, 0.035) + ton(np.linspace(210, 120, n)) * huelle(n, 0.002, 0.04) * 0.5

@klang("schuss", 6, -26, 0.03)
def _(i):
    # Korken aus Filz: runder Knall, kurze Luft hinterher
    s = 0.13; n = int(s * SR); t = np.arange(n) / SR
    f = 150 + 330 * np.exp(-t / 0.013)
    pop = ton(f) * huelle(n, 0.0012, 0.045)
    hohl = resonanz(rausch(s), 620 + 50 * i, 5) * huelle(n, 0.001, 0.02) * 1.6
    luft = wandernd(rausch(s), np.linspace(2400, 700, n), 1.5) * huelle(n, 0.006, 0.05) * 0.45
    return saettigen(pop + hohl + luft, 1.2)

@klang("tank_voll", 1, -21, 0.02)
def _(i):
    # Motor würgt, Deckel klappert, Pfft
    s = 0.8; n = int(s * SR)
    pf = rausch(s) * bogen(n, [(0, 0), (0.04, 1), (0.25, 0.55), (0.75, 0)])
    pf = wandernd(pf, bogen(n, [(0, 3400), (0.3, 1500), (1, 500)]), 1.6)
    wuerg = saettigen(ton(bogen(n, [(0, 190), (0.25, 95), (1, 60)])) + 0.5 * ton(bogen(n, [(0, 380), (0.25, 190), (1, 120)])), 2.5) * huelle(n, 0.004, 0.22) * 0.5
    teile = [(0, pf, 1.0), (0, wuerg, 0.7)]
    for k, w in enumerate([0.05, 0.14, 0.21, 0.26, 0.295]):
        teile.append((w, moden(0.18, [(1250, 1, 0.03), (2380, 0.6, 0.02), (3900, 0.3, 0.012)]) * (1 - k * 0.17), 0.4))
    return raum(mische(*teile), 0.35, 0.12)

# ---------- Haare ----------

@klang("haar_schluerfen", 6, -24, 0.07)
def _(i):
    # Schlüüürf: Luft reißt an feuchten Lippen vorbei, das Flattern wird schneller, der Ton steigt
    s = 0.36 + 0.03 * i; n = int(s * SR); t = np.linspace(0, 1, n)
    flatter = ton(26 + 60 * t * t + 6 * i)
    auf = 0.5 + 0.5 * np.clip(flatter * 1.8 + 0.2, -1, 1)
    f1 = 420 + 1100 * t ** 1.7 + 90 * flatter
    f2 = 1500 + 1700 * t ** 1.4
    luft = rausch(s) * (0.25 + 0.75 * auf)
    y = wandernd(luft, f1, 7) * 1.2 + wandernd(luft, f2, 5) * 0.55
    stimme = ton(150 + 330 * t ** 1.8) * auf * 0.16
    y = (y + stimme) * bogen(n, [(0, 0), (0.1, 0.55), (0.85, 1), (1, 0.0)])
    p = K["plopp_klein"][0](0)
    return mische((0, y, 1.0), (s - 0.02, p * np.max(np.abs(y)) / np.max(np.abs(p)), 0.55))

@klang("haar_weg", 3, -21, 0.05)
def _(i):
    # pt! und ein Peitschen
    s = 0.3; n = int(s * SR)
    knall = band(rausch(s), 900, 5200) * huelle(n, 0.0006, 0.018)
    rund = ton(np.linspace(520, 170, n)) * huelle(n, 0.001, 0.05)
    schwung = wandernd(rausch(s), bogen(n, [(0, 700), (0.2, 3000), (1, 600)]), 3) * bogen(n, [(0, 0), (0.15, 0.6), (1, 0)])
    return raum(knall + rund + schwung * 0.5, 0.3, 0.12)

def _riss(s, von, bis, n_klicks, holz):
    y = np.zeros(int(s * SR)); w = 0.0
    for k in range(n_klicks):
        u = k / max(1, n_klicks - 1)
        w = s * 0.8 * u ** 0.75 + rng.uniform(0, 0.004)
        kl = moden(0.05, [(f * rng.uniform(0.9, 1.1), a, d) for f, a, d in holz], 0.0003) * rng.uniform(0.4, 1.0)
        i = int(w * SR); m = min(len(kl), len(y) - i)
        if m > 0: y[i:i + m] += kl[:m] * (von + (bis - von) * u)
    return y

@klang("haar_knickt", 5, -23, 0.07)
def _(i):
    s = 0.2; n = int(s * SR)
    holz = [(430, 1, 0.022), (980, 0.8, 0.012), (1750, 0.5, 0.008), (3100, 0.3, 0.005)]
    knarz = _riss(s, 0.3, 1.0, 9 + i, holz)
    bruch = band(rausch(s), 500, 4200) * huelle(n, 0.0005, 0.02)
    fallen = np.roll(bruch, int(0.13 * SR)); fallen[:int(0.13 * SR)] = 0
    return knarz + fallen * 0.8

@klang("haar_schlaegt_auf", 5, -24, 0.07)
def _(i):
    # klatscht weich auf Haut, danach rascheln die Nachbarn
    s = 0.42; n = int(s * SR)
    bauch = ton(55 + 75 * np.exp(-np.arange(n) / SR / 0.03)) * huelle(n, 0.002, 0.12)
    klatsch = band(rausch(s), 350, 1900) * huelle(n, 0.001, 0.03) * 0.8
    r = band(rausch(s), 1800, 6000) * bogen(n, [(0, 0), (0.12, 0.6), (1, 0)]) * (0.4 + 0.6 * np.abs(tief(rausch(s), 30)) * 12)
    return bauch + klatsch + r * 0.2

@klang("schere", 4, -20, 0.03)
def _(i):
    # Riesige Schneiderschere: Klingen schaben, dann ein trockenes Schnipp, Metall klingt nach
    s = 0.6
    a = 0.085; na = int(a * SR)
    schab = wandernd(rausch(a), np.linspace(2600, 5600, na), 6) * bogen(na, [(0, 0), (0.7, 1), (1, 0.6)])
    metall = moden(s, [(1730, 0.5, 0.10), (2790 + 40 * i, 0.55, 0.16), (4160, 0.4, 0.12), (5830, 0.28, 0.07), (7900, 0.12, 0.04)])
    biss = band(rausch(0.05), 1200, 7000) * huelle(int(0.05 * SR), 0.0004, 0.012)
    griff = ton(np.linspace(240, 150, int(0.09 * SR))) * huelle(int(0.09 * SR), 0.001, 0.035)
    faser = _riss(0.07, 1.0, 0.4, 6, [(620, 1, 0.012), (1400, 0.7, 0.008)])
    return raum(mische((0, schab, 0.5), (a - 0.01, metall, 0.34), (a - 0.01, biss, 0.75), (a - 0.008, griff, 0.9), (a, faser, 0.5)), 0.4, 0.10, 5000)

@klang("nest_zupfen", 4, -24, 0.08)
def _(i):
    s = 0.2
    y = np.zeros(int(s * SR))
    for k in range(26):
        w = rng.uniform(0, 0.13); kl = band(rausch(0.012), 900, 5200) * huelle(int(0.012 * SR), 0.0005, 0.005)
        j = int(w * SR); y[j:j + len(kl)] += kl * rng.uniform(0.3, 1)
    n = len(y)
    return y + tief(rausch(s), 500) * huelle(n, 0.01, 0.07) * 0.7

@klang("nest_schluck", 2, -17, 0.03)
def _(i):
    # Der große Schluck: lange einsaugen, dann GLUB
    s = 0.62; n = int(s * SR); t = np.linspace(0, 1, n)
    fl = 0.5 + 0.5 * ton(18 + 40 * t)
    sog = wandernd(rausch(s) * (0.4 + 0.6 * fl), 300 + 900 * t ** 2, 5) * bogen(n, [(0, 0), (0.8, 1), (1, 0)])
    m = int(0.5 * SR); u = np.arange(m) / SR
    glub = ton(95 + 260 * np.exp(-((u - 0.05) / 0.035) ** 2)) * huelle(m, 0.004, 0.2)
    glub2 = ton(70 + 160 * np.exp(-((u - 0.03) / 0.03) ** 2)) * huelle(m, 0.004, 0.14)
    teile = [(0, sog, 1.4), (s - 0.05, glub, 1.0), (s + 0.13, glub2, 0.7)]
    for k, h in enumerate([0, 4, 7, 12, 16]):
        p = K["plopp_klein"][0](0)
        teile.append((s + 0.06 + k * 0.045, p[np.minimum((np.arange(int(len(p) / 2 ** (h / 12))) * 2 ** (h / 12)).astype(int), len(p) - 1)], 0.3))
    return raum(mische(*teile), 0.6, 0.2, 2200)

# ---------- Mühle ----------

def zinke(f, s=1.5, hart=1.0):
    """Spieluhr mit Filzdämpfer: warm statt spitz."""
    y = moden(s, [(f, 1.0, 0.42 * (C5 / f) ** 0.4), (f * 2.003, 0.16, 0.25), (f * 5.4, 0.13 * hart, 0.05), (f * 6.27, 0.10 * hart, 0.07), (f * 9.1, 0.04 * hart, 0.02)], 0.0012)
    z = band(rausch(0.02), 1500, 6000) * huelle(int(0.02 * SR), 0.0004, 0.006) * 0.12 * hart
    y[:len(z)] += z
    return y

@klang("spieluhr", 3, -23, 0.0015)
def _(i): return raum(zinke(C5, 1.5, 0.8 + 0.2 * i), 0.9, 0.16, 4200)

@klang("muenze", 5, -30, 0.05)
def _(i):
    g = 2350 * [1, 1.122, 1.26, 0.94, 1.06][i]
    a = moden(0.32, [(g, 0.8, 0.07), (g * 1.52, 0.6, 0.09), (g * 2.41, 0.35, 0.05), (g * 3.1, 0.15, 0.03)])
    return tief(mische((0, a, 1), (0.045 + 0.01 * i, a, 0.45), (0.1, a, 0.2)), 7500)

@klang("klingel", 1, -22, 0.0)
def _(i):
    d = lambda f: moden(1.4, [(f, 1, 0.45), (f * 2.76, 0.4, 0.2), (f * 5.4, 0.18, 0.08)])
    return raum(mische((0, d(C5 * 2), 1), (0.13, d(C5 * 2 * 2 ** (4 / 12)), 0.8)), 0.8, 0.14, 5000)

@klang("kauf", 1, -18, 0.0)
def _(i):
    # Nadel durch Filz, Faden zieht nach, dann ein warmer Akkord
    m = int(0.1 * SR)
    stich = band(rausch(0.1), 1800, 6500) * huelle(m, 0.0006, 0.014)
    faden = wandernd(rausch(0.16), np.linspace(900, 2600, int(0.16 * SR)), 6) * bogen(int(0.16 * SR), [(0, 0), (0.6, 1), (1, 0)])
    bums = ton(np.linspace(150, 78, int(0.2 * SR))) * huelle(int(0.2 * SR), 0.002, 0.08)
    teile = [(0, stich, 0.6), (0.03, faden, 0.35), (0.16, stich, 0.4), (0.17, bums, 0.9)]
    for k, h in enumerate([-12, -5, 0, 4, 9, 14]):
        teile.append((0.17 + k * 0.032, zinke(C5 * 2 ** (h / 12), 1.4, 0.5), 0.30))
        teile.append((0.17 + k * 0.032, saite(C5 / 2 * 2 ** (h / 12), 1.2, 0.25, 0.995), 0.10))
    return raum(mische(*teile), 0.9, 0.2, 3500)

def _folge(noten, abstand, laut=0.4, lang=1.6):
    return [(k * abstand, zinke(C5 * 2 ** (h / 12), lang, 0.6), laut) for k, h in enumerate(noten)]

@klang("fund", 1, -20, 0.0)
def _(i): return raum(mische(*_folge([7, 11, 14, 19], 0.085)), 1.1, 0.24, 5000)

@klang("fund_nehmen", 1, -18, 0.0)
def _(i):
    f = _folge([0, 4, 7, 12, 11, 12, 16], 0.10, 0.4, 1.8)
    f += [(0.6, saite(C5 / 4 * 2 ** (h / 12), 1.8, 0.3, 0.997), 0.35) for h in (0, 7, 16)]
    return raum(mische(*f), 1.2, 0.24, 4500)

@klang("bereit", 1, -18, 0.0)
def _(i):
    f = _folge([0, 7, 12, 16, 19], 0.12, 0.36, 1.8)
    for h in (-24, -12, -5):
        n = int(1.8 * SR); hz = C5 * 2 ** (h / 12)
        horn = tief(sum(ton(np.full(n, hz * k)) / k for k in (1, 2, 3, 4)), 1100) * bogen(n, [(0, 0), (0.2, 1), (0.6, 0.7), (1, 0)])
        f.append((0.1, horn, 0.16))
    return raum(mische(*f), 1.2, 0.25, 3800)

@klang("ui_drueber", 2, -36, 0.05)
def _(i): return tief(rausch(0.04), 2600) * huelle(int(0.04 * SR), 0.001, 0.01) + moden(0.04, [(900, 0.4, 0.008)])

@klang("ui_klick", 2, -26, 0.03)
def _(i):
    n = int(0.12 * SR)
    return mische((0, moden(0.12, [(760, 1, 0.018), (1620, 0.5, 0.01)]), 0.8), (0, tief(rausch(0.12), 500) * huelle(n, 0.001, 0.03), 0.6), (0.045, moden(0.07, [(980, 1, 0.012)]), 0.35))

@klang("ui_nein", 1, -24, 0.0)
def _(i): return mische((0, saite(196, 0.3, 0.2, 0.97), 1), (0.11, saite(155.6, 0.35, 0.2, 0.97), 1))

@klang("tafel_auf", 2, -25, 0.03)
def _(i):
    s = 0.34; n = int(s * SR)
    tuch = wandernd(rausch(s), bogen(n, [(0, 400), (0.5, 1900), (1, 700)]), 1.8) * bogen(n, [(0, 0), (0.35, 1), (1, 0)])
    return mische((0, tuch, 1), (0.14, moden(0.15, [(330, 1, 0.03), (870, 0.4, 0.015)]), 0.7), (0.17, zinke(C5, 0.8, 0.3), 0.16))

@klang("tafel_zu", 2, -26, 0.03)
def _(i):
    s = 0.26; n = int(s * SR)
    tuch = wandernd(rausch(s), bogen(n, [(0, 1500), (1, 400)]), 1.8) * bogen(n, [(0, 0), (0.25, 1), (1, 0)])
    return mische((0, tuch, 1), (0.12, moden(0.15, [(270, 1, 0.035), (640, 0.4, 0.015)]), 0.8))

# ---------- Körper ----------

@klang("schritt", 6, -31, 0.06)
def _(i):
    # Gummistiefel auf Haut: dumpf, minimal feucht
    s = 0.17; n = int(s * SR)
    tritt = ton(np.linspace(120, 62, n)) * huelle(n, 0.004, 0.05)
    haut = band(rausch(s), 180, 900) * huelle(n, 0.006, 0.04) * 0.7
    loesen = wandernd(rausch(s), np.linspace(900, 2100, n), 7) * bogen(n, [(0, 0), (0.45, 0), (0.62, 0.35 + 0.1 * rng.random()), (0.8, 0), (1, 0)])
    return tritt + haut + loesen * 0.5

@klang("landen", 3, -24, 0.05)
def _(i):
    s = 0.36; n = int(s * SR); t = np.arange(n) / SR
    wabbel = ton(48 + 80 * np.exp(-t / 0.03) + 5 * np.sin(2 * np.pi * 11 * t)) * huelle(n, 0.003, 0.15)
    return wabbel + band(rausch(s), 200, 1100) * huelle(n, 0.002, 0.04) * 0.7

@klang("springen", 3, -30, 0.05)
def _(i):
    s = 0.2; n = int(s * SR)
    return wandernd(rausch(s), np.linspace(500, 1500, n), 2.5) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]) + ton(np.linspace(130, 230, n)) * huelle(n, 0.01, 0.06) * 0.4

@klang("werkzeug_ziehen", 3, -26, 0.05)
def _(i):
    s = 0.3; n = int(s * SR)
    tuch = wandernd(rausch(s), bogen(n, [(0, 600), (0.5, 2400), (1, 900)]), 2) * bogen(n, [(0, 0), (0.4, 1), (0.8, 0), (1, 0)])
    klack = moden(0.14, [(540, 1, 0.022), (1330, 0.6, 0.014), (2900, 0.25, 0.009)])
    return mische((0, tuch, 0.8), (0.16, klack, 0.6), (0.2, klack, 0.35))

@klang("spannen", 1, -22, 0.03)
def _(i):
    # Gummiband dehnt sich, das Haar knarzt
    s = 0.42; n = int(s * SR); t = np.linspace(0, 1, n)
    f = 120 * 2 ** (1.5 * t ** 0.8)
    gummi = saettigen(ton(f) + 0.6 * ton(f * 2.01) + 0.3 * ton(f * 3.02), 1.8) * (0.7 + 0.3 * ton(np.full(n, 31.0)))
    gummi = wandernd(gummi, 400 + 1400 * t, 3)
    return (gummi + _riss(s, 0.5, 0.9, 22, [(520, 1, 0.01), (1300, 0.6, 0.006)]) * 0.35) * bogen(n, [(0, 0), (0.1, 0.8), (0.95, 1), (1, 0.4)])

@klang("katapult", 1, -17, 0.03)
def _(i):
    # Boing wie eine Maultrommel, der Mund geht dabei auf und zu
    s = 1.1; n = int(s * SR); t = np.arange(n) / SR
    f = 98 * (1 + 0.5 * np.exp(-t / 0.05)) * (1 + 0.035 * np.exp(-t / 0.4) * np.sin(2 * np.pi * 13 * t))
    puls = np.sign(ton(f)) * 0.5 + ton(f)
    mund = 700 + 900 * np.abs(np.sin(2 * np.pi * (6.5 - 2.5 * t) * t)) * np.exp(-t / 0.5)
    y = (wandernd(puls, mund, 8) * 1.3 + ton(f) * 0.6) * huelle(n, 0.002, 0.6)
    wusch = wandernd(rausch(0.5), bogen(int(0.5 * SR), [(0, 500), (0.3, 2600), (1, 500)]), 2) * bogen(int(0.5 * SR), [(0, 0), (0.25, 1), (1, 0)])
    return raum(mische((0, y, 1), (0.02, wusch, 0.9)), 0.7, 0.16)

@klang("plopp", 1, -12, 0.0)
def _(i):
    # DER Plopp: Unterdruck, Riesenkorken, Nachhall tief aus dem Nabel, Fusselregen
    s = 1.0; n = int(s * SR); t = np.arange(n) / SR
    lippe = band(rausch(0.06), 500, 3500) * huelle(int(0.06 * SR), 0.0005, 0.014)
    korken = saettigen(ton(62 + 420 * np.exp(-t / 0.028)) * huelle(n, 0.0015, 0.4, kurve=3), 1.8)
    hohl = resonanz(rausch(s), 210, 9) * huelle(n, 0.002, 0.14) * 5
    wind = wandernd(rausch(2.2), bogen(int(2.2 * SR), [(0, 300), (0.1, 1500), (1, 250)]), 1.4) * bogen(int(2.2 * SR), [(0, 0), (0.07, 1), (0.3, 0.4), (1, 0)])
    teile = [(0, lippe, 1.4), (0.004, korken, 1.5), (0.004, hohl, 0.6), (0.03, wind, 0.5)]
    for k in range(34):
        p = K["fussel_faellt"][0](0)
        teile.append((0.7 + 1.9 * rng.random() ** 1.3, p, rng.uniform(0.05, 0.25)))
    return raum(mische(*teile), 2.6, 0.5, 1300, 9)

@klang("magenknurren", 1, -14, 0.0)
def _(i):
    # Blasen wandern durch einen riesigen Magen, mit genug Obertönen für kleine Lautsprecher
    s = 5.6; n = int(s * SR); t = np.arange(n) / SR
    y = np.zeros(n + SR)
    w = 0.15
    while w < s - 0.8:
        d = rng.uniform(0.12, 0.5); m = int(d * SR); u = np.linspace(0, 1, m)
        f0 = rng.uniform(48, 120); f = f0 * (1 + rng.uniform(-0.3, 0.9) * u) * (1 + 0.12 * np.sin(2 * np.pi * rng.uniform(7, 17) * u * d))
        b = saettigen(ton(f) * 1.5 + 0.4 * ton(f * 2) + 0.35 * tief(rng.standard_normal(m), 300) * 4, 2.4)
        b = wandernd(b, 160 + 500 * np.abs(np.sin(np.pi * u * rng.uniform(1, 3))), 3) * np.sin(np.pi * u) ** 0.7
        j = int(w * SR); y[j:j + m] += b * rng.uniform(0.4, 1.0)
        w += d * rng.uniform(0.25, 0.9)
    y = y[:n] * bogen(n, [(0, 0.2), (0.35, 1), (0.6, 0.8), (1, 0)])
    grund = tief(rausch(s), 95) * bogen(n, [(0, 0), (0.3, 1), (0.7, 0.6), (1, 0)]) * 5
    return raum(saettigen(y + grund * 0.5, 1.3), 1.4, 0.3, 700, 9)

@klang("schnarchen", 1, -15, 0.0)
def _(i):
    # Einatmen: Gaumensegel flattert. Stille. Ausatmen: Windstoß durch gespitzte Lippen.
    a = 2.0; n = int(a * SR); u = np.linspace(0, 1, n)
    f = 25 + 9 * np.sin(np.pi * u) + 2 * np.cumsum(rng.standard_normal(n)) / SR * 30
    ph = np.cumsum(f) / SR
    puls = np.exp(-((ph % 1.0) / 0.16) ** 1.2) - 0.3
    kehle = (puls + 0.25 * rausch(a) * np.clip(puls, 0, 1))
    y = resonanz(kehle, 240, 3) * 2 + resonanz(kehle, 610, 5) * 1.5 + resonanz(kehle, 1250, 6) * 0.8 + 0.3 * resonanz(kehle, 2500, 7)
    ein = saettigen(y / np.max(np.abs(y)) * 1.5, 1.6) * bogen(n, [(0, 0), (0.25, 0.7), (0.85, 1), (1, 0)])
    b = 2.6; m = int(b * SR)
    wind = wandernd(rausch(b), bogen(m, [(0, 350), (0.2, 1100), (1, 280)]), 1.5) * bogen(m, [(0, 0), (0.12, 1), (0.5, 0.6), (1, 0)])
    pfeif = ton(bogen(m, [(0, 880), (0.3, 1046), (0.7, 784), (1, 660)]) * (1 + 0.008 * np.sin(2 * np.pi * 5.5 * np.arange(m) / SR))) * bogen(m, [(0, 0), (0.25, 0), (0.4, 1), (0.8, 0.7), (1, 0)])
    lippen = tief(rausch(b), 500) * (0.5 + 0.5 * np.sign(ton(bogen(m, [(0, 30), (1, 17)])))) * bogen(m, [(0, 0), (0.6, 0), (0.75, 1), (1, 0)])
    return raum(mische((0, ein, 1.0), (a + 0.45, wind, 2.0), (a + 0.45, pfeif, 0.10), (a + 0.45, lippen, 1.2)), 1.6, 0.25, 1800, 9)

# ---------- Dauerklänge ----------

@klang("sauger", 1, -27, 0, True)
def _(i):
    # Summt wie eine zufriedene Stimme (C3), darüber Luft und ein pumpender Schlauch
    s = 4.0; n = int(s * SR); t = np.arange(n) / SR
    f0 = 131.0
    beb = 0.10 * np.sin(2 * np.pi * 5.0 * t) + 0.05 * np.sin(2 * np.pi * 1.25 * t)
    stimme = np.zeros(n)
    for k in range(1, 22):
        f = f0 * k
        a = (1 / k) * (0.15 + 1.5 * np.exp(-((f - 330) / 150) ** 2) + 0.8 * np.exp(-((f - 820) / 260) ** 2) + 0.25 * np.exp(-((f - 2300) / 500) ** 2))
        stimme += a * np.sin(2 * np.pi * f * t + k * beb + k * 1.7)
    motor = 0.10 * np.sin(2 * np.pi * 786 * t + 0.3 * np.sin(2 * np.pi * 26.25 * t)) + 0.05 * np.sin(2 * np.pi * 1572 * t)
    luft = kreis_rausch(s, lambda f: glocke(f, 1150, 0.9) + 0.5 * glocke(f, 3200, 0.7) + 0.4 * glocke(f, 260, 0.6))
    pumpen = 0.86 + 0.14 * kreis_welle(s, 36) * (0.7 + 0.3 * kreis_welle(s, 3))
    rieseln = kreis_rausch(s, lambda f: glocke(f, 4300, 0.5)) * np.clip(kreis_rausch(s, lambda f: glocke(f, 14, 0.7)) - 0.5, 0, None)
    return stimme * 0.75 + motor + luft * 0.20 * pumpen + rieseln * 0.05

@klang("rasierer", 1, -27, 0, True)
def _(i):
    s = 3.0; n = int(s * SR); t = np.arange(n) / SR
    zyk = 98.0
    ph = (t * zyk) % 1.0
    klinge = np.exp(-ph / 0.05) - np.exp(-((ph - 0.5) % 1.0) / 0.06) * 0.7
    k = kreis_filter(klinge, lambda f: 1.0 * glocke(f, 1500, 0.8) + 0.5 * glocke(f, 3300, 0.6) + 0.9 * glocke(f, 220, 0.8))
    k = k / np.std(k) * (0.88 + 0.12 * kreis_welle(s, 21))
    brumm = np.sin(2 * np.pi * zyk * t) + 0.6 * np.sin(2 * np.pi * zyk * 2 * t + 1) + 0.25 * np.sin(2 * np.pi * zyk * 3 * t + 2)
    zisch = kreis_rausch(s, lambda f: glocke(f, 5200, 0.6)) * (0.5 + 0.5 * np.exp(-ph / 0.1))
    return k * 0.32 + brumm * 0.42 + zisch * 0.05

@klang("muehle", 1, -33, 0, True)
def _(i):
    # Holzräder, Ratsche, ein leises Quietschen, in ruhigem Dreierschritt
    s = 4.8; y = kreis_rausch(s, lambda f: glocke(f, 180, 0.7) + 0.2 * glocke(f, 700, 0.8)) * 0.16 * (0.8 + 0.2 * kreis_welle(s, 6))
    for k in range(24):
        w = k * s / 24 + rng.uniform(-0.004, 0.004)
        b = 1.0 if k % 3 == 0 else 0.45
        kreis_dazu(y, w, moden(0.12, [(310 * (1.12 if k % 6 == 3 else 1), 1, 0.03), (840, 0.5, 0.015), (1900, 0.25, 0.006)]), b * 0.8)
        kreis_dazu(y, w + 0.03, moden(0.05, [(2400, 0.5, 0.006)]), b * 0.25)
    for w in (1.1, 3.5):
        m = int(0.5 * SR); u = np.linspace(0, 1, m)
        q = ton(620 + 180 * np.sin(np.pi * u) + 12 * np.sin(2 * np.pi * 24 * u)) * np.sin(np.pi * u) ** 2
        kreis_dazu(y, w, q, 0.07)
    return y

@klang("feuer", 1, -28, 0, True)
def _(i):
    s = 7.0
    y = kreis_rausch(s, lambda f: glocke(f, 130, 0.9) + 0.25 * glocke(f, 600, 1.0)) * (0.5 + 0.3 * kreis_welle(s, 5) + 0.2 * kreis_welle(s, 13, 1)) * 0.5
    for k in range(95):
        g = rng.random() ** 3
        d = 0.01 + 0.03 * g; m = int(d * SR)
        kreis_dazu(y, rng.uniform(0, s), resonanz(rng.standard_normal(m), rng.uniform(900, 4200), 3) * huelle(m, 0.0004, d * 0.4), 0.5 + 3.5 * g)
    return y

@klang("wind", 1, -36, 0, True)
def _(i):
    s = 14.0; n = int(s * SR)
    a = kreis_rausch(s, lambda f: glocke(f, 260, 0.7)); b = kreis_rausch(s, lambda f: glocke(f, 620, 0.45)); c = kreis_rausch(s, lambda f: glocke(f, 2400, 0.7))
    w1 = 0.6 + 0.4 * kreis_welle(s, 2); w2 = np.clip(kreis_welle(s, 3, 1.1), 0, 1) ** 1.5; w3 = np.clip(kreis_welle(s, 5, 2.2), 0, 1)
    return a * w1 + 0.55 * b * w2 + 0.10 * c * w3 * w1

@klang("atem", 1, -30, 0, True)
def _(i):
    # Genau 5 s wie der Bauch: heben = einatmen, senken = ausatmen
    s = 5.0; n = int(s * SR); u = np.arange(n) / n
    ein = np.clip(np.sin(2 * np.pi * (u + 0.25)), 0, 1) ** 1.3 # Hub steigt, solange cos > 0
    aus = np.clip(-np.sin(2 * np.pi * (u + 0.25)), 0, 1) ** 1.1
    a = kreis_rausch(s, lambda f: glocke(f, 520, 0.6) + 0.4 * glocke(f, 1500, 0.5))
    b = kreis_rausch(s, lambda f: glocke(f, 230, 0.7) + 0.35 * glocke(f, 800, 0.6))
    tiefe = kreis_rausch(s, lambda f: glocke(f, 70, 0.5))
    return a * ein * 0.6 + b * aus + tiefe * 0.5 * (ein + aus)

@klang("knurren", 1, -20, 0, True)
def _(i):
    s = 4.0
    y = kreis_rausch(s, lambda f: glocke(f, 52, 0.5) + 0.35 * glocke(f, 130, 0.6)) * (0.7 + 0.3 * kreis_welle(s, 34) * kreis_welle(s, 3))
    return np.tanh(y * 1.4)

@klang("ziehen", 1, -22, 0, True)
def _(i):
    # Haar unter Spannung: Haftgleiten, das mit dem Zug höher wird
    s = 3.0; n = int(s * SR); t = np.arange(n) / SR
    f = 66.0; ph = (t * f + 0.06 * kreis_welle(s, 7)) % 1.0
    saege = ph * 2 - 1
    y = kreis_filter(saege, lambda f: glocke(f, 480, 0.45) + 0.7 * glocke(f, 1150, 0.35) + 0.5 * glocke(f, 130, 0.6))
    y = y / np.std(y) * (0.75 + 0.25 * kreis_welle(s, 13))
    for k in range(30):
        kreis_dazu(y, rng.uniform(0, s), moden(0.03, [(rng.uniform(700, 1700), 1, 0.006)]), rng.uniform(0.4, 1.4))
    return y

# ---------- Knopftafel: Nähen auf Filz ----------

def faden(s, von, bis, staerke=1.0):
    """Gewachster Faden, der durch Filz läuft: feines Ratschen, dessen Tonhöhe mitwandert."""
    n = int(s * SR); f = bogen(n, [(0, von), (0.6, bis), (1, bis * 0.9)])
    x = wandernd(rausch(s), f, 3.5)
    zahn = 0.55 + 0.45 * np.sign(ton(f * 0.055)) * bogen(n, [(0, 1), (1, 0.5)])
    return tief(x * zahn, 5200) * bogen(n, [(0, 0), (0.12, 1), (0.7, 0.7), (1, 0)]) * staerke

@klang("naht_stich", 4, -24, 0.02)
def _(i):
    # Nadel stößt durch (stumpfer Plopp im Filz), dann zieht der Faden nach. Grundton G, das Spiel spielt ihn viermal steigend
    p = moden(0.16, [(196, 1.0, 0.03), (392, 0.5, 0.022), (784, 0.18, 0.012)], 0.0015) + 0.5 * tief(rausch(0.16), 1500) * huelle(int(0.16 * SR), 0.001, 0.014)
    return mische((0, p, 1.0), (0.035, faden(0.16, 900 + 60 * i, 1900 + 90 * i), 0.55))

@klang("naht_fest", 2, -19, 0.0)
def _(i):
    # Faden strafft sich, sitzt: tiefer Filzschlag und ein warmer C-Dur-Griff
    zug = faden(0.14, 1300, 2600, 0.6)
    schlag = moden(0.4, [(98, 1.0, 0.07), (131, 0.7, 0.09), (262, 0.35, 0.05)], 0.002)
    griff = mische((0, saite(C5 / 4, 0.8, 0.25, 0.988), 0.8), (0.012, saite(C5 / 2, 0.8, 0.3, 0.986), 0.7), (0.024, saite(C5 * 0.75, 0.7, 0.3, 0.984), 0.5))
    return raum(mische((0, zug, 0.7), (0.12, schlag, 1.0), (0.125, tief(griff, 3600), 0.8)), 0.7, 0.14, 3200)

@klang("naht_auf", 2, -27, 0.03)
def _(i):
    return mische((0, faden(0.3, 2100, 700), 1.0), (0.26, moden(0.1, [(165, 1, 0.02), (247, 0.4, 0.015)], 0.002), 0.35))

@klang("kreide", 4, -28, 0.05)
def _(i):
    # kurzer Kreidestrich auf Stoff: körniges Rauschen, das im Bogen lauter wird, kein Quietschen
    s = 0.2 + 0.03 * i; n = int(s * SR)
    koernung = tief(np.abs(rausch(s)) ** 3, 420); koernung /= koernung.max()
    x = band(rausch(s), 1100, 4200) * (0.25 + koernung) * bogen(n, [(0, 0), (0.1, 1), (0.55, 0.6), (0.85, 0.9), (1, 0)])
    return mische((0, x, 1.0), (0, moden(0.05, [(520, 1, 0.008)]), 0.25))

@klang("fussel_weg", 3, -24, 0.04)
def _(i):
    # kurzer Sog mit kleinem Plopp am Ende
    s = 0.42; n = int(s * SR)
    sog = wandernd(rausch(s), bogen(n, [(0, 350), (0.8, 1500), (1, 1900)]), 2.2) * bogen(n, [(0, 0), (0.7, 1), (0.92, 0.8), (1, 0)])
    t = 0.12; k = int(t * SR); f = bogen(k, [(0, 420 + 40 * i), (0.4, 780), (1, 840)])
    return mische((0, sog, 0.8), (0.38, ton(f) * huelle(k, 0.002, 0.03), 0.6))

# ---------- Schichten im Nabel ----------

import schichten, nieser, schlamm, kitzel, kaugummi, fundgrube
schichten.anmelden(klang)
nieser.anmelden(klang)
schlamm.anmelden(klang)
kitzel.anmelden(klang)
kaugummi.anmelden(klang)
fundgrube.anmelden(klang)

# ---------- Schreiben ----------

def lautheit(x):
    """Gehörrichtig (K-Kurve), lauteste 0,4 s; kurze Klänge über ihre eigene Länge, mindestens 0,1 s."""
    b, a = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585]
    y = sg.lfilter(b, a, x); y = sg.lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], y)
    n = int(0.4 * SR)
    if len(y) <= n: return -0.691 + 10 * np.log10(np.sum(y * y) / max(len(y), int(0.1 * SR)) + 1e-12)
    e = np.convolve(y * y, np.ones(n) / n, "valid")[::200]
    return -0.691 + 10 * np.log10(e.max() + 1e-12)

def schreiben(pfad, x):
    d = (np.clip(x, -1, 1) * 32767 + rng.uniform(-0.5, 0.5, len(x))).astype("<i2")
    with wave.open(pfad, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    nur = set(sys.argv[1:]); tab = {}
    tp = os.path.join(ZIEL, "klaenge.json")
    if os.path.exists(tp): tab = json.load(open(tp))
    print(f"{'Klang':20s} {'Länge':>6s} {'Lautheit':>8s} {'Spitze':>7s} {'Naht':>6s}")
    for name, (fn, n, pegel, streu, schl, bus) in K.items():
        if nur and name not in nur: continue
        dateien = []
        for i in range(n):
            saat(sum(map(ord, name)) * 7 + i)
            x = np.asarray(fn(i), float)
            if not schl: x = kuerzen(x)
            x = x - np.mean(x)
            # Datei immer gut ausgesteuert, die eigentliche Lautstärke steht als db in der Tabelle
            sp = np.max(np.abs(x)); x = x / sp * 0.89
            naht = abs(x[0] - x[-1]) / (np.percentile(np.abs(np.diff(x)), 99) + 1e-9) if schl else 0
            d = f"{name}_{i}.wav" if n > 1 else f"{name}.wav"
            schreiben(os.path.join(ZIEL, d), x); dateien.append(d)
            l = lautheit(x)
            if i == 0: db = min(pegel - l, 0.0 if schl else 3.0)
            print(f"{d:20s} {len(x)/SR:6.2f} {l + db:8.1f} {20*np.log10(0.89)+db:7.1f} {naht:6.2f}")
        tab[name] = {"dateien": dateien, "db": round(float(db), 1), "streuung": streu, "bus": bus}
        if schl: tab[name]["schleife"] = True
    json.dump(tab, open(tp, "w"), indent=1, ensure_ascii=False)
