"""Klänge des Haarspraywalds (Schicht 11, Rocko): alles bricht wie Glas, hell und in Tönen, und alles hat Platz für den Schlag. Wird von klaenge.py geladen."""
from rocko import *
from salz import harfe

LEITER = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]
def scherbe(f, ab=0.05): return moden(0.3, [(f, 1, ab), (f * 2.76, .5, ab * .4), (f * 5.4, .25, ab * .15)], 0.0002)
def klirren(s, je_s, tief_=7, hoch_=18, nach=1.7): return koernig(s, je_s, lambda u: scherbe(penta(int(zf(tief_, hoch_))) * zf(.99, 1.01), zf(.012, .06)) * zf(.08, .7), lambda u: (1 - u) ** nach, 1.0)
def heult(f, s, ein=0.35):
    """Rückkopplung: aus dem Nichts schwillt ein Ton an, kippt eine Oktave höher und pfeift."""
    n = int(s * SR); t = np.arange(n) / SR; v = f * (1 + .004 * np.sin(2 * np.pi * 5 * t)); k = np.clip((t / s - .45) * 4, 0, 1)
    return np.tanh((ton(v) * (1 - .6 * k) + ton(v * 2) * k + .3 * ton(v * 3) * k) * 2.2) * bogen(n, [(0, 0), (ein, 1), (.85, .8), (1, 0)])

def anmelden(klang):
    # ---------- Die Reihe zerspringt ----------
    for k in range(8):
        @klang("stachel_klirr_%d" % k, 1, -12, 0.0)
        def _(i, k=k):
            # Schlag, Ton, Splitterregen: jeder Schritt der Leiter regnet heller als der davor
            f = LEITER[k]; n = int(0.2 * SR)
            return raum2(dicht(mische((0, weit(lambda: hoch(rausch(.07), 1500) * huelle(int(.07 * SR), .0002, .009)), 1.1), (0, ton(np.linspace(340, 90, n)) * huelle(n, .0008, .04), .9), (0, moden(1.1, [(f, 1, .22), (f * 1.004, .6, .2), (f * 2, .4, .12), (f * 2.76, .5, .08), (f * 5.4, .3, .03)], .0003), 1.0), (.004, klirren(.75 + .06 * k, 90, 6 + k // 2, 15 + k), .8)), 1.5), .8, .13, 6500)
    @klang("stachel_riss", 4, -16, 0.03)
    def _(i):
        s = .32; knacks = koernig(s, 70, lambda u: moden(.04, [(zf(1500, 4200), 1, .004), (zf(4500, 8000), .6, .002)], .0002) * zf(.2, 1), lambda u: .3 + .7 * u, .8)
        return raum2(mische((0, knacks, .8), (0, knack(1200, 8000, .005), 1.1), (s - .04, scherbe(LEITER[i * 2], .09), .7), (0, holz(330 + 30 * i, .1), .7)), .5, .10, 6000)
    for k in range(4):
        @klang("glanz_%d" % (k + 1), 1, -27 if k < 3 else -21, 0.0)
        def _(i, k=k):
            if k < 3: return raum2(mische((0, harfe(LEITER[k] , 1.0, .012), .8), (0, tupf(LEITER[k] * 4, .004), .2)), 1.0, .2, 6500)
            return raum2(mische((0, harfe(1046.5, 1.8, .001), 1), (0, harfe(1567.98, 1.8, .001), .7), (0, harfe(2093, 1.4, .001), .5), (.02, koernig(.5, 50, lambda u: tupf(penta(int(zf(13, 20))), .02) * zf(.1, .6), lambda u: 1 - u, 1.0), .6)), 1.4, .22, 7000)

    # ---------- Kamm und Spray ----------
    @klang("kamm_hol", 1, -21, 0.05, bus="Hand")
    def _(i): s = .38; n = int(s * SR); return schlauch(mische((0, seite(wandernd(rausch(s), bogen(n, [(0, 350), (.7, 1400), (1, 900)]), 1.6) * bogen(n, [(0, 0), (.6, 1), (1, 0)]), np.linspace(-.6, .4, n)), 1), (.1, koernig(.22, 60, lambda u: moden(.06, [(1800 + 2600 * u, 1, .01)], .0002) * .35, breite=.4), .5)), .2, 1.5)
    def kammschlag(i): n = int(.4 * SR); return mische((0, moden(.6, [(415 + 25 * i, 1, .05), (1120 + 60 * i, .8, .07), (2870, .6, .05), (5200, .35, .02)], .0002), .8), (0, knack(900, 9000, .007), 1.4), (0, saettigen(ton(65 * (1 + 3.2 * np.exp(-np.arange(n) / SR / .014))) * huelle(n, .0008, .09), 2.4), 1.3), (0, resonanz(rausch(.4), 420, 2) * huelle(n, .0006, .03), .9), (.012, klirren(.4, 70, 9, 17), .45))
    @klang("kamm_schlag", 3, -11, 0.03, bus="Hand")
    def _(i): return raum2(dicht(kammschlag(i), 1.7), .5, .09, 5500)
    @klang("kamm_genau", 1, -9.5, 0.0, bus="Hand")
    def _(i):
        # derselbe Schlag, und der Riese antwortet mit einem Akkord
        return raum2(dicht(mische((0, kammschlag(1), 1.0), (.004, seite(powerchord(130.81, .9), -.6), .30), (.004, seite(powerchord(130.81, .9), .6), .30), (.01, harfe(1046.5, 1.4, .001), .30), (.01, harfe(1318.5, 1.4, .001), .22), (.01, harfe(1568, 1.4, .001), .18)), 1.5), .9, .13, 6000)
    @klang("kamm_pling", 1, -17, 0.02, bus="Hand")
    def _(i): n = int(.7 * SR); f = bogen(n, [(0, 1318), (.12, 1318), (.5, 988), (1, 880)]); return schlauch(mische((0, (ton(f) + .4 * ton(f * 2.76) * huelle(n, .0005, .05)) * huelle(n, .0006, .2), .8), (0, knack(2000, 9000, .003), .6)), .3, 2)
    @klang("spray_schuettelt", 1, -17, 0.03, bus="Hand")
    def _(i): return schlauch(mische(*[(a + zf(0, .015), moden(.12, [(1350 * zf(.94, 1.06), 1, .02), (3300, .7, .012), (540, .6, .012)], .0002), zf(.6, 1)) for a in (0, .09, .17, .26, .34, .44, .5)], (.52, band(rausch(.12), 2500, 9000) * huelle(int(.12 * SR), .01, .04), .25)), .3, 1.6)
    @klang("spray_flamme", 1, -21, 0, True, bus="Hand")
    def _(i):
        s = 2.5; flackern = .7 + .3 * tief(np.tile(rausch(s / 5), 5)[:int(s * SR)], 14) * 9; flackern = np.clip(flackern, .3, 1.3)
        return kreis_rausch(s, lambda f: glocke(f, 5200, .55)) * .30 + kreis_rausch(s, lambda f: glocke(f, 260, .7) + .6 * glocke(f, 850, .6)) * flackern + .15 * kreis_welle(s, 65) * flackern
    @klang("spray_aus", 1, -19, 0.03, bus="Hand")
    def _(i): return schlauch(mische((0, band(rausch(.14), 1500, 8000) * huelle(int(.14 * SR), .001, .03), .4), (.05, blase(440, .15, .01, .45, .2, .07), 1.0)), .25, 1.4)

    # ---------- Splitter ----------
    @klang("lacksplitter", 6, -19, 0.05, leiter=[0, 2, 4, 7, 9, 12, 14, 16])
    def _(i): f = [1046.5, 1174.7, 1046.5, 1318.5, 1046.5, 1174.7][i]; return raum2(mische((0, scherbe(1046.5, .06), 1.0), (.02 + .01 * (i % 3), scherbe(f * 1.5, .03), .5), (0, knack(3000, 10000, .002), .5), (0, blase(523, .1, .007, .5, .2, .05, .3, .3, .3), .35)), .4, .1, 6500)
    @klang("splitter_rollen", 1, -25, 0, True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 3400, .6)) * .05 * (.7 + .3 * kreis_welle(s, 4))
        for _ in range(300): kreis_dazu(y, zf(0, s), scherbe(penta(int(zf(8, 18))), zf(.008, .03)), zf(.04, .6) ** 1.5)
        return y
    @klang("lack_schritt", 5, -20, 0.04)
    def _(i): return raum2(mische((0, moden(.12, [([640, 700, 590, 660, 740][i], 1, .014), (2300, .5, .006)], .0003), .8), (0, knack(1800, 9000, .004), .8), (.008, koernig(.14, 110, lambda u: tupf(zf(3000, 8000), .002) * zf(.1, .7), lambda u: 1 - u, .5), .8), (0, holz(190, .12), .8)), .4, .1, 5500)

    # ---------- Mühle und Bass ----------
    @klang("wickler_kreisel", 1, -23, 0, True)
    def _(i):
        s = 2.5; y = 0; w = .75 + .25 * kreis_welle(s, 10)
        for f, a in ((261.6, 1), (392, .7), (523.2, .5), (659.2, .25)): y = y + a * kreis_welle(s, int(round(f * s))) * w + a * .35 * kreis_welle(s, int(round(f * 2 * s)))
        return y * .4 + kreis_rausch(s, lambda f: glocke(f, 1046, .05) + glocke(f, 1568, .04)) * .35 * w + kreis_rausch(s, lambda f: glocke(f, 700, .7)) * .12
    @klang("box_an", 1, -12, 0.0)
    def _(i): n = int(.9 * SR); return raum2(mische((0, moden(.06, [(700, 1, .008), (1900, .8, .004), (4100, .5, .002)], .0002), 1.0), (.03, saettigen(ton(np.linspace(75, 50, n)) * huelle(n, .002, .10), 2.5), .8), (0, holz(300, .15), 1.2), (.05, np.tanh(3 * sum(ton(np.full(n, 50. * k)) / k for k in (1, 2, 3, 5))) * bogen(n, [(0, 0), (.1, 1), (.5, .5), (1, 0)]), .40), (.05, hoch(rausch(.9), 3000) * bogen(n, [(0, 0), (.1, 1), (1, 0)]), .05)), .5, .1, 4500)
    @klang("bassdrop_steigt", 1, -18, 0.0, duckt=0.25)
    def _(i):
        # Acht Schläge bei 96: Der Bass wird Schlag für Schlag dünner und höher, die Trommel verdoppelt sich, dann reißt es ab
        s = 5.0; n = int(s * SR); u = np.linspace(0, 1, n); v = .625
        f = 65.4 * 2 ** (np.minimum(np.floor(u * 8) , 7) * 3 / 12 + .25 * (u * 8 % 1)); x = saettigen(sum(ton(f * k) / k for k in range(1, 9)), 1.5); x = x - .92 * u * tief(x, 160); x = wandernd(x, 300 + 3600 * u ** 1.6, 1.2) * (.55 + .45 * (1 - (u * 8 % 1)))
        wind = weit(lambda: wandernd(rausch(s), 420 * 2 ** (u * 3.1), 2.5) * u ** 2); t = []; a = 0.0
        while a < s - .03: t.append((a, seite(trommel("snare")[:int(.16 * SR)], .3 * np.sin(a * 9)), .10 + .5 * (a / s) ** 1.5)); a += v / (1 if a < 2.5 else 2 if a < 3.75 else 4)
        return ende(mische((0, x * .5, .9), (0, wind, 1.0), *t)[:n], .01)
    @klang("bassdrop", 1, -6, 0.0, duckt=0.15)
    def _(i):
        n = int(2.2 * SR); sub = saettigen(ton(43.6 * (1 + 2.5 * np.exp(-np.arange(n) / SR / .03))) * huelle(n, .001, .85), 2.6); brumm = np.tanh(3 * tief(sum(ton(np.full(n, 65.41 * k * w)) / k for k in range(1, 12) for w in (1, 1.006)), 1700)) * huelle(n, .002, .8)
        return raum2(dicht(mische((0, sub, .85), (0, brumm, 1.1), (0, trommel("snare"), .9), (0, weit(lambda: band(rausch(.5), 700, 9000) * huelle(int(.5 * SR), .0005, .06)), .9), (.02, klirren(1.2, 60, 6, 15), .5)), 2.0), 1.4, .16, 4600)
    @klang("foen", 1, -20, 0, True)
    def _(i):
        s = 5.0; w = .8 + .2 * kreis_welle(s, 3); y = kreis_rausch(s, lambda f: glocke(f, 900, .8) + .35 * glocke(f, 3200, .6)) * w
        return y + .30 * (kreis_welle(s, 2616) + .5 * kreis_welle(s, 5232) + .3 * kreis_welle(s, 7848)) * (.6 + .4 * kreis_welle(s, 6)) + .10 * kreis_welle(s, 600)

    # ---------- Milben ----------
    @klang("dive_faengt", 1, -13, 0.0)
    def _(i): return raum2(mische(*[(abs(rng.normal(0, .06)), seite(tief(hoch(rausch(.12), 300), zf(1200, 2600)) * huelle(int(.12 * SR), .001, zf(.012, .03)), zf(-1, 1)), zf(.3, .9)) for _ in range(45)], (.02, blase(131, .4, .03, .4, 0, .2, .4, 1, .8), 1.0), (.12, chor("hoo", [[(0, 440), (.4, 659), (1, 523)], [(0, 330), (.4, 494), (1, 392)]], 14, .03, tempo=.6), .35)), .8, .13, 5000)
    @klang("milben_tragen", 1, -22, 0, True)
    def _(i):
        s = 2.5; y = np.zeros(int(s * SR)) # vier Schläge, auf jeden ein Hopp
        for k in range(4): x = mono(chor("hoP", [[(0, [392, 440, 392, 523][k]), (1, [392, 440, 392, 523][k])], [(0, [262, 262, 262, 330][k]), (1, 262)]], 12, .012, tempo=1.1)); kreis_dazu(y, k * .625, x / np.std(x) * .2, 1.0)
        for _ in range(110): kreis_dazu(y, zf(0, s), tief(rausch(.03), 1800) * huelle(int(.03 * SR), .001, .006), zf(.1, .5))
        return y
    @klang("milben_hey", 4, -13, 0.02)
    def _(i): return raum2(mische((0, chor("heI", [[(0, 523), (.25, [784, 880, 784, 1046][i]), (1, 587)], [(0, 392), (.25, [523, 587, 659, 659][i]), (1, 440)]], 34, .016, tempo=1.0, dehnen={1: 1.5}), 1.0), (.01, klatsch(12), .5)), .9, .14, 5500)
    for k in range(4):
        @klang("milben_zaehlen_%d" % k, 1, -14, 0.0)
        def _(i, k=k): h = [523, 523, 523, 784][k]; return raum2(chor(["aIns", "TswaI", "dRaI", "fia"][k], [[(0, h), (.3, h * 1.06), (1, h * .84)], [(0, h * .75), (.3, h * .79), (1, h * .63)]], 30, .014, tempo=.85, zisch=.35), .8, .13, 5500)
    @klang("milben_husten", 3, -21, 0.05)
    def _(i): return schlauch(mische(*[(a, mische((0, wandernd(rausch(.09), np.full(int(.09 * SR), 1900 + 200 * i), 2) * huelle(int(.09 * SR), .002, .018), 1.0), (.005, mund("əh", [(0, 700 + 60 * i), (1, 480)], 1.6, 1.3, .5), .7)), g) for a, g in ((0, 1), (.17 + .02 * i, .8), (.36, .5))[:3 - (i == 1)]]), .25, 1.6)
    @klang("baum_faellt", 1, -18, 0.0)
    def _(i): return raum2(mund("baaaaum-felT", [(0, 587), (.55, 740), (.68, 698), (.74, 587), (.85, 494), (1, 392)], 1.6, .55, .1, .02, {1: 1.3}), 1.8, .26, 4600)

    # ---------- Rocko ----------
    @klang("rocko_schnarcht", 3, -18, 0.03)
    def _(i):
        s = [1.9, 1.6, 2.2][i]; n = int(s * SR); u = np.linspace(0, 1, n); f = [55, 58, 49][i] * bogen(n, [(0, 1), (.7, 1.12), (1, .9)]); x = (np.arange(n) / SR * 0 + (np.cumsum(f) / SR) % 1); x = np.where(x < .35, np.sin(np.pi * x / .35), 0) + .4 * rausch(s) * (x < .4)
        y = np.tanh(wandernd(x, 260 + 240 * np.sin(np.pi * u), 3) * 3 + .8 * wandernd(x, 1100 + 300 * u, 5)); return raum2(mische((0, tief(y, 3400) * bogen(n, [(0, 0), (.25, .8), (.8, 1), (1, 0)]), 1), (s * .82, heult(523 if i != 1 else 659, .5), .06)), 2.2, .3, 3200)
    @klang("rocko_lacht", 1, -17, 0, True, bus="Hand")
    def _(i):
        s = 2.4; y = np.zeros(int(s * SR)) # Hähähä mit Rückkopplung: der Verstärker lacht mit
        for k in range(9): h = 165 * (1.35 - .05 * k); x = rocko_sagt("ha", [(0, h * 1.15), (1, h * .85)], .95, hauch=.35); kreis_dazu(y, k * .21, x / np.std(x) * .2, 1.0 - .05 * k)
        kreis_dazu(y, 1.7, heult(784, .7, .5), .10); kreis_dazu(y, .2, heult(1046, .5, .5), .05); return y
    @klang("rocko_nein", 1, -23, 0.0)
    def _(i): return raum2(mund("naaIn", [(0, 110), (.4, 104), (1, 82)], 1.06, .55, 1.6, dehnen={1: 1.2}, zisch=.5), 2.2, .3, 3600)
    @klang("rocko_danke", 1, -13, 0.0)
    def _(i):
        # durch Leder gehört, dahinter tobt die Halle
        x = mische((0, rocko_sagt("daaNkə", [(0, 165), (.4, 233), (1, 147)], .62), 1), (1.05, rocko_sagt("iia-waaT", [(0, 175), (.5, 165), (1, 147)], .72), .95), (1.95, rocko_sagt("suuPaaa", [(0, 196), (.35, 262), (1, 147)], .55), 1.05)); x = np.r_[x, np.zeros(SR)]; x = x[:, 0] if x.ndim > 1 else x
        echo = mische((0, x, 1), (.28, tief(x, 1500), .35), (.56, tief(x, 1000), .2)); n = len(echo); jubel = weit(lambda: resonanz(rausch(n / SR), 900, .8)[:n]) * bogen(n, [(0, .3), (.5, .5), (.62, 1), (1, .2)])[:, None]
        return raum2(np.stack([tief((echo if echo.ndim == 1 else echo[:, c]) + jubel[:, c] * .10, 1900, 1) for c in (0, 1)], 1), 2.0, .25, 2400)
    @klang("soundcheck", 1, -13, 0.0)
    def _(i):
        def durchs_mikro(x): x = np.tanh(band(x, 280, 4200) / np.std(x) * .7); return mische((0, x, 1), (.19, tief(x, 2200), .3), (.38, tief(x, 1500), .15))
        a = lambda: rocko_sagt("aIns", [(0, 147), (.4, 156), (1, 123)], .7); b = lambda: rocko_sagt("TswaI", [(0, 139), (1, 117)], .7)
        return raum2(mische((0, tupf(300, .01), .6), (.25, durchs_mikro(a()), 1), (.95, durchs_mikro(b()), 1), (2.05, durchs_mikro(a()), 1), (2.75, durchs_mikro(b()), 1), (3.2, heult(1046, .8, .4), .16), (4.1, durchs_mikro(rocko_sagt("hYaaT-man-miiS", [(0, 131), (.3, 147), (.7, 139), (1, 208)], .75)), 1)), 2.0, .2, 4200)
    @klang("publikum", 1, -23, 0, True)
    def _(i):
        s = 10.0; y = kreis_rausch(s, lambda f: glocke(f, 420, .7) + .4 * glocke(f, 1000, .5)) * (.55 + .2 * kreis_welle(s, 2, 1)) # vier Takte bei 96, die ganze Halle singt den Refrain
        for q in range(26):
            o = [-12, -12, 0][q % 3]; v = 2 ** (zf(-.3, .3) / 12)
            for a, d, h in REFRAIN: f = hz(h + o) * v; n = int(d * .625 * .95 * SR); x = norm_(wandernd(saettigen(ton(np.full(n, f)) + .6 * ton(np.full(n, 2 * f)) + .4 * ton(np.full(n, 3 * f)), 1.5), np.full(n, zf(480, 700)), 2)) * bogen(n, [(0, 0), (.2, 1), (.8, .8), (1, 0)]); kreis_dazu(y, a * .625 + zf(0, .07), x, .11)
        for _ in range(7): x = heult(zf(1800, 2600), .5, .3); kreis_dazu(y, zf(0, s), tief(x, 2600), .05)
        return kreis_filter(y, lambda f: 1 / (1 + (f / 1100) ** 3))
    @klang("reissverschluss", 1, -17, 0.0)
    def _(i):
        s = 4.0; t = []; a = 0.0
        while a < s: u = a / s; t.append((a, seite(moden(.03, [(900 + 1500 * u + zf(-60, 60), 1, .004), (3600 + 1500 * u, .7, .002), (300 + 200 * u, .5, .006)], .0002), np.clip(-1 + 2 * u, -1, 1)), .5 + .3 * u)); a += .030 - .019 * np.sin(np.pi * min(1, u * 1.1)) ** .7
        n = int(s * SR); return raum2(mische(*t, (0, seite(wandernd(rausch(s), np.linspace(700, 2600, n), 2) * bogen(n, [(0, 0), (.2, 1), (.9, 1), (1, 0)]), np.linspace(-1, 1, n)), .35), (3.95, moden(.5, [(1568, 1, .07), (2900, .6, .04), (523, .6, .03)], .0002), 1.6)), 1.2, .16, 5000)
    @klang("sofa", 1, -7.5, 0.0, duckt=0.3)
    def _(i):
        n = int(1.2 * SR); feder = [(.10 + zf(0, .5), moden(.5, [((f := zf(170, 420)), 1, .09), (f * 2.3, .5, .05), (f * 5.1, .3, .02)], .0006), zf(.08, .25)) for _ in range(9)]
        return raum2(dicht(mische((0, saettigen(ton(48 * (1 + 2 * np.exp(-np.arange(n) / SR / .03))) * huelle(n, .003, .22), 2.4), 1.4), (0, resonanz(rausch(1.2), 260, 1.5) * huelle(n, .002, .07), 1.5), (.03, weit(lambda: wandernd(rausch(1.2), bogen(n, [(0, 1800), (1, 400)]), 1.2) * huelle(n, .01, .2)), .7), *feder, (.55, ballon_leder(), .3)), 1.7), 1.6, .18, 3600)
    def ballon_leder(): n = int(.6 * SR); return saettigen(ton(bogen(n, [(0, 220), (.4, 310), (1, 190)]) * (1 + .03 * ton(np.full(n, 31.)))), 2) * np.clip(ton(np.linspace(38, 22, n)), 0, 1) * bogen(n, [(0, 0), (.2, 1), (1, 0)])
    @klang("finger_akkord", 1, -9, 0.0, duckt=0.4)
    def _(i):
        t = [(.035 * k, seite(powerchord(f, 2.6, toene=(1,), dreck=6), -.7 + .28 * k), .5) for k, f in enumerate((65.41, 98, 130.81, 164.81, 196, 261.63))]
        return raum2(dicht(mische(*t, (0, klirren(.8, 60, 7, 16), .5), (1.6, heult(1046, 1.4, .5), .10), (0, holz(130, .2), .8)), 1.4), 2.0, .2, 4800)
    @klang("spray_riese", 1, -10, 0.0)
    def _(i):
        s = 3.0; n = int(s * SR); return raum2(mische((0, moden(.3, [(180, 1, .04), (420, .6, .03)], .0004), 1.2), (.1, weit(lambda: (band(rausch(s), 900, 5200) * .5 + wandernd(rausch(s), bogen(n, [(0, 3000), (.1, 3600), (.9, 2900), (1, 1200)]), .9) + .7 * resonanz(rausch(s), 210, 1.5)) * bogen(n, [(0, 0), (.03, 1), (.85, .85), (.93, .2), (1, 0)])), 1.0), (3.1, blase(147, .3, .02, .4, 0, .15), .6)), 1.4, .16, 5500)

    # ---------- Die Tolle ----------
    @klang("tolle_faellt", 1, -13, 0.0, duckt=0.2)
    def _(i):
        s = 4.0; n = int(s * SR); knarz = []; a = .1
        while a < s: u = a / s; knarz.append((a, moden(.25, [(150 + 120 * u + zf(-20, 20), 1, .04), (410 + 300 * u, .7, .03), (1500 + 900 * u, .5, .012)], .0004), .3 + .5 * u)); a += .24 * (1 - u) ** 1.3 + .022
        singt = seite(sum(ton(f * bogen(n, [(0, 1), (.6, .97), (1, .7)])) for f in (523.25, 784, 1318)) * bogen(n, [(0, 0), (.5, .4), (1, 1)]) * (1 + .5 * ton(np.full(n, 7.))), 0)
        luft = weit(lambda: wandernd(rausch(s), 250 + 1900 * np.linspace(0, 1, n) ** 3, 1.4) * np.linspace(0, 1, n) ** 2.5); return ende(mische(*knarz, (0, singt, .05), (0, luft, 1.3)), .02)
    @klang("tolle_bricht", 1, -6, 0.0, duckt=0.0)
    def _(i):
        # von vorn nach hinten in einer Welle: zwei Oktaven Tonleiter, jede Stufe zerspringt
        t = []; h = [0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23, 24]
        for k, q in enumerate(h): f = hz(q); t += [(.12 + .155 * k, seite(moden(1.4, [(f, 1, .28), (f * 2, .4, .15), (f * 2.76, .4, .07)], .0003), np.clip(-.9 + 1.8 * k / 14, -1, 1)), .6), (.12 + .155 * k, seite(hoch(rausch(.06), 1800) * huelle(int(.06 * SR), .0002, .008), np.clip(-.9 + 1.8 * k / 14, -1, 1)), .7)]
        n = int(1.2 * SR); wucht = saettigen(ton(45 * (1 + 3 * np.exp(-np.arange(n) / SR / .025))) * huelle(n, .001, .25), 2.5); ak = [(.12 + .155 * 14, harfe(f, 2.6, .001), .4) for f in (1046.5, 1318.5, 1568, 2093)]
        return raum2(dicht(mische((0, wucht, 1.6), (0, weit(lambda: band(rausch(.4), 500, 9000) * huelle(int(.4 * SR), .0005, .06)), 1.2), *t, *ak, (.1, koernig(3.0, 90, lambda u: scherbe(penta(int(5 + 10 * u + zf(0, 4))), zf(.015, .06)) * zf(.1, .6), lambda u: .4 + .6 * np.sin(np.pi * u), 1.0), .8)), 1.5), 2.0, .2, 6000)
    @klang("scherbe_faehrt", 1, -20, 0, True)
    def _(i):
        s = 2.5; y = kreis_rausch(s, lambda f: glocke(f, 2400, .5) + .6 * glocke(f, 700, .5)) * (.7 + .3 * kreis_welle(s, 5)) + .25 * kreis_rausch(s, lambda f: glocke(f, 1568, .015) + glocke(f, 2349, .012)) * (.5 + .5 * kreis_welle(s, 3))
        for _ in range(60): kreis_dazu(y, zf(0, s), scherbe(penta(int(zf(9, 17))), .02), zf(.1, .5))
        return y
    @klang("platsch", 1, -8, 0.0, duckt=0.4)
    def _(i):
        n = int(1.1 * SR); return raum2(dicht(mische((0, blase(98, .7, .04, .35, 0, .3, .9, 1.2, 1.2), 1.5), (0, weit(lambda: wandernd(rausch(1.1), bogen(n, [(0, 2600), (.2, 900), (1, 250)]), .9) * huelle(n, .002, .16)), 1.3), (0, saettigen(ton(np.linspace(150, 38, n)) * huelle(n, .001, .2), 2), 1.0), *[(zf(.2, 1.0), seite(blase(zf(180, 520), .2, .02, .4, 0, .1), zf(-.9, .9)), zf(.15, .45)) for _ in range(12)], (.05, koernig(1.2, 40, lambda u: tupf(penta(int(zf(12, 19))), .03) * zf(.05, .3), lambda u: 1 - u, 1.0), .6)), 1.6), 1.2, .15, 4200)

def norm_(x): return x / (np.std(x) + 1e-9) * .2
