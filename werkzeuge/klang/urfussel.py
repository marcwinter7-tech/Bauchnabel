"""Klänge für den Urfussel und die Hochzeit (Schicht 10): eine Stimme, die mit jedem Schrumpfen höher wird, die Fahrt nach oben, der Ring, Brunos Worte. Wird von klaenge.py geladen."""
from milben import *
from milben import Spur, LIED, AKKORD, GRUND
from schlote import SCHLOT, tuba, orgel, knall, ballon
from salz import harfe, marsch
from nieser import stimme, A_LAUT

O_LAUT = [(400, 4, 1.0), (760, 7, 0.55), (2200, 9, 0.12)]; M_LAUT = [(270, 4, 1.0), (680, 7, 0.4), (1500, 9, 0.12)]
def kehle(punkte, s, laut=O_LAUT, form=((0, 0), (0.15, 1), (0.7, 0.8), (1, 0)), rauh=0.2): n = int(s * SR); return norm(stimme(bogen(n, list(punkte)), laut, rauh)) * bogen(n, list(form))

# ---------- Die Fahrt nach oben: acht Takte, dieselbe Melodie wie Mühle und Milbenband, nur feierlich ----------
V = 0.60; FAHRT_S = 8 * 4 * V
def melodie():
    k = 0
    while k < 64:
        if LIED[k] is None: k += 1; continue
        l = 1
        while k + l < 64 and LIED[k + l] is None: l += 1
        yield k * V / 2, l * V / 2, LIED[k], k; k += l
def gestrichen(f, d, hell=1.0):
    n = int(d * SR); v = f * (1 + 0.006 * np.sin(2 * np.pi * 5.4 * np.arange(n) / SR + zf(0, 6)) * np.clip(np.arange(n) / SR * 4, 0, 1))
    p = (np.cumsum(v) / SR + zf(0, 1)) % 1; y = 2 * p - 1
    return resonanz(tief(y, 3200 * hell, 1), 480, 1.2) * 0.8 + 0.5 * resonanz(tief(y, 5000 * hell, 1), 1300, 2) + tief(y, 1200, 1) * 0.35
def blech(f, d):
    n = int(d * SR); v = f * (1 - 0.03 * np.exp(-np.arange(n) / SR / 0.02)); a = bogen(n, [(0, 0), (min(0.3, 0.05 / d), 1), (0.6, 0.8), (1, 0)]); g = np.zeros(n)
    for k in range(1, 14): g += ton(v * k + 0) / k ** 0.9 * a ** (1 + 0.16 * k) # je lauter, desto heller, daran erkennt man Blech
    return g
def f_spieluhr():
    s = Spur(0, FAHRT_S)
    for a, d, h, k in melodie(): s.dazu(a, moden(1.6, [(hz(h + 12), 1, 0.32), (hz(h + 12) * 2.003, 0.16, 0.2), (hz(h + 12) * 5.4, 0.12, 0.05)], 0.001), 0.9, 0.2 * np.sin(k))
    return s.y
def f_glas():
    s = Spur(0, FAHRT_S)
    for t in range(8):
        for k in range(8): s.dazu((t * 4 + k * 0.5) * V, harfe(hz(AKKORD[t][[0, 1, 2, 1][k % 4]] + 12), 1.8, 0.003), 0.5, -0.8 + 0.23 * k)
    return s.y
def f_flaeche(fn, okt, g=1.0, lagen=(0, 1, 2)):
    s = Spur(0, FAHRT_S); d = 4 * V + 0.25; n = int(d * SR)
    for t in range(8):
        for j, l in enumerate(lagen): s.dazu(t * 4 * V, fn(hz(AKKORD[t][l] + okt), n) * bogen(n, [(0, 0), (0.08, 1), (0.9, 0.95), (1, 0)])[:, None], g)
    return s.y
def f_orgel(): return f_flaeche(lambda f, n: orgel(f, n, 0.7), -12)
def f_chor():
    def stimmen(f, n): return sum(seite(norm(stimme(f * v * (1 + 0.006 * ton(np.full(n, zf(4.6, 5.8)), zf(0, 6))), [(680 * k, 5, 1.0), (1150 * k, 7, 0.5), (2700, 9, 0.15)], 0.12)), p) for v, p, k in ((1, -.8, 1.0), (1.004, .8, 1.15), (0.996, 0.2, 1.3)))
    return f_flaeche(stimmen, 0, 0.5)
def f_gloeckchen():
    s = Spur(0, FAHRT_S)
    for t in range(8):
        for v in range(4):
            for j in (0, 0.5): s.dazu((t * 4 + v + j) * V, moden(0.5, [(zf(3000, 3300), 1, 0.05), (zf(4200, 4600), 0.8, 0.04), (zf(5600, 6200), 0.5, 0.03)], 0.0004), 0.5 if j == 0 else 0.28, zf(-0.7, 0.7))
    for a, d, h, k in melodie():
        if k % 4 == 0: s.dazu(a, moden(1.6, [(hz(h + 24), 1, 0.4), (hz(h + 24) * 2.76, 0.4, 0.12)], 0.0004), 0.7, 0.5)
    return s.y
def f_gummi():
    s = Spur(0, FAHRT_S)
    for t in range(8):
        for w, h, l in ((0, GRUND[t], .7), (2, GRUND[t] + 7 if GRUND[t] < 5 else GRUND[t] - 5, .6), (3, GRUND[t], .3), (3.5, GRUND[t] + 2, .3)):
            n = int(l * SR); f = hz(h - 24) * (1 + 0.3 * np.exp(-np.arange(n) / SR / 0.02)); s.dazu((t * 4 + w) * V, (saettigen(ton(f) + 0.5 * ton(2 * f) + 0.25 * ton(3 * f), 1.7) + 0.2 * ton(6 * f)) * huelle(n, 0.001, l * 0.5), 1.0)
    return s.y
def f_blubber():
    s = Spur(0, FAHRT_S)
    for t in range(8):
        for a, f, g in ((0, 98, 1), (1, 330, .7), (1.5, 392, .4), (2, 110, .9), (2.5, 98, .6), (3, 330, .75), (3.5, 440, .4), (3.75, 523, .4)): s.dazu((t * 4 + a) * V, blase(f, 0.22, 0.016, 0.45, 0.2, 0.10, 0.9, 1.0 if f < 200 else 0.4, 0.6), g, 0 if f < 200 else zf(-0.6, 0.6))
    return s.y
def f_becken():
    s = Spur(0, FAHRT_S)
    def tsching(d, g): n = int(d * SR); return weit(lambda: (band(rausch(d), 3200, 11000) * 0.6 + sum(resonanz(rausch(d), zf(2600, 7000), 25) for _ in range(6))) * huelle(n, 0.0006, d * 0.4)) * g
    for t in range(8):
        if t % 4 == 0: s.dazu(t * 4 * V, tsching(2.4, 1.0))
        for v in (1, 3): s.dazu((t * 4 + v) * V, tsching(0.3, 0.35))
        if t % 4 == 3:
            n = int(2 * V * SR); s.dazu((t * 4 + 2) * V, weit(lambda: hoch(rausch(2 * V), 3500)[:n] * np.linspace(0, 1, n) ** 2.2), 0.45)
    return s.y
def f_streicher():
    def satz(f, n): return sum(seite(gestrichen(f * v, n / SR + 0.001)[:n], p) for v, p in ((1, -.7), (1.003, .7), (0.997, -.2), (1.0015, .3)))
    s = f_flaeche(satz, 0, 0.5); m = Spur(0.2, FAHRT_S)
    for a, d, h, k in melodie(): n = int((d + 0.08) * SR); m.dazu(a, gestrichen(hz(h), n / SR)[:n] * bogen(n, [(0, 0), (0.2, 1), (0.85, 0.9), (1, 0)]), 0.9)
    return s + m.y
def f_blaeser():
    s = Spur(-0.2, FAHRT_S)
    for a, d, h, k in melodie():
        s.dazu(a, blech(hz(h - 12), d + 0.06), 1.0 if k % 2 == 0 else 0.8, -0.25)
        if k % 2 == 0: s.dazu(a, blech(hz(AKKORD[k // 8][(k // 2) % 3] - 12), V * 0.8), 0.35, 0.5)
    for t in range(8): s.dazu(t * 4 * V, blech(hz(GRUND[t] - 24), 1.6 * V), 0.7, 0.3); s.dazu((t * 4 + 2) * V, blech(hz(GRUND[t] - 24), 1.4 * V), 0.5, 0.3)
    return s.y
FAHRT = [(f_spieluhr, -24), (f_glas, -27), (f_orgel, -25), (f_chor, -25), (f_gloeckchen, -30), (f_gummi, -23), (f_blubber, -25), (f_becken, -30), (f_streicher, -23), (f_blaeser, -20)]

def bruno_sagt(w, melo, tempo, dehnen=None, hauch=0.10):
    """Ein Riese spricht: große Kehle, Brust darunter, zwei Mundwinkel."""
    a = mund(w, melo, 0.98, tempo, hauch, 0.006, dehnen, 0.45); saat_ = [(t, f / 2) for t, f in melo]; n = len(a)
    brust = tief(saettigen(ton(bogen(n, saat_)) + 0.6 * ton(bogen(n, melo)), 1.5), 200) * tief(np.abs(a), 12) * 1.1
    return schlauch(a + 1.3 * band(a, 700, 3400) + brust, 0.25, 3.0) # die Mitten tragen die Worte, die Brust nur die Größe

def anmelden(klang):
    # ---------- Der Urfussel. Alle Stimmen im selben Grundton: Das Spiel stimmt sie mit jedem Schrumpfen höher ----------
    @klang("ur_atmet", 1, -22, 0, True)
    def _(i):
        s = 6.0; n = int(s * SR); u = np.arange(n) / n; ein = np.where(u < 0.40, np.sin(np.pi * u / 0.40) ** 1.4, 0); aus = np.where((u > 0.45) & (u < 0.93), np.sin(np.pi * np.clip((u - 0.45) / 0.48, 0, 1) ** 0.65) ** 1.3, 0)
        fell = kreis_rausch(s, lambda f: glocke(f, 2600, 0.6)) * 0.05 * (ein + aus)
        return kreis_rausch(s, lambda f: glocke(f, 420, 0.6) + 0.4 * glocke(f, 1100, 0.5)) * ein * 0.7 + kreis_rausch(s, lambda f: glocke(f, 240, 0.6) + 0.35 * glocke(f, 700, 0.4)) * aus + fell
    @klang("ur_brummt", 4, -14, 0.02)
    def _(i):
        p, s = [([(0, 62), (0.4, 78), (1, 58)], 1.3), ([(0, 73), (0.5, 65), (1, 82)], 1.0), ([(0, 58), (0.3, 69), (0.6, 62), (1, 55)], 1.7), ([(0, 82), (1, 62)], 0.9)][i]
        return raum2(mische((0, kehle(p, s, [O_LAUT, M_LAUT, O_LAUT, A_LAUT][i], rauh=0.3), 1.0), (0, weit(lambda: wandernd(rausch(s), np.full(int(s * SR), 700.0), 1.5)) * bogen(int(s * SR), [(0, 0), (0.2, 1), (1, 0)])[:, None], 0.12)), 1.6, 0.18, 3600)
    @klang("ur_schnurrt", 1, -22, 0, True)
    def _(i):
        s = 4.0; n = int(s * SR); ph = (np.arange(n) / SR * 22.0 + 0.5) % 1; atem = 0.65 + 0.35 * kreis_welle(s, 1); r = kreis_rausch(s, lambda f: glocke(f, 170, 0.5) + 0.7 * glocke(f, 430, 0.4) + 0.25 * glocke(f, 1300, 0.5)); return r * (0.12 + np.exp(-ph / 0.12)) * atem
    @klang("ur_gaehnt", 1, -13, 0.0)
    def _(i): return raum2(mische((0, kehle([(0, 73), (0.3, 131), (0.55, 123), (1, 55)], 2.8, A_LAUT, ((0, 0), (0.25, 0.8), (0.5, 1), (0.8, 0.3), (1, 0)), 0.35), 1.0), (2.75, blase(196, 0.2), 0.5), (2.95, blase(165, 0.2), 0.4)), 1.8, 0.2, 3800)
    @klang("ur_hatschi", 1, -13, 0.0)
    def _(i): return schlauch(mische((0, mund("ha", [(0, 440), (1, 523)], 1.35, 0.6, 0.3), 0.6), (0.42, mund("ha", [(0, 523), (1, 622)], 1.35, 0.6, 0.3), 0.7), (0.86, mund("TSii", [(0, 1046), (0.3, 1175), (1, 659)], 1.5, 0.8, 0.3), 1.1), (0.9, koernig(0.4, 70, lambda u: tupf(zf(1500, 5000), 0.003) * zf(0.1, 0.5), lambda u: 1 - u, 1.0), 0.7)), 0.25, 1.8)
    @klang("ur_schlottert", 1, -17, 0.0)
    def _(i):
        s = 1.6; n = int(s * SR); zahn = [(0.07 * k + zf(0, 0.008), seite(holz(zf(1500, 1900), 0.04), zf(-0.3, 0.3)), zf(0.4, 0.9)) for k in range(22)]
        return schlauch(mische((0, mund("u" * 14, [(0, 494), (0.5, 554), (1, 466)], 1.45, 14 * 0.11 / s, 0.2, 0.05)[:n] * (0.5 + 0.5 * np.sign(ton(np.full(n, 14.3)))), 0.6), *zahn), 0.25, 1.6)
    @klang("ur_seufzt", 1, -16, 0.0)
    def _(i): return raum2(mische((0, mund("haaaə", [(0, 392), (0.2, 494), (1, 247)], 1.3, 0.38, 0.35), 0.8)), 1.2, 0.16, 5000)
    @klang("ur_quiek", 4, -18, 0.03)
    def _(i): w, p = [("mui", [(0, 659), (1, 1046)]), ("iu", [(0, 988), (1, 698)]), ("wIwI", [(0, 740), (0.4, 988), (0.6, 784), (1, 1108)]), ("mhm", [(0, 587), (0.5, 523), (1, 784)])][i]; return schlauch(mund(w, p, 1.5, 0.85), 0.22, 1.6)
    @klang("ur_rollt", 1, -18, 0, True)
    def _(i):
        s = 3.2; dreh = 0.5 + 0.5 * kreis_welle(s, 4); y = kreis_rausch(s, lambda f: glocke(f, 140, 0.6) + 0.45 * glocke(f, 420, 0.6) + 0.10 * glocke(f, 1500, 0.8)) * (0.35 + 0.65 * dreh ** 2)
        for k in range(4): n = int(0.4 * SR); kreis_dazu(y, k * 0.8 + 0.1, ton(np.linspace(110, 52, n)) * huelle(n, 0.01, 0.12), 1.4)
        return y
    @klang("ur_stemmt", 1, -20, 0, True)
    def _(i):
        s = 2.4; y = np.zeros(int(s * SR))
        for k in range(8): n = int(0.24 * SR); kreis_dazu(y, k * 0.3 + zf(0, 0.03), wandernd(rausch(0.24), bogen(n, [(0, 900), (1, 2100)]), 3) * bogen(n, [(0, 0), (0.4, 1), (1, 0)]), 0.8)
        for k in range(2): x = tief(kehle([(0, 98), (0.6, 117), (1, 104)], 0.9, M_LAUT, rauh=0.4), 2500); kreis_dazu(y, k * 1.2 + 0.1, x, 0.5)
        return y

    # ---------- Junge ----------
    @klang("junges", 6, -19, 0.04)
    def _(i): w, p = [("pi".replace("p", "P"), [(0, 1046), (1, 1318)]), ("miu", [(0, 880), (0.4, 1175), (1, 784)]), ("wiwi", [(0, 988), (0.5, 1318), (1, 1175)]), ("nIp".replace("p", "P"), [(0, 1175), (1, 1568)]), ("mumi", [(0, 784), (1, 1046)]), ("juhi", [(0, 880), (0.6, 1318), (1, 1568)])][i]; return schlauch(mund(w, p, 1.85, 1.0), 0.22, 1.5)
    @klang("junges_plopp", 1, -15, 0.05)
    def _(i): return schlauch(mische((0, blase(587, 0.18, 0.010, 0.4, 0.3, 0.08, 1.2, 0.5, 0.7), 1.0), (0.06, mund("i", [(0, 1046), (1, 1400)], 1.9, 1.4), 0.4)), 0.22, 1.5)
    @klang("junges_kuschelt", 1, -20, 0.03)
    def _(i): s = 0.6; n = int(s * SR); return schlauch(mische((0, tief(hoch(rausch(s), 700), 3500) * bogen(n, [(0, 0), (0.2, 1), (0.5, 0.3), (0.7, 0.8), (1, 0)]), 0.4), (0.1, mund("mmmi", [(0, 784), (0.6, 880), (1, 1046)], 1.8, 0.55), 0.8)), 0.22, 1.5)

    # ---------- Wirbelglas ----------
    @klang("glas_klappert", 1, -23, 0, True)
    def _(i):
        s = 1.92; y = np.zeros(int(s * SR))
        for k, g in enumerate((1, .4, .7, .4, 1, .4, .7, .6)): kreis_dazu(y, k * s / 8, moden(0.2, [(1568, 1, 0.04), (3920, 0.7, 0.02), (6100, 0.4, 0.01)], 0.0002), g); kreis_dazu(y, k * s / 8 + 0.035, moden(0.1, [(2093, 1, 0.015), (4500, 0.5, 0.008)], 0.0002), g * 0.4)
        return y
    @klang("glas_bricht", 1, -10, 0.0)
    def _(i):
        scherbe = lambda u: moden(0.25, [((g := zf(1800, 7000)), 1, zf(0.015, 0.06)), (g * 1.5, 0.5, 0.02)], 0.0002) * zf(0.1, 0.7)
        return raum2(dicht(mische((0, weit(lambda: hoch(rausch(0.1), 1500) * huelle(int(0.1 * SR), 0.0002, 0.014)), 1.2), (0, ton(np.linspace(420, 110, 5000)) * huelle(5000, 0.0008, 0.035), 1.0), (0, koernig(1.1, 110, scherbe, lambda u: (1 - u) ** 1.7, 1.0), 1.0), (0.02, harfe(784, 1.4, 0.001), 0.3)), 1.5), 1.2, 0.15, 6000)
    @klang("wirbel", 1, -20, 0, True)
    def _(i):
        # Heulen, das sich zur Mühlenmelodie sortiert: erst Wind, darin pfeifen vier Takte Melodie
        s = 32 * 0.30; n = int(round(s * SR)); halb = np.repeat([LIED[k] for k in range(32)], int(np.ceil(n / 32)))[:n].astype(float); w = int(0.06 * SR); halb = np.convolve(np.pad(halb, (w // 2, w - w // 2 - 1), "wrap"), np.ones(w) / w, "valid"); f = hz(halb)
        heul = kreis_rausch(s, lambda q: glocke(q, 500, 0.8) + 0.4 * glocke(q, 1500, 0.6)) * (0.7 + 0.3 * kreis_welle(s, 5, zf(0, 6)))
        return heul * 0.55 + wandernd(rng.standard_normal(n), f, 40) * 3.2 + wandernd(rng.standard_normal(n), f / 2, 30) * 1.6
    @klang("wirbel_verbeugt", 1, -15, 0.0)
    def _(i): s = 1.8; n = int(s * SR); f = bogen(n, [(0, 1568), (0.3, 1046), (0.6, 784), (1, 262)]); return raum2(seite((wandernd(rausch(s), f, 30) * 2.6 + 0.35 * ton(f) + 0.6 * wandernd(rausch(s), f * 1.5, 2)) * bogen(n, [(0, 0), (0.08, 1), (0.7, 0.6), (1, 0)]), 0.8 * np.cos(np.linspace(0, 16, n))), 1.2, 0.18, 5000)
    @klang("fell_loest", 5, -16, 0.04)
    def _(i):
        # Klettverschluss aus Samt: ratscht weich, am Ende löst es sich mit einem Seufzer
        s = 0.42; ratsch = koernig(s, 190, lambda u: band(rausch(0.012), 900, 4500) * huelle(int(0.012 * SR), 0.0004, 0.0025) * zf(0.2, 1), lambda u: 0.4 + 0.6 * u, 0.7); n = int(0.3 * SR)
        return raum2(mische((0, ratsch, 1.0), (s, blase([262, 294, 330, 247, 311][i], 0.2, 0.014, 0.5, 0, 0.1, 0.6, 0.9, 0.7), 0.8), (s, tief(hoch(rausch(0.3), 400), 2600) * bogen(n, [(0, 0), (0.2, 1), (1, 0)]), 0.35)), 0.6, 0.10, 4600)

    # ---------- Hochzeit ----------
    def hglocke(f, s=3.0): return moden(s, [(f, 1, s * .22), (f * 1.003, .6, s * .21), (f * 0.5, .45, s * .28), (f * 1.19, .35, s * .14), (f * 2, .5, s * .12), (f * 2.74, .35, s * .07), (f * 5.2, .2, s * .025)], 0.0004)
    for k in range(5):
        @klang("glocke_%d" % k, 1, -14, 0.0)
        def _(i, k=k): f = SCHLOT[k] * 4; return raum2(mische((0, hglocke(f, 2.4), 1.0), (0, knack(2500, 8000, 0.003), 0.3)), 1.6, 0.16, 6500)
    @klang("reis", 1, -20, 0, True)
    def _(i):
        s = 3.0; y = np.zeros(int(s * SR))
        for _ in range(520): kreis_dazu(y, zf(0, s), moden(0.05, [(zf(1500, 5200), 1, zf(0.002, 0.007)), (zf(900, 1400), 0.3, 0.004)], 0.0002), zf(0.05, 1) ** 1.8)
        for _ in range(40): kreis_dazu(y, zf(0, s), moden(0.25, [(penta(int(zf(6, 12))), 1, 0.04)], 0.0003), zf(0.1, 0.4)) # das Blech antwortet
        return y
    @klang("luft_an", 1, -12, 0.0)
    def _(i): s = 1.6; n = int(s * SR); u = np.linspace(0, 1, n); return raum2(weit(lambda: (wandernd(rausch(s), 500 + 1700 * u ** 1.3, 1.4) + 0.4 * wandernd(rausch(s), 2200 + 3000 * u, 2)) * bogen(n, [(0, 0), (0.5, 0.7), (0.95, 1), (1, 0)])), 0.8, 0.10, 5000)
    @klang("luft_zug", 1, -10, 0.0, duckt=0.3)
    def _(i):
        s = 3.2; n = int(s * SR); f = bogen(n, [(0, 330), (0.4, 1900), (0.9, 2600), (1, 600)]); h = bogen(n, [(0, 0), (0.12, 0.8), (0.85, 1), (1, 0)])
        fliegt = koernig(3.0, 42, lambda u: blase(penta(int(1 + 12 * u)) * 0.75, 0.10, 0.008, 0.5, 0.3, 0.05) * zf(0.3, 0.9), lambda u: 0.3 + 0.7 * u, 1.0)
        return raum2(mische((0, weit(lambda: (wandernd(rausch(s), f, 1.2) + 0.4 * wandernd(rausch(s), np.clip(f * 2.4, 0, 6800), 2)) * h), 1.3), (0, saettigen(ton(bogen(n, [(0, 41), (0.8, 98), (1, 49)])) * h, 2), 0.7), (0, fliegt, 0.6), (3.15, blase(131, 0.5, 0.03, 0.35, 0, 0.22, 1.0, 1.0, 1.0), 1.4)), 1.2, 0.13, 4600)
    @klang("luft_aus", 1, -13, 0.0)
    def _(i): return raum2(mische(*[(zf(0, 0.12), seite(mund("haaə", [(0, zf(150, 420)), (1, zf(90, 260))], zf(1.0, 1.6), 0.32, 0.9), p), 0.5) for p in (-0.9, -0.4, 0.1, 0.5, 0.9)], (0, weit(lambda: wandernd(rausch(1.6), np.linspace(1600, 500, int(1.6 * SR)), 1.2)) * bogen(int(1.6 * SR), [(0, 0), (0.12, 1), (1, 0)])[:, None], 0.6)), 1.0, 0.12, 4600)
    @klang("volle_ladung", 1, -6.5, 0.0, duckt=0.3)
    def _(i): return raum2(mische((0, dicht(mische((0, knall(46, 1.6, 2.6, 1.0), 1.0), (0, blase(196, 0.4, 0.02, 0.35, 0, 0.2, 1.0, 0.6, 1.0), 0.8), (0, weit(lambda: band(rausch(0.3), 900, 6500) * huelle(int(0.3 * SR), 0.0005, 0.03)), 0.9)), 2.2), 1.5), (0.45, hglocke(261.63, 5.0), 0.6), (0.45, hglocke(523.25, 4.0), 0.35)), 3.0, 0.2, 5000)

    # ---------- Der Ring ----------
    @klang("ring_glueht", 1, -34, 0, True)
    def _(i): s = 8.0; return sum(a * kreis_welle(s, int(round(f * s)), p) * (0.75 + 0.25 * kreis_welle(s, z, p)) for f, a, p, z in ((523.25, 1, 0, 1), (524.25, .8, 1, 2), (1046.5, .35, 2, 3), (1568, .18, 3, 2), (261.625, .4, 1, 1))) + kreis_rausch(s, lambda q: glocke(q, 1046.5, 0.015)) * 0.12
    @klang("ring_rollt", 1, -16, 0, True)
    def _(i):
        s = 3.0; n = int(s * SR); y = kreis_rausch(s, lambda f: glocke(f, 120, 0.7) + 0.4 * glocke(f, 420, 0.6)) * (0.65 + 0.35 * kreis_welle(s, 3)) * 0.8
        return y + sum(a * kreis_welle(s, int(f * s), a) * (0.6 + 0.4 * kreis_welle(s, z)) for f, a, z in ((131, .5, 3), (392, .30, 5), (523.334, .28, 4), (1046.667, .12, 7))) + kreis_rausch(s, lambda f: glocke(f, 3100, 0.3)) * 0.04
    @klang("ring_pling", 1, -9, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        # Der wichtigste Klang des ganzen Riesen. Gold auf dem Finger: ein einziger Ton, klar und warm, darunter öffnet sich ein tiefes C, darüber eine Quinte, sonst nichts
        n = int(5.0 * SR); gold = moden(5.0, [(1046.5, 1, 1.35), (1048.1, .55, 1.25), (2093, .30, .75), (3139.5, .14, .4), (2875, .16, .16), (5650, .09, .06), (9200, .04, .02)], 0.0005)
        warm = [(0.0, seite(moden(5.0, [(f, 1, 1.5), (f * 1.0015, .5, 1.4)], 0.02), p), g) for f, p, g in ((523.25, 0, .34), (261.63, 0, .30), (783.99, .5, .13), (392, -.5, .13))]
        return raum2(mische((0, gold, 1.0), (0, tupf(4186, 0.003), 0.25), *warm, (0, ton(np.full(n, 130.81)) * bogen(n, [(0, 0), (0.05, 1), (0.4, 0.4), (1, 0)]), 0.16)), 4.0, 0.30, 7000)

    # ---------- Die Fahrt ----------
    for nr, (spielen, pegel) in enumerate(FAHRT):
        @klang("fahrt_%d" % (nr + 1), 1, pegel, 0.0, schleife=True, bus="Hand", gruppe="fahrt", duckt=0.0)
        def _(i, spielen=spielen): return spielen()

    # ---------- Bruno wacht auf ----------
    @klang("bruno_was", 1, -5.5, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        a = bruno_sagt("was", [(0, 123), (0.5, 220), (1, 262)], 0.55, {1: 1.3, 2: 1.2}); b = bruno_sagt("Soon-soo-SPEEt".replace("t", "T"), [(0, 147), (0.3, 165), (0.6, 208), (0.85, 277), (1, 311)], 0.66, {1: .7, 2: .7, 6: .7, 7: .7})
        return raum2(mische((0, dicht(a, 1.5), 1.0), (0.95, dicht(b, 1.5), 1.05), (0, ton(np.linspace(90, 45, 20000)) * huelle(20000, 0.01, 0.15), 0.5)), 2.4, 0.2, 4600)
    @klang("bruno_ja", 1, -6, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        # Ein Wort, das einen einen halben Meter hochhebt
        x = bruno_sagt("jaaaaa", [(0, 110), (0.25, 131), (0.6, 123), (1, 87)], 0.42); n = int(1.6 * SR)
        return raum2(mische((0, x, 1.0), (0.05, seite(ton(bogen(n, [(0, 49), (0.3, 65.4), (1, 49)]))) * bogen(n, [(0, 0), (0.2, 1), (1, 0)])[:, None], 0.25)), 2.6, 0.2, 4200)
    @klang("bruno_danke", 1, -9, 0.0, bus="Nieser", duckt=0.1)
    def _(i): return raum2(mische((0, bruno_sagt("daNkə-iia-da-dRIIn", [(0, 98), (0.12, 117), (0.3, 92), (0.42, 110), (0.6, 104), (0.75, 123), (1, 73)], 0.60, {1: 1.4, 6: .8, 7: .8, 14: .9, 15: .9, 16: 1.5}, 0.2), 1.0)), 1.8, 0.18, 3800)

    @klang("bruno_ring", 1, -12, 0.0, bus="Nieser", duckt=0.0)
    def _(i): # nach dem vierten Nieser, halb im Schlaf: zwei Worte, dann tappt eine riesige Hand über den Nachttisch, ein Glas klirrt, sie findet nichts
        hand = lambda f, g: mische((0, ton(f * (1 + .8 * np.exp(-np.arange(int(.3 * SR)) / SR / .02))) * huelle(int(.3 * SR), .003, .07), 1.0), (0, moden(.4, [(f * 3.2, 1, .05), (f * 5.1, .5, .03)], .001), .35), (0, weit(lambda: band(rausch(.14), 300, 1800) * huelle(int(.14 * SR), .004, .03)), .5 * g))
        wort = bruno_sagt("mm-dea-RIIIN", [(0, 82), (.2, 92), (.45, 87), (.7, 110), (1, 65)], .40, {0: 1.6, 7: 1.3}, .28)
        return raum2(mische((0, tief(wort, 2600), 1.0), (3.1, hand(98, 1), .55), (3.75, hand(87, 1), .6), (4.3, hand(110, 1), .5), (4.36, moden(1.2, [(1568, 1, .28), (1573, .6, .25), (4100, .3, .08)], .0006), .10), (5.2, hand(82, 1.4), .6), (6.1, bruno_sagt("hhaa", [(0, 98), (.3, 92), (1, 62)], .40, None, .6), .55)), 1.8, .18, 3400)

    @klang("hemd_faellt", 1, -12, 0.0)
    def _(i):
        s = 2.2; n = int(s * SR); schlaege = [(0.28 * k + zf(0, 0.05), seite(tief(hoch(rausch(0.3), 180), 2200) * huelle(int(0.3 * SR), 0.01, 0.05), 0.7 * (-1) ** k), 0.9 - 0.08 * k) for k in range(7)]
        return raum2(mische((0, weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 2600), (1, 600)]), 1.2) + 0.4 * wandernd(rausch(s), bogen(n, [(0, 5000), (1, 2000)]), 1.5)) * bogen(n, [(0, 0), (0.15, 1), (0.8, 0.6), (1, 0)])), 0.7), *schlaege, (2.0, ton(np.linspace(130, 48, 14000)) * huelle(14000, 0.006, 0.12), 1.2)), 1.2, 0.13, 3800)
    for k in range(4):
        @klang("hemd_knopf_%d" % k, 1, -11, 0.0)
        def _(i, k=k): n = int(0.8 * SR); f = [98, 87.3, 73.4, 65.4][k]; return raum2(mische((0, saettigen(ton(f * (1 + 1.4 * np.exp(-np.arange(n) / SR / 0.02))) * huelle(n, 0.002, 0.2), 2), 1.2), (0, resonanz(rausch(0.8), 420, 2) * huelle(n, 0.001, 0.05), 1.7), (0, holz(620, 0.1), 1.3), (0, holz(392, 0.12), 1.2), (0.03, tief(rausch(0.3), 1800) * bogen(int(0.3 * SR), [(0, 0), (0.2, 1), (1, 0)]), 0.3)), 1.4, 0.18, 3200)
    @klang("gaeste", 1, -28, 0, True)
    def _(i):
        s = 8.0; y = np.zeros(int(s * SR)); vok = "aeiouəIY"
        for k in range(46):
            w = "".join(vok[int(zf(0, 8))] + "mnlwbg"[int(zf(0, 6))] for _ in range(int(zf(3, 7)))); g = zf(95, 250); x = mund(w, [(0, g), (0.4, g * zf(1.0, 1.25)), (1, g * zf(0.75, 0.95))], 0.95 if g < 165 else 1.15, zf(0.8, 1.1)); kreis_dazu(y, zf(0, s), tief(x, zf(900, 2200)), zf(0.2, 0.8))
        for _ in range(9): kreis_dazu(y, zf(0, s), moden(0.7, [(zf(1800, 2700), 1, 0.12), (zf(4200, 5600), 0.5, 0.05)], 0.0003), zf(0.03, 0.09)) # Gläser
        return y
    @klang("marsch_ende", 1, -9, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        # Die letzten zwei Töne, auf die man seit Schicht 9 wartet: H, C. Volle Orgel, dann läuten alle fünf Glocken durcheinander
        def griff(noten, d, hell=1.0): n = int(d * SR); return sum(orgel(f, n, hell) for f in noten) * bogen(n, [(0, 0), (0.03, 1), (0.88, 1), (1, 0)])[:, None]
        t = [(0, griff([98, 196, 246.94, 293.66, 493.88], 0.98), 0.8), (0.98, griff([65.4, 130.81, 196, 261.63, 329.63, 523.25], 3.4), 0.9)]
        for k in range(26): t.append((1.0 + 0.15 * k + zf(0, 0.05), seite(hglocke(SCHLOT[(k * 3 + 1) % 5] * 4, 2.2), 0.8 * np.sin(k * 2.4)), 0.55 * (1 - k / 34)))
        return raum2(mische(*t), 3.5, 0.28, 5600)

    # ---------- Rocko klopft an ----------
    @klang("rocko_gitarre", 1, -8, 0.0, duckt=0.0)
    def _(i):
        # Viel zu laut, durch Hemdstoff: drei Akkorde und ein Quietschen
        def akk(f, d):
            n = int(d * SR); x = sum(saite(f * r, d, 0.8, 0.9985) for r in (1, 1.5, 2.0, 3.0))[:n]; x = saettigen(hoch(x, 90) / np.max(np.abs(x)) * 9, 3); return tief(x, 3600) * bogen(n, [(0, 0), (0.005, 1), (0.93, 0.9), (1, 0)])
        n = int(1.3 * SR); biegt = saettigen(ton(bogen(n, [(0, 659), (0.25, 784), (0.8, 784), (1, 880)]) * (1 + 0.012 * ton(np.full(n, 6.5)))) * 3, 3) * bogen(n, [(0, 0), (0.03, 1), (0.8, 0.8), (1, 0)])
        riff = mische((0, akk(98, 0.42), 1), (0.45, akk(98, 0.2), 0.8), (0.68, akk(116.5, 0.42), 1), (1.13, akk(130.8, 1.5), 1.05), (1.5, tief(biegt, 4200), 0.35))
        stoff = tief(riff, 1500) * 0.9 + riff * 0.28
        return raum2(stoff, 1.4, 0.16, 3000)
    @klang("rocko_bass", 1, -15, 0, True)
    def _(i):
        s = 4 * 0.5; y = np.zeros(int(s * SR)) # 120 Schläge je Minute, wird zur Musik von Schicht 11
        for k in range(4):
            n = int(0.42 * SR); f = [65.4, 65.4, 77.8, 87.3][k]; kreis_dazu(y, k * 0.5, saettigen(ton(f * (1 + 1.8 * np.exp(-np.arange(n) / SR / 0.016))) * huelle(n, 0.0015, 0.16), 2.4), 1.0)
            kreis_dazu(y, k * 0.5, resonanz(rausch(0.2), 260, 2.5) * huelle(int(0.2 * SR), 0.0008, 0.03), 0.8); kreis_dazu(y, k * 0.5 + 0.25, tief(saettigen(saite(f * 2, 0.22, 0.4, 0.99) * 4, 2), 900) * huelle(int(0.22 * SR), 0.002, 0.12), 0.35)
        return y
