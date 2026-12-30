# Macht aus den Blender-Ebenen die Bilder für den Titelbildschirm: packen.py <ordner ebenen> <ordner figuren>
# Schneidet leere Ränder ab und schreibt assets/titel/lage.json (alles in Bildpunkten eines 1920x1080-Schirms, 0,0 = Mitte).
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageFilter
EB, FI = sys.argv[1:3]; ZIEL = os.path.join(os.path.dirname(__file__), '../../assets/titel'); os.makedirs(ZIEL, exist_ok=True)
BREIT = 1920 * 1.0667; lage = {}
def lade(p): return Image.open(p).convert('RGBA')
for n in ('zimmer', 'kopf', 'brust', 'bauch', 'berg'):
    b = lade(f'{EB}/{n}.png'); W, H = b.size; m = BREIT / W
    if n == 'zimmer': b.convert('RGB').save(f'{ZIEL}/{n}.webp', quality=92, method=6); k = (0, 0, W, H)
    else:
        a = np.asarray(b)[..., 3] > 3; ys, xs = np.where(a); r = max(8, W // 100)
        k = (max(0, xs.min() - r), max(0, ys.min() - r), min(W, xs.max() + r), min(H, ys.max() + r)); k = tuple(int(v) for v in k)
        b.crop(k).save(f'{ZIEL}/{n}.webp', quality=92, method=6, exact=False)
        if n != 'berg':   # Wehmaske: weich, damit nichts reißt und die Spitzen über ihren Rand hinaus dürfen
            w = Image.open(f'{EB}/{n}_m.png').convert('L').resize((W, H)).crop(k); w = w.resize((max(1, w.width // 6), max(1, w.height // 6)), Image.BOX)
            w = w.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(2.2 * W / 2730)); w.save(f'{ZIEL}/{n}_weht.webp', quality=95)
    lage[n] = [round((k[0] - W / 2) * m, 2), round((k[1] - H / 2) * m, 2), round((k[2] - k[0]) * m, 2), round((k[3] - k[1]) * m, 2)]
for n, sp in (('rot', 5), ('gelb', 5), ('blau', 4), ('schrubbi', 5)):
    L = [lade(f) for f in sorted(glob.glob(f'{FI}/{n}_??.png'))]
    if not L: continue
    a = np.max([np.asarray(x)[..., 3] for x in L], 0) > 3; ys, xs = np.where(a); k = (max(0, xs.min() - 4), max(0, ys.min() - 4), xs.max() + 5, ys.max() + 5); w, h = int(k[2] - k[0]), int(k[3] - k[1]); ze = -(-len(L) // sp)
    s = Image.new('RGBA', (w * sp, h * ze))
    for i, x in enumerate(L): s.paste(x.crop(tuple(int(v) for v in k)), (w * (i % sp), h * (i // sp)))
    s.save(f'{ZIEL}/{n}.webp', quality=92, method=6)
    m = BREIT / 2730; lage[n] = {'bilder': len(L), 'spalten': sp, 'zeilen': ze, 'gr': [round(w * m, 2), round(h * m, 2)], 'fuss': [round((L[0].width / 2 - k[0]) * m, 2), round((L[0].height * .90 - k[1]) * m, 2)]}
F = [lade(f) for f in sorted(glob.glob(f'{FI}/fussel_??.png'))]
if F:
    s = Image.new('RGBA', (256 * len(F), 256)); [s.paste(x, (256 * i, 0)) for i, x in enumerate(F)]; s.save(f'{ZIEL}/fusseln.webp', quality=92, method=6)
    h = lade(f'{FI}/haar.png'); h.save(f'{ZIEL}/haar.webp', quality=95, method=6)
json.dump(lage, open(f'{ZIEL}/lage.json', 'w'), indent=1); print(json.dumps(lage))
