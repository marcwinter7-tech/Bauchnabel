"""Der Riese aller Riesen (Schicht 17 bis 21): seine Stimme, sein Atem, sein Helm, dazu Träume. Wird von schlafzimmer.py bis urknoten.py benutzt.
ACHTUNG, NICHT VERRATEN: Er ist man selbst. Darum entsteht alles von ihm aus `ich`, der Stimme der Spielerfigur, nur langsamer abgespielt (`riesig`).
Wer genau hinhört, kann es ab Schicht 17 hören. Am Schluss läuft derselbe Klang in normaler Größe."""
from rocko import *
from scipy.io import wavfile
from schlote import ballon, orgel, tuba
from salz import harfe
from haarspray import klirren, LEITER
from glitzer import glitzer
from boxengraben import menge
from festival import fluegel, seide, volk
from ohrwurm import walze, summen, zupf, wiege, tamburin

KLAENGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/klaenge/")
def vorhanden(name):
    """Ein Klang, den es schon gibt: Wiedersehen heißt, dass es wirklich derselbe ist."""
    if os.path.exists(KLAENGE + name + ".wav"): x = wavfile.read(KLAENGE + name + ".wav")[1] / 32768.0
    else: x = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", KLAENGE + name + ".ogg", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout, "<f4").reshape(-1, 2).astype(float)
    return x if x.ndim == 2 else seite(x)
def gleich_laut(x, r=.2): return x / (np.sqrt(np.mean(x * x)) + 1e-9) * r
def spuren(fn, x): return fn(x) if x.ndim == 1 else np.stack([fn(x[:, c]) for c in range(x.shape[1])], 1)
def strecken(x, faktor):
    """Langsamer abgespielt: länger und tiefer zugleich, wie bei allem, was größer ist. faktor darf eine Kurve über die neue Länge sein."""
    wo = np.arange(0, len(x) - 1, 1 / faktor) if np.isscalar(faktor) else np.cumsum(1 / np.asarray(faktor)); wo = wo[wo < len(x) - 1]
    return spuren(lambda k: np.interp(wo, np.arange(len(k)), k), x)
def auf(x, n): x = x[:n]; return np.concatenate([x, np.zeros((n - len(x),) + x.shape[1:])])

# ---------- Die Spielerfigur ----------
def ich(laute, melodie, tempo=1.0, dehnen=None, hauch=.16, zisch=.6):
    """Freundlich, mittlere Lage, weder tief noch hoch: Das soll jeder sein können."""
    return mund(laute, melodie, 1.14, tempo, hauch, .010, dehnen, zisch)
def im_helm(x, anteil=.5):
    """Glas direkt vor dem Mund: Die Mitten stehen im Helm, die Höhen kommen von der Scheibe zurück."""
    def rohr(k): return .62 * k + anteil * (resonanz(k, 410, 2.2) * 1.3 + resonanz(k, 1150, 3) * .9 + .35 * resonanz(k, 2700, 4)) * .7
    y = spuren(rohr, x); n = len(y); aus = np.zeros((n + 900, 2)); aus[:n] = y if y.ndim == 2 else y[:, None]; m = tief(mono(y), 3600, 1)
    for k, l, r in ((61, .30, .10), (97, .08, .30), (163, .20, .16), (241, .10, .14)): aus[k:k + n, 0] += m * l * anteil * 2; aus[k:k + n, 1] += m * r * anteil * 2
    return aus
def riesig(x, faktor=3.6, dumpf=1500, nach=3.0, anteil=.30):
    """Dasselbe in groß. Etwas Rauheit dazu, damit man ihn auch auf kleinen Lautsprechern hört und nicht nur spürt."""
    def fern(k): k = tief(k, dumpf); return k + .30 * band(np.tanh(gleich_laut(k) * 6), 280, dumpf) * np.sqrt(np.mean(k * k))
    return raum2(spuren(fern, strecken(x, faktor)), nach, anteil, dumpf)
LACHEN = [(0, 1.0, 247), (.19, .95, 262), (.37, .9, 247), (.55, .75, 220), (.74, .6, 208)] # Zeit, Stärke, Hz. Hört man in der Kissenschlacht klein und in Schicht 21 riesig
def ich_lache(i=0):
    """Ha-ha-ha-ha, am Ende ein kleiner Schnapper nach Luft. Immer dieselbe Art zu lachen, sonst erkennt man sie nicht wieder."""
    t = [(a * (1 + .04 * i), ich("ha", [(0, f * (1.10 + .03 * i)), (.4, f * (1.04 + .03 * i)), (1, f * .86)], 1.05 - .05 * i, None, .30), g) for a, g, f in LACHEN[:5 - (i == 1)]]
    n = int(.34 * SR); luft = wandernd(rausch(.34), np.linspace(700, 2100, n), 2.2) * bogen(n, [(0, 0), (.7, 1), (1, 0)])
    return mische(*t, (1.02, luft, .22), (1.33, ich("hə", [(0, 220), (1, 185)], .9, None, .4), .45))
def atemzug(s, rein, hell=1.0):
    """Ein Atemzug durch die Nase, mit Helm davor. rein: Einatmen oder Ausatmen."""
    n = int(s * SR); h = bogen(n, [(0, 0), (.45, 1), (.8, .8), (1, 0)] if rein else [(0, 0), (.18, 1), (.5, .55), (1, 0)])
    f = bogen(n, [(0, 520), (.7, 900), (1, 820)] if rein else [(0, 620), (.25, 480), (1, 260)])
    return weit(lambda: (wandernd(rausch(s), f, 1.3) + .40 * hell * wandernd(rausch(s), f * 2.9, 2.0) + (.10 if rein else .04) * hell * hoch(rausch(s), 3800)) * h * (1 if rein else 1.15) + (0 if rein else 1) * .5 * tief(rausch(s), 170) * h)
def atem_kreis(s=5.0, hell=1.0):
    """Ruhiger Atem als Schleife, genau im Takt des allerersten Atmens: Mitte des Einatmens bei 0, Ausatmen bei der halben Zeit."""
    y = np.zeros((int(s * SR), 2)); e = im_helm(atemzug(s * .42, True, hell)); a = im_helm(atemzug(s * .46, False, hell))
    for x, wo in ((e, s * .79), (a, s * .27)): np.add.at(y, (int(wo * SR) + np.arange(len(x))) % len(y), x)
    return y
