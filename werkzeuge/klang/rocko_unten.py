"""Musikspuren der Schichten 14 bis 16. Aufruf über rocko.py: python3 werkzeuge/klang/rocko.py 14 15 16"""
from rocko import *
from schlote import orgel, tuba
from salz import harfe
from ohrwurm import tamburin, zupf

def stampf(): n = int(.35 * SR); return mische((0, saettigen(ton(58 * (1 + 2.2 * np.exp(-np.arange(n) / SR / .014))) * huelle(n, .001, .1), 2), 1), (0, resonanz(rausch(.2), 210, 2) * huelle(int(.2 * SR), .0008, .03), .8), (.004, band(rausch(.1), 900, 4000) * huelle(int(.1 * SR), .0005, .008), .4))
def rassel(ab): n = int(.12 * SR); return band(rausch(.12), 3800, 9000) * bogen(n, [(0, 0), (.12, 1), (min(.9, ab * 8), .15), (1, 0)])
def achtel(f, d, v, knurr=2.6): return bassgitarre(f, d * v, knurr)

# ---------- Schicht 14: dreckig und wuchtig, 128 Schläge, zehn Spuren, je Lautstärkestufe eine mehr ----------
def s14():
    v = 60 / 128; L = 32 * v; sp = [Spur(0, L) for _ in range(10)]; kla, bass, schl, git, git2, ras, org, chor_, blae, alles = sp
    C, Es, F, G, B = 65.41, 77.78, 87.31, 98.0, 58.27
    # Riff über zwei Takte: (Schlag, Länge, Ton, gestochen)
    riff = [(0, 1, C, 0), (1, .5, C, 1), (1.5, .5, C, 1), (2, .75, Es, 0), (2.75, 1.2, F, 0), (4, 1, C, 0), (5, .5, C, 1), (5.5, .5, C, 1), (6, .75, B, 0), (6.75, 1.2, C, 0)]
    riff2 = [(a, l, {C: F, Es: G * 1.0, F: B * 2, B: Es}[t], g) if a < 4 else (a, l, t, g) for a, l, t, g in riff]
    for p in range(4):
        for a, l, t, g in (riff2 if p == 2 else riff):
            w = (p * 8 + a) * v
            for q in (-.85, .85): git.dazu(w, powerchord(t, l * v * .97, bool(g), 9), .45 if g else .62, q)
            bass.dazu(w, bassgitarre(t, min(.9, l) * v, 3.2), .95 if not g else .7)
            if g: bass.dazu(w + .25 * v, bassgitarre(t * 2, .22 * v, 3), .35)
        for a in (.5, 3, 4.5, 7.5): f = F * 4 if p == 2 and a < 4 else C * 4; git2.dazu((p * 8 + a) * v, powerchord(f, .3 * v, False, 5, (1, 1.189, 1.5)), .55, .55); git2.dazu((p * 8 + a + .25) * v, powerchord(f, .2 * v, True, 5, (1, 1.5)), .3, -.55)
    for s in range(32):
        w = s * v
        if s % 2 == 0: kla.dazu(w, stampf(), 1.0); kla.dazu(w + .5 * v, stampf(), .75)
        else: kla.dazu(w, klatsch(12), 1.0)
        schl.dazu(w, trommel("kick"), 1.1); bass.dazu(w, herz(.8), .5)
        if s % 2: schl.dazu(w, trommel("snare"), 1.0)
        for h in range(2): schl.dazu(w + h * v / 2, trommel("hut" if h == 0 else "offen"), .30 if h == 0 else .26, .4)
        if s % 8 == 5: schl.dazu(w + .5 * v, trommel("kick"), .8)
        for h in range(4): ras.dazu(w + h * v / 4, rassel(.05 + .04 * (h == 2)), [.55, .3, .9, .35][h], -.5)
        if s % 2: ras.dazu(w, tamburin(1.4), .6, .5)
        alles.dazu(w, trommel("kick"), .45)
        if s % 4 == 3: alles.dazu(w, klatsch(14), .6)
        if s >= 28: [schl.dazu(w + j * v / 4, trommel([210, 210, 165, 120][j] if s % 2 else [165, 165, 120, 98][j]), .55, -.4 + .25 * j) for j in range(4)]
    for t in range(8):
        a = [(0, 7, 12, 16), (0, 7, 12, 16), (0, 7, 12, 16), (-2, 5, 10, 14), (5, 12, 17, 21), (5, 12, 17, 21), (0, 7, 12, 16), (0, 7, 12, 19)][t]
        for h in a:
            n = int(3.9 * v * SR); x = orgel(hz(h - 12), n, .5); dreh = 1 + .28 * np.sin(2 * np.pi * np.where(np.arange(n) < n * .6, 1.0, 6.4) * np.arange(n) / SR)[:, None]
            org.dazu(t * 4 * v, np.tanh(x * .5) * dreh * bogen(n, [(0, 0), (.02, 1), (.5, .7), (.95, .95), (1, 0)])[:, None], .4)
        for s in ((1, 3) if t % 2 == 0 else (1, 2.5, 3)): chor_.dazu((t * 4 + s) * v, chor("heI", [[(0, 392), (.25, 523), (1, 440)], [(0, 262), (.25, 330), (1, 294)]], 12, .010, tempo=1.25), .9)
        if t % 4 == 0: alles.dazu(t * 4 * v, trommel("becken"), .8)
    for a, d, h in REFRAIN: # die Bläser spielen den Refrain, doppelt so schnell vergeht er, dafür zweimal
        for q in (0, 16):
            for o, g, p in ((-12, 1.0, -.35), (0, .55, .35), (-5 if h in (4, 9, 0) else -8, .5, .1)): blae.dazu((q + a) * v, blech(hz(h + o), d * v * .92), g * .30, p)
            alles.dazu((q + a) * v, solo(hz(h + (12 if q else 0)), d * v * .97), .55, .15)
    for a in (3.75, 7.75, 19.75): blae.dazu(a * v, blech(hz(-12), .2 * v), .3, 0); blae.dazu(a * v, blech(hz(-5), .2 * v), .3, .3)
    for q in (kla, schl): q.y = dicht(q.y, 2.2) # die Schläge rund statt spitz, sonst drücken zehn Spuren zusammen auf den Begrenzer
    return {str(k + 1): (q.y, p) for k, (q, p) in enumerate(zip(sp, (-24, -25, -24.5, -25.5, -30, -35.5, -30, -28.5, -27.5, -27.5)))}

# ---------- Schicht 15: Abend auf der Wiese, 104 Schläge, Gitarre auf dem Offbeat ----------
def s15():
    v = 60 / 104; L = 32 * v; bass, tro, git, cho = (Spur(0, L) for _ in range(4))
    akk = [(0, (0, 4, 7)), (-3, (0, 4, 9)), (-7, (0, 5, 9)), (-5, (-1, 2, 7)), (0, (0, 4, 7)), (-3, (0, 4, 9)), (-7, (0, 5, 9)), (-5, (-1, 2, 7))]
    for t, (g, a) in enumerate(akk):
        for s, h, d in ((0, 0, .9), (1.5, 0, .4), (2, 7 if g < -4 else -5, .7), (3, 0, .4), (3.5, 2 if g != -5 else 4, .4)): bass.dazu((t * 4 + s) * v, bassgitarre(hz(g + h - 24), d * v, 1.0), .95 if s in (0, 2) else .6)
        for s in range(4):
            w = (t * 4 + s) * v; bass.dazu(w, herz(.6), .35); tro.dazu(w, trommel("kick"), .75 if s % 2 == 0 else .35)
            if s % 2: tro.dazu(w, mische((0, trommel("snare"), .35), (0, klatsch(5), .6)), .9)
            for h in range(4): tro.dazu(w + (h / 4 + (.03 if h % 2 else 0)) * v, rassel(.05), [.35, .15, .45, .2][h], .5)
            for h, f in ((.5, 262), (.75, 330)) if s in (1, 3) else ((.5, 196),): tro.dazu(w + h * v, mische((0, moden(.25, [(f, 1, .06), (f * 1.6, .4, .03)], .0008), 1), (0, tief(rausch(.05), 2200) * huelle(int(.05 * SR), .0004, .006), .7)), .55, -.45) # Handtrommel
            for q in a: # kurz und hell, immer dazwischen
                n = int(.24 * v * SR); x = dicht(saite(hz(q), n / SR + .001, .6, .994)[:n], 2.5); git.dazu(w + .5 * v, (hoch(x, 260) + .4 * resonanz(x, 1800, 2)) * huelle(n, .0008, .09), .6, .4)
        for j, q in enumerate((a[0], a[1], a[2], a[1] + 12, a[2], a[1])): git.dazu((t * 4 + j * .5 + (0 if j < 3 else .5)) * v, zupf(hz(q + (12 if t >= 4 else 0)), .7, .6), .42, -.45)
    oho = [(0, 1.5, 4), (1.5, .5, 7), (2, 2, 9), (4, 1.5, 7), (5.5, .5, 4), (6, 2, 0), (8, 1.5, 9), (9.5, .5, 7), (10, 2, 5), (12, 1.5, 7), (13.5, .5, 4), (14, 1.8, 2)]
    for q, unten in ((0, -4), (16, -3)):
        for a, d, h in oho:
            tief_ = {4: 0, 7: 4, 9: 5, 0: -5, 5: 0, 2: -1}[h]
            for w, m, g in ((h, 7, 1.0), (tief_, 5, .7), (h - 12, 7, .9), *(((h + 12, 4, .45),) if q else ())):
                f = hz(w); cho.dazu((q + a) * v, chor("ho" if d > 1 else "o", [[(0, f * .96), (.15, f), (1, f)]], m, .022, (1.4, 1.75), 1.0, {1: d * v / .115, 0: d * v / .12} if d > 1 else {0: d * v / .115}, .08, .5), g * .5)
    return {"bass": (bass.y, -21), "trommel": (tro.y, -23), "gitarre": (dicht(git.y, 2.5), -25), "chor": (cho.y, -24)}

# ---------- Schicht 16: unter dem Lied des Wurms. Nur C-Dur mit Sexte, damit vorwärts, rückwärts und jeder Mühlentreffer dazu stimmen ----------
def s16():
    v = .5; L = 16.0; bass, tam, ble, bnd, nacht = (Spur(0, L) for _ in range(5)); lauf = [0, -5, -3, -5, 0, 2, 4, -5]
    for t in range(8):
        am = t % 2; pah = (-3, 0, 4) if am else (0, 4, 7)
        for s in range(4):
            w = (t * 4 + s) * v; bass.dazu(w, herz(.6), .30 if s % 2 == 0 else .12)
            if s % 2 == 0: h = (-3 if am else 0) if s == 0 else (-8 if am else -5); bass.dazu(w, zupf(hz(h - 24), .85, .3), 1.0); ble.dazu(w, tuba(hz(h - 24), .32), .75, -.25)
            elif t % 4 == 3: bass.dazu(w, zupf(hz(lauf[s] - 24), .4, .3), .6)
            if s % 2:
                tam.dazu(w, tamburin(), .9, .35); bnd.dazu(w, mische((0, trommel("snare"), .35), (0, klatsch(4), .4)), .7)
                for j, h in enumerate(pah): ble.dazu(w, blech(hz(h - 12), .16), .22, .1 + .3 * j); bnd.dazu(w + v * 2 / 3, zupf(hz(h), .3, .8), .4, -.6)
            else: bnd.dazu(w, trommel("kick"), .7)
            tam.dazu(w + v * 2 / 3, rassel(.05), .45, -.3); bnd.dazu(w, rassel(.06), .4, .5); bnd.dazu(w + v * 2 / 3, rassel(.05), .3, .5)
        for h in ((-3, 0, 4, 7) if am else (0, 4, 7, 9)): nacht.dazu(t * 4 * v, harfe(hz(h), 4.2, .7), .30, .22 * h - .8 if h > -3 else -.9)
        nacht.dazu(t * 4 * v, harfe(hz(-15 if am else -12), 4.2, .5), .5, 0)
        for k in range(3): nacht.dazu((t * 4 + [0, 1.5, 3][k]) * v, moden(1.8, [(hz([12, 19, 16][k] + (-3 if am and k == 0 else 0)), 1, .35)], .02), .10, [-.6, .6, 0][k])
    for a, d, h in [(1.667, .33, 7), (2, 1, 9), (3, .667, 7), (3.667, 1.3, 4), (9.667, .33, 4), (10, 1, 7), (11, .667, 4), (11.667, 1.3, 2), (17.667, .33, 7), (18, .667, 9), (18.667, .33, 12), (19, 1.5, 9), (26, .667, 7), (26.667, .33, 4), (27, .667, 2), (27.667, 2, 0)]: bnd.dazu(a * v, kamm(hz(h), d * v), .28, .3)
    return {"bass": (bass.y, -25), "tamburin": (tam.y, -31), "blech": (ble.y, -27), "band": (bnd.y, -26), "nacht": (nacht.y, -27)}
