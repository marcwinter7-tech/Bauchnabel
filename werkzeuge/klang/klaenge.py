"""Erzeugt alle Geräusche nach assets/klaenge und die Tabelle klaenge.json.
Aufruf: python3 werkzeuge/klang/klaenge.py [name ...]
Grundidee: Der Riese ist das Instrument, die Mühle ist eine Spieluhr. Alles Stimmhafte liegt in C-Dur."""
import json, sys, os, subprocess, wave
from bausteine import *

ZIEL = os.path.join(os.path.dirname(__file__), "../../assets/klaenge")
C5 = 523.25
OGG = set()
K = {}      # Name -> (Funktion, Anzahl Varianten, Zielpegel LUFS-artig in dB, Streuung der Tonhöhe, Schleife)

def klang(name, n=1, pegel=-20.0, streuung=0.04, schleife=False, bus="Welt", **mehr):
    """bus: Welt bekommt den Hall des Nabels, Hand bleibt trocken (eigenes Werkzeug, Menüs).
    mehr: leiter=[Halbtöne] steigt bei schneller Wiederholung, duckt=0..1 senkt die Musik solange auf diesen Anteil,
    gruppe="name" lässt Schleifen im selben Takt laufen, egal wann sie dazukommen. ogg=True für alles, was länger als ein paar Sekunden ist."""
    assert name not in K, name + " gibt es schon"
    if mehr.pop("ogg", False): OGG.add(name)
    def f(fn): K[name] = (fn, n, pegel, streuung, schleife, bus, mehr); return fn
    return f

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

def _riss(s, von, bis, n_klicks, holz):
    y = np.zeros(int(s * SR)); w = 0.0
    for k in range(n_klicks):
        u = k / max(1, n_klicks - 1)
        w = s * 0.8 * u ** 0.75 + rng.uniform(0, 0.004)
        kl = moden(0.05, [(f * rng.uniform(0.9, 1.1), a, d) for f, a, d in holz], 0.0003) * rng.uniform(0.4, 1.0)
        i = int(w * SR); m = min(len(kl), len(y) - i)
        if m > 0: y[i:i + m] += kl[:m] * (von + (bis - von) * u)
    return y

@klang("nest_zupfen", 4, -24, 0.08)
def _(i):
    s = 0.2
    y = np.zeros(int(s * SR))
    for k in range(26):
        w = rng.uniform(0, 0.13); kl = band(rausch(0.012), 900, 5200) * huelle(int(0.012 * SR), 0.0005, 0.005)
        j = int(w * SR); y[j:j + len(kl)] += kl * rng.uniform(0.3, 1)
    n = len(y)
    return y + tief(rausch(s), 500) * huelle(n, 0.01, 0.07) * 0.7

# ---------- Mühle ----------

def zinke(f, s=1.5, hart=1.0):
    """Spieluhr mit Filzdämpfer: warm statt spitz."""
    y = moden(s, [(f, 1.0, 0.42 * (C5 / f) ** 0.4), (f * 2.003, 0.16, 0.25), (f * 5.4, 0.13 * hart, 0.05), (f * 6.27, 0.10 * hart, 0.07), (f * 9.1, 0.04 * hart, 0.02)], 0.0012)
    z = band(rausch(0.02), 1500, 6000) * huelle(int(0.02 * SR), 0.0004, 0.006) * 0.12 * hart
    y[:len(z)] += z
    return y * (0.34 + 0.66 * np.exp(-zeit(s)[:len(y)] / 0.05)) # klarer Anschlag, leiser Ausklang: so bleiben Melodie und Plopps nebeneinander hörbar

@klang("spieluhr", 3, -23, 0.0015)
def _(i): return raum2(zinke(C5, 1.5, 0.8 + 0.2 * i), 0.9, 0.11, 6500)

@klang("klingel", 1, -22, 0.0)
def _(i):
    d = lambda f: moden(1.4, [(f, 1, 0.45), (f * 2.76, 0.4, 0.2), (f * 5.4, 0.18, 0.08)])
    return raum2(mische((0, d(C5 * 2), 1), (0.13, d(C5 * 2 * 2 ** (4 / 12)), 0.8)), 0.8, 0.1, 6500)

# ---------- Körper ----------

@klang("spannen", 1, -22, 0.03)
def _(i):
    # Gummiband dehnt sich, das Haar knarzt
    s = 0.42; n = int(s * SR); t = np.linspace(0, 1, n)
    f = 120 * 2 ** (1.5 * t ** 0.8)
    gummi = saettigen(ton(f) + 0.6 * ton(f * 2.01) + 0.3 * ton(f * 3.02), 1.8) * (0.7 + 0.3 * ton(np.full(n, 31.0)))
    gummi = wandernd(gummi, 400 + 1400 * t, 3)
    return (gummi + _riss(s, 0.5, 0.9, 22, [(520, 1, 0.01), (1300, 0.6, 0.006)]) * 0.35) * bogen(n, [(0, 0), (0.1, 0.8), (0.95, 1), (1, 0.4)])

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
    return raum2(mische(*teile), 2.6, 0.35, 3800)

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
    return raum2(saettigen(y + grund * 0.5, 1.3), 1.4, 0.21, 3800)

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
    return raum2(mische((0, ein, 1.0), (a + 0.45, wind, 2.0), (a + 0.45, pfeif, 0.10), (a + 0.45, lippen, 1.2)), 1.6, 0.17, 3800)

# ---------- Dauerklänge ----------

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

@klang("knurren", 1, -25, 0, True, bus="Hand")
def _(i):
    s = 4.0
    y = kreis_rausch(s, lambda f: 0.7 * glocke(f, 65, 0.4) + 0.5 * glocke(f, 150, 0.6) + 0.12 * glocke(f, 420, 0.6)) * (0.7 + 0.3 * kreis_welle(s, 34) * kreis_welle(s, 3))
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

import schichten, nieser, schlamm, kitzel, kaugummi, fundgrube, saugen, griffe, glatt, milben, schlote, salz, urfussel, haarspray, glitzer, piercing, boxengraben, ohrwurm, festival, schlafzimmer, kleinstadt, wolken, sterne, urknoten
schichten.anmelden(klang)
nieser.anmelden(klang)
schlamm.anmelden(klang)
kitzel.anmelden(klang)
kaugummi.anmelden(klang)
fundgrube.anmelden(klang)
saugen.anmelden(klang)
griffe.anmelden(klang)
glatt.anmelden(klang)
milben.anmelden(klang)
schlote.anmelden(klang)
salz.anmelden(klang)
urfussel.anmelden(klang)
haarspray.anmelden(klang)
glitzer.anmelden(klang)
piercing.anmelden(klang)
boxengraben.anmelden(klang)
ohrwurm.anmelden(klang)
festival.anmelden(klang)
schlafzimmer.anmelden(klang)
kleinstadt.anmelden(klang)
wolken.anmelden(klang)
sterne.anmelden(klang)
urknoten.anmelden(klang)

# Weiche, tiefe Klänge bekommen hier einen helleren Anschlag, sonst verschwinden sie auf kleinen Lautsprechern
FRISCHE = {"schlamm_eintauchen": 0.5, "insel_sackt": 0.4, "spiegel_sinkt": 0.4, "klumpen_faellt": 0.6, "faden_boing": 0.35, "faden_dehnt": 0.3, "knaeuel_trifft": 0.6,
           "glomp": 0.4, "kugel_schlaegt": 0.6, "chip_gong": 0.5, "boot_rammt": 0.4, "federsprung": 0.4, "trommel_fell": 0.4, "trommel_schlag": 0.5, "sauger_verschluckt": 0.4,
           "verstopft": 0.5, "stoepsel_ruck": 0.4, "knoten_wand": 0.4, "murmel_schaukelt": 0.4, "schlamm_blase": 0.4}

# ---------- Schreiben ----------

def lautheit(x):
    """Gehörrichtig (K-Kurve), lauteste 0,4 s; kurze Klänge über ihre eigene Länge, mindestens 0,1 s."""
    b, a = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585]
    y = sg.lfilter(b, a, x, axis=0); y = sg.lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], y, axis=0)
    e = y * y if y.ndim == 1 else np.mean(y * y, axis=1)
    n = int(0.4 * SR)
    if len(e) <= n: return -0.691 + 10 * np.log10(np.sum(e) / max(len(e), int(0.1 * SR)) + 1e-12)
    c = np.concatenate([[0], np.cumsum(e)])
    return -0.691 + 10 * np.log10(np.max(c[n:] - c[:-n]) / n + 1e-12)

def schreiben(pfad, x):
    if pfad.endswith(".ogg"):
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.ndim), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", pfad], input=x.astype("<f4").tobytes(), check=True); return
    d = np.round(np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(pfad, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

if __name__ == "__main__":
    os.makedirs(ZIEL, exist_ok=True)
    nur = set(sys.argv[1:]); tab = {}
    if "tabelle" in nur: nur = {"-"}
    tp = os.path.join(ZIEL, "klaenge.json")
    if os.path.exists(tp): tab = {k: v for k, v in json.load(open(tp)).items() if k in K}
    print(f"{'Klang':20s} {'Länge':>6s} {'Lautheit':>8s} {'Spitze':>7s} {'Naht':>6s}")
    for name, (fn, n, pegel, streu, schl, bus, mehr) in K.items():
        if nur and name not in nur:
            if name in tab: tab[name].update({"bus": bus, "streuung": streu, **mehr}) # ohne neu zu rechnen
            continue
        roh = []
        for i in range(n):
            saat(sum(map(ord, name)) * 7 + i)
            x = np.asarray(fn(i), float)
            if schl and x.ndim == 1: x = zwei(x, fn(i)) # zweimal gewürfelt: Töne stehen in der Mitte, Rauschen und Körnchen rundherum
            if name in FRISCHE: x = anknipsen(x, FRISCHE[name])
            # Gleichanteil weg: bei Schleifen als Ganzes, sonst mit einem Tiefschnitt, damit am Rand kein Knacks entsteht
            roh.append(x - np.mean(x, axis=0) if schl else kuerzen(sg.sosfilt(sg.butter(2, 24, "high", fs=SR, output="sos"), x, axis=0)))
        # Alle Fassungen gleich laut, die lauteste Spitze voll ausgesteuert. Die eigentliche Lautstärke steht als db in der Tabelle
        l0 = [lautheit(x) for x in roh]
        roh = [x * 10 ** (-l / 20) for x, l in zip(roh, l0)]
        if not schl: # was wegen einzelner Spitzen nicht laut genug würde, wird begrenzt, höchstens um 8 dB
            for _ in range(3):
                grenze = 1.25 * 10 ** (-pegel / 20); roh = [begrenzen(x, max(grenze, np.max(np.abs(x)) * 0.4)) for x in roh]
                roh = [x * 10 ** (-lautheit(x) / 20) for x in roh]
        sp = max(np.max(np.abs(x)) for x in roh); db = min(pegel - 20 * np.log10(0.89 / sp), 0.0 if schl else 3.0)
        dateien = []
        for i, x in enumerate(roh):
            x = x / sp * 0.89
            m = mono(x); naht = abs(m[0] - m[-1]) / (np.percentile(np.abs(np.diff(m)), 99) + 1e-9) if schl else 0
            d = f"{name}_{i}" if n > 1 else name; art = (".ogg", ".wav") if name in OGG or max(map(len, roh)) > 2.5 * SR else (".wav", ".ogg") # Langes gepackt, sonst wächst das Repository
            if os.path.exists(os.path.join(ZIEL, d + art[1])): os.remove(os.path.join(ZIEL, d + art[1])) # keine zweite Fassung liegen lassen
            d += art[0]
            schreiben(os.path.join(ZIEL, d), x); dateien.append(d)
            l = lautheit(x)
            print(f"{d:20s} {len(x)/SR:6.2f} {l + db:8.1f} {20*np.log10(np.max(np.abs(x)))+db:7.1f} {naht:6.2f}")
        tab[name] = {"dateien": dateien, "db": round(float(db), 1), "streuung": streu, "bus": bus, **mehr}
        if schl: tab[name]["schleife"] = True
        json.dump(tab, open(tp, "w"), indent=1, ensure_ascii=False) # nach jedem Klang: bricht ein späterer ab, ist nichts verloren
    for neu, alt in (("erster_fussel", "plopp_klein"), ("flupp_ende", "haar_weg")): # im Schluss: nicht ähnlich, sondern dieselbe Datei wie in der ersten Minute
        tab[neu] = {**tab[alt], "dateien": tab[alt]["dateien"][:1], "streuung": 0.0}
    json.dump(tab, open(tp, "w"), indent=1, ensure_ascii=False)
