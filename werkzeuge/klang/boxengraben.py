"""Klänge des Boxengrabens (Schicht 14, Rocko): alles sitzt im Bauch, nichts im Ohr. Jeder Bass hat Holz und Stoff dabei, damit man ihn auch auf kleinen Lautsprechern hört. Wird von klaenge.py geladen."""
from rocko import *
from schlote import ballon, orgel
from haarspray import klirren, heult, LEITER
from rocko_unten import stampf

V = 60 / 128                                                      # ein Schlag
def wumm(f, s, holz_=1.0, luft=1.0):
    """Box schlägt aus: Luftkolben unten, Spanplatte in der Mitte, Stoff obenauf."""
    n = int(s * SR); u = np.arange(n) / SR
    kolben = saettigen(ton(f * (1 + 2.6 * np.exp(-u / .018))) * huelle(n, .0015, s * .28), 2.4)
    kasten = moden(min(s, .5), [(132, 1, .07), (208, .8, .05), (331, .5, .035), (540, .35, .02)], .0008); wolke = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 1500), (.12, 520), (1, 130)]), .9) * huelle(n, .003, s * .22))
    return mische((0, kolben, 1.25), (0, kasten, 1.8 * holz_), (0, wolke, .9 * luft), (0, band(rausch(.04), 700, 3800) * huelle(int(.04 * SR), .0004, .007), 1.4))
def halle(x, nach=1.6, anteil=.16): return raum2(x, nach, anteil, 3600)
def menge(zahl, s, dichte, lo=1200, hi=2800):
    """Viele einzelne Händchen, kein Rauschen."""
    return koernig(s, zahl, lambda u: (resonanz(rausch(.05), zf(lo, hi), 3) + .3 * rausch(.05)) * huelle(int(.05 * SR), .0004, zf(.005, .012)) * zf(.2, 1), dichte, 1.0)
def rufe(zahl, s, silben=("juhuu", "jeeI", "wuuu", "hujuu", "aaaa")):
    return [(zf(0, s) ** 1.0, seite(mund(silben[int(zf(0, len(silben)))], [(0, (h := zf(420, 900))), (zf(.3, .6), h * zf(1.2, 1.6)), (1, h * zf(.8, 1.1))], zf(1.4, 1.8), zf(.6, .95), .15), zf(-1, 1)), zf(.15, .5)) for _ in range(zahl)]

def anmelden(klang):
    # ---------- Basskanone ----------
    @klang("kanone_laedt", 1, -24, 0, True, bus="Hand")
    def _(i):
        # Die Membran holt auf jeden Schlag Luft, um einen herum wird es eng. Die Höhe zieht das Spiel mit der Ladung hoch
        s = 4 * V; n = int(s * SR); u = (np.arange(n) / n * 4) % 1; zug = np.sin(np.pi * u ** .6) ** 1.5
        return kreis_rausch(s, lambda f: glocke(f, 420, .45) + .5 * glocke(f, 1100, .4)) * (.15 + .85 * zug) + .5 * saettigen(kreis_welle(s, round(98 * s)) + .5 * kreis_welle(s, round(196 * s)) + .3 * kreis_welle(s, round(294 * s)), 2) * (.4 + .6 * zug) + .10 * kreis_welle(s, round(784 * s)) * zug
    for k in range(4):
        @klang("kanone_wumm_%d" % k, 1, -10.5 + 1.2 * k, .015, bus="Hand", **({"duckt": .6} if k == 3 else {}))
        def _(i, k=k): # k + 1 Schläge geladen
            t = [(0, wumm([58, 52, 47, 43][k], .7 + .3 * k), 1), (.06, koernig(.5 + .25 * k, 90, lambda u: tief(tupf(zf(300, 1600), .004), 2600) * zf(.1, .7), lambda u: (1 - u) ** 1.4, 1.0), .4 + .12 * k)]
            if k == 3: t += [(.004, seite(powerchord(65.41, .8, dreck=6), p), .18) for p in (-.7, .7)]
            return halle(dicht(mische(*t), 1.7), .7 + .3 * k, .12)
    @klang("kanone_klein", 3, -14, .03, bus="Hand")
    def _(i): return halle(dicht(wumm([82, 74, 88][i], .35, 1.3, .7), 1.6), .5, .10)
    for k in range(4):
        @klang("mantel_womp_%d" % k, 1, -13, .02)
        def _(i, k=k): # Filz beult aus und reißt, von unten nach oben immer heller
            f = [98, 110, 130.81, 146.83][k]; n = int(.5 * SR); return halle(dicht(mische((0, blase(f, .5, .035, .4, 0, .2, .4, 1.1, .9), 1.3), (0, resonanz(rausch(.5), 340 + 60 * k, 1.5) * huelle(n, .001, .06), 2.6), (.05, weit(lambda: wandernd(rausch(.45), np.linspace(900 + 300 * k, 2600, int(.45 * SR)), 1.6) * bogen(int(.45 * SR), [(0, 0), (.15, 1), (1, 0)]) * np.clip(ton(np.full(int(.45 * SR), 46.)), .1, 1)), .55), (.1, koernig(.7, 60, lambda u: tief(tupf(zf(400, 1500), .005), 2000) * zf(.1, .6), lambda u: 1 - u, .9), .5)), 1.5), .8, .14)
    @klang("box_pfropfen", 1, -12, .03)
    def _(i): return halle(mische((0, ballon(180, 420, .35, .4), .35), (.36, blase(262, .3, .012, .35, .25, .12, .8, 1.0, .8), 1.4), (.36, wumm(60, .5, .6, .6), .5), (.75, blase(392, .1, .01, .5, .2, .05), .35)), .9, .15)
    @klang("box_spielt_an", 1, -15, 0.0)
    def _(i):
        n = int(1.6 * SR); netz = np.tanh(2.5 * sum(ton(np.full(n, 50. * k)) / k for k in (1, 2, 3, 5))) * bogen(n, [(0, 0), (.04, 1), (.35, .4), (.5, 0), (1, 0)])
        return halle(mische((0, moden(.06, [(700, 1, .008), (1900, .8, .004)], .0002), 1), (.02, netz, .35), (.55, powerchord(130.81, 1.0, toene=(1, 1.5, 2, 2.5)), .7), (.55, wumm(65.4, .6, .7, .5), .7), (.6, moden(1.0, [(1046.5, 1, .3), (1568, .5, .2)], .002), .12)), 1.0, .14)
    # ---------- Kram, Salven ----------
    @klang("kram_huepft", 4, -23, .05)
    def _(i): return koernig(.16, 420, lambda u: moden(.03, [((f := zf(900, 4200)), 1, zf(.002, .006)), (f * .5, .6, .006)], .0002) * zf(.08, .6), lambda u: np.exp(-((u - .25) / .22) ** 2) , 1.0)
    @klang("kabel_schlabbert", 3, -22, .06)
    def _(i): return schlauch(mische(*[(.045 * k + zf(0, .01), (lambda f, n: (saettigen(ton(f * (1 + .3 * np.sin(2 * np.pi * 19 * np.arange(n) / SR))), 1.6) * huelle(n, .003, .05)))(zf(130, 260), int(.12 * SR)) + .25 * tief(rausch(.12), 1600) * huelle(int(.12 * SR), .001, .012), 1 - .15 * k) for k in range(4 + i)]), .2, 1.5)
    @klang("salve_schlag", 4, -13.5, .0)
    def _(i): f = [523.25, 659.25, 783.99, 587.33][i]; return halle(mische((0, kalimba(f, .8, 1.3), 1), (0, kalimba(f * 2, .6), .55), (0, moden(.8, [(f * 3, .3, .12), (f * 4, .3, .10)], .0005), .6), (0, wumm(82, .3, .8, .3), .45), (.004, knack(1500, 7000, .004), .5)), .7, .15)
    @klang("salve_neben", 4, -21, .02)
    def _(i): f = [392, 440, 329.63, 392][i]; return halle(mische((0, kalimba(f, .4, .6), .9), (0, holz(300, .1), .4)), .4, .10)
    @klang("rueckkopplung", 1, -25, 0, True)
    def _(i):
        # singt tief, auf C und G, und wird nie schrill: oberhalb von 900 Hz ist Schluss
        s = 6.0; w = .7 + .3 * kreis_welle(s, 4); y = np.tanh(2 * (kreis_welle(s, 785) + .6 * kreis_welle(s, 787) + .7 * kreis_welle(s, 1176) * (.5 + .5 * kreis_welle(s, 1)) + .5 * kreis_welle(s, 1570) * (.5 - .5 * kreis_welle(s, 1)))) * w
        return kreis_filter(y, lambda f: 1 / (1 + (f / 900) ** 4)) + kreis_rausch(s, lambda f: glocke(f, 262, .05) + glocke(f, 392, .05)) * .2 * w
    @klang("plektrum", 3, -17, .03, bus="Hand")
    def _(i): n = int(.22 * SR); f = [784, 880, 1046.5][i]; return schlauch(mische((0, wandernd(rausch(.22), np.linspace(1200, 3400, n), 2.5) * bogen(n, [(0, 0), (.3, 1), (1, 0)]) * (.6 + .4 * ton(np.full(n, 38.))), .7), (.05, saite(f, .3, .8, .985) * huelle(int(.3 * SR), .0005, .08), .5), (.05, knack(1200, 6000, .004), .7)), .3, 1.6)
    @klang("plektrum_faengt", 1, -16, .04, bus="Hand")
    def _(i): return schlauch(mische((0, tief(rausch(.12), 1900) * huelle(int(.12 * SR), .0006, .015), 1.4), (0, moden(.08, [(1500, 1, .008), (640, .8, .012)], .0003), .6), (0, holz(180, .1), .7)), .25, 1.4)
    @klang("getriebe", 1, -23, 0, True, bus="Hand")
    def _(i):
        s = 4 * V; n = int(s * SR); u = (np.arange(n) / n * 4) % 1; zieh = np.exp(-u / .28) * np.clip(u / .03, 0, 1); y = kreis_rausch(s, lambda f: glocke(f, 700, .7) + .4 * glocke(f, 2200, .5)) * (.12 + zieh)
        for k in range(4): kreis_dazu(y, k * V, moden(.18, [([196, 262][k % 2], 1, .05), (410, .5, .02), (1150, .3, .01)], .001), 1.0); kreis_dazu(y, (k + .5) * V, moden(.1, [([147, 196][k % 2], 1, .03), (900, .25, .008)], .001), .55); kreis_dazu(y, (k + .5) * V, tief(rausch(.1), 3000) * huelle(int(.1 * SR), .01, .02), .5)
        return y
    @klang("box_sprung", 1, -11, .02)
    def _(i): n = int(.7 * SR); f = bogen(n, [(0, 65), (.12, 98), (.5, 392), (1, 440)]) * (1 + .05 * np.sin(2 * np.pi * 17 * np.arange(n) / SR) * np.exp(-np.arange(n) / SR / .2)); return halle(dicht(mische((0, wumm(55, .6), 1), (.02, saettigen(ton(f) + .4 * ton(2 * f), 1.6) * huelle(n, .004, .3), .7), (.05, wandernd(rausch(.7), np.linspace(400, 2600, n), 1.5) * bogen(n, [(0, 0), (.3, 1), (1, 0)]), .35)), 1.4), .8, .14)
    # ---------- Moshpit, Zugabe ----------
    @klang("mosh", 1, -22, 0, True)
    def _(i):
        s = 4 * V; y = np.zeros(int(s * SR)) # ein Wirbel aus Füßen, Remplern und Gelächter
        for _ in range(130): kreis_dazu(y, zf(0, s), tief(rausch(.03), 1500) * huelle(int(.03 * SR), .001, .007), zf(.15, .8))
        for _ in range(14): kreis_dazu(y, zf(0, s), blase(zf(150, 320), .14, .012, .5, 0, .06, .3), zf(.15, .4))
        for k in range(9): x = mund(["hihi", "hehe", "wuu", "hoPa"][k % 4], [(0, (h := zf(420, 800))), (1, h * .85)], zf(1.4, 1.75), 1.4); kreis_dazu(y, zf(0, s), x / np.std(x) * .2, zf(.15, .35))
        return y + kreis_rausch(s, lambda f: glocke(f, 380, .6)) * .10 * (.6 + .4 * kreis_welle(s, 1))
    @klang("mosh_entschuldigung", 3, -17, .04)
    def _(i): h = [587, 494, 698][i]; return halle(mische((0, mund(["TSuldiguN", "TSuldigəə", "uuPs-soRi"][i], [(0, h), (.4, h * 1.2), (1, h * .85)], 1.6, 1.15, .1, zisch=.6), 1)), .5, .12)
    @klang("milben_zugabe", 1, -12, 0.0)
    def _(i): return halle(mische(*[(k * 2 * V, chor(w, [[(0, h), (1, h * .95)], [(0, h * .75), (1, h * .71)], [(0, h * .5), (1, h * .48)]], 40, .018, (1.25, 1.75), .72, zisch=.4), 1.0) for k, (w, h) in enumerate((("Tsuuu", 523), ("gaaaa", 659), ("bəəə", 523)))], *[(k * 2 * V, klatsch(16), .6) for k in range(3)], (6 * V, klatsch(24), .9)), 1.2, .16)
    @klang("rocko_nee", 1, -16, 0.0)
    def _(i): return raum2(mische((0, mono(wandernd(rausch(.7), bogen(int(.7 * SR), [(0, 500), (1, 900)]), 1.5) * bogen(int(.7 * SR), [(0, 0), (.6, 1), (1, 0)])), .25), (.75, rocko_sagt("neeee", [(0, 104), (.3, 110), (1, 73)], .5, hauch=.5), 1)), 2.4, .28, 3400)
    @klang("rocko_nochmal", 1, -13, 0.0)
    def _(i): return raum2(mische((0, rocko_sagt("Pf", [(0, 131), (1, 131)], .5, hauch=.6), .8), *[(.42 + .20 * k, rocko_sagt("ha", [(0, 196 * (1.0 + .06 * min(k, 3) - .05 * max(0, k - 3))), (1, 150)], .95, hauch=.4), .5 + .12 * min(k, 4)) for k in range(8)]), 2.0, .24, 3800)
    # ---------- Ereignisse ----------
    @klang("dose_schuettelt", 1, -17, 0.0)
    def _(i):
        t = [(a, seite(blase(zf(300, 520) * (1 + .5 * a / 3), .10, .01, .6, .3, .04, .3, .3, .6), .5 * (-1) ** j), .5 + .15 * a) for j, a in enumerate(np.cumsum(np.linspace(.17, .085, 24)))]; n = int(3.1 * SR)
        return halle(mische(*t, (0, wandernd(rausch(3.1), np.linspace(900, 3600, n), 3) * np.linspace(0, 1, n) ** 2, .30), (3.15, moden(.1, [(1900, 1, .01), (3300, .6, .006)], .0002), .7), (3.2, weit(lambda: hoch(rausch(.9), 1800) * bogen(int(.9 * SR), [(0, 0), (.03, 1), (1, 0)])), .8)), .9, .13)
    @klang("limo", 1, -23, 0, True)
    def _(i):
        s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 2600, .7) + .5 * glocke(f, 700, .5)) * .10
        for _ in range(170): f = zf(380, 1500); kreis_dazu(y, zf(0, s), ton(np.linspace(f, f * 1.8, 2600)) * huelle(2600, .0008, .014), zf(.05, .5))
        for _ in range(260): kreis_dazu(y, zf(0, s), tupf(zf(3500, 8000), .0012), zf(.03, .25)) # Kohlensäure
        return y
    def tuch(s, von, bis): n = int(s * SR); return weit(lambda: wandernd(rausch(s), bogen(n, [(0, von), (.6, bis), (1, von)]), 1.1) * bogen(n, [(0, 0), (.5, 1), (1, 0)]) * (.6 + .4 * np.clip(ton(bogen(n, [(0, 5), (1, 13)])), -1, 1)))
    @klang("handtuch_faellt", 1, -12, 0.0)
    def _(i): return halle(mische((0, tuch(1.3, 160, 520), 1.0), (1.2, wumm(46, .9, .4, 1.3), .9), (1.2, tief(rausch(.6), 900) * huelle(int(.6 * SR), .004, .12), 1.0), (1.3, blase(110, .5, .04, .4, 0, .2, .1, 1, 1), .5)), 1.0, .14)
    @klang("handtuch_zieht", 1, -15, .03)
    def _(i): return halle(mische((0, tuch(1.6, 260, 900), .9), (.1, ballon(120, 170, 1.0, .8), .22), (.2, koernig(1.2, 40, lambda u: tief(tupf(zf(250, 1200), .006), 1800) * zf(.2, .8), breite=.9), .5)), .8, .13)
    def anlage(x, s=.24): x = mono(x); return halle(mische((0, band(np.tanh(x / np.std(x) * .6), 160, 5200), 1), (s, tief(x / np.std(x) * .5, 1800), .35), (2 * s, tief(x / np.std(x) * .5, 1000), .18)), 2.4, .3)
    @klang("mikro_schritt", 4, -14, .03)
    def _(i): return anlage(mische((0, wumm(70 + 6 * i, .3, 1.4, .4), .8), (.09, resonanz(rausch(.1), 800 + 90 * i, 2) * huelle(int(.1 * SR), .001, .012), .7)))
    @klang("mikro_raeuspern", 1, -14, 0.0)
    def _(i): return anlage(mische((0, tupf(260, .012), 1), (.3, mund("həm", [(0, 220), (1, 165)], 1.15, 1.1, .6), 1), (.65, mund("hhəmm", [(0, 247), (1, 175)], 1.15, .9, .6), 1.1), (1.3, heult(784, .8, .5), .10)))
    @klang("jubel_40", 1, -15, 0.0)
    def _(i): return halle(mische((0, menge(170, 3.2, lambda u: min(1, u * 9) * (1 - u) ** .8), 1), *rufe(16, 1.3), (.05, chor("jaaa", [[(0, 523), (.3, 784), (1, 659)], [(0, 392), (.3, 659), (1, 523)]], 14, .06, tempo=.6), .5)), 1.3, .16)
    @klang("jubel_300", 1, -12, 0.0)
    def _(i): return halle(mische((0, menge(620, 5.0, lambda u: min(1, u * 7) * (1 - u) ** .7), .8), *rufe(60, 3.2), (.05, chor("jaaaa", [[(0, 523), (.3, 784), (1, 659)], [(0, 392), (.3, 659), (1, 523)], [(0, 262), (.3, 392), (1, 330)]], 46, .10, (1.2, 1.75), .45), .55), (1.7, chor("juhuu", [[(0, 659), (.5, 988), (1, 784)]], 14, .25, tempo=.7), .3)), 2.0, .2)
    @klang("strom_aus", 1, -11, 0.0, duckt=0.0)
    def _(i):
        n = int(1.6 * SR); g = bogen(n, [(0, 1), (.15, .9), (1, .12)]); zisch = np.sign(ton(np.full(int(.35 * SR), 50.))) * rausch(.35) * huelle(int(.35 * SR), .001, .08)
        return halle(mische((0, knack(1200, 9000, .006), 1.2), (0, band(zisch, 900, 5000), .8), (.05, saettigen(sum(ton(131 * g * k) / k for k in range(1, 7)), 2) * bogen(n, [(0, 0), (.03, 1), (.7, .6), (1, 0)]), .8), (1.6, wumm(40, .5, .6, .4), .5)), 1.2, .15)
    @klang("strom_an", 1, -11, 0.0, duckt=.3)
    def _(i):
        n = int(2.0 * SR); g = bogen(n, [(0, .12), (.8, 1), (1, 1)]); return halle(mische((0, moden(.4, [(210, 1, .05), (560, .7, .03), (1700, .5, .01)], .0004), 1.4), (.1, saettigen(sum(ton(131 * g * k) / k for k in range(1, 7)), 2) * np.linspace(0, 1, n), .7), (2.1, seite(powerchord(130.81, 1.6, toene=(1, 1.5, 2, 2.5)), -.6), .6), (2.1, seite(powerchord(130.81, 1.6, toene=(1, 1.5, 2, 2.5)), .6), .6), (2.1, wumm(49, 1.0), 1.0), (2.1, trommel("becken"), .4)), 1.5, .16)
    @klang("klatschen_im_takt", 1, -18, 0, True)
    def _(i):
        s = 4 * V; y = np.zeros((int(s * SR), 2))
        for k in range(4): x = klatsch(40); j = (int(k * V * SR) + np.arange(len(x))) % len(y); np.add.at(y, j, x * (1 if k % 2 else .8))
        return dicht(y, 3)
    @klang("finger_solo", 1, -9, 0.0, duckt=.35, ogg=True)
    def _(i):
        # Zwei Fingerkuppen auf Boxen, sechzehn Schläge: erst suchen sie den Takt, dann werden sie frech, dann ein Tusch
        def tip(f, g=1.0): return mische((0, wumm(f, .45, 1.2, .5), 1.0 * g), (.004, moden(.12, [(f * 5.1, 1, .015), (f * 8.3, .5, .008)], .0004), .6 * g))
        m = [(0, 60), (1, 60), (1.5, 82), (2, 60), (3, 98), (3.5, 82), (4, 60), (4.5, 60), (5, 98), (5.75, 82), (6, 60), (6.5, 110), (7, 98), (7.25, 98), (7.5, 82), (7.75, 82)] + [(8 + k * .25, [98, 98, 82, 60][k % 4] * (1.2 if (k // 4) % 2 else 1)) for k in range(16)] + [(12 + k / 6, 131 - 4 * k) for k in range(12)] + [(14, 60), (14.5, 82), (14.75, 98), (15, 60)]
        t = [(a * V, seite(mono(tip(f, .75 + .25 * (a % 1 == 0))), .7 * np.sin(j * 1.7)), .8) for j, (a, f) in enumerate(m)]
        return halle(dicht(mische(*t, (15.5 * V, wumm(45, 1.4), 1.3), (15.5 * V, trommel("becken"), .7), (15.5 * V, klirren(.8, 40, 6, 14), .3)), 1.6), 1.4, .16)
    # ---------- Auf elf ----------
    for k in range(10):
        @klang("regler_%d" % (k + 1), 1, -13 + .35 * k, 0.0, duckt=.6)
        def _(i, k=k): # jede Raste sitzt tiefer und schwerer, die Anlage brummt ein Stück mehr mit
            f = 130.81 * 2 ** (-[0, 2, 3, 5, 7, 8, 10, 12, 14, 17][k] / 12); n = int(.9 * SR); return halle(mische((0, moden(.3, [(620 - 30 * k, 1, .02), (1500 - 60 * k, .7, .010), (3100, .4, .005)], .0003), 1.1), (.01, wumm(max(41, f * .5), .6, 1.0, .4), .8), (.02, saettigen(sum(ton(np.full(n, f * j)) / j for j in range(1, 7)), 1.5) * huelle(n, .02, .3), .25 + .05 * k)), 1.0, .14)
    @klang("regler_klemmt", 1, -14, 0.0)
    def _(i):
        n = int(1.7 * SR); r = np.clip(ton(bogen(n, [(0, 34), (.5, 20), (1, 9)])), 0, 1) ** 2; return halle(mische((0, (wandernd(rausch(1.7), bogen(n, [(0, 320), (1, 620)]), 4) * 1.4 + saettigen(ton(bogen(n, [(0, 110), (.8, 185), (1, 196)])) + .5 * ton(bogen(n, [(0, 330), (1, 590)])), 2) * .5) * r * bogen(n, [(0, 0), (.1, 1), (.9, 1), (1, 0)]), 1), (1.7, moden(.4, [(220, 1, .06), (700, .5, .03)], .0005), .8)), 1.0, .14)
    @klang("regler_elf", 1, -10, 0.0, duckt=0.0)
    def _(i): return halle(mische((0, moden(.5, [(392, 1, .05), (1040, .8, .03), (2700, .5, .012)], .0002), 1.3), (0, knack(800, 7000, .005), 1.2), (.0, wumm(50, .3, 1.3, .1), .5)), 1.6, .10)
    @klang("husten_einzeln", 1, -23, 0.0)
    def _(i): return halle(mische((0, mono(rausch(.09)) * huelle(int(.09 * SR), .002, .015) * .15, 1), (.005, mund("əh", [(0, 740), (1, 520)], 1.65, 1.3, .5), 1), (.30, mund("əh", [(0, 700), (1, 480)], 1.65, 1.4, .5), .7)), 3.0, .32)
    @klang("der_drop", 1, -4.5, 0.0, bus="Nieser", duckt=0.0, ogg=True)
    def _(i):
        # Hundert Boxen auf einmal. Der Boden wölbt sich erst hinunter, dann hinauf: der Bass taucht weg, kommt eine Quinte höher zurück und reißt auf
        s = 5.0; n = int(s * SR); t = np.arange(n) / SR; f = bogen(n, [(0, 130), (.03, 49), (.30, 38), (.42, 41), (.62, 65.4), (1, 65.4)])
        sub = saettigen(ton(f) + .35 * ton(2 * f), 2.8) * bogen(n, [(0, 0), (.0008, 1), (.30, .85), (.40, .55), (.60, 1), (1, 0)]); sage = np.tanh(2.5 * sum(ton(f * 2 * k * w) / k for k in range(1, 14) for w in (1, 1.007)))
        brumm = weit(lambda: wandernd(sage + .02 * rausch(s), 260 + 1500 * (.5 + .5 * np.sin(2 * np.pi * np.cumsum(bogen(n, [(0, 4.27), (.4, 4.27), (.6, 8.53), (1, 2.1)])) / SR + zf(-.3, .3))), 1.4)) * bogen(n, [(0, 0), (.004, 1), (.6, .8), (1, 0)])[:, None]
        welle = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 5000), (.05, 1500), (.4, 300), (.62, 1900), (1, 200)]), .9)) * bogen(n, [(0, 0), (.001, 1), (.12, .4), (.4, .2), (.61, .8), (1, 0)])[:, None]
        ak = [(3.05, seite(powerchord(x, 1.9, toene=(1, 1.5, 2, 2.5)), p), .30) for x, p in ((65.41, -.8), (65.41, .8), (130.81, 0))]
        return raum2(dicht(mische((0, wumm(43, 1.6), 1.3), (0, sub, 1.0), (0, brumm, 1.25), (0, welle, .9), (0, trommel("snare"), .9), (0, trommel("becken"), .5), (3.05, wumm(49, 1.2), 1.0), *ak, (.1, menge(120, 4.4, lambda u: .5, 300, 900), .15)), 2.1), 2.2, .16, 4200)
    # ---------- Der siebte Nieser ----------
    @klang("rocko_niest_takt", 1, -6, 0.0, bus="Nieser", duckt=0.0, ogg=True)
    def _(i):
        # Ha. Ha. Haaa. TSCHI! auf eins, zwei, drei, vier. Zwei Schläge je Zählzeit, dazwischen zählt das Schlagzeug
        z = 2 * V; n = int(2.4 * SR); wind = weit(lambda: (wandernd(rausch(2.4), bogen(n, [(0, 4200), (.1, 2200), (1, 260)]), .8) + .5 * wandernd(rausch(2.4), bogen(n, [(0, 7000), (1, 900)]), 1.2)) * huelle(n, .002, .5))
        return raum2(mische((0, rocko_sagt("ha", [(0, 131), (1, 147)], .55, hauch=.8), .55), (z, rocko_sagt("ha", [(0, 156), (1, 175)], .5, hauch=.8), .7), (2 * z, rocko_sagt("haaaa", [(0, 175), (1, 262)], .62, hauch=.9), .85), *[(k * z, stampf(), .4) for k in range(3)], *[((2 * k + 1) * V, klatsch(16), .3) for k in range(3)], *[((4 + j / 2) * V, trommel([210, 165, 165, 120][j]), .25) for j in range(4)],
            (3 * z, dicht(mische((0, rocko_sagt("TSiiii", [(0, 440), (.15, 523), (1, 196)], .6, hauch=.5), 1.3), (0, wind, 1.6), (0, wumm(41, 1.6), 1.5), (0, trommel("snare"), 1), (.03, seite(powerchord(65.41, 2.8, toene=(1, 1.5, 2, 2.5)), -.8), .5), (.03, seite(powerchord(65.41, 2.8, toene=(1, 1.5, 2, 2.5)), .8), .5), (.05, trommel("becken"), .5)), 1.8), 1.6)), 2.2, .2, 5000)
    @klang("publikum_tschi", 1, -14, 0.0)
    def _(i): return halle(mische(*[(abs(rng.normal(0, .05)), seite(mund("TSi", [(0, (h := zf(700, 1500))), (.3, h * 1.25), (1, h * .8)], zf(1.5, 1.9), zf(1.0, 1.5), .2, zisch=.7), zf(-1, 1)), zf(.2, 1)) for _ in range(150)], (.7, mund("TSi", [(0, 1500), (1, 1250)], 1.8, 1.3, .2, zisch=.7), .8)), 1.6, .2)
    # ---------- Nach dem Nieser ----------
    @klang("koffer_auf", 1, -16, .03)
    def _(i): return halle(mische(*[(a, moden(.12, [(1700 * w, 1, .012), (3600 * w, .7, .007), (560, .6, .016)], .0002), 1) for a, w in ((0, 1), (.13, 1.08))], (.24, wandernd(rausch(.3), np.linspace(500, 1500, int(.3 * SR)), 2) * bogen(int(.3 * SR), [(0, 0), (.3, 1), (1, 0)]), .6), (.26, ballon(260, 420, .28, .5), .25), (.5, holz(210, .12), .7)), .5, .12)
    @klang("koffer_reise", 1, -14, .02)
    def _(i): s = .75; n = int(s * SR); return halle(mische((0, holz(170, .15), .9), (.03, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 700), (.5, 2600), (1, 800)]), 1.3) * bogen(n, [(0, 0), (.5, 1), (1, 0)]) * (.6 + .4 * np.sign(ton(np.full(n, 21.))))), .8), *[(.08 + .08 * k, seite(blase(262 * 2 ** ([0, 4, 7, 12, 16, 19][k] / 12), .12, .01, .55, .1, .05), -.8 + .32 * k), .45) for k in range(6)], (.62, blase(196, .25, .015, .4, .2, .1, .7, .9), .9)), .6, .13)
    @klang("chor_terz", 1, -26, 0, True)
    def _(i):
        s = 4.0; y = np.zeros(int(s * SR)); n = int(1.05 * SR) # eine höfliche kleine Stimme, eine Terz höher
        for k, h in enumerate((4, 7, 9, 7)): x = mono(chor("la", [[(0, hz(h) * .97), (.1, hz(h)), (1, hz(h))]], 2, .01, (1.7, 1.8), 1.0, {1: 7.5}, .05)); kreis_dazu(y, k * 1.0, x / np.std(x) * .2 * bogen(len(x), [(0, .2), (.15, 1), (.7, .8), (1, 0)]), 1)
        return y
