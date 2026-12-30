"""Setzt die einzelnen Blender-Bilder für das Spiel zusammen: Fusselatlas, Schein, Garnrollen, Haarbüschel."""
import sys, os
import numpy as np
from PIL import Image
BEI = ('schere', 'massband', 'nadelkissen', 'fingerhut', 'restknoepfe'); von = sys.argv[1]; H = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); AUS = H + '/assets/tafel/'
W = Image.new('RGBA', (768, 768))
for i in range(16): W.paste(Image.open(f'{von}/fussel_{i}.png').convert('RGBA'), (i % 4 * 192, i // 4 * 192))
W.save(AUS + 'fussel_atlas.png'); Image.open(f'{von}/fussel_4.png').save(AUS + 'fussel_raetsel.png')
y, x = np.mgrid[-1:1:128j, -1:1:128j]; r = np.hypot(x, y); a = np.clip(1 - r, 0, 1) ** 1.6; b = np.full((128, 128, 4), 255, np.uint8); b[..., 3] = (a * 255).astype(np.uint8); Image.fromarray(b).save(AUS + 'schein.png')
for n in os.listdir(von):
    if n.startswith(('haar_', 'rolle_') + BEI) or n in ('filz.png', 'garn.png', 'stich.png', 'nadel.png', 'ring.png', 'flocke.png'): 
        im = Image.open(f'{von}/{n}')
        if n.startswith(BEI):
            from PIL import ImageFilter
            s = Image.new('RGBA', im.size, (0, 0, 0, 0)); s.putalpha(im.convert('RGBA').getchannel('A').filter(ImageFilter.GaussianBlur(9)).point(lambda x: int(x * .55))); s.save(AUS + 'schatten_' + n)
        if n in ('garn.png', 'stich.png'):   # hell und neutral, die Farbe kommt im Spiel dazu
            a = np.asarray(im.convert('RGBA'), float); h = a[..., :3].mean(-1); m = a[..., 3] > 128; h = np.clip((h - np.percentile(h[m], 4)) / (np.percentile(h[m], 93) - np.percentile(h[m], 4)), 0, 1) * 175 + 80; im = Image.fromarray(np.dstack([h, h, h, a[..., 3]]).astype(np.uint8))
        if n.startswith('haar_'):            # Ansatz weich auslaufen lassen
            a = np.asarray(im.convert('RGBA')).copy(); z = np.clip((a.shape[0] * .9 - np.arange(a.shape[0])) / (a.shape[0] * .2), 0, 1); a[..., 3] = (a[..., 3] * z[:, None]).astype(np.uint8); im = Image.fromarray(a)
        if n.startswith('rolle_'):
            a = np.asarray(im.convert('RGBA'), float); g = a[..., :3].mean(-1, keepdims=True); a[..., :3] = np.clip((g + (a[..., :3] - g) * 1.1) / 255, 0, 1) ** .72 * 262; im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        im.save(AUS + n, optimize=True)
