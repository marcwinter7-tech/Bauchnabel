"""Musik beim Riesen aller Riesen (Schicht 17 bis 21) und das Orchester für den Schluss. Alles in C-Dur und auf derselben Mühlenmelodie, damit am Ende jede Schicht zu jeder passt.
Aufruf: python3 werkzeuge/klang/orchester.py [17 ... 21 schluss]"""
import sys
from riese3 import *
import musik as m1
from piercing import metall

LIED_N = [(k * .5, next((j for j in range(1, 9) if k + j >= 64 or LIED[k + j] is not None), 1) * .5, h) for k, h in enumerate(LIED) if h is not None] # (Schlag, Länge, Halbton), 32 Schläge
midi = lambda m: m - 72                                                                                                                        # Notennummer -> Halbtöne über C5

# ---------- Instrumente ----------
def klavier(f, d, laut=.5, alt=1.0):
    """Altes Klavier: Jede Taste ist auf ihre eigene Art ein wenig verstimmt, der Filz ist hart geworden."""
    s = d + .35; t = zeit(s); y = np.zeros(len(t)); cent = alt * (((int(f * 7.3) * 37) % 100) / 100 - .5) * 9
    for v, g in ((2 ** (cent / 1200), 1), (2 ** ((cent + 3.2 * alt) / 1200), .7)):
        for k in range(1, 15):
            fk = k * f * v * np.sqrt(1 + .0004 * k * k)
            if fk > 9000: break
            tau = 2.4 * (261 / f) ** .55 / (1 + .32 * k); y += g * np.abs(np.sin(np.pi * k / 7.4)) * np.exp(-k * (.62 - .42 * laut)) * np.sin(2 * np.pi * fk * t + k) * (.72 * np.exp(-t / tau) + .28 * np.exp(-t / (tau * 3.2)))
    n = len(t); y = y * np.minimum(1, t / .002) * np.where(t < d, 1, np.exp(-(t - d) / .07)); return y + np.pad(moden(.12, [(92, .7, .03), (310, .4, .012), (1150, .25, .005)], .0005), (0, n - int(.12 * SR))) * .30 * laut
def streicher(f, d, an=.35, ab=.35, zahl=5, hell=1.0):
    """Viele Bögen, jeder ein wenig anders, von links nach rechts verteilt."""
    n = int(d * SR); a = min(.45, an / d); e = min(.45, ab / d); return sum(seite(gestrichen(f * 2 ** (zf(-7, 7) / 1200), d + .001, hell)[:n], -.8 + 1.6 * k / max(1, zahl - 1)) for k in range(zahl)) / zahl ** .5 * bogen(n, [(0, 0), (a, 1), (1 - e, .85), (1, 0)])[:, None]
def querfloete(f, d, hauch=.5):
    n = int(d * SR); t = np.arange(n) / SR; v = f * (1 + .006 * np.sin(2 * np.pi * 5.0 * t) * np.clip(t * 2 - .5, 0, 1) - .015 * np.exp(-t / .03)); return (ton(v) + .30 * ton(2 * v) + .10 * ton(3 * v) + hauch * (.5 * wandernd(rausch(d)[:n], v, 10) + .06 * band(rausch(d)[:n], 1500, 6000))) * bogen(n, [(0, 0), (min(.3, .09 / d), 1), (.8, .85), (1, 0)])
def horn(f, d): n = int(d * SR); return tief(blech(f, d), 1100) * bogen(n, [(0, 0), (min(.3, .12 / d), 1), (.8, .9), (1, 0)])
def pfeife(f, d):
    """Drehorgel: hölzerne Pfeife mit einem kleinen Spucken am Anfang."""
    n = int(d * SR); return (ton(np.full(n, f)) + .32 * ton(np.full(n, 2.003 * f)) + .22 * ton(np.full(n, 3 * f)) + .08 * ton(np.full(n, 5 * f)) + .35 * wandernd(rausch(d + .01)[:n], np.full(n, min(6000, 2 * f)), 9)) * bogen(n, [(0, 0), (min(.25, .018 / d), 1), (max(.5, 1 - .04 / d), .95), (1, 0)]) + band(rausch(d + .01)[:n], f * 2, min(9000, f * 7)) * huelle(n, .001, .012) * .5
def pauke_(f, laut=1.0): n = int(1.6 * SR); return (ton(f * (1 + .12 * np.exp(-np.arange(n) / SR / .03))) * huelle(n, .002, .5) + .5 * ton(np.full(n, f * 1.504)) * huelle(n, .002, .3) + tief(rausch(1.6), 600) * huelle(n, .001, .02) * .7) * laut
def aah(f, d, zahl=6): n = int(d * SR); return sum(seite(auf(mund("aa", [(0, f * v), (1, f * v)], zf(1.0, 1.25), .22 / d, .16, .014, None, .2), n), zf(-.8, .8)) for v in 2 ** (rng.uniform(-9, 9, zahl) / 1200)) / zahl ** .5 * bogen(n, [(0, 0), (.25, 1), (.75, .9), (1, 0)])[:, None]

def fernes_zimmer(y): # Tür angelehnt, das Klavier steht zwei Räume weiter
    l = len(y); return np.stack([tief(np.concatenate([y[:, c]] * 2), 2100, 1)[l:] for c in (0, 1)], 1)
def rund(y, anteil=.25, nach=2.2, dumpf=4500):
    """Hall, der am Ende der Schleife vorn wieder hineinläuft."""
    l = len(y); x = raum2(np.concatenate([y, y]), nach, anteil, dumpf); return x[l:2 * l]

# ---------- Schicht 17: Brunos Melodie auf dem Klavier im Nebenzimmer. 100 Schläge, zwei je Viertel der Melodie ----------
def s17():
    v = .6; L = 64 * 2 * v; sp = [Spur(0, L) for _ in range(4)]; kern, rest, bass, wiegt = sp; mel = m1.MA + m1.MB
    form = m1.A + m1.B
    for t, takt in enumerate(mel):
        for q, (a, d, m) in enumerate(takt): (kern if q == 0 else rest).dazu((t * 4 + a) * 2 * v + .012 * np.sin(3 * t + q), klavier(hz(midi(m)), d * 2 * v * 1.02, .42 + .10 * (q == 0)), 1.0 if q == 0 else .85, .12)
        teile = form[t].split("/") if "/" in form[t] else [form[t]]
        for h, name in enumerate(teile):
            b, noten = m1.AKK[name]; w = (t * 4 + h * 2) * 2 * v; lang = 8 / len(teile); bass.dazu(w, klavier(hz(midi(b)), lang * v * .98, .35), 1.0, -.2); bass.dazu(w + lang / 2 * v, klavier(hz(midi(b) + 7), lang / 2 * v * .95, .25), .55, -.2)
            for k in range(int(lang)):
                if k: wiegt.dazu(w + k * v + .006 * np.sin(5 * k + t), klavier(hz(midi(noten[[0, 2, 1, 3, 2, 1, 3, 2][k % 8]]) - (12 if noten[0] > 57 else 0)), v * 1.6, .2 + .06 * (k % 2 == 0)), .5, -.05)
    return {n: (fernes_zimmer(rund(q.y, .42, 1.8, 2600)), p) for n, q, p in zip(("kern", "melodie", "bass", "wiegt"), sp, (-26, -26, -29, -32))}

# ---------- Schicht 18: Drehorgelwalzer, 168 Schläge, 32 Takte ----------
W_MEL = [(0, 7, 4), (7, 9, 7), (4, 2, 0), (2, None, None), (0, 4, 7), (12, None, 11), (9, 7, 5), (7, None, None), (5, 9, 12), (9, 7, 4), (7, 2, 4), (5, None, 2), (0, 4, 2), (5, 2, -1), (0, None, None), (0, None, None),
         (9, 12, 9), (7, 5, 9), (7, 5, 4), (7, None, None), (12, 7, 4), (7, 4, 2), (2, 5, 9), (5, None, None), (7, 9, 11), (7, 12, None), (9, 12, 9), (16, 12, 7), (11, 9, 7), (5, 2, -1), (0, 4, 7), (12, None, None)]
W_HAR = "C C C G C G F G F C G G C G C C F F C C C G F F G C F C G G C C".split()
W_AK = {"C": (-24, -29, (0, 4, 7)), "G": (-29, -22, (-1, 2, 5)), "F": (-31, -24, (0, 5, 9))}
def walzer(spiel, takte=range(32)):
    for t in takte:
        k = 0
        while k < 3:
            if W_MEL[t][k] is None: k += 1; continue
            l = 1
            while k + l < 3 and W_MEL[t][k + l] is None: l += 1
            spiel(t * 3 + k, l, W_MEL[t][k], t); k += l
def s18():
    v = 60 / 168; L = 96 * v; sp = [Spur(0, L) for _ in range(6)]; mel, bass, pah, zwei_, tril, trom = sp; hang = Spur(0, L)
    walzer(lambda a, l, h, t: (mel.dazu(a * v, pfeife(hz(h), l * v * .92), 1.0, .15), mel.dazu(a * v, pfeife(hz(h + 12), l * v * .92), .30, .3)))
    walzer(lambda a, l, h, t: zwei_.dazu(a * v, pfeife(hz(max([q for o in (-12, 0) for q in [z + o for z in W_AK[W_HAR[t]][2]] if q < h - 1] or [h - 12])), l * v * .9), 1.0, -.35))
    for t in range(32):
        tief1, tief2, ak = W_AK[W_HAR[t]]; bass.dazu(t * 3 * v, pfeife(hz(tief1 if t % 2 == 0 else tief2), v * .95) + .3 * tuba(hz(tief1 if t % 2 == 0 else tief2), v * .95)[:int(v * .95 * SR)], 1.0, -.1)
        for b in (1, 2):
            for j, h in enumerate(ak): pah.dazu((t * 3 + b) * v, pfeife(hz(h - 12), v * .42), .8, -.5 + .5 * j)
            trom.dazu((t * 3 + b) * v, trommel("snare"), .22, .3)
        trom.dazu(t * 3 * v, trommel("kick"), .7)
        if t % 4 == 0: trom.dazu(t * 3 * v, moden(1.2, [(2093, 1, .3), (5100, .4, .08)], .0006), .5, .6)
        if t % 4 == 3 or t in (13, 29): # wo die Melodie steht, zwitschert die kleine Pfeife
            for j, h in enumerate([ak[2] + 12, ak[1] + 12, ak[2] + 12, ak[1] + 12, ak[2] + 12, ak[0] + 24]): tril.dazu((t * 3 + j / 2) * v, pfeife(hz(h + (12 if h < 12 else 0)), v * .42), .8, .5)
        elif t % 2 == 0: tril.dazu((t * 3 + 2) * v, pfeife(hz(ak[2] + 12), v * .4), .5, .5); tril.dazu((t * 3 + 2.5) * v, pfeife(hz(ak[2] + 14 if W_HAR[t] != "G" else ak[2] + 12), v * .3), .4, .5)
    walzer(lambda a, l, h, t: hang.dazu(a * v, walze(hz(h + 12), 1.8), .9, .3 * np.sin(a)))
    for t in range(32): [hang.dazu((t * 3 + j) * v, walze(hz(W_AK[W_HAR[t]][2][j]), 1.3), .30, -.4 + .4 * j) for j in range(3)]
    kurbel = np.arange(int(round(L * SR))) + 26 * np.sin(2 * np.pi * np.arange(int(round(L * SR))) / SR / (3 * v)) # beim Kurbeln wird sie in jedem Takt einmal schneller und wieder langsamer
    dreh = lambda y: np.stack([np.interp(kurbel % len(y), np.arange(len(y) + 1), np.r_[y[:, c], y[0, c]]) for c in (0, 1)], 1)
    return {**{n: (dreh(rund(q.y, .10, .9, 5000)), p) for n, q, p in zip(("melodie", "bass", "pah", "zweite", "triller", "trommel"), sp, (-23, -26, -29, -27.5, -31, -31))}, "suedhang": (rund(hang.y, .35, 2.4, 5000), -28)}

# ---------- Schicht 19: weite Streicher, die Mühlenmelodie als einzelne Flöte. 60 Schläge, 16 Takte ----------
WEIT = [(-24, (-5, 0, 4, 7)), (-24, (-3, 0, 5, 9)), (-29, (-5, 2, 7, 11)), (-24, (-5, 0, 4, 7)), (-27, (-3, 0, 4, 9)), (-31, (-3, 0, 5, 9)), (-29, (-7, 2, 5, 11)), (-24, (-5, 0, 4, 7))]
def flug(teil): return [(a, l, h) for a, l, h in LIED_N if teil * 16 <= a < teil * 16 + 16]
def s19():
    L = 64.0; tepp, floe, hoch_, glanz_ = (Spur(0, L) for _ in range(4)); har = [WEIT[i] for i in (5, 0, 6, 0, 4, 5, 6, 0, 0, 5, 6, 0, 4, 5, 6, 7)]
    har[0:4] = [(-31, (-3, 0, 5, 9)), (-24, (-5, 0, 4, 7)), (-22, (-3, 2, 5, 9)), (-24, (-5, 0, 4, 7))]                                # wie die Antwort des Mühlenlieds: F, C, Dm und G, C
    har[8:12] = [(-24, (-5, 0, 4, 7)), (-24, (-5, 0, 4, 7)), (-31, (-3, 0, 5, 9)), (-29, (-5, 2, 5, 11))]
    for t, (b, ak) in enumerate(har):
        tepp.dazu(t * 4, streicher(hz(b), 5.2, .9, 1.3, 4, .7), .55, 0); tepp.dazu(t * 4, streicher(hz(b + 12), 5.2, .9, 1.3, 3, .7), .30, 0)
        for j, h in enumerate(ak): tepp.dazu(t * 4 + .05 * j, streicher(hz(h - 12), 5.2, 1.1, 1.3, 4, .85), .34, 0)
        for j, q in enumerate((0, 1, 2, 3, 2, 1)): glanz_.dazu(t * 4 + j * .5 + (.5 if t % 2 else 0), walze(hz(ak[q] + 12), 2.4), .30 if j else .4, .7 * np.sin(j + t))
        glanz_.dazu(t * 4 + 3, harfe(hz(ak[3] + 12), 3.0, .4), .25, 0)
    for wo, teil, okt in ((0, 1, 0), (32, 0, 0), (48, 1, 0)):                                                                              # Antwort, Weite, Frage, Antwort
        for a, l, h in flug(teil): floe.dazu(wo + a - teil * 16, querfloete(hz(h + okt), min(l + .06, 3.5)), 1.0, .1)
    for a, l, h in ((16, 4, 16), (20, 4, 12), (24, 2, 14), (26, 2, 17), (28, 4, 16), (32, 8, 12), (40, 4, 9), (44, 4, 11), (48, 4, 12), (52, 4, 16), (56, 4, 14), (60, 4, 12)): hoch_.dazu(a, streicher(hz(h), l + .8, .8, .9, 6), .5, 0) # hoch oben ein zweiter Bogen
    return {"streicher": (rund(tepp.y, .3, 3.0), -21.5), "floete": (rund(floe.y, .4, 3.0, 5200), -24.5), "hoch": (rund(hoch_.y, .4, 3.4), -27.5), "glanz": (rund(glanz_.y, .35, 3.0), -30.5)}
def erstes_fliegen():
    """20 Sekunden: Wind hält den Atem an. Ein Ton. Und bei 4,0 s alles. Danach geht musik_19 bei 20,0 s nahtlos mit der Antwort weiter."""
    t = [(0, querfloete(hz(7), 4.4, .8) * bogen(int(4.4 * SR), [(0, 0), (.35, .5), (.9, 1), (1, .2)]), .42), (1.6, streicher(hz(19), 2.7, 1.6, .2, 5), .10)]
    for k in range(18): t.append((2.7 + 1.25 * (k / 18) ** .85, seite(walze(hz([0, 2, 4, 7, 9][k % 5] - 12 + 12 * (k // 5)), 2.5), -.8 + 1.6 * k / 18), .07 + .012 * k))
    n = int(1.6 * SR); t.append((2.4, weit(lambda: wandernd(rausch(1.6), bogen(n, [(0, 500), (1, 3800)]), 1.3) * bogen(n, [(0, 0), (.97, 1), (1, 0)])), .22)); har = [(-24, (-5, 0, 4, 7)), (-24, (-5, 0, 4, 7)), (-31, (-3, 0, 5, 9)), (-29, (-5, 2, 5, 11))]
    for q, (b, ak) in enumerate(har):
        a = 4 + 4 * q; laut = [1.0, .9, 1.0, .85][q]; t += [(a, streicher(hz(b), 5.0, .12, 1.0, 5), .60 * laut), (a, streicher(hz(b + 12), 5.0, .12, 1.0, 4), .40 * laut), (a, pauke_(hz(b + (12 if b < -28 else 0))), (.8 if q == 0 else .35)), (a, horn(hz(ak[1] - 12), 4.2), .10 * laut), (a, horn(hz(ak[2] - 12), 4.2), .09 * laut)]
        for j, h in enumerate(ak): t += [(a, streicher(hz(h - 12), 5.0, .15, 1.0, 5), .34 * laut), (a, streicher(hz(h), 5.0, .2, 1.0, 5), .22 * laut), (a, aah(hz(h - 12), 4.8, 5), .16 * laut)]
        for j in range(8): t.append((a + .5 * j, seite(walze(hz(ak[j % 4] + (12 if j < 4 else 24)), 2.2), .7 * np.sin(j * 1.3)), .10 * laut))
    for a, l, h in flug(0): t += [(4 + a, streicher(hz(h), l + .25, .06, .2, 7), .46), (4 + a, streicher(hz(h + 12), l + .25, .06, .2, 6), .26), (4 + a, querfloete(hz(h + 12), l + .05), .16)]
    t.append((4, trommel("becken"), .16)); x = raum2(mische(*t), 3.4, .30, 5200); return x * bogen(len(x), [(0, 1), (16 * SR / len(x), 1), (20 * SR / len(x), .68), (1, .6)])[:, None] # wird zum Schluss leiser, damit musik_19 unbemerkt übernimmt

# ---------- Schicht 20: ein Tieftonteppich, dazu zwölf alte Bekannte. 32 Sekunden, nichts drängt ----------
def s20():
    L = 32.0; aus = {}
    def tepp():
        y = np.zeros((int(L * SR), 2))
        for q, (f, g, p, w) in enumerate(((65.40625, 1, 0, 3), (65.5, .7, 0, 2), (98, .55, -.4, 5), (131, .5, .4, 4), (196, .25, -.7, 7), (261.75, .15, .7, 3), (392, .06, 0, 5))): y += seite((kreis_welle(L, round(f * L), q) + .25 * kreis_welle(L, round(2 * f * L), q)) * (.6 + .4 * kreis_welle(L, w, 2 * q)), p) * g
        return y + np.stack([kreis_rausch(L, lambda f: glocke(f, 180, .7) + .08 * glocke(f, 2200, .8)) * (.6 + .4 * kreis_welle(L, 2, c)) for c in (0, 1)], 1) * .22
    def sp(fn, p=0): s = Spur(p, L); fn(s); return rund(s.y, .5, 4.0, 3600)
    def lied(s, noten, spiel, g=1.0): [s.dazu(a, spiel(h, l), g, .35 * np.sin(a)) for a, l, h in noten]
    halb = [(a * 1.0, l, h) for a, l, h in LIED_N]                                                                                          # Mühlenmelodie, ganz langsam
    stueck = {
        "haar": lambda s: lied(s, [(a * 2, l * 2, midi(m)) for t in range(4) for a, l, m in [(t * 4 + x, y, z) for x, y, z in m1.MA[t]]], lambda h, l: saite(hz(h - 12), 1.6, .35, .994) * huelle(int(1.6 * SR), .002, 1.2, kurve=3), .8),
        "keks": lambda s: lied(s, halb[:24], lambda h, l: mische((0, holz(hz(h) / 2, .2), 1), (0, moden(.2, [(hz(h), .8, .05)], .001), 1), (0, knack(900, 4200, .006), .3)), .9),
        "schlamm": lambda s: lied(s, [(a, l, h) for a, l, h in halb if a % 2 == 0], lambda h, l: blase(hz(h - 12), .5, .04, .45, .1, .28, .1, .8, .4), 1.0),
        "gummi": lambda s: [s.dazu(a, ton(hz(h - 24) * (1 + .3 * np.exp(-np.arange(int(1.2 * SR)) / SR / .02)) * (1 + .015 * ton(np.full(int(1.2 * SR), 9.)))) * huelle(int(1.2 * SR), .002, .5), 1.0) for a, h in ((0, 0), (3, 7), (4, 4), (8, 5), (11, 9), (12, 7), (16, 9), (19, 7), (20, 0), (24, 5), (27, 7), (28, 0))],
        "muenzen": lambda s: [s.dazu(.5 * k + .25, moden(1.2, [(hz(h + 24), 1, .22), (hz(h + 24) * 2.41, .4, .08)], .0006), zf(.3, .9), zf(-.9, .9)) for k, h in enumerate(rng.choice([0, 4, 7, 9, 12, 14], 62)) if k % 4 != 3],
        "laternen": lambda s: [s.dazu(a, volk("la", [[(0, hz(h - 12)), (1, hz(h - 12))], [(0, hz(h - 5 if h in (0, 7) else h - 8)), (1, hz(h - 5 if h in (0, 7) else h - 8))]], 6, 1.0, .03, {1: max(1.5, l * 5)}), .8) for a, l, h in ((0, 2, 0), (2, 2, 7), (4, 3, 9), (8, 2, 5), (10, 2, 4), (12, 3, 2), (16, 2, 9), (18, 2, 12), (20, 3, 7), (24, 2, 5), (26, 1, 7), (27, 1, 2), (28, 3, 0))],
        "glut": lambda s: [s.dazu(4 * t + 2 * b, tuba(hz([-24, -24, -31, -29, -31, -24, -22, -29][t] + 7 * b * (t in (0, 1, 5))), 1.7), .9) for t in range(8) for b in (0, 1)],
        "salz": lambda s: lied(s, [(a, l, h) for a, l, h in halb if a % 1 == 0], lambda h, l: harfe(hz(h + 12), 4.0, .03), .8),
        "watte": lambda s: [s.dazu(4 * t, summen(hz(h - 12), 3.9, 1.1, .8, .8), .9, p) for t in range(8) for h, p in zip(((0, 7), (4, 7), (5, 9), (2, 7), (5, 9), (4, 7), (2, 5), (-1, 7))[t], (-.4, .4))],
        "spray": lambda s: [s.dazu(a * 2, tief(solo(hz(h - 12), l * 1.9), 1500), .8, -.1) for a, l, h in REFRAIN],
        "glitzer": lambda s: lied(s, [(a * 2, l * 2, h) for a, l, h in REFRAIN], lambda h, l: streicher(hz(h + 12), max(.6, l), .15, .3, 5), .8),
        "tapete": lambda s: lied(s, [(t * 4 + a, l, midi(m)) for t in range(8) for a, l, m in m1.MA[t]], lambda h, l: klavier(hz(h), l * 1.05, .3), .9)}
    aus["teppich"] = (tepp(), -29)
    for n, fn in stueck.items(): aus[n] = (sp(fn), -29)
    return aus

# ---------- Schicht 21: einundzwanzig Stimmen, eine Melodie. 88 Schläge, 16 Takte ----------
H21 = [(-24, (0, 4, 7)), (-24, (0, 4, 7)), (-31, (0, 5, 9)), (-29, (-1, 2, 7)), (-31, (0, 5, 9)), (-24, (0, 4, 7)), (-22, (2, 5, 9)), (-24, (0, 4, 7))]
def s21():
    v = 60 / 88; L = 64 * v; aus = {}; lied2 = [(a + q, l, h) for q in (0, 32) for a, l, h in LIED_N]; takte = [(t * 4 * v, H21[t % 8][0], H21[t % 8][1], t) for t in range(16)]
    def neu(name, pegel, hallt=.22, p=0.0):
        def f(fn): s = Spur(p, L); fn(s); aus[name] = (rund(s.y, hallt, 2.0, 5000), pegel); return fn
        return f
    @neu("0_muehle", -25)
    def _(s): [s.dazu(a * v, walze(hz(h + 12), 1.8), 1.0 if a % 1 == 0 else .8) for a, l, h in lied2]
    @neu("1_haar", -29, p=-.35)
    def _(s): [s.dazu(w + (k * .5 + (.05 if k % 2 else 0)) * v, saite(hz((ak + (ak[0] + 12,))[(0, 2, 1, 3, 2, 1, 3, 1)[k]] - 12), .9, .4, .991) * huelle(int(.9 * SR), .002, .7, kurve=3), .9 if k % 4 == 0 else .6) for w, b, ak, t in takte for k in range(8)]
    @neu("2_filz", -30, p=.25)
    def _(s): [s.dazu(a * v, pfeifen_(hz(h), l * v), .8) for a, l, h in lied2 if a >= 32 or a % 8 < 4]
    @neu("3_kruemel", -33, .08, .4)
    def _(s): [s.dazu(w + k * .5 * v, mische((0, moden(.06, [(zf(900, 1500), 1, .010), (zf(2200, 3600), .6, .006)], .0002), 1), (0, knack(1800, 7000, .006), .8)), .9 if k % 2 else .4) for w, b, ak, t in takte for k in range(8)]
    @neu("4_schlamm", -28, .15)
    def _(s): [s.dazu(w + q * v, blase(hz(b + 12 + d), .4, .03, .45, .1, .2, .15, 1.0, .4), .9) for w, b, ak, t in takte for q, d in ((0, 0), (2, 7 if b > -28 else -5 if b == -31 else 0), (3, 0))]
    @neu("5_gummi", -30, .1, .15)
    def _(s):
        for w, b, ak, t in takte:
            for q, h in ((1.5, ak[0]), (2.5, ak[1]), (3.5, ak[2])): n = int(.35 * SR); s.dazu(w + q * v, ton(hz(h - 12) * (1 + .35 * np.exp(-np.arange(n) / SR / .018))) * huelle(n, .001, .13) + .3 * ton(hz(h) * (1 + .35 * np.exp(-np.arange(n) / SR / .018))) * huelle(n, .001, .08), .8)
    @neu("6_muenzen", -34, .3)
    def _(s): [s.dazu(w + q * v, moden(1.0, [(hz(ak[j] + 24), 1, .16), (hz(ak[j] + 24) * 2.41, .4, .06), (hz(ak[j] + 24) * 4.1, .2, .02)], .0004), .8, (-.8, .8, 0)[j]) for w, b, ak, t in takte for j, q in enumerate((.75, 1.75, 3.25) if t % 2 else (1.25, 2.25, 2.75))]
    @neu("7_milben", -28, .25)
    def _(s): [s.dazu(w + q * v, volk("la", [[(0, hz(h - o)), (1, hz(h - o))] for h in ak for o in (0, 12)], 9, 1.0, .02, {1: d * v * 7}), .8) for w, b, ak, t in takte for q, d in ((0, 1.8), (2, 1.6))]
    @neu("8_schlote", -29, .12, -.1)
    def _(s): [s.dazu(w + q * v, tuba(hz(b + d), .42 * v * 1.6), .9) for w, b, ak, t in takte for q, d in ((0, 0), (2, 7 if b in (-24, -29) else 0))]
    @neu("9_salz", -32, .4)
    def _(s): [s.dazu(w, harfe(hz(h + 12), 4.0, .35), .5, -.6 + .6 * j) for w, b, ak, t in takte for j, h in enumerate(ak)]
    @neu("10_glocken", -31, .4)
    def _(s): [s.dazu(w, moden(4.0, [(hz(h), 1, .9), (hz(h) * 1.19, .3, .5), (hz(h) * 2, .5, .5), (hz(h) * 2.74, .25, .2), (hz(h) * .5, .4, 1.1)], .002), .8, .3 * (-1) ** t) for w, b, ak, t in takte for h in [(0, 7, 5, 2, 9, 7, 5, 0)[t % 8]]]
    @neu("11_gitarre", -31, .15)
    def _(s): [s.dazu(w, tief(powerchord(hz(b + 12), 3.9 * v, False, 5), 2600), .6, p) for w, b, ak, t in takte for p in (-.7, .7)]
    @neu("12_glitzer", -31, .3)
    def _(s): [s.dazu(a * v, streicher(hz(h + 12), max(.35, l * v + .1), .05, .1, 5), .6) for q in (0, 32) for a, l, h in ((q + 0, 4, 7), (q + 4, 2, 9), (q + 6, 2, 11), (q + 8, 4, 12), (q + 12, 2, 11), (q + 14, 2, 9), (q + 16, 4, 12), (q + 20, 4, 7), (q + 24, 2, 9), (q + 26, 2, 5), (q + 28, 3.5, 7))]
    @neu("13_ring", -32, .3, .3)
    def _(s): [s.dazu(w + q * v, metall(hz(ak[j]), 1.6, .001, 1.6), .7 if q % 2 == 0 else .5) for w, b, ak, t in takte for j, q in ((0, 0), (1, 1.5), (2, 3))]
    @neu("14_boxen", -28, .08)
    def _(s):
        for w, b, ak, t in takte: [s.dazu(w + q * v, herz(1.0), g) for q, g in ((0, 1), (2, .85), (2.75, .4))]
    @neu("15_wiese", -31, .1, -.4)
    def _(s):
        for w, b, ak, t in takte:
            for k in range(8): f, g = [(196, .8), (330, .3), (262, .5), (330, .6), (196, .4), (330, .3), (262, .8), (392, .5)][k]; s.dazu(w + k * .5 * v, mische((0, moden(.25, [(f, 1, .06), (f * 1.6, .4, .03)], .0008), 1), (0, tief(rausch(.05), 2200) * huelle(int(.05 * SR), .0004, .006), .6)), g)
            [s.dazu(w + q * v, klatsch(6), .5) for q in (1, 3)]
    @neu("16_wurm", -29, .2, .1)
    def _(s): # seine acht Töne rückwärts, so lang, dass sie genau über vier Takte passen
        for q in (0, 16, 32, 48):
            for a, l, h in (((0, 3, 7), (3, 1, 4), (4, 3, 7), (7, 1, 9), (8, 3, 9), (11, 1, 7), (12, 2, 2), (14, 2, 7)) if q % 32 == 0 else ((0, 3, 9), (3, 1, 7), (4, 3, 4), (7, 1, 7), (8, 3, 9), (11, 1, 5), (12, 2, 2), (14, 2, 0))): x = mund("la", [(0, hz(h) * .985), (.2, hz(h)), (1, hz(h))], 1.4, 1.0, .14, .008, {1: (l * v * .95 - .055) / .11}, .4); s.dazu((q + a) * v, x * bogen(len(x), [(0, .6), (.15, 1), (.8, .8), (1, 0)]), .8)
    @neu("17_klavier", -30, .3, -.2)
    def _(s):
        for w, b, ak, t in takte: s.dazu(w, klavier(hz(b + 12), 1.9 * v, .4), .8); [s.dazu(w + q * v, klavier(hz(h), .9 * v, .3), .5) for q in (1, 2, 3) for h in ak[1 if q == 2 else 0:]]
    @neu("18_drehorgel", -32, .12, .45)
    def _(s): [s.dazu(w + q * v, pfeife(hz(h + (12 if j == 0 else 0)), .22 * v), .6) for w, b, ak, t in takte for q in (.5, 1.5, 2.5, 3.5) for j, h in enumerate(ak)]
    @neu("19_wolken", -27, .35)
    def _(s): [(s.dazu(w, streicher(hz(b), 4.4 * v, .3, .4, 4, .8), .6, 0), [s.dazu(w, streicher(hz(h - 12), 4.4 * v, .4, .5, 4), .4, 0) for h in ak]) for w, b, ak, t in takte]
    @neu("20_sterne", -33, .5)
    def _(s): [s.dazu(a * v, seite(ton(hz(h + 12) * (1 + .009 * np.sin(2 * np.pi * 5.2 * np.arange(int(l * v * SR)) / SR))) * bogen(int(l * v * SR), [(0, 0), (.2, 1), (.8, .8), (1, 0)]), .3 * np.sin(a)), .8) for q in (0, 32) for a, l, h in ((q, 8, 7), (q + 8, 4, 9), (q + 12, 4, 7), (q + 16, 4, 12), (q + 20, 4, 12), (q + 24, 4, 9), (q + 28, 4, 7))]
    return aus
def pfeifen_(f, d): return m1.pfeifen(f, d)

# ---------- Der Schluss: die Musik der ersten Minute, diesmal mit Orchester. Läuft auf den Abtastwert genau neben musik_ruhig und musik_schwung ----------
def schluss():
    st = np.zeros((m1.L, 2)); V = 60 / m1.BPM
    def dazu(takt, s, x, g, p=0.0): z = seite(x, p) if x.ndim == 1 else x; i = (int((takt * 4 + s) * V * SR) + np.arange(len(z))) % m1.L; np.add.at(st, i, z * g)
    mel = m1.MA + m1.MA + m1.MB + m1.MA
    for t, name in enumerate(m1.FORM):
        teile = name.split("/") if "/" in name else [name]; teil = t // 8; laut = [.6, .85, .8, 1.0][teil]
        for h, n_ in enumerate(teile):
            b, noten = m1.AKK[n_]; d = 4 / len(teile); s0 = h * d; dazu(t, s0, streicher(hz(midi(b) - 12), d * V + .4, .15, .4, 4, .7), .5 * laut); dazu(t, s0, streicher(hz(midi(b)), d * V + .4, .15, .4, 4, .8), .4 * laut); dazu(t, s0, pauke_(hz(midi(b)) / (1 if b < 46 else 2)), .5 * laut if t % 2 == 0 or teil == 3 else 0)
            for j, m in enumerate(noten): dazu(t, s0, streicher(hz(midi(m)), d * V + .35, .2, .4, 4), .26 * laut)
            for k in range(int(d * 2)): dazu(t, s0 + k * .5, walze(hz(midi(noten[(0, 1, 2, 3, 2, 1, 2, 3)[k]]) + 12), 1.6), .16 * laut, .7 * np.sin(k + t))
            if teil >= 1: dazu(t, s0, horn(hz(midi(noten[1]) - 12 if noten[1] > 60 else midi(noten[1])), d * V), .12 * laut, -.4); dazu(t, s0, horn(hz(midi(noten[2]) - 12), d * V), .10 * laut, -.3)
            if teil == 3: [dazu(t, s0, aah(hz(midi(m) - 12 if m > 62 else midi(m)), d * V + .3, 4), .16) for m in noten[:3]]
        for s, d, m in mel[t]:
            dd = d * V; dazu(t, s, streicher(hz(midi(m)), dd + .15, .05, .15, 6), .50 * laut)
            if teil in (1, 3): dazu(t, s, streicher(hz(midi(m) + 12 if m < 82 else midi(m)), dd + .15, .05, .15, 5), .28 * laut)
            if teil in (0, 2): dazu(t, s, querfloete(hz(midi(m) + (12 if m < 77 else 0)), dd), .16)
        if t in (7, 15, 23): [dazu(t, 2 + j * .125, walze(hz([0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24][j]), 1.6), .10 + .012 * j, -.7 + .1 * j) for j in range(15)]
        if t in (8, 24): dazu(t, 0, trommel("becken"), .20)
    return {"musik_orchester": (rund(st, .30, 2.6, 5000), -23)}

if __name__ == "__main__":
    for nr, fn, name in (("17", s17, "musik_17_%s"), ("18", s18, "musik_18_%s"), ("19", s19, "musik_19_%s"), ("20", s20, "musik_20_%s"), ("21", s21, "musik_21_%s"), ("schluss", schluss, "%s")):
        if len(sys.argv) > 1 and nr not in sys.argv: continue
        saat(len(nr) * 100 + ord(nr[-1]))
        for spur, (y, p) in fn().items(): schreibe_ogg(KLAENGE + name % spur + ".ogg", y, p)
