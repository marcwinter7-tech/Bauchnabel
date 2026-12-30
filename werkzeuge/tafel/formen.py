"""Bausteine für die Knopfsymbole. Jedes Symbol ist eine Liste von Teilen, gezeichnet auf einem Feld von -1 bis 1.
Spätere Teile liegen auf früheren. knopf_rechnen.py macht daraus Körper in Blender, kreide.py die Kreidezeichnung."""
import math
import numpy as np
from shapely.geometry import Polygon, LineString, Point
from shapely import affinity
from shapely.ops import unary_union

class Teil:
    def __init__(s, art, form, farbe, dick=.09, **k):
        s.art, s.form, s.farbe, s.dick, s.k = art, form, farbe, dick, k

def _poly(p, farbe, dick=.09, art='platte', **k): return Teil(art, p.buffer(0), farbe, dick, **k)
def cr(pts, zu=False, n=10):
    """weiche Kurve durch Punkte"""
    P = np.array(pts, float); m = len(P); aus = []
    for i in range(m if zu else m - 1):
        g = (lambda j: P[j % m]) if zu else (lambda j: P[min(max(j, 0), m - 1)])
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
        for t in np.arange(n) / n: aus.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    if not zu: aus.append(P[-1])
    return [tuple(p) for p in aus]

# ---- flache Teile mit Polsterkante ----
def k(x, y, r, f, d=.09): return _poly(Point(x, y).buffer(r, 20), f, d)
def o(x, y, rx, ry, f, rot=0, d=.09): return _poly(affinity.rotate(affinity.scale(Point(x, y).buffer(1, 20), rx, ry), rot), f, d)
def q(x, y, w, h, f, rot=0, rad=.07, d=.09, schmal=1.):
    """Kasten, schmal = Breite oben im Verhältnis zu unten"""
    rad = min(rad, w * .48, h * .48, w * schmal * .48); a, b, c = w / 2, h / 2, w / 2 * schmal
    p = Polygon([(x - a, y - b), (x + a, y - b), (x + c, y + b), (x - c, y + b)]).buffer(-rad).buffer(rad, 6)
    return _poly(affinity.rotate(p, rot, origin=(x, y)), f, d)
def v(pts, f, glatt=False, d=.09, rad=.03):
    p = Polygon(cr(pts, True) if glatt else pts).buffer(0)
    if not glatt and rad: p = p.buffer(-rad).buffer(rad, 5) if not p.buffer(-rad).is_empty else p
    return _poly(p, f, d)
def st(x, y, r, n, f, innen=.5, rot=90, d=.09, rad=.03):
    P = [(x + (r if i % 2 == 0 else r * innen) * math.cos(math.radians(rot + 180 * i / n)), y + (r if i % 2 == 0 else r * innen) * math.sin(math.radians(rot + 180 * i / n))) for i in range(2 * n)]
    p = Polygon(P); p2 = p.buffer(-rad).buffer(rad, 5); return _poly(p2 if p2.area > p.area * .6 else p, f, d)
def za(x, y, r, n, f, loch=.0, d=.1, tief=.22):
    P = []
    for i in range(n):
        for w, rr in ((-.32, 1 - tief), (-.2, 1), (.2, 1), (.32, 1 - tief)): a = 2 * math.pi * (i + w) / n; P.append((x + r * rr * math.cos(a), y + r * rr * math.sin(a)))
    p = Polygon(P)
    if loch: p = p.difference(Point(x, y).buffer(loch, 16))
    return _poly(p, f, d)
def hz(x, y, r, f, rot=0, d=.12):
    P = [(16 * math.sin(t) ** 3, 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) for t in np.linspace(0, 2 * math.pi, 60)[:-1]]
    return _poly(affinity.rotate(Polygon([(x + a * r / 16, y + (b + 2) * r / 16) for a, b in P]), rot, origin=(x, y)), f, d)
def tr(x, y, r, f, rot=0, d=.12):
    """Tropfen, Spitze oben"""
    P = [(x + r * .72 * math.sin(t) * math.sin(t / 2) ** 1.3, y + r * -math.cos(t) * -1 * 1.0) for t in np.linspace(0, 2 * math.pi, 50)[:-1]]
    return _poly(affinity.rotate(Polygon(P).buffer(0), rot, origin=(x, y)), f, d)
def wo(x, y, r, f, d=.13):
    """Wolke"""
    return _poly(unary_union([Point(x + a * r, y + b * r).buffer(c * r, 14) for a, b, c in ((-.62, -.12, .42), (-.12, .2, .52), (.45, .02, .46), (.86, -.2, .3), (0, -.22, .42))]), f, d)
def bl(x, y, r, f, rot=0, d=.1):
    """Blitz"""
    return _poly(affinity.rotate(Polygon([(x + a * r, y + b * r) for a, b in ((.15, 1), (-.55, -.1), (-.08, -.1), (-.25, -1), (.55, .2), (.06, .2), (.45, 1))]), rot, origin=(x, y)), f, d)
def pf(x, y, l, f, rot=0, w=.16, kopf=2.6, d=.09):
    """Pfeil, zeigt bei rot=0 nach rechts"""
    h = w * kopf / 2; s = l - h * 1.15
    p = Polygon([(x - l / 2, y - w / 2), (x - l / 2 + s, y - w / 2), (x - l / 2 + s, y - h), (x + l / 2, y), (x - l / 2 + s, y + h), (x - l / 2 + s, y + w / 2), (x - l / 2, y + w / 2)])
    return _poly(affinity.rotate(p.buffer(-.02).buffer(.02, 4), rot, origin=(x, y)), f, d)
def mond(x, y, r, f, rot=0, d=.1): return _poly(affinity.rotate(Point(x, y).buffer(r, 24).difference(Point(x + r * .5, y + r * .18).buffer(r * .82, 24)), rot, origin=(x, y)), f, d)
def ab(teil, *weg):
    """Teil mit Aussparungen"""
    for w in weg: teil.form = teil.form.difference(w.form)
    return teil

# ---- runde Teile ----
def ku(x, y, r, f, ry=None, rot=0, hoch=.8): return Teil('kugel', affinity.rotate(affinity.scale(Point(x, y).buffer(1, 20), r, ry or r), rot), f, r, x=x, y=y, r=r, ry=ry or r, rot=rot, hoch=hoch)
def fl(x, y, r, f='blau', n=1.): return Teil('fussel', Point(x, y).buffer(r, 20), f, r, x=x, y=y, r=r, n=n)
def s(pts, w, f, glatt=True, spitz=False, zu=False):
    """Schlauch oder Strich mit Breite w"""
    p = cr(pts, zu) if glatt and len(pts) > 2 else [tuple(map(float, a)) for a in pts]
    L = LineString(p + ([p[0]] if zu else []))
    if spitz:
        n = len(p); form = unary_union([LineString(p[i:i + 2]).buffer(max(.012, w / 2 * (1 - i / n)), 6) for i in range(n - 1)])
    else: form = L.buffer(w / 2, 8)
    return Teil('schlauch', form, f, w, pts=p, w=w, spitz=spitz, zu=zu)
def ri(x, y, r, w, f, ry=None, rot=0):
    ry = ry or r; c, si = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    return s([(x + r * math.cos(t) * c - ry * math.sin(t) * si, y + r * math.cos(t) * si + ry * math.sin(t) * c) for t in np.linspace(0, 2 * math.pi, 41)[:-1]], w, f, glatt=False, zu=True)
def bo(x, y, r, a0, a1, w, f, ry=None): return s([(x + r * math.cos(math.radians(a)), y + (ry or r) * math.sin(math.radians(a))) for a in np.linspace(a0, a1, 22)], w, f, glatt=False)

# ---- Gruppen ----
def flach(liste):
    aus = []
    for t in liste: aus.extend(flach(t) if isinstance(t, (list, tuple)) else [t])
    return aus
def an(liste, x=0, y=0, g=1., rot=0, spiegel=False):
    """Gruppe verschieben, vergrößern, drehen"""
    liste = flach(liste); c, si = math.cos(math.radians(rot)), math.sin(math.radians(rot)); m = -1 if spiegel else 1
    P = lambda a, b: (x + g * (c * a * m - si * b), y + g * (si * a * m + c * b))
    for t in liste:
        t.form = affinity.affine_transform(t.form, [g * c * m, -g * si, g * si * m, g * c, x, y]); t.dick *= g; K = t.k
        if 'x' in K: K['x'], K['y'] = P(K['x'], K['y'])
        for n in ('r', 'ry', 'w'):
            if n in K: K[n] *= g
        if 'rot' in K: K['rot'] = K['rot'] * m + rot
        if 'pts' in K: K['pts'] = [P(*p) for p in K['pts']]
    return liste
