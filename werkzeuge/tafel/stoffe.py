"""Filz, Garn, Stich, Nadel, Fusselbälle, Haarbüschel, Garnrollen und Ring für die Knopftafel."""
import math, numpy as np, bpy
from mathutils import Vector
def bauen(was, G):
    globals().update({k: v for k, v in G.items() if not k.startswith('__')}); g = np.random.default_rng(11)
    for w in (['filz', 'garn', 'stich', 'nadel', 'fussel', 'haar', 'rolle', 'ring', 'lose'] if was == 'stoffe' else was.split(',')): leeren(); globals()['b_' + w](g); print('fertig', w, flush=True)
def kamera(ort=(0, 0, 10), ziel=(0, 0, 0)):
    k = sc.camera; k.location = ort; k.rotation_mode = 'QUATERNION'; k.rotation_quaternion = (Vector(ziel) - Vector(ort)).to_track_quat('-Z', 'Y')
    if ort == (0, 0, 10): k.rotation_quaternion = (1, 0, 0, 0)
def b_filz(g):
    """Nahtlos kachelbarer Filz: viele tausend feine, wirre Fasern"""
    n = 30000; k = 12; t = np.linspace(-.5, .5, k)[None, :]; a = g.uniform(0, 2 * np.pi, (n, 1)); L = g.uniform(.05, .19, (n, 1)); kr = g.normal(0, 5.5, (n, 1)); w = a + kr * t + .8 * np.sin(t * 9 + g.uniform(0, 6, (n, 1))) * g.uniform(0, 1, (n, 1)); d = L / k
    x = np.cumsum(np.cos(w) * d, 1) + g.random((n, 1)); y = np.cumsum(np.sin(w) * d, 1) + g.random((n, 1)); h = (g.random((n, 1)) ** 1.5) * .02; z = h + .005 * np.sin(t * 8 + g.uniform(0, 6, (n, 1)))
    P = np.stack([x - .5, y - .5, z], -1); P = P - np.floor(P.mean(1, keepdims=True) * [1, 1, 0] + [.5, .5, 0])
    alle = [P]; rand = .14
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if dx or dy: Q = P + [dx, dy, 0]; m = (np.abs(Q[..., :2]) < .5 + rand).all(-1).any(1); alle.append(Q[m])
    P = np.concatenate(alle); m = lack('Filz', '#b9b9b9', .95, 0, 0, 0); b = [x for x in m.node_tree.nodes if x.type == 'BSDF_PRINCIPLED'][0]; nn, l = m.node_tree.nodes, m.node_tree.links; hi = nn.new('ShaderNodeHairInfo')
    # Zufall aus der Lage statt je Faser, damit die Ränder zusammenpassen
    haare(P, np.full(P.shape[:2], .0011), faser('Filzfaser', '#a8a8a8')); netz('grund', [(-2, -2, -.002), (2, -2, -.002), (2, 2, -.002), (-2, 2, -.002)], [(0, 1, 2, 3)], lack('Filzgrund', '#6e6e6e', 1, 0, 0, 0))
    for o in list(col.objects):
        if o.type == 'LIGHT': o.hide_render = True
    s = bpy.data.lights.new('S', 'SUN'); s.energy = 3.4; s.angle = .3; o = bpy.data.objects.new('S', s); col.objects.link(o); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = Vector((.62, -.75, -.6)).to_track_quat('-Z', 'Y')
    rechnen(AUS + 'filz_roh.png', 1024, 1024, 1., 32); bpy.data.objects.remove(o)
    for o in list(col.objects):
        if o.type == 'LIGHT': o.hide_render = False
    from PIL import Image, ImageFilter
    a = np.asarray(Image.open(AUS + 'filz_roh.png').convert('L'), float); f = np.fft.fft2(a); fx, fy = np.meshgrid(np.fft.fftfreq(1024), np.fft.fftfreq(1024)); f[(np.hypot(fx, fy) < .0035) & (np.hypot(fx, fy) > 0)] *= .3; a = np.real(np.fft.ifft2(f)); a = (a - a.mean()) / a.std() * 26 + 128
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(AUS + 'filz.png'); os.remove(AUS + 'filz_roh.png')
def strang(P0, r, lagen, dreh, fz, g, m, dicht=26):
    """Gedrehtes Garn entlang der Punkte P0 (n,3) mit abstehenden Härchen"""
    n = len(P0); D = np.gradient(P0, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]; S = np.cross(D, [0, 0, 1.]); S /= np.linalg.norm(S, axis=1)[:, None]; Q = np.cross(S, D); lauf = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P0, axis=0), axis=1))]
    H = []
    for l in range(lagen):
        for f in range(dicht):
            a = 2 * np.pi * l / lagen + lauf * dreh; mitte = P0 + r * .5 * (S * np.cos(a)[:, None] + Q * np.sin(a)[:, None]); b = g.uniform(0, 6.28) + lauf * dreh * -1.4; rr = r * .54 * math.sqrt(g.random()); H.append(mitte + rr * (S * np.cos(b)[:, None] + Q * np.sin(b)[:, None]))
    haare(np.array(H), np.full((len(H), n), r * .085), m); F = []
    for i in range(int(fz)):
        j = g.integers(2, n - 3); a = g.uniform(0, 6.28); R = S[j] * math.cos(a) + Q[j] * math.sin(a); t = np.linspace(0, 1, 7)[:, None]; F.append(P0[j] + R * r * (.8 + t * g.uniform(.2, .7)) + D[j] * r * t * g.uniform(-1.5, 1.5) + Q[j] * r * .4 * np.sin(t * 4 + a))
    if F: haare(np.array(F), np.full((len(F), 7), r * .035), m)
def b_garn(g):
    x = np.linspace(-3, 3, 420); strang(np.c_[x, 0 * x, 0 * x], .2, 3, 2 * np.pi / 1., 500, g, faser('Garn', '#e9e2d6')); rechnen(AUS + 'garn_roh.png', 768, 64, 6., 48)
    from PIL import Image
    im = Image.open(AUS + 'garn_roh.png').crop((256, 0, 512, 64)); a = np.asarray(im, float); b = np.asarray(Image.open(AUS + 'garn_roh.png').crop((256 - 256 + 128, 0, 384, 64)), float)
    k = np.clip((np.arange(256) - 208) / 47, 0, 1)[None, :, None]; vor = np.asarray(Image.open(AUS + 'garn_roh.png').crop((0, 0, 256, 64)), float); a = a * (1 - k) + vor * k; Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(AUS + 'garn.png'); os.remove(AUS + 'garn_roh.png')
def b_stich(g):
    x = np.linspace(-.5, .5, 60); z = .16 * np.sqrt(np.clip(1 - (x / .52) ** 2, 0, 1)); strang(np.c_[x, 0 * x, z], .11, 3, 2 * np.pi / .5, 70, g, faser('Garn2', '#ece5d9'), 30); rechnen(AUS + 'stich.png', 128, 48, 1.28, 64)
def b_nadel(g):
    m = lack('Nadel', '#d9dde0', .16, 1, 0, .1); P = [(-1., .0), (.72, .0)]; n = 40; x = np.linspace(-1, .8, n); r = .034 * np.clip((x + 1) / .5, .04, 1) ** .7 * np.where(x > .5, 1.25, 1)
    V = [(x[i], r[i] * math.cos(a), r[i] * math.sin(a) * .8 + .1) for i in range(n) for a in np.linspace(0, 6.283, 13)[:-1]]; F = [(i * 12 + j, i * 12 + (j + 1) % 12, (i + 1) * 12 + (j + 1) % 12, (i + 1) * 12 + j) for i in range(n - 1) for j in range(12)]; netz('n', V, F, m)
    schlauch([(.86 + .1 * math.cos(t), .038 * math.sin(t)) for t in np.linspace(0, 6.283, 25)[:-1]], .03, m, .09, zu=True); rechnen(AUS + 'nadel.png', 512, 48, 2.1, 64)
FARB = {'blau': '#2b7fb5', 'hellblau': '#4fa3c9', 'nacht': '#2a5a94', 'mint': '#8fc7cf', 'creme': '#f0e4cd', 'koralle': '#f0683f', 'gelb': '#f5b93e', 'petrol': '#1c6d78'}
def b_fussel(g):
    for i, (n, f) in enumerate(FARB.items()):
        for v in (0, 1):
            leeren(); FARBEN['_' + n] = (f, .9); rr = np.random.default_rng(i * 2 + v); fussel(0, 0, 0, .8, '_' + n, 3.4, 1.15, 1.25, .75, i * 2 + v)
            m = 170; a = rr.uniform(0, 6.28, (m, 1)); t = np.linspace(0, 1, 9)[None]; R = .74 + .27 * np.sin(t * 2.6) * rr.uniform(.4, 1, (m, 1)); w = a + t * rr.uniform(-.7, .7, (m, 1)); haare(np.stack([R * np.cos(w), R * np.sin(w), .12 * np.sin(t * 5 + a)], -1), np.full((m, 9), .0055), fmat('_' + n)); rechnen(f'{AUS}fussel_{i * 2 + v}.png', 192, 192, 2.14, 40)
def b_haar(g):
    for r, (wz, f, sp) in enumerate((('#5a1f0d', '#b04a1c', '#e8924a'), ('#0d1018', '#232a3d', '#5b6a8a'), ('#6b6258', '#b9ad9d', '#efe6d6'))):
        for v in range(3):
            leeren(); m = lack(f'Haar{r}', f, .32, 0, .3, 0); nn, l = m.node_tree.nodes, m.node_tree.links; b = [x for x in nn if x.type == 'BSDF_PRINCIPLED'][0]; hi = nn.new('ShaderNodeHairInfo'); ra = nn.new('ShaderNodeValToRGB'); e = ra.color_ramp.elements; e[0].color = hx(wz); e[1].color = hx(sp); e.new(.4).color = hx(f); l.new(hi.outputs['Intercept'], ra.inputs[0]); l.new(ra.outputs[0], b.inputs['Base Color'])
            n = 46; t = np.linspace(0, 1, 18)[None]; x0 = g.uniform(-.42, .42, (n, 1)); L = g.uniform(1.0, 1.75, (n, 1)); nei = g.normal(.22 * (v - 1), .2, (n, 1)); kr = g.normal(.5 * (v - 1) + .25, .3, (n, 1)); x = x0 + nei * t * L + kr * t ** 2.2 * L * .6; y = -.85 + L * (t - .12 * t ** 2); z = .05 + g.uniform(0, .3, (n, 1)) + .35 * np.sin(t * 2.4)
            haare(np.stack([x, y, z], -1), g.uniform(.02, .034, (n, 1)) * (1 - t ** 2.4) + .002, m); rechnen(f'{AUS}haar_{r}{v}.png', 192, 192, 2.1, 40)
def b_rolle(g):
    for z, f in {'sauger': '#17808a', 'werkzeuge': '#e2502f', 'muehle': '#e0a02c', 'bewegung': '#4b9ad8', 'milben': '#8a5fbd', 'riese': '#ec8791', 'funde': '#69a84a'}.items():
        leeren(); kamera((0, -7.4, 4.2)); holz = lack('Holz', '#d8a566', .5, 0, .3, .8); m = 30
        def dreh(pts, mat):
            V = [(r * math.cos(a), r * math.sin(a), zz) for r, zz in pts for a in np.linspace(0, 6.2832, 41)[:-1]]; F = [(i * 40 + j, i * 40 + (j + 1) % 40, (i + 1) * 40 + (j + 1) % 40, (i + 1) * 40 + j) for i in range(len(pts) - 1) for j in range(40)]; return netz('d', V, F, mat)
        for u in (-1, 1): dreh([(0, u * .92), (.58, u * .92), (.66, u * .88), (.68, u * .8), (.62, u * .7), (.4, u * .66)][::u], holz)
        dreh([(.2, .93), (.19, .925), (.16, .8), (0, .8)], mat('loch')); t = np.linspace(0, 1, 2600); a = t * 2 * np.pi * 17; r = .56 + .035 * np.sin(t * 40); zz = -.66 + 1.32 * t
        strang(np.c_[r * np.cos(a), r * np.sin(a), zz], .05, 2, 24, 500, g, faser('G' + z, f), 9); dreh([(.52, -.7), (.52, .7)], lack('K' + z, f, .9, 0, 0)); rechnen(f'{AUS}rolle_{z}.png', 160, 192, 2.35, 48); 
    kamera()
def b_ring(g):
    schlauch([(.78 * math.cos(t), .78 * math.sin(t)) for t in np.linspace(0, 6.283, 81)[:-1]], .26, mat('gold'), 0, zu=True); f = lack('Stein', '#d9f6ff', .02, 0, 1, 0)
    V = [(0, 0, .5)] + [(.13 * math.cos(a), .13 * math.sin(a), .5) for a in np.arange(8) * math.pi / 4] + [(.24 * math.cos(a), .24 * math.sin(a), .38) for a in (np.arange(8) + .5) * math.pi / 4] + [(0, 0, .1)]; F = [(0, 1 + i, 1 + (i + 1) % 8) for i in range(8)] + [(1 + i, 9 + i, 1 + (i + 1) % 8) for i in range(8)] + [(9 + i, 9 + (i + 1) % 8, 1 + (i + 1) % 8) for i in range(8)] + [(9 + i, 17, 9 + (i + 1) % 8) for i in range(8)]
    o = netz('st', V, F, f, False); o.location = (0, .78, 0); rechnen(AUS + 'ring.png', 320, 320, 2.2, 96)
def b_lose(g):
    """ein paar lose Fasern als Teilchen"""
    m = 26; t = np.linspace(0, 1, 12)[None]; a = g.uniform(0, 6.28, (m, 1)); P = np.stack([np.cos(a) * .3 * g.random((m, 1)) + .7 * (t - .5) * np.cos(a * 2 + t * 2), np.sin(a) * .3 + .7 * (t - .5) * np.sin(a * 2 + t * 2), 0 * t + .05 * a], -1); haare(P, np.full((m, 12), .012), faser('Lose', '#e9e2d6')); rechnen(AUS + 'flocke.png', 64, 64, 1.7, 40)

# ---------- Nähzeug neben dem Nabel ----------
def drehteil(pts, m, n=20, ort=(0, 0, 0), rot=(0, 0, 0), kante=.02):
    V = [(r * math.cos(a), r * math.sin(a), z) for r, z in pts for a in np.linspace(0, 2 * np.pi, n + 1)[:-1]]; F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(pts) - 1) for j in range(n)]
    ob = netz('d', V, F, m); ob.location = ort; ob.rotation_euler = rot
    if kante: b = ob.modifiers.new('b', 'BEVEL'); b.width = kante; b.segments = 3; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(12); ob.modifiers.new('w', 'WEIGHTED_NORMAL')
    return ob
def b_schere(g):
    import formen as f
    st = lack('Stahl', '#c3ccd1', .22, 1, 0, .4)
    for sx, z in ((1, .02), (-1, .1)):
        kurve2d(f.v([(-.09 * sx, -.12), (.1 * sx, -.02), (.33 * sx, .96), (.1 * sx, .7)], 'x', rad=.02).form, st, z, .07, .022)
        P = [(sx * -.04, -.1), (sx * -.16, -.3), (sx * -.3, -.38)]; schlauch(f.cr(P), .13, mat('koralle'), z)
        schlauch([(sx * -.36 + .24 * math.cos(t), -.62 + .3 * math.sin(t)) for t in np.linspace(0, 6.283, 41)[:-1]], .13, mat('koralle'), z, zu=True)
    kugel(0, -.05, .17, .075, .075, .05, mat('gold')); rechnen(AUS + 'schere.png', 480, 480, 2.1, 64)
def b_massband(g):
    # flaches Band in einer lockeren Schleife, Striche folgen dem Weg
    m = lack('Band', '#f2c04a', .5, 0, .3, .5); t = np.linspace(0, 1, 260); w = t * 2 * np.pi * 1.62 + .5; r = .74 - .1 * t
    x = r * np.cos(w) + (t - .5) * .5; y = r * np.sin(w) * .82 - (t - .5) * .35; dx, dy = np.gradient(x), np.gradient(y); l = np.hypot(dx, dy); nx, ny = -dy / l, dx / l; z = .02 + .1 * t; weg = np.r_[0, np.cumsum(l[1:])]
    hb = .125
    V = [(x[i] + nx[i] * hb * q, y[i] + ny[i] * hb * q, z[i]) for i in range(260) for q in (-1, 1)]; F = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(259)]
    ob = netz('band', V, F, m); so = ob.modifiers.new('s', 'SOLIDIFY'); so.thickness = .02; so.offset = -1
    def strich(p, breite, von, bis, mt):
        i = min(int(np.searchsorted(weg, p)), 258); tx, ty = dx[i] / l[i], dy[i] / l[i]
        netz('s', [(x[i] + nx[i] * q + tx * e, y[i] + ny[i] * q + ty * e, z[i] + .013) for q, e in ((von, -breite), (von, breite), (bis, breite), (bis, -breite))], [(0, 1, 2, 3)], mt)
    for k in range(1, int(weg[-1] / .062)): strich(k * .062, .007 if k % 5 else .011, hb * .98, hb * (.45 if k % 5 else -.1), mat('tinte'))
    for p in (.035, weg[-1] - .035): strich(p, .035, -hb * 1.06, hb * 1.06, mat('stahl'))
    rechnen(AUS + 'massband.png', 420, 420, 2.1, 64)
def b_nadelkissen(g):
    m = faser('Kissen', '#d8452c'); r = lack('KissenG', '#d8452c', .9, 0, 0, .5); n = 64; V, F = [(0, 0, .5)], []; ring = 16
    for i in range(1, ring + 1):
        for j in range(n): a = 2 * np.pi * j / n; q = i / ring; w = 1 - .11 * abs(math.cos(a * 3)) ** 6 * min(1, q * 2); V.append((.82 * math.sin(q * 1.57) * w * math.cos(a), .82 * math.sin(q * 1.57) * w * math.sin(a), (.5 + .1 * q) * math.cos(q * 1.57) * (1 - .25 * abs(math.cos(a * 3)) ** 6) + .0))
    F = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)] + [(1 + i * n + j, 1 + (i + 1) * n + j, 1 + (i + 1) * n + (j + 1) % n, 1 + i * n + (j + 1) % n) for i in range(ring - 1) for j in range(n)]; netz('k', V, F, r)
    k = 5000; a = g.uniform(0, 6.28, k); q = np.sqrt(g.random(k)); w = 1 - .11 * np.abs(np.cos(a * 3)) ** 6; t = np.linspace(0, 1, 6)[None]; b = g.uniform(0, 6.28, (k, 1)); X = .82 * (np.sin(q * 1.57) * w * np.cos(a))[:, None] + np.cos(b + t * 2) * .07 * t; Y = .82 * (np.sin(q * 1.57) * w * np.sin(a))[:, None] + np.sin(b + t * 2) * .07 * t; Z = ((.5 + .1 * q) * np.cos(q * 1.57) * (1 - .25 * np.abs(np.cos(a * 3)) ** 6))[:, None] + .02 * np.sin(t * 3); haare(np.stack([X, Y, Z], -1), np.full((k, 6), .004), m)
    for i in range(6): a = np.pi / 6 + np.pi / 3 * i; schlauch([(.1 * math.cos(a), .1 * math.sin(a)), (.13 * math.cos(a), .13 * math.sin(a))], .03, mat('gruen'), .47)
    kugel(0, 0, .47, .13, .13, .07, mat('gruen'))
    for i, f in enumerate(('creme', 'gelb', 'himmel', 'petrol', 'creme', 'rosa', 'gelb')):
        a = i * .95 + .3; r0 = .3 + .22 * (i % 3) / 2; p0 = Vector((r0 * math.cos(a), r0 * math.sin(a), .4)); p1 = p0 + Vector((.34 * math.cos(a + .3), .34 * math.sin(a + .3), .45)); d = p1 - p0; ob = drehteil([(.011, 0), (.011, d.length)], mat('stahl'), 8, p0, (0, 0, 0), 0); ob.rotation_mode = 'QUATERNION'; ob.rotation_quaternion = d.to_track_quat('Z', 'Y'); kugel(*p1, .065, .065, .065, mat(f))
    rechnen(AUS + 'nadelkissen.png', 420, 420, 2.1, 64)
def b_fingerhut(g):
    m = lack('Hut', '#d9b26a', .25, 1, 0, .4); drehteil([(.86, 0), (.88, .1), (.8, .14), (.74, .6), (.62, 1.0), (.42, 1.15), (.2, 1.2), (0, 1.21)], m, 64)
    for j, (r, z, n) in enumerate(((.3, 1.185, 7), (.5, 1.1, 13), (.655, .92, 18), (.72, .7, 20))):
        for i in range(n): a = 2 * np.pi * (i + .5 * (j % 2)) / n; kugel(r * math.cos(a), r * math.sin(a), z, .032, .032, .02, mat('loch'))
    rechnen(AUS + 'fingerhut.png', 256, 256, 2.1, 64)
def b_restknoepfe(g):
    for x, y, r, f, z in ((-.42, .3, .44, '#ead9b8', 0), (.36, .42, .34, '#17606a', 0), (.12, -.34, .5, '#e2502f', .0), (-.6, -.5, .26, '#e0a02c', 0), (.74, -.2, .22, '#8a5fbd', 0)):
        m = lack('R' + f, f, .3, 0, .8, .5); drehteil([(0, 0), (r, 0), (r, .1), (r * .94, .16), (r * .78, .16), (r * .7, .1), (0, .1)], m, 22, (x, y, z)); [kugel(x + r * .24 * math.cos(a), y + r * .24 * math.sin(a), .102, r * .1, r * .1, .012, mat('loch')) for a in (.8, 2.37, 3.94, 5.5)]
    rechnen(AUS + 'restknoepfe.png', 420, 420, 2.1, 64)
