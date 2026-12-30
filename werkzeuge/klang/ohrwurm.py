"""Der Ohrwurm und Rockos Finale (Schicht 16). Acht Töne: vorwärts gesungen albern, rückwärts dasselbe Schlaflied, mit denselben Tonlängen ist es ein Dreiertakt.
Wann welcher Ton kommt, steht auch in src/oberflaeche/wurmlied.gd. Wird von klaenge.py geladen."""
from rocko import *
from salz import harfe
from schlote import ballon, tuba
from haarspray import klirren
from piercing import metall

TOENE = [0, 2, 4, 7, 9, 7, 4, 7]                                  # C D E G A G E G, Halbtöne über C
VOR = [0, 1, 2, 3, 4, 14 / 3, 5, 6]; VOR_LANG = [1, 1, 1, 1, .667, .333, 1, 2]     # Schläge, 8 je Runde: erst Stechschritt, dann stolpert er
RUECK = [0, 2, 3, 5, 6, 7, 8, 9]; RUECK_LANG = [2, 1, 2, 1, 1, 1, 1, 3]             # Schläge, 12 je Runde: vier Takte Wiege
LIED_R = TOENE[::-1]                                              # G E G A G E D C
S = .5                                                            # ein Schlag bei 120
W = .72                                                           # ein Viertel, wenn das Schlaflied in Ruhe gespielt wird
DANEBEN = [12, -22, 26, -30, 34, -18, 24, -32]                    # Cent, um die der Wurm danebenliegt

# ---------- Stimmen und Instrumente ----------
def wurmstimme(k, d, okt=-12, daneben=1.0, silbe="la", gross=1.22, rauh=.08):
    """Fröhlich, durch die Nase, jeder Ton von unten angerutscht. Weil er vor allem aus Luft besteht, quietscht ein Ballon mit."""
    f = hz(TOENE[k] + okt) * 2 ** (DANEBEN[k] * daneben / 1200); x = LAUT[silbe[0]][6]; v = LAUT[silbe[1]][6]
    y = mund(silbe, [(0, f * .86), (min(.5, .10 / d), f * 1.015), (min(.7, .2 / d), f), (.88, f), (1, f * (.94 if d < .9 else 1.04))], gross, 1.0, rauh, .010 if d < .9 else .022, {1: max(.5, (d - x) / v)}, .5)
    n = len(y); b = saettigen(ton(np.full(n, 2 * f)) + .5 * ton(np.full(n, 4 * f)), 2) * tief(np.abs(y), 14); return y + .22 * b * np.std(y) / (np.std(b) + 1e-9)
def summen(f, d, gross=1.1, hauch=.25, an=.12):
    """Mund zu, nur für sich."""
    n = int(d * SR); v = f * (1 + .007 * np.sin(2 * np.pi * 5.1 * np.arange(n) / SR) * np.clip(np.arange(n) / SR * 2 - .4, 0, 1)); q = sum(ton(v * k) / k ** 2.1 for k in range(1, 7))
    return (resonanz(q, 270 * gross, 1.4) + .5 * tief(q, 700) + .05 * hauch * band(rausch(d)[:n], 500, 2500)) * bogen(n, [(0, 0), (min(.4, an / d), 1), (max(.5, 1 - .16 / d), .85), (1, 0)])
def walze(f, s=2.0, alt=1.0):
    """Stahlzunge einer Spieluhr: gezupft, glasklar, ein Zahn klickt, dahinter ein kleiner Holzkasten."""
    return mische((0, moden(s, [(f, 1, s * .26), (f * 1.0021, .4 * alt, s * .24), (f * 2.0, .22, s * .12), (f * 5.42, .16, .06), (f * 10.1, .06, .02)], .0012), 1), (0, moden(.12, [(f * .5, 1, .03), (430, .6, .012)], .0006), .30), (0, knack(3000, 9000, .0015), .10))
def pfeifen(f, d):
    n = int(d * SR); v = f * bogen(n, [(0, .93), (min(.4, .05 / d), 1), (1, 1)]) * (1 + .012 * np.sin(2 * np.pi * 5.6 * np.arange(n) / SR) * np.clip(np.arange(n) / SR * 4 - .6, 0, 1))
    return (ton(v) + .06 * ton(2 * v) + .5 * wandernd(rausch(d)[:n], v, 18) + .05 * hoch(rausch(d)[:n], 2500)) * bogen(n, [(0, 0), (min(.3, .03 / d), 1), (.85, .8), (1, 0)])
def tamburin(g=1.0): return mische((0, resonanz(rausch(.12), 330, 2) * huelle(int(.12 * SR), .0006, .02), 1.0), (0, koernig(.10, 260, lambda u: moden(.09, [(zf(4200, 8200), 1, zf(.008, .03)), (zf(6000, 9500), .5, .01)], .0003) * zf(.2, 1), lambda u: (1 - u) ** 1.5, .6), .8 * g))
def zupf(f, d, hell=.42):
    """Nylonsaite, nah am Mikrofon."""
    x = saite(f, d, hell, .9982 if f < 200 else .9972); x = x / np.max(np.abs(x)); n = len(x)
    return (x + .5 * resonanz(x, 105, 1.5) + .35 * resonanz(x, 215, 2) + .05 * band(rausch(d)[:n], 1500, 5000) * huelle(n, .0005, .006)) * bogen(n, [(0, 1), (max(.3, 1 - .25 / d), 1), (1, 0)])
def wiege(anfang=0.0, viertel=W, okt=0):
    """Das Schlaflied als Liste (Sekunde, Länge, Hz)."""
    return [(anfang + a * viertel, l * viertel, hz(h + okt)) for a, l, h in zip(RUECK, RUECK_LANG, LIED_R)]
HARMONIE = [[(-24, -17, -12, -8, -5)], [(-27, -20, -15, -12, -8)], [(-31, -19, -15, -12, -8), (-29, -17, -13, -10, -5)], [(-24, -17, -12, -8, -5)]]   # C, Am, F nach G, C
HARMONIE_2 = [[(-24, -17, -12, -8, -5)], [(-31, -19, -12, -7, -3)], [(-29, -17, -13, -10, -5)], [(-27, -15, -12, -8, -3)]]                             # C, F, G, Trugschluss nach Am

def wurmton(k, wie):
    d = VOR_LANG[k] * S; f = hz(TOENE[k] - 12); st = wurmstimme(k, d * .94)
    if wie == "stimme": return raum2(schlauch(st, .2, 2), .9, .13, 3800)
    if wie == "summt": return raum2(mische((0, summen(f, d * .97, 1.2, .5, .05), 1)), .9, .16, 2600)
    if wie == "pfeift": return raum2(mische((0, pfeifen(f * 4, d * .95), 1)), 1.0, .22, 5500)
    t = [(0, seite(st, 0), 1.0)]
    if k % 2 or wie == "band": t.append((0, tamburin(), .45 if k % 2 else .25))
    if k == 7: t += [(.25 * j, tamburin(), .3) for j in (1, 2, 3)]
    if wie in ("trompete", "band"):
        if k >= 4: t.append((0, seite(blech(f * 2, d * .95) * (1 + .25 * np.sin(2 * np.pi * 6.5 * np.arange(int(d * .95 * SR)) / SR) * (k == 7)), .45), .085))
        if k in (0, 2): t.append((0, seite(tuba(hz(-24 if k == 0 else -29), .42), -.3), .22))
    if wie == "band":
        t.append((0, seite(tuba(hz([-24, -29, -24, -29, -27, -27, -29, -24][k]), min(.45, d)), -.3), .26))
        for j, h in enumerate((0, 4, 7) if k != 4 else (-3, 0, 4)): t.append((0, seite(blech(hz(h - 12), min(.22, d)), -.6 + .5 * j), .045))
        t.append((0, trommel("kick" if k % 2 == 0 else "snare"), .30))
        if k == 7: t += [(0, trommel("becken"), .22), (.5, trommel(165), .25), (.667, trommel(120), .25), (.833, trommel("kick"), .25)]
    return raum2(mische(*t), 1.0, .14, 4200)

def luft_raus():
    """Der wichtigste Klang der Schicht: dieselbe Luft, dieselben acht Töne, zweimal. Erst rast sie hinaus und knattert, dann hat er kaum noch welche, und es wird ein Lied."""
    s = 9.4; n = int(s * SR); t = np.arange(n) / SR; punkte = []
    schnell = [(.55 + .19 * k + .012 * k * k, h + 12) for k, h in enumerate(LIED_R)]; a = 2.75; langsam = []
    for k, (l, h) in enumerate(zip(RUECK_LANG, LIED_R)): langsam.append((a, h)); a += l * (.34 + .035 * k)
    f = np.full(n, float(hz(3))); alle = schnell + langsam
    for i, (w, h) in enumerate(alle): f[int(w * SR):] = hz(h)
    u = np.clip((t - .55) / 5.0, 0, 1); weich_ = u * u * (3 - 2 * u)                     # 0 Pups, 1 Lied
    lf = np.log2(f); g1 = np.convolve(np.pad(lf, 1500, "edge"), np.hanning(3001) / np.hanning(3001).sum(), "valid")[:n]; f = 2 ** g1
    f = np.where(t < .55, 190 + 900 * np.clip(t / .55, 0, 1) ** 2, f); f = 2 ** tief(np.log2(f) - np.log2(f[0]), 40, 1) * f[0]
    wild = tief(rng.standard_normal(n), 14) * 24; f = f * (1 + .035 * wild * (1 - weich_) ** 1.5 + .008 * np.sin(2 * np.pi * 5.0 * t) * weich_)
    knatter = tief((np.sin(2 * np.pi * np.cumsum(bogen(n, [(0, 24), (.1, 44), (.35, 30), (.6, 14), (1, 9)])) / SR) > -.1).astype(float), 260, 1); knatter = 1 - (1 - knatter) * .95 * (1 - weich_) ** .8
    reed = saettigen(ton(f) + .7 * ton(2 * f) + .5 * ton(3 * f) + .3 * ton(4 * f), 2.2); klar = ton(f) + .18 * ton(2 * f) + .05 * ton(3 * f)
    luft = wandernd(rausch(s), np.clip(f * 1.5, 0, 6000), 1.5) * bogen(n, [(0, 1.4), (.1, .9), (.4, .35), (.7, .12), (1, .05)])
    atem = np.ones(n) # jeder langsame Ton bekommt seinen eigenen kleinen Bogen, der letzte verhaucht
    for i, (w, h) in enumerate(langsam):
        e = langsam[i + 1][0] if i < 7 else s - .15; a0, e0 = int(w * SR), min(n, int(e * SR)); atem[a0:e0] *= bogen(e0 - a0, [(0, .35), (.12, 1), (.7, .85), (1, .35)] if i < 7 else [(0, .35), (.08, 1), (.5, .6), (1, 0)])
        if i == 7: atem[e0:] = 0
    y = (reed * (1 - weich_) * .55 + klar * (.15 + .85 * weich_) * .8) * knatter + luft * (.3 + .7 * knatter)
    y = y * atem * bogen(n, [(0, 0), (.004, 1), (.24, .95), (.42, .60), (.70, .36), (1, .26)])
    flug = np.sin(2 * np.pi * np.cumsum(bogen(n, [(0, 1.6), (.3, 1.1), (.6, .35), (1, 0)])) / SR) * bogen(n, [(0, .9), (.5, .7), (.8, .2), (1, 0)])
    kasten = [(w + .02, walze(hz(h + 12), 2.4, .5), .02 + .028 * i) for i, (w, h) in enumerate(langsam)]
    return raum2(mische((0, seite(y, flug), 1.0), *[(w, seite(x, .15 * (-1) ** i), g) for i, (w, x, g) in enumerate(kasten)]), 2.4, .20, 4200)

def gitarre(anfang, strophen, spur, lauter=1.0):
    """Zupfmuster im Dreiertakt: Daumen auf der Eins, die Finger wiegen, die Melodie oben singt."""
    for q, (harm, melodie, okt) in enumerate(strophen):
        for t in range(4):
            griffe = harm[t]
            for a in range(6):
                g = griffe[min(len(griffe) - 1, a * len(griffe) // 6)]; w = anfang + (q * 12 + t * 3 + a * .5) * W + .006 * np.sin(a * 5 + t)
                h = g[0] if a == 0 or (len(griffe) > 1 and a == 3) else g[[0, 2, 3, 4, 3, 2][a]]; spur.dazu(w, zupf(hz(h), 1.9 if a else 2.2), (.52 if a == 0 else .24) * lauter, -.18 + .06 * a)
        if melodie:
            for a, l, f in wiege(anfang + q * 12 * W, W, okt): spur.dazu(a, zupf(f, min(2.6, l + .9), .55), .85 * lauter, .12)

def schlaflied():
    """75 Sekunden: Vorspiel, dreimal das Lied, eine Antwort, noch einmal ganz leise, dann das letzte Mal, da singt der Wurm mit."""
    s = Spur(0, 78.0)
    def strophe(q, harm, okt, laut): gitarre(q * 12 * W, [(harm, okt is not None, okt or 0)], s, laut)
    strophe(0, HARMONIE, None, .6); strophe(1, HARMONIE, -12, .8); strophe(2, HARMONIE_2, 0, .9)
    antwort = [(0, 2, 4), (2, 1, 2), (3, 2, 0), (5, 1, -3), (6, 1, 0), (7, 1, 2), (8, 1, 4), (9, 3, 2)] # E D C A | C D E D: die Frage, auf die das Lied die Antwort ist
    b = 36 * W; gitarre(b, [([[(-27, -15, -12, -8, -3)], [(-31, -19, -12, -7, -3)], [(-24, -17, -12, -8, -5)], [(-29, -17, -13, -10, -5)]], False, 0)], s, .85)
    for a, l, h in antwort: s.dazu(b + a * W, zupf(hz(h), l * W + .9, .5), .75, .12)
    strophe(4, HARMONIE, 0, 1.0); strophe(5, HARMONIE_2, 0, 1.0); strophe(6, HARMONIE, -12, .5); strophe(7, HARMONIE, 0, .75); a = 84 * W
    for k, h in enumerate((-24, -17, -12, -8, -5, 0, 4, 12)): s.dazu(a + 12 * W + .09 * k * (1 + .15 * k), zupf(hz(h), 5.0), .55 - .03 * k, -.2 + .06 * k)
    return s.y

def rocko_leise(w, melo, tempo, hauch=.45): return rocko_sagt(w, melo, tempo, None, hauch, 1.08)
def durch_leder(x): m = mono(x); return raum2(tief(hoch(m, 90), 1700, 1) + .45 * band(m, 700, 2600), .9, .16, 1900)
def mutti(w, melo, tempo, leise=False): return mund(w, melo, 1.17, tempo, .30 if leise else .16, .011, None, .55)

def anmelden(klang):
    # ---------- Die acht Töne ----------
    for wie, p in (("stimme", -22), ("tamburin", -21.5), ("trompete", -21), ("band", -20), ("summt", -26), ("pfeift", -28)):
        for k in range(8):
            @klang("wurm_ton_%s_%d" % (wie, k), 1, p + (1 if k in (4, 7) else 0), 0.0, bus="Ohrwurm")
            def _(i, k=k, wie=wie): return wurmton(k, wie)
    for k in range(8):
        @klang("uhr_ton_%d" % k, 1, -16.5, 0.0, bus="Ohrwurm")
        def _(i, k=k): return raum2(mische((0, walze(hz(LIED_R[k] + 12) * 2 ** ([4, -7, 3, 9, -4, 6, -8, 5][k] / 1200), 2.4), 1), (0, walze(hz([-5, -8, -5, -3, -5, -8, -10, -12][k]), 1.6), .30)), 1.4, .16, 6000)
    @klang("kurbel", 1, -31, 0, True, bus="Hand")
    def _(i):
        s = 2.0; y = kreis_rausch(s, lambda f: glocke(f, 1500, .6)) * .04 * (.6 + .4 * kreis_welle(s, 2))
        for k in range(48): kreis_dazu(y, k * s / 48, moden(.05, [(2100 + 260 * (k % 3), 1, .004), (4700, .5, .002), (620, .5, .008)], .0002), .35 + .25 * (k % 4 == 0) + zf(0, .12))
        return y
    @klang("luft_raus", 1, -11, 0.0, duckt=0.0, ogg=True)
    def _(i): return luft_raus()
    @klang("waben_schlaflied", 1, -21, 0.0, duckt=0.0, ogg=True)
    def _(i):
        t = [] # hundert Gläser: jede Stimme ein paar Hundertstel anders, darunter die Harmonie
        for a, l, f in wiege(0, W, 0):
            for o, g in ((1, 1.0), (2, .55), (.5, .5), (4, .12)):
                for _ in range(4): t.append((a + abs(rng.normal(0, .035)), seite(harfe(f * o * 2 ** (zf(-7, 7) / 1200), l + 2.2, .05), zf(-.95, .95)), g * zf(.10, .2)))
        for q, takt in enumerate(HARMONIE):
            for j, g in enumerate(takt):
                for h in g[1:]: t.append(((q * 3 + 2 * j) * W, seite(harfe(hz(h + 12), 3.4, .25), zf(-.9, .9)), .16))
        return raum2(mische(*t), 3.5, .3, 5000)
    @klang("schlaflied_gitarre", 1, -17, 0.0, ogg=True)
    def _(i): return raum2(schlaflied(), 1.0, .10, 3800)
    @klang("schlaflied_wurm", 1, -18, 0.0, bus="Hand", ogg=True)
    def _(i):
        t = [] # zum ersten Mal richtig: kein Rutschen, kein Näseln, nur eine dünne Stimme
        for k, (a, l, f) in enumerate(wiege()):
            x = mund("la" if k not in (3, 6) else "lu", [(0, f * .985), (min(.4, .07 / l), f), (1, f)], 1.45, 1.0, .16, .012 if l > 1 else .005, {1: (l * .97 - .055) / .11}, .4); t.append((a, x * bogen(len(x), [(0, .5), (.15, 1), (.8, .8), (1, 0)]), 1.0))
        return raum2(mische(*t), 1.4, .2, 5000)
    def spielt(instr, k):
        h = LIED_R[k]
        if instr == 0: f = hz(h); return moden(2.6, [(f, 1, .8), (f * 1.0015, .5, .7), (f * 2.76, .10, .06)], .004)                     # Stimmgabel
        if instr == 1: return mische((0, harfe(hz(h + 12), 2.2, .002), 1), (.0, koernig(.35, 30, lambda u: tupf(penta(int(zf(12, 18))), .02) * .3, lambda u: 1 - u, 1.0), .5)) # Discokugel
        if instr == 2: f = hz([-17, -20, -17, -15, -17, -20, -22, -24][k]); n = int(.9 * SR); return (ton(f * (1 + .8 * np.exp(-np.arange(n) / SR / .012))) + .35 * ton(np.full(n, 2 * f)) + .18 * ton(np.full(n, 3 * f))) * huelle(n, .003, .4) + .12 * resonanz(rausch(.9), 300, 2) * huelle(n, .001, .02) # Basskanone, ganz leise
        if instr == 3: return metall(hz(h + 12), 1.9, .001, 1.6)                                                                      # Glöckchen
        if instr == 4: f = [196, 165, 196, 220, 196, 165, 147, 131][k]; return mische((0, moden(.3, [(f * 2, 1, .05), (f * 5.1, .5, .02), (f * 9.3, .3, .008)], .0004), 1), (.36, moden(.2, [(f * 2, .4, .04), (f * 5.1, .3, .015)], .0004), .5), (0, knack(1500, 7000, .003), .2)) # Fingerhuttrommel
        return walze(hz(h + 12), 2.2)                                                                                                 # Spieluhr
    for q in range(6):
        for k in range(8):
            @klang("schlaflied_mitspiel_%d_%d" % (q, k), 1, [-21, -22, -20, -23, -23, -21][q], 0.0, bus="Hand")
            def _(i, q=q, k=k): return raum2(mische((0, spielt(q, k), 1)), 1.2, .15, 5000)

    # ---------- Der Wurm selbst ----------
    @klang("wurm_kriecht", 1, -31, 0, True)
    def _(i):
        s = 4.0; u = (np.arange(int(s * SR)) / (s * SR) * 4) % 1; zug = np.sin(np.pi * u) ** 2; y = kreis_rausch(s, lambda f: glocke(f, 300, .7) + .3 * glocke(f, 1200, .5)) * (.2 + zug) # Ballon auf Fell, ein Zug je Sekunde
        for k in range(4): n = int(.5 * SR); f = bogen(n, [(0, 180 + 14 * k), (.6, 262 + 10 * (k % 2)), (1, 230)]); kreis_dazu(y, k + .25, saettigen(ton(f) + .4 * ton(2 * f), 1.6) * tief(np.clip(ton(np.full(n, 31.)), 0, 1), 200, 1) * bogen(n, [(0, 0), (.3, 1), (1, 0)]), .55)
        return y
    @klang("wurm_piept", 1, -32, 0, True)
    def _(i): # Rückwärtsgang, mit dem Mund gemacht
        y = np.zeros(2 * SR)
        for k in range(2): x = mund("biiP", [(0, 1046.5), (.8, 1046.5 * (1.01 if k else .99)), (1, 1000)], 1.45, .85, .08, .006, None, .5); kreis_dazu(y, k, x / np.std(x) * .2, 1)
        return y
    @klang("borsten", 1, -28, 0, True)
    def _(i):
        s = 2.0; w = .35 + .65 * np.abs(kreis_welle(s, 4)) ** 1.5; return kreis_rausch(s, lambda f: glocke(f, 1700, .7) + .5 * glocke(f, 600, .5) + .2 * glocke(f, 4200, .5)) * w * (.8 + .2 * kreis_welle(s, 58)) + .10 * kreis_welle(s, 392) * w
    @klang("wurm_la_fragend", 1, -21, 0.0, bus="Ohrwurm", duckt=0.0)
    def _(i): return raum2(mund("laa", [(0, 294), (.4, 330), (1, 466)], 1.25, .8, .2, .012, None, .4), 2.6, .22, 3600)
    @klang("wurm_hick", 3, -17, .02, bus="Ohrwurm")
    def _(i): h = [523, 587, 494][i]; return raum2(mische((0, mund("hiP", [(0, h * .7), (.5, h * 1.5), (1, h * 1.7)], 1.3, 1.5, .1, 0, None, .6), 1), (.05, blase(330 + 40 * i, .16, .008, .5, .5, .06, .4, .6), .7), (.32, tamburin(.6), .14)), 1.0, .16, 4200)
    @klang("wurm_seufzt", 1, -21, 0.0, bus="Ohrwurm")
    def _(i): n = int(1.9 * SR); return raum2(mische((0, mund("haaaaa", [(0, 349), (.2, 330), (1, 165)], 1.22, .36, .35, .012, None, .6), 1), (.2, wandernd(rausch(1.9), np.linspace(900, 350, n), 2) * bogen(n, [(0, 0), (.2, 1), (1, 0)]), .25), (1.7, ballon(300, 170, .35, .3), .10)), 1.5, .18, 3600)
    @klang("wurm_stolz", 1, -16, 0.0, bus="Ohrwurm")
    def _(i): return raum2(mische((0, mund("da", [(0, 262), (1, 262)], 1.22, 1.0, .08), .9), (.24, mund("daaa", [(0, 380), (.15, 392), (1, 400)], 1.22, .55, .08, .03), 1), (.24, tamburin(1.2), .4), (.45, tamburin(1.0), .3), (.24, blech(hz(-5), .8), .06), (.24, blech(hz(4), .8), .05)), 1.2, .16, 4200)
    @klang("wurm_schnarcht", 1, -29, .03)
    def _(i): n = int(1.0 * SR); return raum2(mische((0, (tief(rausch(1.0), 1500) + .3 * ton(np.full(n, 392.))) * (.5 + .5 * ton(np.full(n, 33.))) * bogen(n, [(0, 0), (.5, 1), (1, 0)]), 1), (1.15, pfeifen(1318, .45) * np.linspace(1, 0, int(.45 * SR)), .30)), .6, .12)
    # ---------- Klangwaben und Noten ----------
    @klang("wabe_summt", 1, -28, 0, True)
    def _(i): s = 4.0; w = .75 + .25 * kreis_welle(s, 5); return (kreis_welle(s, 1569) + .7 * kreis_welle(s, 1572) + .8 * kreis_welle(s, 1047) * (.6 + .4 * kreis_welle(s, 3)) + .3 * kreis_welle(s, 3139)) * w + kreis_rausch(s, lambda f: glocke(f, 784, .02) + .5 * glocke(f, 392, .03)) * .35
    for k in range(8):
        @klang("wabe_schub_%d" % k, 1, -15, 0.0)
        def _(i, k=k): # Wachs knackt, das Sechseck fällt, der gefangene Ton kommt frei
            f = hz(TOENE[k]); n = int(.2 * SR); return raum2(mische((0, moden(.2, [(520, 1, .02), (1250, .7, .012), (2300, .4, .006)], .0004), 1.1), (0, knack(700, 4500, .007), 1.0), (.0, ton(np.linspace(240, 90, n)) * huelle(n, .001, .05), .8), (.05, harfe(f * 2, 1.8, .006), .8), (.05, mund("la", [(0, f * .97), (.2, f), (1, f)], 1.5, .9, .1, .01, {1: 2.5}, .4), .32), (.06, koernig(.7, 40, lambda u: holz(zf(500, 1400), .05) * zf(.1, .5), lambda u: (1 - u) ** 1.5, .9), .6)), 1.3, .17, 5000)
    @klang("wabe_blatt", 4, -26, .06)
    def _(i): n = int(.9 * SR); return raum2(mische((0, tief(hoch(rausch(.9), 500), 3200) * np.clip(ton(bogen(n, [(0, 2.5 + .4 * i), (1, 5)]), i), 0, 1) ** 2 * bogen(n, [(0, 0), (.2, 1), (.9, .7), (1, 0)]), .8), (.88, holz(440 + 60 * i, .08), .35), (.88, harfe(hz(TOENE[2 * i] + 12), 1.0, .01), .15)), .8, .14, 4600)
    for k in range(8):
        @klang("note_saug_%d" % k, 1, -20, .0, bus="Hand")
        def _(i, k=k): f = hz(TOENE[k]); return schlauch(mische((0, blase(f, .16, .008, .55, .35, .07, .4, .4), 1), (.01, kalimba(f * 2, .35, .6), .55)), .28, 1.4)
    @klang("mond_horcht", 1, -20, 0.0)
    def _(i): # der Stein fällt in den Beutel. Und fällt. Und fällt
        n = int(4.0 * SR); return raum2(mische((0, holz(900, .08), .7), (.15, seite(ton(bogen(n, [(0, 1500), (.3, 900), (1, 160)])) * bogen(n, [(0, 0), (.03, 1), (1, 0)]) ** 1.5, 0), .30), *[(.5 + .75 * k, holz(700 - 90 * k, .1) * .5 ** k, .4) for k in range(4)], (4.6, mund("hm", [(0, 494), (.5, 587), (1, 740)], 1.6, .45, .1), .4)), 3.0, .4, 2600)
    # ---------- Milben ----------
    @klang("milben_falsch", 3, -13, .0)
    def _(i):
        t = [] # voller Begeisterung, jeder in seiner eigenen Tonart, keiner im selben Tempo
        for q in range(13):
            daneben = 2 ** (rng.choice([-4, -1, 1, 2, 6, -6, 3]) / 12) * zf(.96, 1.04); v = zf(.85, 1.2) * .42; a = zf(0, .3); p = zf(-.9, .9); g = zf(1.35, 1.8)
            for k in range(8): f = hz(TOENE[k]) * daneben * zf(.95, 1.05); t.append((a + VOR[k] * v, seite(mund("la", [(0, f * .85), (.3, f), (1, f * 1.03)], g, 1.0, .15, .02, {1: (VOR_LANG[k] * v * .9 - .055) / .11 if VOR_LANG[k] * v > .15 else .8}, .5), p), .5))
        return raum2(mische(*t), 1.2, .16, 5000)
    @klang("kelle_links", 2, -16, .03)
    def _(i): return raum2(mund(["liNks", "nox-liNks"][i], [(0, 587), (.4, 784), (1, 587)], 1.6, .95, .1, .01, {1: 1.3}, .6), .8, .14, 5200)
    @klang("kelle_rechts", 2, -16, .03)
    def _(i): return raum2(mund(["REECTs", "das-andəRə"][i], [(0, 494), (.4, 659), (1, 440)], 1.45, .95, .1, .01, None, .6), .8, .14, 5200)
    @klang("kelle_stopp", 2, -13, .02)
    def _(i): return raum2(mische((0, chor("STooP", [[(0, 698), (.4, 932), (1, 698)], [(0, 554), (.4, 740), (1, 554)]], 2 + 3 * i, .02, tempo=.85, dehnen={2: 1.3}, zisch=.6), 1)), .9, .15, 5200)
    # ---------- Solo, Duett, Plattenspieler, Reise ----------
    @klang("solo_an", 1, -14, 0.0, bus="Hand")
    def _(i): return raum2(mische((0, moden(.3, [(392, 1, .05), (1100, .6, .02)], .0004), 1), (.05, koernig(1.5, 130, lambda u: (resonanz(rausch(.05), zf(1200, 2800), 3) + .3 * rausch(.05)) * huelle(int(.05 * SR), .0004, .009) * zf(.2, 1), lambda u: min(1, u * 9) * (1 - u), 1.0), .8), (.08, harfe(1046.5, 1.4, .01), .3), (.16, harfe(1568, 1.4, .01), .3), (.24, harfe(2093, 1.6, .01), .3)), .9, .13, 5500)
    @klang("duett_an", 1, -17, 0.0, bus="Hand")
    def _(i): return schlauch(mische((0, seite(walze(784, 1.6), -.5), .8), (.25, seite(walze(1318.5, 1.6), .5), .6)), .2, 1.5)
    @klang("platte", 1, -35, 0, True)
    def _(i):
        s = 1.8 * 3; y = kreis_rausch(s, lambda f: glocke(f, 3000, .9) + .8 * glocke(f, 90, .4)) * .10 # 33 Umdrehungen: ein Kratzer kehrt alle 1,8 s wieder
        for _ in range(60): kreis_dazu(y, zf(0, s), knack(1500, 8000, zf(.0005, .0015)), zf(.1, 1) ** 2)
        for k in range(3): kreis_dazu(y, .4 + 1.8 * k, knack(900, 5000, .003), 1.1); kreis_dazu(y, .52 + 1.8 * k, knack(1200, 5000, .002), .6)
        return y
    @klang("platte_umdrehen", 1, -18, 0.0)
    def _(i): return raum2(mische((0, mund("haaa", [(0, 587), (1, 370)], 1.65, .6, .4), .7), (.75, wandernd(rausch(.25), np.linspace(1500, 400, int(.25 * SR)), 2) * bogen(int(.25 * SR), [(0, 0), (.3, 1), (1, 0)]), .7), (1.15, tief(rausch(.2), 1800) * huelle(int(.2 * SR), .004, .03), .9), (1.55, holz(240, .15), .8), (1.95, knack(500, 5000, .008), 1.0), (2.0, koernig(.7, 60, lambda u: knack(1500, 8000, .0012) * zf(.2, .8), breite=.3), .5)), .5, .12, 4600)
    @klang("spot_reise", 1, -15, .02, bus="Hand")
    def _(i):
        s = 1.5; n = int(s * SR); f = bogen(n, [(0, 196), (.4, 523), (1, 784)]); return raum2(mische((0, moden(.25, [(330, 1, .05), (980, .6, .02)], .0004), 1), (.08, seite((ton(f) + .5 * ton(f * 1.5) + .25 * ton(f * 2.0)) * (.8 + .2 * ton(np.full(n, 24.))) * bogen(n, [(0, 0), (.2, 1), (.85, .8), (1, 0)]), .5 * np.sin(np.linspace(0, 6, n))), .5), (.08, weit(lambda: wandernd(rausch(s), f * 2.5, 1.5) * bogen(n, [(0, 0), (.5, 1), (1, 0)])), .6), (1.5, blase(392, .2, .012, .5, .2, .08), .6)), .8, .14, 5000)
    # ---------- Ereignisse ----------
    @klang("finger_ohr", 1, -15, 0.0, duckt=.4, ogg=True)
    def _(i):
        s = 15.0; n = int(s * SR); t = [(0, blase(82, .8, .05, .4, 0, .3, .2, 1.3, .8), 1.3), (14.0, blase(110, .7, .02, .35, .5, .2, .6, 1.2, .9), 1.4)]; a = .8
        while a < 13.6: d = zf(.22, .5); m = int(d * SR); t.append((a, seite(tief(wandernd(rausch(d), bogen(m, [(0, zf(120, 200)), (.5, zf(260, 420)), (1, 140)]), 2), 700) * bogen(m, [(0, 0), (.4, 1), (1, 0)]), zf(-.7, .7)), zf(.8, 1.8))); a += d * zf(.7, 1.1)
        druck = seite(ton(np.full(n, 65.4)) + .5 * ton(np.full(n, 98.1)), 0) * (bogen(n, [(0, 0), (.05, 1), (.92, 1), (1, 0)]) * (.7 + .3 * np.sin(2 * np.pi * 1.7 * np.arange(n) / SR)))[:, None]; return tiefer(raum2(mische(*t, (0, druck, .22)), 1.2, .2, 900), 900)
    def tiefer(x, f): return np.stack([tief(x[:, c], f) for c in (0, 1)], 1)
    @klang("kassette_rauscht", 1, -24, 0.0, duckt=0.0, ogg=True)
    def _(i):
        # eine Frau, die beim Zudecken summt. Das Band leiert, die Höhen sind längst weg, und dann ist es zu Ende
        s = 11.6; n = int(s * SR); g = np.zeros(n)
        for k, (a, l, f) in enumerate(wiege(1.1, W, -12)): x = summen(f * 2 ** (.12 * np.sin(1.9 * k) / 12), l * .98, 1.12, .4, .14); j = int(a * SR); g[j:j + len(x)] += x / np.std(x) * .2
        leiern = np.arange(n) + 95 * np.sin(2 * np.pi * .55 * np.arange(n) / SR) + 10 * np.sin(2 * np.pi * 6.1 * np.arange(n) / SR); g = np.interp(leiern, np.arange(n), g); g = band(saettigen(g * 1.5, 1.5), 180, 2600)
        band_ = weit(lambda: band(rausch(s), 900, 6500) * .055 + tief(rausch(s), 200) * .10); h = bogen(n, [(0, 0), (.004, 1), (.965, 1), (.97, 0), (1, 0)])
        return mische((0, moden(.15, [(780, 1, .012), (1900, .6, .006)], .0003), .5), (.12, mische((0, band_, 1), (0, seite(g, 0), .55)) * h[:, None], 1), (11.35, moden(.25, [(560, 1, .02), (1400, .7, .01), (240, .8, .03)], .0003), .8))
    # ---------- Die Schleife ----------
    @klang("schleife_zwick", 1, -10, 0.0, duckt=0.0)
    def _(i): return raum2(mische((0, ballon(260, 880, 1.0, .2), .55), (.35, ballon(330, 1180, .7, .1), .35), (1.05, moden(.3, [(523, 1, .04), (1240, .5, .02)], .0005), .9), (1.05, blase(440, .25, .01, .45, .4, .08, 1, .7), 1.2), (1.12, tamburin(.4), .12)), 1.8, .18, 4600)
    @klang("stille_tropfen", 4, -27, .03)
    def _(i): f = [880, 1046.5, 784, 988][i]; return raum2(ton(np.linspace(f * .8, f * 1.5, 3000)) * huelle(3000, .0008, .02), 4.0, .45, 5000)
    # ---------- Rocko und Mutti ----------
    @klang("rocko_mutti", 1, -16, 0.0, duckt=0.0, ogg=True)
    def _(i): # er summt die letzten zwei Töne mit. Pause. Dann fällt es ihm ein
        t = [(0, summen(hz(-22), 1.0, 1.0, .8, .2), 1.0), (1.0, summen(hz(-24), 2.2, 1.0, .8, .12), 1.0), (4.6, rocko_sagt("mu-Tii", [(0, 131), (.45, 139), (1, 208)], .62, None, .5), 1.0)]
        return raum2(mische(*[(a, x / np.std(x) * .2, g) for a, x, g in t]), 3.4, .34, 3000)
    @klang("telefon_tutet", 1, -20, 0.0)
    def _(i): n = int(1.0 * SR); return durch_leder(mische((0, np.tanh(ton(np.full(n, 425.)) * 1.5) * bogen(n, [(0, 0), (.01, 1), (.99, 1), (1, 0)]), 1)))
    saetze = [[(0, "jaa", [(0, 110), (1, 131)], .55), (.75, "muTii", [(0, 131), (.5, 147), (1, 196)], .7)],
              [(0, "iC-waIs", [(0, 123), (1, 117)], .75), (.75, "wii-SPEET", [(0, 123), (.5, 139), (1, 117)], .72), (1.75, "EsisT", [(0, 110), (1, 87)], .72)],
              [(0, "naaIn", [(0, 131), (1, 104)], .6), (.8, "niCTs-Pas-iiRT", [(0, 117), (.6, 131), (1, 87)], .72)],
              [(0, "saag-maal", [(0, 117), (.5, 123), (1, 110)], .7), (1.9, "hasT-duu-nox-was", [(0, 123), (.6, 131), (1, 123)], .75), (3.6, "fom-kaR-TofəlsalaaT", [(0, 123), (.5, 147), (.85, 185), (1, 208)], .72)]]
    for k in range(4):
        @klang("rocko_telefon_%d" % k, 1, -15, 0.0, bus="Nieser")
        def _(i, k=k): return durch_leder(mische(*[(a, rocko_leise(w, m, v), 1) for a, w, m, v in saetze[k]]))
    @klang("mutti_telefon", 2, -25, .0)
    def _(i): # nur Gemurmel, aber man hört, dass sie lächelt
        w, m = [("naa-duu-iiS-hab-noxainə-gansəSüsəl", [(0, 220), (.2, 247), (.5, 208), (.8, 262), (1, 196)]), ("dan-kom-doxfoRbaI-main-juNgə", [(0, 208), (.3, 233), (.6, 262), (1, 185)])][i]; x = band(mutti(w, m, .85), 350, 1300); return raum2(np.tanh(x / np.std(x)) * .3, .7, .14, 1500)
    @klang("umarmung", 1, -16, 0.0, duckt=.3)
    def _(i): s = 2.6; n = int(s * SR); return raum2(mische((0, weit(lambda: tief(wandernd(rausch(s), bogen(n, [(0, 900), (.4, 420), (1, 240)]), 1.2), 1600) * bogen(n, [(0, 0), (.25, 1), (.6, .5), (1, 0)])), 1.0), (.3, koernig(1.3, 28, lambda u: holz(zf(200, 420), .06) * zf(.1, .5), lambda u: 1 - u, .6), .7), (.5, tief(mutti("mmmm", [(0, 220), (.4, 247), (1, 185)], .28), 900), .5)), .6, .12, 1800)
    def pochen(f, s, holp): # vier Schläge bei 60, das Spiel zieht Rockos Herz mit der Tonhöhe von 1,6 auf 1,0
        y = np.zeros(int(s * SR)); n = int(.4 * SR)
        for k in range(4): 
            for a, g in ((0, 1.0), (holp, .65)): kreis_dazu(y, k * s / 4 + a, saettigen(ton(f * (1 + 1.2 * np.exp(-np.arange(n) / SR / .025))) * huelle(n, .004, .12), 1.8) + .35 * resonanz(rausch(.4), f * 3.6, 2) * huelle(n, .004, .03), g)
        return y
    @klang("herz_rocko", 1, -19, 0, True)
    def _(i): return pochen(61, 4.0, .26)
    @klang("herz_mutti", 1, -20, 0, True)
    def _(i): return pochen(49, 4.0, .31)
    @klang("mutti_unterhemd", 1, -14, 0.0, bus="Nieser", ogg=True)
    def _(i): return raum2(mische((0, mutti("kinT", [(0, 233), (.4, 294), (1, 233)], .8), 1), (.62, mutti("duu-hasT-jaa-gaaR", [(0, 233), (.4, 220), (1, 262)], .92), 1), (2.02, mutti("kaIn-unTəRhemT-an", [(0, 294), (.3, 311), (1, 196)], .88), 1), (4.2, mutti("unT-was-isT", [(0, 208), (.5, 247), (1, 220)], .85), 1), (5.12, mutti("das-den-daa", [(0, 233), (.5, 262), (1, 349)], .82), 1)), 1.0, .14, 4200)
    @klang("mutti_fleissig", 1, -19, 0.0, bus="Nieser", duckt=.3)
    def _(i): return raum2(mische((0, mutti("naa", [(0, 208), (.5, 247), (1, 220)], .55, True), 1), (.75, mutti("iiR-saIT-aabəR", [(0, 220), (.5, 262), (1, 233)], .82, True), 1), (2.12, mutti("flaaIsiC", [(0, 262), (.4, 294), (1, 196)], .70, True), 1)), .9, .13, 4600)
    @klang("mutti_taschentuch", 1, -19, 0.0)
    def _(i): return raum2(mische((0, mutti("hhə", [(0, 262), (1, 220)], .7, True), .4), (.6, tief(rausch(.3), 2200) * bogen(int(.3 * SR), [(0, 0), (.5, 1), (1, 0)]), .45), (1.0, ballon(210, 260, .5, 1.6), .35), (1.65, ballon(230, 200, .22, 1.4), .3), (2.2, tief(rausch(.25), 1800) * bogen(int(.25 * SR), [(0, 0), (.4, 1), (1, 0)]), .4)), .9, .14, 3800)
    @klang("kueche", 1, -31, 0, True)
    def _(i):
        s = 6.0; y = kreis_rausch(s, lambda f: glocke(f, 210, .4)) * .16 + .22 * kreis_welle(s, 300) + .12 * kreis_welle(s, 600) + .05 * kreis_welle(s, 900) # Kühlschrank bei 50 Hz, die Uhr tickt und tackt
        for k in range(6): kreis_dazu(y, k, moden(.12, [([1050, 880][k % 2], 1, .012), (2600, .5, .005), (420, .5, .02)], .0003), .9)
        return y
    # ---------- Nachtfahrt ----------
    @klang("moped", 1, -22, 0, True)
    def _(i):
        s = 4.0; n = int(s * SR); z = np.arange(n) / SR * 27.5; u = z % 1; y = kreis_filter(np.exp(-u / .10) * (1 + .3 * np.repeat(rng.standard_normal(110), n // 110 + 1)[:n]), lambda f: 1 / (1 + (f / 1400) ** 2) * np.clip(f / 60, 0, 1)) * 2.2
        return (y - y.mean()) * (.85 + .15 * kreis_welle(s, 1)) + kreis_rausch(s, lambda f: glocke(f, 330, .5)) * (.10 + .35 * np.exp(-u / .12)) + .06 * kreis_welle(s, 1100)
    @klang("regen_strasse", 1, -25, 0, True)
    def _(i):
        s = 6.0; y = kreis_rausch(s, lambda f: glocke(f, 1500, .8) + .25 * glocke(f, 350, .5)) * .28 * (.8 + .2 * kreis_welle(s, 1)) + kreis_rausch(s, lambda f: glocke(f, 4200, .6)) * .07
        for _ in range(140): f = zf(500, 1700); kreis_dazu(y, zf(0, s), ton(np.linspace(f, f * 1.5, 1600)) * huelle(1600, .0006, .010), zf(.03, .30))
        return y
    @klang("tunnel", 1, -21, 0, True)
    def _(i): s = 6.0; return kreis_rausch(s, lambda f: glocke(f, 130, .5) + .7 * glocke(f, 261, .06) + .6 * glocke(f, 392, .05) + .4 * glocke(f, 800, .6)) * (.8 + .2 * kreis_welle(s, 5)) + kreis_rausch(s, lambda f: glocke(f, 1600, .5)) * .10 * (.5 + .5 * kreis_welle(s, 5, 1))
    # ---------- Der achte Nieser und die Fahrt hinauf ----------
    def deckel(g, s, je): return koernig(s, je, lambda u: moden(.35, [((f := zf(700, 1500)), 1, .05), (f * 1.52, .7, .04), (f * 2.7, .4, .02)], .0003) * zf(.2, 1) * g, lambda u: .3 + .7 * u, .8)
    @klang("rocko_niest_pfeffer_0", 1, -19, 0.0, bus="Nieser", duckt=.3)
    def _(i): return raum2(mische((0, rocko_sagt("haaa", [(0, 131), (1, 165)], .42, hauch=.9), 1), (.5, deckel(1, .8, 9), .12)), 1.4, .15, 4200)
    @klang("rocko_niest_pfeffer_1", 1, -15, 0.0, bus="Nieser", duckt=.1)
    def _(i): return raum2(mische((0, rocko_sagt("haaaaaa", [(0, 147), (1, 262)], .38, hauch=1.0), 1), (.3, deckel(1, 1.7, 26), .22)), 1.4, .15, 4600)
    @klang("rocko_niest_pfeffer_2", 1, -4, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        n = int(3.0 * SR); wind = weit(lambda: (wandernd(rausch(3.0), bogen(n, [(0, 4200), (.1, 2200), (.4, 900), (1, 260)]), .8) + .5 * wandernd(rausch(3.0), bogen(n, [(0, 7000), (1, 900)]), 1.2)) * huelle(n, .002, .8)); sub = saettigen(ton(41 * (1 + 3 * np.exp(-np.arange(n) / SR / .03))) * huelle(n, .001, .4), 2.4)
        return raum2(dicht(mische((0, rocko_sagt("TSiiiiiii", [(0, 440), (.15, 523), (1, 196)], .55, hauch=.5), 1.4), (0, wind, 2.0), (0, sub, 1.7), (.02, deckel(1, .9, 40), .45), (1.1, moden(1.6, [(880, 1, .35), (1340, .7, .3), (2400, .4, .15)], .0004) * (.5 + .5 * ton(bogen(int(1.6 * SR), [(0, 9), (1, 26)]))), .35)), 3.0), 2.0, .18, 5200) # ein Deckel trudelt aus
    @klang("fenster_auf", 1, -17, 0.0)
    def _(i): n = int(3.0 * SR); return raum2(mische((0, moden(.2, [(620, 1, .02), (1500, .6, .01), (260, .7, .03)], .0004), 1), (.25, ballon(420, 560, .30, .3), .14), (.5, holz(160, .2), .8), (.45, weit(lambda: (wandernd(rausch(3.0), bogen(n, [(0, 300), (.3, 900), (1, 500)]), 1) + .15 * hoch(rausch(3.0), 3500)) * bogen(n, [(0, 0), (.25, 1), (1, 0)])), .55), *[(1.4 + .42 * k, moden(.07, [(4100, 1, .02), (4350, .6, .02)], .004), .08) for k in range(4)]), .8, .12, 5000)
    @klang("aufstieg", 1, -19, 0.0, duckt=0.0, ogg=True)
    def _(i):
        # dreißig Sekunden hinauf: Der Wind wird dünner, das Lied löst sich auf, bis nur noch einzelne Töne übrig sind. Dann nichts
        s = 30.0; n = int(s * SR); u = np.linspace(0, 1, n); wind = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 500), (.2, 1100), (.7, 2600), (1, 4200)]), .9) * bogen(n, [(0, 0), (.04, 1), (.35, .55), (.75, .12), (.9, 0), (1, 0)])); t = [(0, wind, .75)]
        for q, (a, g) in enumerate(((1.0, .30), (9.5, .22), (18.5, .13))):
            for k, (w, l, f) in enumerate(wiege(a, .66 + .06 * q, 0)): t.append((w, seite(walze(f * 2, 3.0), .5 * np.sin(2.3 * k + q)), g * (1 if q < 2 else [1, 1, 1, .9, .8, .7, .6, .6][k])))
            for j, takt in enumerate(HARMONIE):
                for g2 in takt[:1]:
                    for h in g2[1:4 - q]: m = int(3.2 * SR); t.append((a + j * 3 * (.66 + .06 * q), seite(gestrichen(hz(h), 3.2 + .001)[:m] * bogen(m, [(0, 0), (.3, 1), (1, 0)]), zf(-.8, .8)), g * .28))
        return raum2(mische(*t), 4.0, .32, 5200)[:int(33 * SR)]
    @klang("atem_riese", 1, -22, 0, True)
    def _(i):
        s = 9.0; n = int(s * SR); u = np.arange(n) / n; ein = np.sin(np.pi * np.clip(u / .42, 0, 1)) ** 1.6; aus_ = np.sin(np.pi * np.clip((u - .47) / .50, 0, 1) ** .7) ** 1.6 # tiefer als alles bisher, die Mitten verraten die Größe
        tief_ = kreis_welle(s, 288) + .7 * kreis_welle(s, 292) + .5 * kreis_welle(s, 432); return kreis_rausch(s, lambda f: glocke(f, 120, .7) + .35 * glocke(f, 480, .5)) * ein + kreis_rausch(s, lambda f: glocke(f, 85, .7) + .5 * glocke(f, 300, .6)) * aus_ * 1.2 + tief_ * (.10 + .30 * aus_)
