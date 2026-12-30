"""Kreidezeichnung zu jedem Symbol (für Knöpfe, die noch nicht angenäht sind) und weiche Knopfschatten."""
import sys, os, json, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from shapely.geometry import Polygon
from shapely.ops import unary_union
import formen, symbole
from knopf_form import umriss
H = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); AUS = H + '/assets/tafel/'; GR = 192; X = 4
def linien(g):
    if g.is_empty: return []
    if g.geom_type in ('LineString', 'LinearRing'): return [list(g.coords)]
    return [l for t in getattr(g, 'geoms', []) for l in linien(t)]
def zeichne(liste, art, saat):
    r = np.random.default_rng(saat); im = Image.new('L', (GR * X, GR * X)); d = ImageDraw.Draw(im); f = GR * X / 2.12; P = lambda p: ((p[0] + 1.06) * f, (1.06 - p[1]) * f)
    def zug(l, w):
        ph = r.uniform(0, 6, 4); l = [(x + .006 * math.sin(y * 9 + ph[0]) + .004 * math.sin(x * 23 + ph[1]), y + .006 * math.sin(x * 9 + ph[2])) for x, y in l]; pts = [P(p) for p in l]; d.line(pts, fill=255, width=int(w * f), joint='curve')
        for p in (pts[0], pts[-1]): b = w * f / 2; d.ellipse((p[0] - b, p[1] - b, p[0] + b, p[1] + b), fill=255)
    a = np.linspace(0, 2 * np.pi * 1.02, 220); zug([(.97 * umriss(art, t) * math.cos(t + .8), .97 * umriss(art, t) * math.sin(t + .8)) if art not in ('wahl', 'verhalten', 'zahl') else (.97 * umriss(art, t + .8) * math.cos(t + .8), .97 * umriss(art, t + .8) * math.sin(t + .8)) for t in a], .046)
    liste = formen.an(liste, g=.77); feld = Polygon([(.8 * math.cos(t), .8 * math.sin(t)) for t in np.linspace(0, 6.28, 60)])
    for i, t in enumerate(liste):
        drueber = unary_union([u.form for u in liste[i + 1:]]) if i + 1 < len(liste) else Polygon(); rand = t.form.simplify(.004).boundary.difference(drueber.buffer(.004)).intersection(feld)
        for l in linien(rand):
            if len(l) > 1 and sum(math.dist(l[j], l[j + 1]) for j in range(len(l) - 1)) > .05: zug(l, .042 if min(t.form.bounds[2] - t.form.bounds[0], t.form.bounds[3] - t.form.bounds[1]) > .12 else .028)
    a = np.asarray(im.resize((GR, GR), Image.LANCZOS), float) / 255
    k = r.random((GR, GR)); k = np.asarray(Image.fromarray((k * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7)), float) / 255; k = np.clip((k - k.mean()) / k.std() * .32 + .74, .1, 1); staub = np.asarray(im.resize((GR, GR), Image.BOX).filter(ImageFilter.GaussianBlur(3)), float) / 255
    al = np.clip(a * k + staub * .22 * k, 0, 1); aus = np.full((GR, GR, 4), 255, np.uint8); aus[..., 3] = (al * 255).astype(np.uint8); return Image.fromarray(aus)
if __name__ == '__main__':
    os.makedirs(AUS + 'kreide', exist_ok=True); U = json.load(open(H + '/daten/balancing.json'))['upgrades']; nur = sys.argv[1].split(',') if len(sys.argv) > 1 else None
    for i, u in enumerate(U):
        if nur and u['id'] not in nur: continue
        zeichne(symbole.S[u['id']](), 'wahl' if 'wahlgruppe' in u else u['art'], i).save(f"{AUS}kreide/{u['id']}.png")
    for art in ('neu', 'verhalten', 'zahl', 'wahl'):
        im = Image.new('L', (256, 256)); ImageDraw.Draw(im).polygon([(128 + 88 * umriss(art, t) * math.cos(t), 128 + 88 * umriss(art, t) * math.sin(t)) for t in np.linspace(0, 6.283, 300)], fill=255); a = im.filter(ImageFilter.GaussianBlur(11)); b = Image.new('RGBA', (256, 256), (0, 0, 0, 0)); b.putalpha(a); b.save(f'{AUS}schatten_{art}.png')
