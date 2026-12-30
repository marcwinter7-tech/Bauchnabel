"""Klänge der Wolkenwolle (Schicht 19): alles weich, weit und leicht. Kein Donner knallt, kein Blitz erschreckt: Gewitter sind schlecht gelaunte Bettdecken. Bis zum ersten Fliegen gibt es nur Wind. Wird von klaenge.py geladen."""
from riese3 import *
from schlafzimmer import daunen, flapp, knarrt

def orch():
    import orchester; return orchester  # erst bei Bedarf: orchester.py braucht selbst klaenge.py

HIMMEL = [0, 2, 4, 7, 9, 12, 14, 16]                                                                                                       # acht Sternschnuppen, acht Glocken
def himmel(x, anteil=.14, nach=2.6): return raum2(x, nach, anteil, 3800)                                                               # keine Wand weit und breit, nur Weite
def watte(s, dumpf=900): n = int(s * SR); return weit(lambda: tief(rausch(s), dumpf) + .5 * band(rausch(s), 700, 2600) * np.clip(tief(rng.standard_normal(n), 60) * 14, 0, 1))
def knister(s, je_s, dichte=lambda u: 1.0, hell=1.0): return koernig(s, je_s, lambda u: knack(1800 * hell, 8200, zf(.0008, .004)) * zf(.08, .9) + 0, dichte, .8)
def hummel(f, n): return saettigen(ton(f) + .5 * ton(2 * f) + .33 * ton(3 * f), 1.6) * (.75 + .25 * ton(np.full(n, 23.)))              # der Blitz im Glas ist eine beleidigte Hummel
def decke(s, von, bis, g=1.0): # Bettdecke, die aufgeschüttelt wird
    n = int(s * SR); return mische((0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, von), (.25, bis), (1, von * .7)]), .9) * bogen(n, [(0, 0), (.16, 1), (.4, .45), (1, 0)])), 1.0), (.02, ton(bogen(n, [(0, 120), (.12, 62), (1, 44)])) * huelle(n, .02, .22), 1.1 * g))
def glas(f, s=1.0, ab=.35): return moden(s, [(f, 1, ab), (f * 2.76, .5, ab * .4), (f * 5.4, .25, ab * .15)], .0004)
def glocke_(f, s=2.6): return moden(s, [(f, 1, .8), (f * 2.0, .4, .5), (f * 2.76, .35, .3), (f * 5.4, .15, .09)], .001)
def tropfen(f, s=.16): return blase(f, s, .006, .55, .35, .05, .5, .5, .3)

def anmelden(klang):
    # ---------- Wind, Schritte, Wickeln ----------
    @klang("wind_weit", 1, -34, 0, True, ogg=True)
    def _(i): # sehr groß, sehr leise. Ganz hinten ein paar Töne aus C-Dur, mehr geahnt als gehört
        s = 14.0; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 240, .8) + .25 * glocke(f, 850, .6)) * (.55 + .30 * kreis_welle(s, 2, c * 1.4) + .15 * kreis_welle(s, 5, c)) for c in (0, 1)], 1)
        for q, w in ((392, 3), (523, 2), (659, 5)): h = np.clip(kreis_welle(s, w, w), 0, 1) ** 2 * .22; y += np.stack([kreis_rausch(s, lambda f, q=q: glocke(f, q, .04)) * h for _ in (0, 1)], 1)
        return y
    @klang("wind_flug", 1, -26, 0, True, ogg=True)
    def _(i): # am Helm vorbei. Tonhöhe und Lautstärke folgen der Geschwindigkeit
        s = 5.0; return np.stack([kreis_rausch(s, lambda f: glocke(f, 420, .7) + .35 * glocke(f, 1500, .5) + .10 * glocke(f, 4200, .5)) * (.75 + .17 * kreis_welle(s, 3, c * 2) + .08 * kreis_welle(s, 17, c * 3)) + .25 * kreis_rausch(s, lambda f: glocke(f, 784, .03)) * np.clip(kreis_welle(s, 2, c), 0, 1) for c in (0, 1)], 1)
    @klang("watte_schritt", 5, -29, .05, bus="Hand")
    def _(i): s = .24 + .02 * i; n = int(s * SR); return mische((0, watte(s) * bogen(n, [(0, 0), (.12, 1), (.35, .5), (1, 0)])[:, None], 1), (0, koernig(s, 160, lambda u: knack(900, 3600, .003) * zf(.1, .8), lambda u: np.sin(np.pi * u) ** 2), .5), (.01, ton(bogen(n, [(0, 150), (1, 70)])) * huelle(n, .012, .05), .5))
    @klang("wickeln", 1, -26, 0, True, bus="Hand")
    def _(i): # eine Umdrehung in 1,6 s: die Wolle legt sich Bahn für Bahn, der Stab summt zufrieden mit
        s = 1.6; n = int(s * SR); u = np.arange(n) / n; h = .35 + .65 * np.sin(np.pi * u) ** 2; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 700, .7) + .4 * glocke(f, 2300, .5)) * h * (.6 + .4 * np.sin(2 * np.pi * u + c * np.pi)) for c in (0, 1)], 1) * .8
        for k in range(16): x = holz(zf(480, 620), .05, .5) * .4 + tupf(zf(1300, 2100), .004) * .5; [kreis_dazu(y[:, c], s * k / 16, x, .35) for c in (0, 1)]
        return y + (.10 * kreis_welle(s, round(196 * s)) * (.6 + .4 * kreis_welle(s, 1)))[:, None]
    @klang("bausch_fliegt", 2, -13, .03, bus="Hand", duckt=.35)
    def _(i): return himmel(mische((0, decke(.55, 260, 1300 + 200 * i, 1.4), 1.0), (0, blase(131 * (1 + .12 * i), .3, .03, .5, .2, .14, .4, .9, .5), 1.0), (.10, seide(.7, 1500, 420, .6), .5), (.18, glitzer(.6, 26, 6, 13), .10)), .12, 1.4)
    # ---------- Blitze ----------
    @klang("blitz_faengt", 2, -16, .02, bus="Hand")
    def _(i): # er kriecht heraus und springt. Bei 0,80 s ist er im Glas, Korken drauf
        n = int(.80 * SR); zisch = weit(lambda: hoch(rausch(.8), 2600) * bogen(n, [(0, 0), (.8, .5), (.97, 1), (1, 0)]) * (.5 + .5 * np.clip(ton(bogen(n, [(0, 24), (1, 70)])), 0, 1))); summ = hummel(bogen(n, [(0, 98), (.7, 196), (1, 523)]), n) * bogen(n, [(0, 0), (.9, 1), (1, .2)])
        return raum2(mische((0, zisch, .35), (0, knister(.8, 90, lambda u: u ** 1.4), .8), (0, summ, .28), (.80, glas(1046, .7, .16), .55), (.80, knack(1500, 7000, .006), 1.2), (.88, blase(330 + 62 * i, .16, .008, .5, .1, .07, .9, .9), 1.1), (.90, mische(*[(.045 * k * (1 - .03 * k), glas(1568 * zf(.98, 1.02), .2, .05), .5 * .75 ** k) for k in range(7)]), .5)), .7, .12, 5600)
    @klang("blitz_im_glas", 1, -30, 0, True, bus="Hand")
    def _(i): # Hummel im Einmachglas: summt im Kreis und stößt an die Scheibe
        s = 3.2; n = int(s * SR); t = np.arange(n) / n; f = 147 * 2 ** ((2.2 * np.sin(2 * np.pi * 3 * t) + 1.4 * np.sin(2 * np.pi * 7 * t + 1)) / 12); f *= round(np.sum(f) / SR) / (np.sum(f) / SR); y = hummel(f, n) * (.7 + .3 * np.sin(2 * np.pi * 5 * t)); y = np.stack([y * (.6 + .4 * np.sin(2 * np.pi * 3 * t + c * np.pi)) for c in (0, 1)], 1) * .5
        for _ in range(9): x = glas(zf(2000, 2700), .12, .03); [kreis_dazu(y[:, c], (wo := zf(0, s)) if c == 0 else wo, x, zf(.1, .35)) for c in (0, 1)]
        for _ in range(70): wo = zf(0, s); p = zf(0, 1); x = knack(2500, 8500, .0012); g = zf(.1, .7); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        return y
    @klang("blitz_los", 3, -13, .03, bus="Hand", duckt=.35)
    def _(i): # Korken weg, dann knistert er davon und hüpft von Wolke zu Wolke. Knistern statt Knall
        t = [(0, blase(262, .14, .006, .5, .3, .06, 1, 1), 1.0), (.03, knister(.35, 260, lambda u: 1 - u), 1.0), (.03, weit(lambda: wandernd(rausch(.3), bogen(int(.3 * SR), [(0, 5200), (1, 1200)]), 1.6) * huelle(int(.3 * SR), .003, .10)), .9)]
        for k in range(4): a = .16 + [.11, .13, .10][i] * k; f = hz([0, 4, 7, 12][k]); t += [(a, seite(mische((0, moden(.6, [(f, 1, .12), (f * 2, .4, .07)], .001), 1), (0, knister(.14, 220, lambda u: 1 - u), .8)), [-.6, .5, -.3, .7][k]), .75 - .1 * k), (a, decke(.4, 200, 700, .8), .5 - .08 * k)]
        return himmel(mische(*t), .16, 2.0)
    for k in range(5):
        @klang("blitz_wurf_%d" % k, 1, -17, 0.0)
        def _(i, k=k): # nach vier Würfen ist es ein Akkord: C, E, G, C, E
            t = [(0, knister(.4, 120, lambda u: 1 - u), .6), (0, weit(lambda: wandernd(rausch(.4), bogen(int(.4 * SR), [(0, 700), (.5, 2600), (1, 1200)]), 2) * bogen(int(.4 * SR), [(0, 0), (.6, 1), (1, 0)])), .5)]
            for q in range(k + 1): t.append((.05 * q * (k < 4) + .1, seite(moden(2.4, [(hz([0, 4, 7, 12, 16][q]), 1, .7), (hz([0, 4, 7, 12, 16][q]) * 2.003, .35, .35), (hz([0, 4, 7, 12, 16][q]) * 3.01, .15, .15)], .004), [0, -.5, .5, -.25, .25][q]), .9 if q == k else .6))
            return himmel(mische(*t), .2, 2.6)
    # ---------- Gewitter ----------
    @klang("gewitter_grummelt", 1, -25, 0, True, ogg=True)
    def _(i): # schlechte Laune: murmelt vor sich hin, dreht sich um, murmelt weiter
        s = 8.0; n = int(s * SR); y = np.stack([kreis_rausch(s, lambda f: glocke(f, 75, .5) + .30 * glocke(f, 210, .5)) * (.45 + .55 * np.clip(kreis_welle(s, 3, c * .5) * .6 + kreis_welle(s, 5, 1 + c * .3) * .5, 0, 1)) for c in (0, 1)], 1)
        for a, w, m in ((.6, "bRumbəlm", [(0, 87), (.4, 110), (1, 78)]), (3.1, "nY-nY", [(0, 98), (.5, 82), (1, 73)]), (5.0, "hmRumbl", [(0, 82), (.5, 104), (1, 73)])): x = tief(mund(w, m, .82, .42, .35, .03, None, .2), 620); [kreis_dazu(y[:, c], a, x, .55) for c in (0, 1)]
        return y
    for k in range(4):
        @klang("gewitter_schub_%d" % k, 1, [-15, -14, -13, -12][k], .03, duckt=.25)
        def _(i, k=k): # Decke wird aufgeschüttelt, jedes Mal schwungvoller, jedes Mal heller
            f = hz([-24, -19, -17, -12][k]); return himmel(mische(*[(.30 * q, decke(.62, 170 + 60 * k, 700 + 330 * k, 1.2), 1 - .25 * q) for q in range(1 + (k > 1))], (.02, moden(1.4, [(f, 1, .35), (f * 2, .5, .22), (f * 3, .2, .1)], .02), .7), (.1, knister(.7, 40 + 40 * k, lambda u: 1 - u), .35), (.25, daunen(.9, .2), .30)), .2, 2.4)
    @klang("gewitter_seufzt", 3, -14, .02, duckt=.35)
    def _(i): # sehr erleichtert. Danach nieselt es nur noch ein bisschen
        x = mund(["haaaah", "hoooh", "huuuh"][i], [(0, 175), (.25, 196), (1, 98)], .86, .30, .5, .02, None, .7); n = len(x); return himmel(mische((0, tief(x, 1700), 1.0), (.05, weit(lambda: wandernd(rausch(n / SR)[:n], bogen(n, [(0, 700), (.2, 1200), (1, 300)]), 1.1) * bogen(n, [(0, 0), (.15, 1), (1, 0)])), .7), (.5, koernig(2.2, 26, lambda u: tropfen(penta(int(zf(6, 14)))) * zf(.1, .5), lambda u: np.sin(np.pi * u), 1.0), .35), (1.5, summen(131, .9, .9), .14)), .22, 2.8)
    @klang("hagel", 6, -17, .03)
    def _(i): f = penta(7 + i); return himmel(mische((0, glas(f, .9, .22), 1), (0, knack(1200, 6500, .006), .9), (.015, koernig(.5, 60, lambda u: glas(penta(int(zf(9, 18))) * zf(.99, 1.01), .25, zf(.02, .06)) * zf(.1, .7), lambda u: (1 - u) ** 2, 1.0), .7)), .12, 1.4)
    # ---------- Fliegen ----------
    @klang("fliegen_erstes_mal", 1, -14.5, 0.0, bus="Musik", ogg=True)
    def _(i): return orch().erstes_fliegen()
    # ---------- Bewohner und Wetter ----------
    @klang("schaf", 3, -21, .04)
    def _(i): return himmel(mische((0, tief(mund(["mYYYh", "mEYYh", "mYYY"][i], [(0, [247, 330, 196][i]), (.2, [294, 392, 233][i]), (1, [220, 294, 175][i])], 1.25, .75, .3, .07, None, .4), 2400), 1), (.05, daunen(.5, .1), .15)), .14, 1.6)
    @klang("hirte_zaehlt", 1, -19, 0.0)
    def _(i): # "Siebenundvierzig, achtund... chrrr"
        x = [(0, "siibm-unT-fiaTsiS", [(0, 392), (.6, 415), (1, 349)], .95, .10), (1.75, "axT-unnn", [(0, 370), (.5, 349), (1, 220)], .62, .16)]; n = int(1.5 * SR)
        chrr = lambda: wandernd(rausch(1.5) * (.25 + .75 * np.clip(ton(bogen(n, [(0, 26), (1, 34)])), 0, 1)), bogen(n, [(0, 420), (.6, 900), (1, 700)]), 3) * bogen(n, [(0, 0), (.7, 1), (1, 0)])
        return himmel(mische(*[(a, mund(w.replace("fia", "fiiR"), m, 1.55, v, r, .015, None, .5), 1) for a, w, m, v, r in x], (3.35, chrr(), .9), (4.75, wandernd(rausch(.8), np.linspace(1700, 900, int(.8 * SR)), 9) * bogen(int(.8 * SR), [(0, 0), (.2, .7), (1, 0)]), .5)), .10, 1.4)
    @klang("schwarzes_schaf_huch", 1, -24, 0.0)
    def _(i): return himmel(mische((0, decke(.4, 200, 600, .8), .7), (0, ton(np.linspace(110, 82, 13000)) * huelle(13000, .01, .1), .6), (.55, mund("huI", [(0, 523), (.4, 784), (1, 698)], 1.6, .9, .15, .03, None, .5), .8)), .1, 1.2)
    @klang("schwarzes_schaf_bumm", 1, -11, 0.0, duckt=.45)
    def _(i): # ein tiefer Atemzug, einmal richtig BUMM, und dann: stolz
        n = int(1.8 * SR); return himmel(mische((0, wandernd(rausch(.6), np.linspace(500, 1500, int(.6 * SR)), 2) * bogen(int(.6 * SR), [(0, 0), (.9, 1), (1, 0)]), .25), (.7, dicht(mische((0, saettigen(ton(bogen(n, [(0, 190), (.04, 82), (.3, 58), (1, 41)])) * huelle(n, .003, .45), 2), 1.2), (0, decke(1.0, 220, 1500, 1.5), .9)), 1.8), 1.0), (2.0, tief(mund("mYYYh", [(0, 262), (.3, 392), (.7, 392), (1, 523)], 1.35, .8, .2, .04, None, .4), 2600), .42), (2.2, glitzer(.8, 40, 8, 15), .14)), .25, 3.0)
    @klang("regenrad", 1, -27, 0, True, ogg=True)
    def _(i): # sechs Schaufeln in 4,8 s, Wasser auf Holz, die Achse knarzt gemütlich
        s = 4.8; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 1500, .7) + .4 * glocke(f, 600, .5)) for _ in (0, 1)], 1) * .16
        for k in range(6):
            x = mische((0, holz([196, 220, 196, 247, 196, 220][k], .2, .6), 1), (.03, blase(zf(260, 420), .2, .03, .4, .4, .09, .3, .8), .7), (.02, koernig(.3, 70, lambda u: tropfen(zf(700, 2000)) * zf(.1, .6), lambda u: 1 - u), .8)); [kreis_dazu(y[:, c], s * k / 6, x[:, c], .8) for c in (0, 1)]
        for _ in range(90): wo = zf(0, s); p = zf(0, 1); x = tropfen(zf(800, 2600)); g = zf(.05, .3); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        k_ = knarrt(1.1, 7, 11); [kreis_dazu(y[:, c], 2.1, mono(k_), .10) for c in (0, 1)]; return y
    @klang("barometer_klick", 1, -23, .03, bus="Hand")
    def _(i): return mische((0, holz(740, .08), .8), (0, knack(2500, 8000, .002), .9), (.03, moden(.4, [(1568, 1, .10), (4100, .4, .03)], .0004), .35))
    @klang("schnuppe", 1, -23, .04)
    def _(i): s = 1.8; n = int(s * SR); f = bogen(n, [(0, 2093), (.3, 3136), (1, 1046)]); return himmel(mische((0, seite((ton(f) + .3 * ton(1.5 * f)) * bogen(n, [(0, 0), (.15, 1), (1, 0)]) ** 1.5, 0), .30), (0, np.stack([wandernd(rausch(s), f, 5) * bogen(n, [(0, 0), (.15, 1), (1, 0)]) * h for h in (np.linspace(1, .2, n), np.linspace(.2, 1, n))], 1), 1.0), (.2, glitzer(1.4, 60, 11, 20), .28)), .25, 2.6)
    for k in range(8):
        @klang("wunsch_%d" % k, 1, -18, 0.0)
        def _(i, k=k): h = HIMMEL[k]; return himmel(mische((0, seite(glocke_(hz(h)), 0), 1), (.16, seite(glocke_(hz(h + [7, 5, 3, 5, 3, 7, 5, 8][k])), .4), .55), (.32, seite(glocke_(hz(h + 12)), -.4), .45), (.3, glitzer(.9, 34, 10, 18), .14)), .26, 3.2)
    @klang("besetzt", 1, -18, 0.0)
    def _(i): return raum2(mische((0, blase(300, .25, .02, .5, .4, .1, .5, 1), .5), (.18, mund("bəsETsT", [(0, 494), (.4, 740), (1, 587)], 1.5, .85, .12, .02, None, .6), 1.0), (.95, koernig(.6, 24, lambda u: tropfen(zf(400, 1300)) * zf(.2, .8), lambda u: 1 - u), .5)), .9, .22, 3400)
    @klang("flieger_gleitet", 1, -19, 0.0, ogg=True)
    def _(i): # Papier, sehr groß, sehr langsam, zieht von links nach rechts
        s = 9.0; n = int(s * SR); h = bogen(n, [(0, 0), (.45, 1), (.6, .9), (1, 0)]) ** 1.4; p = np.linspace(.12, .88, n); luft = wandernd(rausch(s), bogen(n, [(0, 260), (.45, 620), (1, 210)]), .9); blatt = hoch(rausch(s), 1600) * np.clip(tief(rng.standard_normal(n), 14) * 26, 0, 1) ** 2; y = (luft + .35 * blatt) * h; return himmel(mische((0, np.stack([y * np.sqrt(1 - p), y * np.sqrt(p)], 1), 1), (3.4, seite(flapp(.5, 420, 1.6), -.1), .30), (3.9, ton(np.linspace(65, 49, 3 * SR)) * np.sin(np.linspace(0, np.pi, 3 * SR)), .10)), .2, 3.0)
    # ---------- Der Amboss ----------
    for k in range(12):
        @klang("amboss_luft_%d" % (k + 1), 1, -20 + .75 * k, 0.0, duckt=.02 * k)
        def _(i, k=k): # "Hhh ... hhhh ...": holt jedes Mal tiefer Luft, und jedes Mal ist ein Ton mehr darin
            s = 1.1 + .16 * k; n = int(s * SR); f = 1 - .035 * k; h = bogen(n, [(0, 0), (.8, 1), (.93, .8), (1, 0)]); z = strecken(im_helm(atemzug(s / 2.4, True)), 2.4)
            t = [(0, z, 1.0), (0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 260 * f), (.85, 1050 * f), (1, 800 * f)]), 1.4) * h), .8), (.0, tief(rausch(s), 130) * h, .4 + .05 * k), (0, knister(.35, 180, lambda u: 1 - u), .5)]
            for q in range(1 + k // 2): t.append((0, seite(ton(np.full(n, hz([-24, -12, -17, -5, 0, 4][q]))) * h ** 2, [0, 0, -.4, .4, -.2, .2][q]), .12))
            return himmel(mische(*t), .2, 2.6)
    @klang("amboss_aaah", 1, -11, 0.0, duckt=.6, ogg=True)
    def _(i): # ein einziges, erleichtertes Aaaah. Der Regen steckt schon darin: Stimme wird zu Wasser
        s = 20.0; n = int(s * SR); t = []
        for w, g, p in ((-24, 1.0, 0), (-17, .7, -.5), (-12, .8, .4), (-5, .35, .6), (0, .28, -.6)): x = auf(mund("haaah", [(0, hz(w) * 1.12), (.12, hz(w)), (.7, hz(w)), (1, hz(w) * .84)], .80 if w < -10 else 1.0, .15, .35, .012, {1: 5, 2: 7, 3: 6}, .5), int(8.5 * SR)); t.append((0, seite(tief(x, 2300) * bogen(len(x), [(0, 0), (.06, 1), (.4, .7), (1, 0)]), p), 1.8 * g))
        regen = lambda: (hoch(rausch(s), 900) * .5 + band(rausch(s), 350, 1500) * .7) * bogen(n, [(0, 0), (.10, .2), (.32, 1), (.72, .8), (1, 0)])
        t += [(0, weit(regen), .62), (.0, weit(lambda: tief(rausch(s), 150) * bogen(n, [(0, 0), (.1, .8), (.3, 1), (.75, .5), (1, 0)])), .7), (1.2, koernig(18.3, 70, lambda u: tropfen(penta(int(zf(2, 15)))) * zf(.1, .7), lambda u: np.sin(np.pi * u) ** .5, 1.0), .45)]
        for q, (b, ak) in enumerate(((-24, (0, 4, 7)), (-31, (0, 5, 9)), (-24, (0, 4, 7)))): t += [(1.0 + 6 * q, orch().streicher(hz(h - 12), 7.2, 2.2, 2.6, 4, .7), .13) for h in ak] + [(1.0 + 6 * q, orch().streicher(hz(b), 7.2, 2.2, 2.6, 4, .7), .16)]
        return himmel(mische(*t), .2, 3.2)
    @klang("tropfen_danach", 1, -36, 0, True, ogg=True)
    def _(i): # vereinzelt. Dazwischen nichts, auch kein Wind
        s = 12.0; y = np.zeros((int(s * SR), 2))
        for a, k, g, p in ((.8, 7, .8, .2), (2.9, 9, .5, .8), (3.25, 5, .35, .3), (5.6, 8, .7, .6), (7.4, 4, .5, .1), (9.1, 10, .4, .9), (9.9, 7, .6, .5)): x = raum2(mische((0, blase(penta(k) * .5, .22, .008, .55, .45, .07, .5, .4, .2), 1)), 2.6, .45, 3000); [kreis_dazu(y[:, c], a, x[:, c], g * (p if c else 1 - p)) for c in (0, 1)]
        return y
    @klang("spiegel_ring", 1, -20, 0.0, ogg=True)
    def _(i): # der Fuß tippt ins Wasser. Ein Ton, der nicht enden will, und in ihm schon die nächste Schicht
        s = 9.0; n = int(s * SR); t = [(0, blase(262, .3, .01, .5, .4, .12, .4, .6), .55)]
        for f, g, p, sch in ((261.6, 1, 0, .31), (392, .5, -.6, .23), (523.3, .35, .6, .41), (784, .18, .2, .57), (1174.7, .08, -.3, .73)): t.append((.02, seite((ton(np.full(n, f)) + ton(np.full(n, f + sch))) * bogen(n, [(0, 0), (.03, 1), (.35, .7), (1, 0)]) ** 1.5, p), .4 * g))
        return raum2(mische(*t), 4.0, .4, 3600)
