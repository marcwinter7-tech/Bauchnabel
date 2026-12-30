"""Bausteine zum Erzeugen aller Klänge. Alles wird gerechnet, es gibt keine fremden Aufnahmen."""
import numpy as np
from scipy import signal as sg
from scipy.ndimage import minimum_filter1d, uniform_filter1d
try: from numba import njit           # nur Tempo, das Ergebnis ist dasselbe
except ImportError: njit = lambda **_: (lambda f: f)

SR = 44100
rng = np.random.default_rng(11)

def saat(n):
    """Setzt den gemeinsamen Zufall neu, damit jeder Klang bei jedem Lauf gleich herauskommt."""
    rng.bit_generator.state = np.random.default_rng(n).bit_generator.state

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

@njit(cache=True)
def _wandern(x, g, d, k):
    lo = ba = 0.0; aus = np.empty_like(x)
    for i in range(len(x)):
        lo += g[i] * ba
        ba += g[i] * (x[i] - lo - d * ba)
        aus[i] = lo if k == 0 else ba
    return aus

def wandernd(x, f, q=4.0, art="band"):
    """Filter, dessen Frequenz sich ständig ändert (f = Array in Hz)."""
    f = np.clip(np.broadcast_to(f, x.shape), 20, SR * 0.16)
    g = 2 * np.sin(np.pi * f / SR)
    d = 1.0 / q
    k = 0 if art == "tief" else 1
    aus = _wandern(np.ascontiguousarray(x, float), g, d, k)
    return aus * (1.0 if k == 0 else d * 1.4)

def moden(s, liste, anschlag=0.0008):
    """Klingender Körper: liste = [(Hz, Stärke, Abklingzeit s)]."""
    t = zeit(s)
    y = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 1)) * np.exp(-t / d) for f, a, d in liste)
    aus = min(len(t), int(0.02 * SR)) # wer noch klingt, wenn die Zeit um ist, wird ausgeblendet statt abgehackt
    y[len(y) - aus:] *= np.linspace(1, 0, aus)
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

def dicht(x, k=2.0):
    """Drückt einzelne Spitzen weich herunter, damit ein Knall groß statt nur spitz ist. k = wie viel."""
    return np.tanh(x / (np.max(np.abs(x)) + 1e-12) * k)

def begrenzen(x, grenze):
    """Drückt nur die Spitzen über der Grenze herunter, ohne den Klang zu färben (2 ms Vorschau, 50 ms Erholung)."""
    m = np.abs(x) if x.ndim == 1 else np.max(np.abs(x), axis=1); w = int(0.002 * SR)
    g = minimum_filter1d(np.minimum(1.0, grenze / np.maximum(m, 1e-12)), 2 * w + 1)
    d = np.exp(-1 / (0.05 * SR)); r = _erholen(1 - g, d); r = uniform_filter1d(r, w)
    return x * ((1 - r) if x.ndim == 1 else (1 - r)[:, None])

@njit(cache=True)
def _erholen(r, d):
    y = np.empty_like(r); h = 0.0
    for i in range(len(r)):
        h = max(r[i], h * d); y[i] = h
    return y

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
    breit = any(x.ndim == 2 for _, x, _ in teile)
    y = np.zeros((n, 2) if breit else n)
    for s, x, g in teile:
        if breit and x.ndim == 1: x = x[:, None]
        i = int(s * SR); y[i:i + len(x)] += x * g
    return y

def ende(x, s=0.012):
    n = min(int(s * SR), len(x)); x = x.copy()
    k = np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    x[-n:] *= k if x.ndim == 1 else k[:, None]
    return x

def kuerzen(x, schwelle=0.0006):
    """Stille am Ende weg."""
    m = np.max(np.abs(x)) * schwelle * 2
    i = np.nonzero(np.abs(x if x.ndim == 1 else x.max(axis=1)) > m)[0]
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


# ---------- Breite und Körper: ein Klang darf auch zwei Spuren haben, Form (n, 2) ----------

def zwei(links, rechts):
    n = max(len(links), len(rechts)); y = np.zeros((n, 2))
    y[:len(links), 0] = links; y[:len(rechts), 1] = rechts
    return y

def seite(x, p=0.0):
    """Einen Klang als einen Punkt zwischen links (-1) und rechts (1) stellen; p darf auch eine Kurve sein."""
    x = mono(x); p = np.clip(p, -1, 1); return np.stack([x * np.sqrt(1 - p), x * np.sqrt(1 + p)], 1)

def weit(fn):
    """Zweimal gewürfelt, links und rechts: Rauschen klingt so wie ein Raum statt wie ein Punkt."""
    return zwei(fn(), fn())

def mono(x): return x if x.ndim == 1 else x.mean(axis=1)

def schlauch(x, anteil=0.28, lang=1.0):
    """Frühe Rückwürfe wie in einem kurzen Schlauch, links und rechts verschieden. Macht Mono breit, ohne zu verwaschen."""
    n = len(x); aus = np.zeros((n + int(max(0.03, 0.012 * lang) * SR), 2)); aus[:n] = x if x.ndim == 2 else x[:, None]
    dumpf = tief(mono(x), 3800, 1)
    for ms, l, r in ((3.1, 1.0, -0.2), (4.7, -0.2, 0.9), (7.9, 0.55, 0.15), (11.3, 0.1, 0.5)):
        k = int(ms * lang * SR / 1000)
        aus[k:k + n, 0] += dumpf * anteil * l; aus[k:k + n, 1] += dumpf * anteil * r
    return aus

def raum2(x, nach=0.6, anteil=0.18, dumpf=4200):
    """Wie raum(), aber links und rechts mit verschiedenem Nachhall."""
    m = mono(x); a = raum(m, nach, anteil, dumpf, 21) ; b = raum(m, nach, anteil, dumpf, 22)
    y = np.stack([a, b], 1)
    if x.ndim == 2: # die Breite des trockenen Klangs bleibt
        y[:len(x)] += x - m[:, None]
    return y

def anknipsen(x, staerke=0.35, lo=1200):
    """Gibt weichen, tiefen Klängen einen hörbaren Anschlag: kurzes helles Rauschen genau dort, wo der Klang anschwillt."""
    m = np.abs(mono(x)); e = tief(m, 90, 1); auf = np.clip(np.diff(e, prepend=0), 0, None)
    d = np.exp(-1 / (0.007 * SR)); h = sg.lfilter([1], [1, -d], auf); h = h / (h.max() + 1e-12)
    y = band(rausch(len(m) / SR + 0.01)[:len(m)], lo, 6500) * h ** 1.4 * staerke * np.max(m) * 0.5
    return x + (y if x.ndim == 1 else y[:, None])

def blase(f, s=0.17, an=0.012, start=0.55, hoch_am_ende=0.0, ab=0.11, klick=0.5, bauch=0.6, luft=0.35):
    """Der Lippenplopp: Der Hohlraum springt auf, seine Tonhöhe schnellt hinauf. Vier Schichten: Schnalzer, Luft, Ton, Bauch."""
    n = int(s * SR); t = np.arange(n) / SR
    fr = f * (start + (1 - start) * (1 - np.exp(-t / an))) * (1 + hoch_am_ende * t / s)
    y = ton(fr) * huelle(n, 0.0009, ab) + 0.34 * ton(fr * 2.01) * huelle(n, 0.0007, ab * 0.45) + 0.2 * ton(fr * 3.14) * huelle(n, 0.0005, ab * 0.22)
    y += band(rausch(s), 1900, 7500) * huelle(n, 0.0002, 0.0045) * klick
    y += resonanz(rausch(s), f * 1.9, 2.5) * huelle(n, 0.0006, 0.022) * luft * 1.6
    y += ton(88 + 150 * np.exp(-t / 0.011)) * huelle(n, 0.0018, 0.06) * bauch
    return saettigen(y * 0.8, 1.3)

def kalimba(f, s=0.8, hell=1.0):
    """Daumenklavier: weicher Ton, kurzer Holzkörper, ein Hauch Fingernagel."""
    ab = 0.26 * (523.25 / f) ** 0.5
    y = moden(s, [(f, 1.0, ab), (f * 2.0, 0.10, ab * 0.5), (f * 6.2, 0.10 * hell, 0.018), (f * 0.5, 0.12, 0.05)], 0.0011)
    m = int(0.03 * SR)
    y[:m] += band(rausch(0.03), 900, 4200)[:m] * huelle(m, 0.0004, 0.008) * 0.12 * hell
    return y

def koernig(s, je_sekunde, korn, dichte=lambda u: 1.0, breite=0.7):
    """Viele kleine Einzelklänge über s Sekunden, jeder an einer eigenen Stelle zwischen links und rechts."""
    y = np.zeros((int(s * SR) + SR // 2, 2))
    for _ in range(int(s * je_sekunde)):
        u = rng.random()
        if rng.random() > dichte(u): continue
        k = korn(u); i = int(u * s * SR); k = k[:len(y) - i]; p = (rng.random() * 2 - 1) * breite
        y[i:i + len(k), 0] += k * np.sqrt((1 - p) / 2); y[i:i + len(k), 1] += k * np.sqrt((1 + p) / 2)
    return y
