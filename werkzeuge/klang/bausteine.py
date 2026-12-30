"""Bausteine zum Erzeugen aller Klänge. Alles wird gerechnet, es gibt keine fremden Aufnahmen."""
import numpy as np
from scipy import signal as sg

SR = 44100
rng = np.random.default_rng(11)

def saat(n):
    global rng
    rng = np.random.default_rng(n)

def zeit(s): return np.arange(int(s * SR)) / SR
def rausch(s): return rng.standard_normal(int(s * SR))

def huelle(n, an=0.002, ab=0.1, halten=0.0, kurve=4.0):
    """Anstieg in Sekunden, danach exponentiell weg."""
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(an, 1e-5))
    e = e * e * (3 - 2 * e)
    d = np.clip((t - an - halten) / max(ab, 1e-4), 0, None)
    return e * np.exp(-kurve * d)

def bogen(n, punkte):
    """Kurve durch Stützpunkte [(0..1, Wert)], weich."""
    x, y = zip(*punkte)
    t = np.linspace(0, 1, n)
    i = np.clip(np.searchsorted(x, t, side="right") - 1, 0, len(x) - 2)
    x = np.array(x, float); y = np.array(y, float)
    u = np.clip((t - x[i]) / np.maximum(x[i + 1] - x[i], 1e-9), 0, 1)
    u = u * u * (3 - 2 * u)
    return y[i] + (y[i + 1] - y[i]) * u

def ton(freq, phase=0.0):
    """Sinus mit beliebigem Frequenzverlauf (Array in Hz)."""
    return np.sin(2 * np.pi * np.cumsum(freq) / SR + phase)

def band(x, lo, hi, ordnung=2):
    return sg.sosfilt(sg.butter(ordnung, [lo, min(hi, SR * 0.49)], "band", fs=SR, output="sos"), x)
def tief(x, f, ordnung=2): return sg.sosfilt(sg.butter(ordnung, f, "low", fs=SR, output="sos"), x)
def hoch(x, f, ordnung=2): return sg.sosfilt(sg.butter(ordnung, f, "high", fs=SR, output="sos"), x)

def resonanz(x, f, q):
    b, a = sg.iirpeak(f, q, fs=SR)
    return sg.lfilter(b, a, x)

def wandernd(x, f, q=4.0, art="band"):
    """Filter, dessen Frequenz sich ständig ändert (f = Array in Hz)."""
    f = np.clip(np.broadcast_to(f, x.shape), 20, SR * 0.16)
    g = 2 * np.sin(np.pi * f / SR)
    d = 1.0 / q
    lo = ba = 0.0
    aus = np.empty_like(x)
    k = 0 if art == "tief" else 1
    xl, gl = x.tolist(), g.tolist()
    werte = [0.0] * len(xl)
    for i in range(len(xl)):
        gi = gl[i]
        lo += gi * ba
        ho = xl[i] - lo - d * ba
        ba += gi * ho
        werte[i] = lo if k == 0 else ba
    aus[:] = werte
    return aus * (1.0 if k == 0 else d * 1.4)

def moden(s, liste, anschlag=0.0008):
    """Klingender Körper: liste = [(Hz, Stärke, Abklingzeit s)]."""
    t = zeit(s)
    y = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 1)) * np.exp(-t / d) for f, a, d in liste)
    return y * np.minimum(1, t / anschlag)

def saite(f, s, hell=0.5, daempf=0.996, weich=0.0):
    """Gezupfte Saite."""
    n = int(s * SR)
    p = SR / f - 0.5
    N = int(p); r = p - N
    x = np.zeros(n)
    r0 = rng.uniform(-1, 1, N + 1)
    r0 = tief(r0, 800 + 9000 * hell, 1) if hell < 1 else r0
    x[:N + 1] = r0 - r0.mean()
    if weich: x = tief(x, weich, 1)
    a = np.zeros(N + 3); a[0] = 1
    # halb/halb gemittelt = Dämpfung der Höhen, r verteilt auf Nachbarn = genaue Stimmung
    a[N] -= daempf * 0.5 * (1 - r); a[N + 1] -= daempf * 0.5; a[N + 2] -= daempf * 0.5 * r
    return sg.lfilter([1], a, x)

def saettigen(x, k=1.5): return np.tanh(x * k) / np.tanh(k)

_hall = {}
def raum(x, nach=0.6, anteil=0.18, dumpf=3500, saat_nr=5):
    """Weicher Raum: warme Hauthöhle statt Badezimmer. Gibt mono zurück."""
    k = (nach, dumpf, saat_nr)
    if k not in _hall:
        z = np.random.default_rng(saat_nr)
        n = int(nach * 1.3 * SR); t = np.arange(n) / SR
        h = z.standard_normal(n) * np.exp(-6.9 * t / nach)
        h = tief(hoch(h, 150), dumpf)
        h[:int(0.008 * SR)] = 0
        _hall[k] = h / np.sqrt(np.sum(h * h))
    nass = sg.fftconvolve(np.concatenate([x, np.zeros(int(nach * SR))]), _hall[k])[:len(x) + int(nach * SR)]
    y = np.concatenate([x, np.zeros(int(nach * SR))]) + anteil * nass
    return y

def mische(*teile):
    """[(Sekunde, Signal, Stärke)] übereinanderlegen."""
    n = max(int(s * SR) + len(x) for s, x, g in teile)
    y = np.zeros(n)
    for s, x, g in teile:
        i = int(s * SR); y[i:i + len(x)] += x * g
    return y

def ende(x, s=0.012):
    n = min(int(s * SR), len(x)); x = x.copy()
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    return x

def kuerzen(x, schwelle=0.0006):
    """Stille am Ende weg."""
    m = np.max(np.abs(x)) * schwelle * 2
    i = np.nonzero(np.abs(x) > m)[0]
    return ende(x[:min(len(x), i[-1] + 200)]) if len(i) else x

# ---------- Schleifen: alles kreisförmig gerechnet, darum ohne hörbare Naht ----------

def kreis_rausch(s, form):
    """Rauschen, das nahtlos in sich zurückläuft. form(f) = Lautstärke je Frequenz."""
    n = int(s * SR); f = np.fft.rfftfreq(n, 1 / SR)
    sp = form(np.maximum(f, 1.0)) * np.exp(2j * np.pi * rng.random(len(f)))
    sp[0] = 0
    y = np.fft.irfft(sp, n)
    return y / np.sqrt(np.mean(y * y))

def glocke(f, mitte, breite):
    """Buckel um eine Frequenz, breite in Oktaven."""
    return np.exp(-(np.log2(f / mitte) / breite) ** 2)

def kreis_filter(x, form):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * form(np.maximum(f, 1.0)), len(x))

def kreis_welle(s, zyklen, phase=0.0):
    """Langsame Schwingung mit ganzer Zyklenzahl je Schleife, -1..1."""
    n = int(s * SR)
    return np.sin(2 * np.pi * (np.arange(n) / n * zyklen) + phase)

def kreis_dazu(y, wo, x, g=1.0):
    """Einzelklang in die Schleife legen, der Rest läuft vorn wieder hinein."""
    i = (int(wo * SR) + np.arange(len(x))) % len(y)
    np.add.at(y, i, x * g)
