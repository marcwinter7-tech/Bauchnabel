"""Klänge des Glitzermoors (Schicht 12, Rocko): lila Pudding, Discokugel, Tanzplatten, die Bühnenkugel und Rockos Nieser. Wird von klaenge.py geladen."""
from rocko import *
from salz import harfe
from schlote import ballon, orgel
from haarspray import klirren, scherbe, heult

PLATTE = [261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25]
def glitzer(s, je_s=60, lo=10, hi=20): return koernig(s, je_s, lambda u: tupf(penta(int(zf(lo, hi))), zf(.004, .03)) * zf(.06, .5), lambda u: (1 - u) ** 1.3, 1.0)
def schlorp(f, s): n = int(s * SR); return raum2(mische(*[(s * .55 * k / 7 + zf(0, .03), seite(blase(f * (.7 + .09 * k) * zf(.9, 1.1), .28, .025, .35, .2, .13, .6, 1.0, .9), zf(-.5, .5)), .5 + .07 * k) for k in range(8)], (0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 300), (.7, 900), (1, 1900)]), 2) * bogen(n, [(0, 0), (.5, .8), (.8, 1), (1, 0)]) * (.6 + .4 * ton(np.linspace(9, 19, n)))), 1.0), (s * .8, blase(f * 1.5, .3, .02, .3, .3, .14, 1.0, 1.0, .8), 1.2)), .8, .13, 4200)

def anmelden(klang):
    # ---------- Moor ----------
    @klang("moor_blubbert", 1, -28, 0, True)
    def _(i):
        s = 6.0; y = kreis_rausch(s, lambda f: glocke(f, 170, .6)) * .10 * (.7 + .3 * kreis_welle(s, 3))
        for _ in range(17): f = zf(90, 260); kreis_dazu(y, zf(0, s), blase(f, .4, zf(.03, .06), .4, 0, .16, .15, .8, .4), zf(.3, 1))
        for _ in range(26): kreis_dazu(y, zf(0, s), tupf(penta(int(zf(12, 19))), .03), zf(.03, .12))
        return y
    @klang("moor_schritt", 5, -18, 0.05)
    def _(i): f = [150, 170, 135, 160, 185][i]; n = int(.3 * SR); return raum2(mische((0, tief(wandernd(rausch(.3), bogen(n, [(0, 900), (.4, 380), (1, 1100)]), 2), 2600) * bogen(n, [(0, 0), (.1, 1), (.5, .3), (.75, .7), (1, 0)]), .9), (0, ton(np.linspace(120, 60, n)) * huelle(n, .002, .06), .8), (.17, blase(f * 1.8, .16, .014, .45, .2, .07, .6, .6, .7), .9), (.18, glitzer(.2, 40), .4)), .4, .09, 4200)
    @klang("moor_plopp", 3, -14, 0.04)
    def _(i): f = [262, 294, 330][i]; return raum2(mische((0, blase(f, .3, .02, .3, .2, .13, 1.3, 1.0, .9), 1.2), (.02, glitzer(.5, 70), .6), (.1, blase(f * 1.5, .15, .01, .5, 0, .06), .35)), .5, .10, 5000)

    # ---------- Tanzfläche ----------
    for k in range(8):
        @klang("platte_%d" % k, 1, -16, 0.0)
        def _(i, k=k):
            # elektrische Orgel, die einmal leuchtet: weich an, Lautsprecher dreht sich
            n = int(.75 * SR); t = np.arange(n) / SR; f = PLATTE[k]; z = 1 + .004 * np.sin(2 * np.pi * 6.4 * t); y = sum(a * ton(f * r * z) for r, a in ((1, 1), (.5, .45), (2, .55), (3, .22), (4, .18), (6, .05))) * bogen(n, [(0, 0), (.012, 1), (.35, .55), (1, 0)])
            return raum2(mische((0, seite(y, .5 * np.sin(2 * np.pi * 6.4 * t)), 1.0), (0, tupf(f * 4, .006), .35), (0, ton(np.linspace(140, 70, 5000)) * huelle(5000, .001, .035), .5)), .5, .11, 5500)
    @klang("stampfer", 3, -11, 0.03)
    def _(i): n = int(.45 * SR); return raum2(dicht(mische((0, saettigen(ton([52, 55, 49][i] * (1 + 3 * np.exp(-np.arange(n) / SR / .018))) * huelle(n, .0008, .13), 2.4), 1.3), (0, resonanz(rausch(.45), 330, 2) * huelle(n, .0006, .035), 1.1), (0, knack(900, 7000, .006), .7), (.03, glitzer(.7, 110), .9), (0, harfe([1046.5, 1174.7, 784][i], .8, .001), .16)), 1.6), .7, .12, 5500)
    @klang("klumpen_trocknet", 1, -28, 0, True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 3800, .6)) * .04
        for _ in range(230): f = zf(1400, 5200); kreis_dazu(y, zf(0, s), moden(.03, [(f, 1, zf(.001, .005)), (f * .4, .4, .004)], .0002), zf(.05, 1) ** 2)
        return y
    @klang("klumpen_fump", 4, -12, 0.03)
    def _(i): f = [98, 110, 87, 104][i]; n = int(.5 * SR); return raum2(dicht(mische((0, blase(f, .4, .02, .5, 0, .13, .7, 1.2, 1.1), 1.3), (0, weit(lambda: wandernd(rausch(.5), bogen(n, [(0, 2200), (.3, 900), (1, 400)]), 1.1) * huelle(n, .001, .07)), 1.0), (0, koernig(.25, 90, lambda u: holz(zf(500, 1500), .04) * zf(.2, .7), lambda u: 1 - u), .8), (.05, glitzer(1.0, 90), .8)), 1.4), .8, .13, 5000)

    # ---------- Discokugel ----------
    @klang("kugel_wurf", 1, -17, 0.03, bus="Hand")
    def _(i): s = .6; n = int(s * SR); return schlauch(mische((0, wandernd(rausch(s), bogen(n, [(0, 500), (.3, 1900), (1, 1200)]), 2) * bogen(n, [(0, 0), (.25, 1), (1, 0)]) * (.7 + .3 * ton(np.full(n, 23.))), 1), (0, ton(np.linspace(600, 1500, n)) * bogen(n, [(0, 0), (.3, .12), (1, 0)]), 1), (.05, glitzer(.4, 40), .4)), .25, 1.7)
    @klang("kugel_haengt", 1, -15, 0.02)
    def _(i): return raum2(mische((0, moden(.7, [(1046, 1, .09), (1580, .7, .07), (2890, .6, .05), (4700, .3, .02)], .0002), 1), (0, holz(280, .15), 1.0), (.07, moden(.3, [(1318, 1, .04), (3300, .4, .02)], .0002), .4)), .8, .15, 5500)
    @klang("kugel_klappt", 1, -15, 0.02)
    def _(i): return raum2(mische(*[(.028 * k, seite(moden(.12, [(900 + 90 * k, 1, .008), (2300 + 150 * k, .6, .004)], .0002), -.8 + .12 * k), .45 + .03 * k) for k in range(14)], (.40, harfe(1046.5, 1.5, .001), .45), (.40, harfe(1318.5, 1.5, .001), .35), (.40, glitzer(.8, 70), .7), (.39, blase(196, .25), .8)), .9, .15, 6000)
    @klang("kugel_dreht", 1, -29, 0, True)
    def _(i):
        s = 60 / 112 * 8; y = np.zeros(int(s * SR)) # acht Schläge bei 112, die Plättchen klimpern im Raster
        for k in range(64): kreis_dazu(y, k * s / 64 + zf(0, .012), moden(.4, [(penta(int(zf(9, 17))), 1, .07)], .0004), zf(.15, .7) * (1.3 if k % 8 == 0 else .8))
        return y + kreis_rausch(s, lambda f: glocke(f, 2093, .02)) * .03

    # ---------- Tank und Filter ----------
    @klang("matsch_bloerp", 3, -14, 0.05, bus="Hand")
    def _(i): s = [.42, .5, .36][i]; n = int(s * SR); f = bogen(n, [(0, [110, 98, 131][i]), (.3, 150), (1, 72)]) * (1 + .1 * ton(np.full(n, 27.))); return schlauch(mische((0, (tief(saettigen(sum(ton(f * k) / k for k in range(1, 9)), 2), 900) + .8 * wandernd(rausch(s), f * 4, 3)) * np.clip(.4 + ton(np.linspace(24, 13, n)), 0, 1.3) * bogen(n, [(0, 0), (.08, 1), (.7, .7), (1, 0)]), 1), (.03, blase(175, .25, .03, .35, .2, .12), .8), (s * .8, blase(262, .12, .01, .4, 0, .05), .5)), .25, 1.7)
    @klang("filter_an", 1, -16, 0.0, bus="Hand")
    def _(i): n = int(1.6 * SR); return schlauch(mische((0, moden(.05, [(1500, 1, .005), (3300, .5, .003)], .0002), .8), *[(.1 + .13 * k + zf(0, .05), blase(zf(260, 420) * (1 + .05 * k), .16, .014, .45, .3, .07, .3, .6, .7), .5) for k in range(9)], (.1, band(rausch(1.6), 1500, 7000) * bogen(n, [(0, 0), (.1, .4), (.75, 1), (1, 0)]) * (.7 + .3 * ton(np.full(n, 14.))), .22), (1.45, harfe(1046.5, .8, .002), .3), (1.52, harfe(1568, .8, .002), .3)), .25, 2)
    @klang("komet", 3, -14, 0.04, bus="Hand")
    def _(i):
        s = .55; n = int(s * SR); f = [784, 880, 659][i]; return schlauch(mische((0, blase(f / 2, .15, .01, .5, 0, .07, 1, .8, .8), 1.0), (0, seite(wandernd(rausch(s), bogen(n, [(0, 5200), (1, 1800)]), 2.5) * huelle(n, .004, .16), np.linspace(-.1, .5, n)), .8), (.01, koernig(s, 80, lambda u: moden(.15, [(f * 2 * [1, 1.25, 1.5, 2][int(zf(0, 4))] * (1 - .3 * u), 1, .025)], .0003) * .4, lambda u: 1 - u, .9), .9)), .22, 1.6)
    @klang("gleiten", 1, -23, 0, True)
    def _(i): s = 4.0; return kreis_rausch(s, lambda f: glocke(f, 1900, .5) + .4 * glocke(f, 4600, .4)) * (.75 + .25 * kreis_welle(s, 6)) + kreis_rausch(s, lambda f: glocke(f, 1046.5, .012) + .7 * glocke(f, 1568, .01) + .5 * glocke(f, 2093, .01)) * .30 * (.6 + .4 * kreis_welle(s, 5, 1))
    @klang("bombe_platzt", 1, -9.5, 0.0, duckt=0.6)
    def _(i): n = int(1.6 * SR); return raum2(dicht(mische((0, weit(lambda: hoch(rausch(.1), 1500) * huelle(int(.1 * SR), .0002, .012)), 1.3), (0, klirren(.5, 120, 8, 18), 1.0), (0, saettigen(ton(np.linspace(170, 45, n)) * huelle(n, .001, .12), 2), 1.1), (.06, weit(lambda: hoch(rausch(1.6), 3500) * bogen(n, [(0, 0), (.06, 1), (.3, .4), (1, 0)])), .45), (.08, glitzer(2.0, 110), 1.0), *[(.05 + .05 * k, harfe(f, 1.6, .001), .18) for k, f in enumerate((784, 1046.5, 1318.5, 1568))]), 1.4), 1.5, .18, 6500)

    # ---------- Milben und Moorgeschichten ----------
    @klang("roadies", 4, -17, 0.03)
    def _(i): w, d, m = [("hoP", None, [(0, 165), (1, 147)]), ("unT-aP", None, [(0, 175), (.6, 165), (1, 123)]), ("haaP", None, [(0, 196), (1, 147)]), ("PasT", {1: 1.4}, [(0, 165), (1, 110)])][i]; return raum2(chor(w, [m, [(t, f * 1.26) for t, f in m]], 5, .02, (1.05, 1.25), .8, d, .3), .6, .12, 4200)
    @klang("klebeband", 1, -15, 0.03)
    def _(i): s = .55; n = int(s * SR); return schlauch(mische((0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 1300), (.8, 3400), (1, 4200)]), 1.4)) * ((.35 + .65 * np.clip(ton(bogen(n, [(0, 70), (1, 150)])), 0, 1)) * bogen(n, [(0, 0), (.05, 1), (.95, .9), (1, 0)]))[:, None], 1), (s, knack(1200, 9000, .005), 1.4)), .25, 1.5)
    @klang("konfetti", 1, -12, 0.02)
    def _(i): n = int(.9 * SR); return raum2(mische((0, knack(700, 9000, .008), 1.5), (0, ton(np.linspace(500, 90, 5000)) * huelle(5000, .0005, .03), 1.2), (.03, weit(lambda: band(rausch(.9), 2500, 9000) * huelle(n, .02, .22)), .35), (.05, glitzer(1.4, 90, 8, 18), .9), (.02, ballon(700, 1150, .3), .25)), .8, .14, 6000)
    @klang("schunkeln", 1, -22, 0, True)
    def _(i):
        s = 60 / 112 * 4; y = kreis_rausch(s, lambda f: glocke(f, 260, .6)) * .10 * (.5 + .5 * kreis_welle(s, 1)) # hin zwei Schläge, zurück zwei Schläge
        for k in range(2):
            for q in range(26): u = q / 26; kreis_dazu(y, k * s / 2 + .06 + u * .75, moden(.12, [((220 + 90 * k) * (1 + .5 * u), 1, .02), ((560 + 160 * k) * (1 + .4 * u), .7, .012), (1700, .3, .005)], .0004), .5 * np.sin(np.pi * u) + .05)
            kreis_dazu(y, k * s / 2 + .85, mono(schlorp(150 + 40 * k, .45)), .35)
        return y
    @klang("handschuh", 1, -14, 0.0)
    def _(i):
        n = int(2.0 * SR); f = bogen(n, [(0, 520), (.2, 900), (.5, 700), (.7, 1200), (1, 500)]) * (1 + .06 * ton(np.full(n, 11.)) + .03 * ton(np.full(n, 31.))); pf = seite((saettigen(ton(f) + .5 * ton(f * 2.01), 2) * .6 + .8 * wandernd(rausch(2.0), f * 2, 5)) * bogen(n, [(0, 0), (.04, 1), (.8, .7), (1, 0)]), .9 * np.sin(np.linspace(0, 15, n)))
        return raum2(mische((0, blase(165, .35, .03, .3, .2, .16, 1, 1, 1), 1.3), (.45, ballon(300, 720, .7), .7), (1.3, blase(523, .15), .5), (1.6, pf, .7)), .9, .14, 5000)
    @klang("schnipsen", 2, -9, 0.0)
    def _(i): n = int(.9 * SR); f = [820, 700][i]; return raum2(dicht(mische((0, moden(.3, [(f, 1, .02), (f * 1.9, .7, .012), (f * 3.4, .5, .006)], .0002), 1.2), (0, knack(700, 7000, .006), 1.2), (0, saettigen(ton(np.linspace(150, 42, n)) * huelle(n, .001, .14), 2.2), 1.1), (.02, weit(lambda: wandernd(rausch(.9), bogen(n, [(0, 2000), (1, 200)]), .9) * huelle(n, .004, .16)), .9)), 1.7), 2.0, .22, 4200)
    @klang("applaus_klein", 1, -18, 0.0)
    def _(i):
        s = 3.0; kl = koernig(s, 130, lambda u: (resonanz(rausch(.05), zf(1500, 3200), 3) + .3 * rausch(.05)) * huelle(int(.05 * SR), .0004, zf(.005, .012)) * zf(.2, 1), lambda u: min(1, u * 8) * (1 - u) ** .7, 1.0)
        return raum2(mische((0, kl, 1), (.15, chor("juhuu", [[(0, 659), (.5, 988), (1, 784)], [(0, 523), (.5, 784), (1, 659)]], 9, .15, tempo=.8), .25), (1.1, chor("jeeI", [[(0, 784), (1, 659)]], 6, .1, tempo=.7), .2)), .9, .14, 5500)

    # ---------- Der letzte Tanz ----------
    for k in range(4):
        @klang("kugel_schlorp_%d" % k, 1, -10, 0.0)
        def _(i, k=k): return mische((0, dicht(schlorp(98 * 2 ** ([0, 2, 4, 7][k] / 12), .8 + .12 * k), 1.5), 1.0), (.55 + .1 * k, glitzer(.8, 40 + 30 * k), .3 + .1 * k))
    @klang("alles_trocknet", 1, -9, 0.0, duckt=0.35)
    def _(i):
        # Zehn Sekunden Sonnenaufgang: jede Sekunde eine Stufe höher, alles knistert trocken, dann steht der volle Akkord
        s = 10.0; n = int(s * SR); t = np.arange(n) / SR; y = np.zeros((n, 2))
        for k, f in enumerate([65.41, 130.81, 196, 261.63, 329.63, 392, 523.25, 659.25, 783.99, 1046.5, 1318.5, 1568]):
            h = np.clip((t - .72 * k) / 1.1, 0, 1) ** 1.4 * np.clip((s - t) / .5, 0, 1); y += seite((ton(np.full(n, f)) + .5 * ton(np.full(n, f * 1.003)) + .25 * ton(np.full(n, f * 2))) * h * (.8 + .2 * np.sin(2 * np.pi * 1.8667 * t + k)), .8 * np.sin(k * 2.2)) * .5 * (1 - .055 * k)
        kn = koernig(s, 60, lambda u: moden(.04, [(zf(1200, 5000), 1, .004)], .0002) * zf(.1, .6), lambda u: .3 + .7 * np.sin(np.pi * u), 1.0); gl = koernig(s, 45, lambda u: harfe(penta(int(zf(6, 10) + 8 * u)), .5, .001) * zf(.05, .3), lambda u: u, 1.0)
        return raum2(mische((0, y, 1), (0, kn, .5), (0, gl, .9), (0, weit(lambda: wandernd(rausch(s), 300 * 2 ** (np.linspace(0, 1, n) * 4), 1.6) * np.linspace(0, 1, n) ** 1.5 * np.clip((s - t) / .3, 0, 1)), .5)), 2.5, .22, 6000)
    @klang("seil_pling", 1, -20, 0.0)
    def _(i): return raum2(mische((0, saite(1318.5, .9, .8, .996), .8), (0, knack(2500, 9000, .003), .5), (.02, saite(659, .6, .5, .99), .3)), 1.6, .25, 6000)
    @klang("boden_schach", 1, -8, 0.0, duckt=0.3)
    def _(i):
        t = []; v = 60 / 112 / 4 # von innen nach außen, sechzehntelgenau, immer mehr Platten zugleich
        for k in range(22):
            for q in range(1 + k // 6): p = zf(-1, 1) * min(1, .2 + k / 16); t.append((k * v + q * .02, seite(mische((0, moden(.4, [(PLATTE[(k + q * 2) % 8] * 2, 1, .06), (PLATTE[(k + q * 2) % 8] * 5.5, .5, .02)], .0002), .8), (0, knack(900, 9000, .006), .9), (0, ton(np.linspace(260, 80, 4000)) * huelle(4000, .0008, .03), .8)), p), .6))
        return raum2(dicht(mische(*t, (0, klirren(3.0, 80, 7, 17, .5), .7)), 1.4), 1.6, .18, 5500)
    @klang("ring_tiefer_ton", 1, -9, 0.0, duckt=0.0)
    def _(i):
        s = 6.0; n = int(s * SR); return raum2(mische((0, moden(s, [(65.41, 1, 2.2), (65.6, .7, 2.0), (130.81, .8, 1.8), (196.5, .45, 1.2), (263, .3, .9), (393, .16, .5), (712, .10, .2), (1180, .06, .08)], .012), 1.0), (0, resonanz(rausch(.3), 300, 1.5) * huelle(int(.3 * SR), .002, .04), .6), (.02, weit(lambda: wandernd(rausch(s), np.full(n, 131.), 30) * np.exp(-np.arange(n) / SR / 1.5)), .8)), 3.5, .28, 2600)

    # ---------- Rocko niest ----------
    @klang("rocko_niest_0", 1, -12, 0.0, bus="Nieser", duckt=0.4)
    def _(i): return raum2(mische((0, rocko_sagt("haaaa", [(0, 131), (1, 175)], .42, hauch=.8), 1.0), (.25, seite(powerchord(98, 1.8), -.6), .22), (.25, seite(powerchord(98, 1.8), .6), .22)), 1.8, .18, 4600)
    @klang("rocko_niest_1", 1, -10, 0.0, bus="Nieser", duckt=0.2)
    def _(i): return raum2(mische((0, rocko_sagt("haaaaaa", [(0, 147), (1, 262)], .40, hauch=.9), 1.0), (.2, seite(powerchord(116.54, 2.0), -.6), .26), (.2, seite(powerchord(116.54, 2.0), .6), .26), (.6, seite(heult(1174.7, 1.6), .5), .12), (.9, seite(heult(1568, 1.3), -.5), .10)), 1.8, .18, 5000)
    @klang("rocko_niest_2", 1, -5, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        n = int(2.6 * SR); wind = weit(lambda: (wandernd(rausch(2.6), bogen(n, [(0, 4200), (.1, 2200), (1, 260)]), .8) + .5 * wandernd(rausch(2.6), bogen(n, [(0, 7000), (1, 900)]), 1.2)) * huelle(n, .002, .5)); sub = saettigen(ton(41 * (1 + 3 * np.exp(-np.arange(n) / SR / .03))) * huelle(n, .001, .4), 2.4)
        ak = [(.03, seite(powerchord(f, 3.4, toene=(1, 1.5, 2, 2.5)), p), .5) for f, p in ((65.41, -.8), (65.41, .8), (130.81, 0))]
        return raum2(dicht(mische((0, rocko_sagt("TSiiiii", [(0, 440), (.15, 523), (1, 196)], .55, hauch=.5), 1.3), (0, wind, 1.6), (0, sub, 1.4), (0, trommel("snare"), 1.0), (.05, trommel("becken"), .5), *ak, (.4, klirren(1.4, 40, 8, 17), .4)), 1.8), 2.4, .22, 5200)
    @klang("rocko_rueckkopplung", 1, -19, 0.0)
    def _(i):
        s = 5.0; n = int(s * SR); t = np.arange(n) / SR; y = sum(seite(ton(np.full(n, f * w)) * np.clip((t - a) / .8, 0, 1) * np.exp(-np.clip(t - a - .8, 0, 9) / z), p) * g for f, a, z, p, g, w in ((1046.5, 0, 1.6, -.4, 1, 1), (1568, .5, 1.4, .5, .5, 1), (2093, 1.1, .9, 0, .25, 1), (1046.5, 0, 1.6, .4, .6, 1.002)))
        return raum2(mische((0, np.tanh(y * 1.2), .8)), 2.5, .25, 5000)
    @klang("garderobe_ruft", 1, -20, 0.0)
    def _(i): x = mund("aləs-guuT---Rokoo", [(0, 123), (.25, 110), (.45, 123), (.6, 104), (.72, 131), (1, 196)], .98, .85, .15, dehnen={1: .9}); return raum2(tief(x, 1100, 1) + .15 * tief(x, 2400), 1.2, .3, 1800)
