"""Rechnet Knöpfe, Garn, Nadel, Filz und Fusseln für die Knopftafel in Blender (pip install bpy shapely scipy pillow).
Aufruf: python3 knopf_rechnen.py was=knoepfe [ids=a,b] [gr=320] [spp=48] [teil=0/4]"""
import sys, os, math, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, numpy as np
from mathutils import Vector
import formen, symbole
from knopf_form import umriss
from shapely.geometry import Polygon, MultiPolygon
A = dict(a.split('=') for a in sys.argv[1:] if '=' in a)
H = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); AUS = A.get('aus', H + '/assets/tafel/'); os.makedirs(AUS, exist_ok=True)
SPP = int(A.get('spp', 48)); GR = int(A.get('gr', 320))
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.preferences.addon_enable(module='cycles')
sc = bpy.context.scene; col = sc.collection; rng = np.random.default_rng(3)
def hx(h):
    c = [int(h.lstrip('#')[i:i + 2], 16) / 255 for i in (0, 2, 4)]; return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)
def lack(name, f, rau=.3, metall=0., lackschicht=.8, korn=.5, unter=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n.get('Principled BSDF'); c = hx(f)
    if b is None: b = n.new('ShaderNodeBsdfPrincipled'); o = n.new('ShaderNodeOutputMaterial'); l.new(b.outputs[0], o.inputs[0])
    b.inputs['Roughness'].default_value = rau; b.inputs['Metallic'].default_value = metall; b.inputs['Coat Weight'].default_value = lackschicht; b.inputs['Coat Roughness'].default_value = .1
    if unter: b.inputs['Subsurface Weight'].default_value = unter; b.inputs['Subsurface Radius'].default_value = (.12, .06, .04)
    t = n.new('ShaderNodeTexCoord'); r = n.new('ShaderNodeTexNoise'); r.inputs['Scale'].default_value = 5; r.inputs['Detail'].default_value = 6; r.inputs['Roughness'].default_value = .65; l.new(t.outputs['Object'], r.inputs['Vector'])
    ra = n.new('ShaderNodeValToRGB'); ra.color_ramp.elements[0].position = .3; ra.color_ramp.elements[1].position = .72; ra.color_ramp.elements[0].color = tuple(x * (1 - .42 * korn) for x in c[:3]) + (1,); ra.color_ramp.elements[1].color = tuple(min(1, x * (1 + .12 * korn)) for x in c[:3]) + (1,)
    l.new(r.outputs[0], ra.inputs[0]); l.new(ra.outputs[0], b.inputs['Base Color'])
    r2 = n.new('ShaderNodeTexNoise'); r2.inputs['Scale'].default_value = 60; bu = n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value = .06; bu.inputs['Distance'].default_value = .01; l.new(t.outputs['Object'], r2.inputs['Vector']); l.new(r2.outputs[0], bu.inputs['Height']); l.new(bu.outputs[0], b.inputs['Normal'])
    return m
def faser(name, f):
    m = lack(name, f, .85, 0, 0, .3); n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF'] if 'Principled BSDF' in n else [x for x in n if x.type == 'BSDF_PRINCIPLED'][0]
    h = n.new('ShaderNodeHairInfo'); ra = n.new('ShaderNodeValToRGB'); c = hx(f); ra.color_ramp.elements[0].color = tuple(x * .5 for x in c[:3]) + (1,); ra.color_ramp.elements[1].color = tuple(min(1, x * 1.5 + .02) for x in c[:3]) + (1,); l.new(h.outputs['Random'], ra.inputs[0]); l.new(ra.outputs[0], b.inputs['Base Color']); b.inputs['Sheen Weight'].default_value = .5; return m
FARBEN = {'creme': ('#f6ead2', .3), 'gold': ('#f0b145', .2, 1., 0.), 'koralle': ('#ee5230', .3), 'petrol': ('#0f6d74', .3), 'tinte': ('#2a1a1c', .4), 'stahl': ('#aab4ba', .24, 1., 0.), 'blau': ('#3d8fc4', .35), 'nacht': ('#24407a', .35), 'himmel': ('#a5dbe6', .2),
          'gelb': ('#ffc53d', .3), 'gruen': ('#6fb04e', .35), 'lila': ('#9a6bc7', .33), 'rosa': ('#f59aa0', .32), 'haut': ('#efac86', .4, 0., .3, .5, .3), 'haar': ('#a8431b', .4), 'braun': ('#7b4526', .45), 'keks': ('#d99a4e', .7, 0., 0., 1.), 'weiss': ('#fffaf0', .25), 'schwarz': ('#17151a', .3), 'grau': ('#7d8890', .4), 'loch': ('#0b0708', 1., 0., 0., 0.)}
_mat = {}
def mat(n):
    if n not in _mat: _mat[n] = lack(n, *FARBEN[n])
    return _mat[n]
def fmat(n):
    if 'F' + n not in _mat: _mat['F' + n] = faser('F' + n, FARBEN[n][0])
    return _mat['F' + n]
KOERPER = {'sauger': '#0d5a62', 'werkzeuge': '#c23f22', 'muehle': '#b57a1f', 'bewegung': '#3576b0', 'milben': '#694591', 'riese': '#c4606c', 'funde': '#4d8038'}

def netz(name, V, F, m, glatt=True):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in V], [], F); me.update(); me.polygons.foreach_set('use_smooth', [glatt] * len(me.polygons)); ob = bpy.data.objects.new(name, me); col.objects.link(ob); me.materials.append(m); return ob
def kurve2d(form, m, z, dick, kante):
    """Fläche aus shapely als Platte mit Polsterkante"""
    if form.is_empty: return
    for p in (form.geoms if hasattr(form, 'geoms') else [form]):
        if not isinstance(p, Polygon) or p.area < 1e-4: continue
        kk = kante
        while kk > .004 and p.buffer(-kk * 1.3).is_empty: kk *= .7
        i = p.buffer(-kk, 6).simplify(.002)
        for g in (i.geoms if isinstance(i, MultiPolygon) else [i]):
            if g.is_empty or g.area < 1e-5: continue
            c = bpy.data.curves.new('p', 'CURVE'); c.dimensions = '2D'; c.fill_mode = 'BOTH'
            for r in [g.exterior] + list(g.interiors):
                P = list(r.coords)[:-1]; sp = c.splines.new('POLY'); sp.points.add(len(P) - 1); sp.points.foreach_set('co', np.array([(a, b, 0, 1) for a, b in P], np.float32).ravel()); sp.use_cyclic_u = True
            c.bevel_depth = kk; c.bevel_resolution = 4; c.extrude = max(.001, dick / 2 - kk); ob = bpy.data.objects.new('p', c); col.objects.link(ob); ob.location.z = z + dick / 2; c.materials.append(m)
def schlauch(P, w, m, z, spitz=False, zu=False, flachh=.75):
    c = bpy.data.curves.new('s', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = w / 2; c.bevel_resolution = 5; c.use_fill_caps = True; sp = c.splines.new('POLY'); sp.points.add(len(P) - 1)
    sp.points.foreach_set('co', np.array([(a, b, 0, 1) for a, b in P], np.float32).ravel()); sp.use_cyclic_u = zu
    if spitz: sp.points.foreach_set('radius', np.maximum(.1, 1 - np.arange(len(P)) / len(P)).astype(np.float32))
    ob = bpy.data.objects.new('s', c); col.objects.link(ob); c.materials.append(m); ob.scale.z = flachh; ob.location.z = z + w / 2 * flachh
    if not zu:
        for i, r in ((0, 1), (-1, .1 if spitz else 1)): kugel(P[i][0], P[i][1], z + w / 2 * flachh, w / 2 * r, w / 2 * r, w / 2 * r * flachh, m)
def kugel(x, y, z, rx, ry, rz, m, rot=0, n=28):
    V, F = [(0, 0, 1)], []; r = n // 2
    for i in range(1, r):
        for j in range(n): a, b = math.pi * i / r, 2 * math.pi * j / n; V.append((math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a)))
    V.append((0, 0, -1)); F += [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
    for i in range(r - 2): F += [(1 + i * n + j, 1 + (i + 1) * n + j, 1 + (i + 1) * n + (j + 1) % n, 1 + i * n + (j + 1) % n) for j in range(n)]
    e = 1 + (r - 2) * n; F += [(e + j, len(V) - 1, e + (j + 1) % n) for j in range(n)]
    ob = netz('k', V, F, m); ob.scale = (rx, ry, rz); ob.location = (x, y, z); ob.rotation_euler.z = math.radians(rot); return ob
def fussel(x, y, z, r, name, n=1., lang=1., dick=1., hoch=.85, saat=None):
    """Filzball wie auf Marcs Lieblingsbild: Kern und viele krause Fasern"""
    g = np.random.default_rng(saat if saat is not None else int((x * 977 + y * 131 + r * 77) * 1000) % 99991)
    kugel(x, y, z, r * .86, r * .86, r * .86 * hoch, fmat(name)); m = int(1500 * n); D = g.normal(size=(m, 3)); D /= np.linalg.norm(D, axis=1)[:, None]; D[:, 2] = np.abs(D[:, 2]) * .9 - .1
    T = np.cross(D, g.normal(size=(m, 3))); T /= np.linalg.norm(T, axis=1)[:, None]; Q = np.cross(D, T); t = np.linspace(0, 1, 9)[None, :, None]; L = r * (g.uniform(.35, .95, (m, 1, 1))) * lang; ph = g.uniform(0, 6.3, (m, 1, 1)); kr = g.uniform(.05, .16, (m, 1, 1)) * r
    P = D[:, None] * r * (.84 + .17 * np.sin(t * 3.0) * g.uniform(.3, 1.15, (m, 1, 1))) + T[:, None] * L * (t - .3) + Q[:, None] * kr * np.sin(t * 7 + ph); P = P / np.maximum(1, np.linalg.norm(P, axis=2, keepdims=True) / (r * 1.12)); P[..., 2] *= hoch; P += np.array([x, y, z])
    haare(P, np.full(P.shape[:2], .0062 * dick) * (1 - .6 * t[..., 0]), fmat(name))
def haare(P, R, m):
    n, k = P.shape[:2]; c = bpy.data.hair_curves.new('h'); c.add_curves([k] * n); (c.attributes['position'].data if 'position' in c.attributes else c.position_data).foreach_set('vector', P.astype(np.float32).ravel())
    r = c.attributes.get('radius') or c.attributes.new('radius', 'FLOAT', 'POINT'); r.data.foreach_set('value', np.broadcast_to(R, (n, k)).astype(np.float32).ravel()); c.materials.append(m); ob = bpy.data.objects.new('h', c); col.objects.link(ob); return ob

def leeren():
    for ob in list(col.objects):
        if ob.type not in ('CAMERA', 'LIGHT'): bpy.data.objects.remove(ob)
    bpy.data.orphans_purge(do_recursive=True) if False else None
    for s in (bpy.data.meshes, bpy.data.curves, bpy.data.hair_curves):
        for x in list(s):
            if x.users == 0: s.remove(x)
def licht():
    w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; n, l = w.node_tree.nodes, w.node_tree.links; bg = n.get('Background') or n.new('ShaderNodeBackground')
    if not bg.outputs[0].is_linked: o = n.get('World Output') or n.new('ShaderNodeOutputWorld'); l.new(bg.outputs[0], o.inputs[0])
    t = n.new('ShaderNodeTexCoord'); g = n.new('ShaderNodeSeparateXYZ'); r = n.new('ShaderNodeValToRGB'); l.new(t.outputs['Generated'], g.inputs[0]); l.new(g.outputs[1], r.inputs[0]); e = r.color_ramp.elements; e[0].position = 0.; e[0].color = hx('#5b3a33'); e[1].position = .8; e[1].color = hx('#ffe6c4'); l.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .55
    def flaeche(ort, gr, st, f):
        a = bpy.data.lights.new('A', 'AREA'); a.energy = st; a.size = gr; a.color = hx(f)[:3]; o = bpy.data.objects.new('A', a); col.objects.link(o); o.location = ort; o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = (-Vector(ort)).to_track_quat('-Z', 'Y')
    flaeche((-2.6, 3.4, 3.6), 1.3, 330, '#ffdcae'); flaeche((3.6, -1.6, 3), 3, 60, '#a9dbe6'); flaeche((-.5, 1.6, 6), 1.2, 60, '#fff4e2')
    c = bpy.data.cameras.new('K'); c.type = 'ORTHO'; ob = bpy.data.objects.new('K', c); col.objects.link(ob); ob.location = (0, 0, 10); sc.camera = ob
def rechnen(pfad, w, h, feld, spp=None, ev=.0):
    r = sc.render; r.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = spp or SPP; cy.use_adaptive_sampling = True; cy.adaptive_threshold = .02; cy.use_denoising = True; cy.max_bounces = 5; cy.diffuse_bounces = 3; cy.glossy_bounces = 3; cy.caustics_reflective = cy.caustics_refractive = False; cy.sample_clamp_indirect = 5
    r.film_transparent = True; r.threads_mode = 'FIXED'; r.threads = int(A.get('kerne', 4)); r.resolution_x, r.resolution_y = w, h; sc.camera.data.ortho_scale = feld; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - High Contrast'; sc.view_settings.exposure = ev; r.image_settings.file_format = 'PNG'; r.image_settings.color_mode = 'RGBA'; r.use_persistent_data = False; r.filepath = pfad; bpy.ops.render.render(write_still=True)

# ---------- Der Knopf ----------
def knopf(art, f):
    N = {'neu': 26, 'verhalten': 96, 'zahl': 168, 'wahl': 96}[art]
    prof = [(1., .0), (1., .1), (.985, .15), (.955, .19), (.92, .205), (.845, .205), (.82, .195), (.80, .165), (.79, .125), (.76, .115), (.4, .108), (0, .106)]
    V, F = [], []
    for r, z in prof[:-1]:
        misch = min(1, max(0, (r - .76) / .12))
        for j in range(N): a = 2 * math.pi * (j + .5) / N; rr = r * (1 + (umriss(art, a) - 1) * misch); V.append((rr * math.cos(a), rr * math.sin(a), z))
    V.append((0, 0, prof[-1][1])); n = len(prof) - 1
    for i in range(n - 1): F += [(i * N + j, i * N + (j + 1) % N, (i + 1) * N + (j + 1) % N, (i + 1) * N + j) for j in range(N)]
    F += [((n - 1) * N + j, (n - 1) * N + (j + 1) % N, len(V) - 1) for j in range(N)]
    m = _mat.setdefault('K' + f, lack('K' + f, f, .3, 0, .9, .45, .08)); ob = netz('knopf', V, F, m, art != 'neu')
    if art == 'neu':
        b = ob.modifiers.new('b', 'BEVEL'); b.width = .012; b.segments = 3; b.limit_method = 'ANGLE'; b.angle_limit = math.radians(9); ob.data.polygons.foreach_set('use_smooth', [True] * len(ob.data.polygons)); ob.modifiers.new('w', 'WEIGHTED_NORMAL')
    if art == 'neu': schlauch([(.81 * math.cos(t), .81 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 61)[:-1]], .04, mat('gold'), .172, zu=True)
    for i in range(4):
        a = math.radians(45 + 90 * i); R = .885 * (1.1 if art == 'wahl' else .985 if art == 'verhalten' else 1); x, y = R * math.cos(a), R * math.sin(a)
        schlauch([(x + .05 * math.cos(t), y + .05 * math.sin(t)) for t in np.linspace(0, 6.283, 17)[:-1]], .022, m, .194, zu=True); kugel(x, y, .204, .048, .048, .006, mat('loch'))
G = .77
def symbol(liste, z0=.112):
    liste = formen.an(liste, g=G); oben = []
    for t in liste:
        z = z0
        for f, h in oben:
            if h > z and f.intersects(t.form) and f.intersection(t.form).area > .02 * min(f.area, t.form.area): z = h
        if t.art == 'platte': kurve2d(t.form, mat(t.farbe), z - .01, t.dick, .028 * min(1, t.dick / .058)); h = z + t.dick - .012
        elif t.art == 'schlauch': schlauch(t.k['pts'], t.k['w'], mat(t.farbe), z - .01, t.k['spitz'], t.k['zu']); h = z + t.k['w'] * .75 * .6
        elif t.art == 'kugel': kugel(t.k['x'], t.k['y'], z, t.k['r'], t.k['ry'], min(t.k['r'], t.k['ry']) * t.k['hoch'], mat(t.farbe), t.k['rot']); h = z + min(t.k['r'], t.k['ry']) * t.k['hoch'] * .72
        elif t.art == 'fussel': fussel(t.k['x'], t.k['y'], z + t.k['r'] * .1, t.k['r'], t.farbe, t.k['n'], 1., 1.5); h = z + t.k['r'] * .6
        oben.append((t.form, min(h, .62)))

if __name__ == '__main__':
    licht(); was = A.get('was', 'knoepfe'); T = time.time()
    if was == 'knoepfe':
        U = {u['id']: u for u in json.load(open(H + '/daten/balancing.json'))['upgrades']}; ids = A['ids'].split(',') if 'ids' in A else list(symbole.S)
        i, n = map(int, A.get('teil', '0/1').split('/')); os.makedirs(AUS + 'knoepfe', exist_ok=True)
        for id in ids[i::n]:
            u = U[id]; leeren(); knopf('wahl' if 'wahlgruppe' in u else u['art'], KOERPER[u['zweig']]); symbol(symbole.S[id]()); rechnen(f'{AUS}knoepfe/{id}.png', GR, GR, 2.12)
            print(f'{time.time()-T:.0f}s', id, flush=True)
    else:
        import stoffe; stoffe.bauen(was, globals())
