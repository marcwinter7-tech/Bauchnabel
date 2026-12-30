"""Klänge des Sternstaubs (Schicht 20): fast nichts. Man hört sich selbst atmen, alles andere kommt durch das Seil, den Handschuh und die Schuhsohlen, also dumpf. Wo etwas hell klingt, ist es im Helm oder sehr klein. Wird von klaenge.py geladen."""
from riese3 import *
from schlafzimmer import teich, daunen, flapp

PLANETEN = [("haar_schluerfen_2", 1.7, 900), ("keks_bricht_0", 1.8, 1500), ("schlamm_blase_1", 2.0, 900), ("faden_boing_0", 2.2, 1300), ("muenzlawine_klein_0", 1.7, 2100), ("haus_tuer_0", 1.7, 1500), ("glut_zischt", 1.6, 1500), ("salz_zerspringt_0", 1.7, 2300), ("daunen", 1, 1500), ("foen", 1, 1500), ("glitzer", 1, 3200), ("tapete", 1, 1800)] # Klänge der alten Schichten, größer und dumpfer
def all_(x, anteil=.25, nach=4.5, dumpf=1700): return raum2(x, nach, anteil, dumpf)                                                    # kein Raum, nur Tiefe
def durchs_seil(x, dumpf=1300): return spuren(lambda k: tief(k, dumpf) + .15 * band(k, dumpf, 2.5 * dumpf), x)                           # im All trägt nur, was man anfasst
def stein(f, s=1.6): return moden(s, [(f, 1, s * .3), (f * 1.52, .6, s * .2), (f * 2.31, .5, s * .10), (f * 3.7, .3, s * .04)], .004)
def orgelt(f, s): n = int(s * SR); return sum(a * ton(np.full(n, f * k)) for k, a in ((1, 1), (2, .5), (3, .3), (4, .14), (6, .06))) * (1 + .12 * np.sin(2 * np.pi * 4.6 * np.arange(n) / SR))
def triangel(f, s=2.6): return moden(s, [(f, 1, .8), (f * 2.42, .5, .5), (f * 4.17, .35, .3), (f * 6.3, .2, .12)], .0006)
def milbe(w, m, v=.9, gross=1.55, rauh=.12, dehnen=None): return mund(w, m, gross, v, rauh, .015, dehnen, .55)
def schaffner(x): m = mono(x); return band(np.tanh(gleich_laut(m, .4) * 1.6), 380, 3400) + .4 * resonanz(m, 900, 4)

def anmelden(klang):
    # ---------- Stille und Helm ----------
    @klang("helm_atem", 1, -31, 0, True, ogg=True, bus="Hand")
    def _(i): return atem_kreis(5.0)                                                                                                   # derselbe Takt wie das allererste Atmen
    @klang("helm_zzip", 1, -24, 0.0, bus="Hand")
    def _(i): s = .34; n = int(s * SR); return im_helm(mische((0, wandernd(rausch(s), bogen(n, [(0, 1800), (1, 5200)]), 4) * (.4 + .6 * np.clip(ton(bogen(n, [(0, 60), (1, 150)])), 0, 1)) * bogen(n, [(0, 0), (.1, 1), (.9, 1), (1, 0)]), 1), (.35, blase(196, .14, .01, .6, 0, .05, .9, .6), .9), (.37, hoch(rausch(.5), 2500) * huelle(int(.5 * SR), .01, .12), .16)), .6)
    @klang("all_still", 1, -39, 0, True, ogg=True)
    def _(i): s = 16.0; return teich([(65.4, 1, 0, 1), (98, .5, .4, 2), (131, .25, -.4, 3)], s) + np.stack([kreis_rausch(s, lambda f: glocke(f, 120, .7)) * .12 for _ in (0, 1)], 1)
    @klang("tropfen_schweben", 1, -24, 0.0)
    def _(i): return all_(mische(*[(.16 * k + zf(0, .08), seite(blase(penta(k + 2) * .5, .4, .03, .5, .5, .12, .2, .4, .2), zf(-.8, .8)), .8 - .08 * k) for k in range(7)]), .35)
    # ---------- Lasso ----------
    @klang("lasso_kreist", 1, -25, 0, True, bus="Hand")
    def _(i): # wupp, wupp: ein Umlauf in 0,6 s. Vier davon, keiner ganz gleich. Schneller werden macht die Tonhöhe
        s = 2.4; n = int(s * SR); y = np.zeros((n, 2)); u = np.arange(n) / SR / .6 % 1.0; h = np.exp(-((u - .5) / .16) ** 2)
        for c in (0, 1): hc = np.exp(-(((np.arange(n) / SR / .6 + (.06 if c else -.06)) % 1.0 - .5) / .16) ** 2); y[:, c] = wandernd(rausch(s), 240 + 520 * hc, 1.8) * (.06 + hc) + ton(np.full(n, 130.0) * 1.0 + 45 * h) * h * .16
        for k in range(4): x = blase([196, 208, 196, 185][k], .16, .02, .5, 0, .06, .4, .8); [kreis_dazu(y[:, c], .6 * k + .24, x, .30) for c in (0, 1)]
        return y
    @klang("lasso_wirft", 2, -17, .03, bus="Hand")
    def _(i): # Peitsche in Watte. Frei bei 0,18 s
        n = int(.5 * SR); return im_helm(mische((0, wandernd(rausch(.2), bogen(int(.2 * SR), [(0, 260), (1, 900)]), 2) * bogen(int(.2 * SR), [(0, 0), (.85, 1), (1, .3)]), .7), (.18, tief(knack(500, 3200, .012), 2600), 1.6), (.18, blase(294 + 36 * i, .16, .008, .5, .3, .07, .8, .9), .9), (.19, seide(.5, 1500, 320, .5), .55), (.18, ton(np.linspace(150, 70, n)) * huelle(n, .004, .08), .7)), .35)
    @klang("lasso_legt_sich", 2, -17, .02, bus="Hand")
    def _(i): # schnurrt um den Planeten zusammen, wird dabei schneller, und sitzt
        n = int(.62 * SR); f = bogen(n, [(0, 16), (1, 74)]); return im_helm(mische((0, (wandernd(rausch(.62), bogen(n, [(0, 500), (1, 1500)]), 2.5) + .7 * ton(bogen(n, [(0, 98), (1, 196)]))) * np.clip(ton(f), 0, 1) ** .7 * bogen(n, [(0, .2), (.9, 1), (1, .4)]), 1), (.62, blase([131, 147][i], .28, .008, .55, 0, .12, 1, 1), 1.4), (.62, stein(98, .9), .7), (.68, saite(196, 1.4, .3, .985) * huelle(int(1.4 * SR), .002, .35), .25)), .3)
    @klang("gummi_dehnt", 1, -25, 0, True, ogg=True, bus="Hand")
    def _(i): # ächzendes Gummi am Seil, darunter orgelt der Planet
        s = 4.0; n = int(s * SR); f = 165 * 2 ** (kreis_welle(s, 1) * 1.2 / 12 + kreis_welle(s, 3, 1) * .4 / 12); f *= round(f.sum() / SR) / (f.sum() / SR); reib = np.clip(ton(np.full(n, 19.0)), 0, 1) ** .6
        y = wandernd(np.concatenate([(x := saettigen(ton(f) + .5 * ton(2 * f), 2) * reib + .3 * rausch(s)[:n]), x]), np.tile(700 + 250 * kreis_welle(s, 1), 2), 3)[n:] * (.45 + .3 * kreis_welle(s, 2, 2)); o = sum(a * kreis_welle(s, round(65.4 * k * s), k) for k, a in ((1, 1), (2, .7), (3, .5), (4, .25), (6, .12)))
        return seite(y * .5, 0) + seite(o * (.7 + .3 * kreis_welle(s, 2)) * .20, 0)
    @klang("lasso_loest", 1, -20, .03, bus="Hand")
    def _(i): return im_helm(mische((0, blase(196, .2, .006, .5, .5, .08, 1, 1), 1), (.02, saite(131, .6, .4, .988), .4), (.02, seide(.35, 400, 1400, .5), .4)), .3)
    # ---------- Planeten ----------
    @klang("planet_reibt", 1, -23, 0, True, ogg=True)
    def _(i): # zwei Mühlsteine, sehr weit weg
        s = 6.0; n = int(s * SR); y = np.stack([kreis_rausch(s, lambda f: glocke(f, 95, .6) + .35 * glocke(f, 320, .6) + .06 * glocke(f, 1200, .5)) * (.55 + .30 * kreis_welle(s, 4, c * .7) + .15 * kreis_welle(s, 13, c)) for c in (0, 1)], 1); y += seite(sum(a * kreis_welle(s, round(f * s), f) for f, a in ((98, .3), (147, .16), (196, .10), (98.5, .2))), 0) * (.6 + .4 * kreis_welle(s, 4))[:, None]
        for _ in range(38): wo = zf(0, s); p = zf(0, 1); x = tief(moden(.18, [(zf(280, 700), 1, .03), (zf(900, 1600), .4, .010)], .001), 1700); g = zf(.1, .6); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        return y
    for k in range(4):
        @klang("planet_schub_%d" % k, 1, [-16, -15, -14, -13][k], .03, duckt=.25)
        def _(i, k=k): # ein Ruck geht durch den Stein: Riss, dumpfer Schlag, ein Orgelton weiter unten als der vorige
            f = hz([-17, -20, -24, -29][k]); return all_(mische((0, durchs_seil(mische(*[(zf(0, .06 + .03 * k) * q, knack(400, 3500, .008) + 0, 1.0) for q in range(3 + 2 * k)])), 1.2), (.02, stein(f, 1.8), 1.1), (.02, saettigen(ton(bogen(SR, [(0, 130 - 12 * k), (.06, 58), (1, 41)])) * huelle(SR, .003, .22 + .05 * k), 1.8), .9), (.05, orgelt(f * 2, 1.4) * huelle(int(1.4 * SR), .05, .45), .28), (.06, koernig(.8, 40 + 20 * k, lambda u: tief(tupf(zf(400, 1500), .01), 2000) * zf(.1, .8), lambda u: 1 - u), .45)), .22)
    @klang("planet_kern_aus", 1, -21, 0.0)
    def _(i): return all_(mische((0, moden(.3, [(784, 1, .03), (1568, .5, .012)], .0004), 1), (0, knack(1500, 5000, .002), .6), (.5, stein(65.4, 2.4), .35)), .4)
    @klang("planet_bricht", 2, -11, .02, duckt=.4, ogg=True)
    def _(i): # er geht auf wie ein Ei, und heraus kommt Sternstaub
        return all_(mische((0, durchs_seil(vorhanden("keks_bricht_%d" % i), 1800), 1.2), (.06, saettigen(ton(bogen(2 * SR, [(0, 150), (.03, 62), (.5, 41), (1, 33)])) * huelle(2 * SR, .003, .55), 2.2), 1.3), (.10, stein(hz(-24 + 5 * i), 3.0), .7), (.25, glitzer(2.6, 90, 6, 18), .38), (.2, seide(3.4, 420, 1500, .7) * bogen(int(3.4 * SR), [(0, 0), (.1, 1), (1, 0)])[:, None], .28)), .25, 5.0)
    for k, (name, faktor, dumpf) in enumerate(PLANETEN):
        @klang("planet_klingt_%d" % k, 1, -21, .03)
        def _(i, name=name, faktor=faktor, dumpf=dumpf): # aus welcher Schicht er ist, hört man, bevor man es sieht
            if name == "daunen": x = mische((0, daunen(.7, .15), 1), (0, blase(196, .4, .05, .5, .1, .2, .1, .8), .5))
            elif name == "foen": x = auf(vorhanden("foen"), int(1.0 * SR)) * bogen(int(1.0 * SR), [(0, 0), (.15, 1), (1, 0)])[:, None]
            elif name == "glitzer": x = glitzer(1.2, 70, 6, 15)
            elif name == "tapete": x = mische((0, flapp(.45, 380, 1.4), 1), (.12, seide(.4, 1400, 500, .5), .6))
            else: x = strecken(auf(vorhanden(name), min(len(vorhanden(name)), int(1.4 * SR))), faktor)
            return all_(mische((0, durchs_seil(x, dumpf), 1), (0, stein(hz([-12, -15, -17, -10, -8, -5, -12, -3, -5, -8, 0, -15][k]), 1.2), .10)), .3, 3.5, 2200)
    @klang("druckwelle_om", 2, -11, .02, duckt=.45, ogg=True)
    def _(i): # kommt einen Atemzug nach dem Treffer: Ommm, von vorn nach hinten durch einen hindurch
        s = 3.4; n = int(s * SR); h = bogen(n, [(0, 0), (.07, 1), (.4, .55), (1, 0)]); f = bogen(n, [(0, [73, 65][i] * 1.10), (.12, [73, 65][i]), (1, [73, 65][i] * .94)]); om = tief(mund("ooommm", [(0, [147, 131][i]), (1, [139, 124][i])], .80, .16, .2, .01, {3: 2, 4: 2, 5: 2}, .2), 900); return all_(mische((0, saettigen(ton(f) + .5 * ton(2 * f) + .25 * ton(3 * f), 1.6) * h, 1.0), (.05, om * np.linspace(1, 0, len(om)), .7), (0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 700), (.1, 420), (1, 90)]), 1) * h), .6)), .3, 5.0)
    # ---------- Schlucken ----------
    @klang("horizont_brummt", 1, -27, 0, True, ogg=True, bus="Hand")
    def _(i): # erwachsen geworden: schmatzt nicht mehr, brummt zufrieden. Sternstaub kreist hell darüber hinein
        s = 4.8; n = int(s * SR); b = sum(a * kreis_welle(s, round(f * s), q) for q, (f, a) in enumerate(((65.4, 1), (65.8, .8), (131, .7), (196, .35), (262, .18)))) * (.7 + .3 * kreis_welle(s, 6)); y = np.stack([b * .4 + kreis_rausch(s, lambda f: glocke(f, 220, .6)) * .35 * (.6 + .4 * kreis_welle(s, 6, 1 + c)) for c in (0, 1)], 1)
        for k in range(60): wo = zf(0, s); w = 2 * np.pi * wo / s * 3; x = tupf(penta(int(zf(12, 20))), .02); p = .5 + .45 * np.sin(w); g = zf(.05, .28); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        return y
    @klang("horizont_ruelpst", 2, -20, .02, bus="Hand")
    def _(i): # klein und verlegen, wie früher. Danach ein leises Hm
        return im_helm(mische((0, vorhanden("loch_ruelpst_%d" % (2 * i)), 1.0), (.62, tief(mund("hm", [(0, 131), (.5, 147), (1, 110)], .9, .7, .2, .02, None, .3), 900), .35)), .3)
    @klang("flut", 1, -13, 0.0, duckt=.35, ogg=True)
    def _(i): # Meer, das man nicht sieht: hebt sich 12 s lang und legt sich wieder
        s = 12.0; n = int(s * SR); h = bogen(n, [(0, 0), (.38, .7), (.55, 1), (.75, .5), (1, 0)]); return all_(mische((0, weit(lambda: (tief(rausch(s), 240) * 1.3 + wandernd(rausch(s), bogen(n, [(0, 220), (.55, 1100), (1, 260)]), .9)) * h), 1), (0, ton(bogen(n, [(0, 49), (.55, 65.4), (1, 49)])) * h, .35), (2.0, koernig(8.5, 60, lambda u: tief(tupf(penta(int(zf(5, 16))), zf(.01, .05)), 4000) * zf(.05, .5), lambda u: np.sin(np.pi * u), 1.0), .35)), .25, 5.0)
    @klang("supernova_backen", 1, -17, 0.0, ogg=True)
    def _(i): # die Mühle nimmt den Stern in den Mund. Backen dick, Luft anhalten: Mmmmh!
        s = 3.0; n = int(s * SR); mm = tief(mund("mmmm", [(0, 196), (.5, 262), (1, 392)], 1.2, .22, .12, .02, None, .3), 1200); return raum2(mische((0, blase(220, .3, .02, .6, 0, .12, 1, 1), 1), (.25, wandernd(rausch(.8), np.linspace(400, 1700, int(.8 * SR)), 2) * bogen(int(.8 * SR), [(0, 0), (.9, 1), (1, 0)]), .5), (1.0, mm, .7), (1.0, ballon(147, 233, 1.7, .6), .5), (.3, ton(np.linspace(262, 784, int(2.6 * SR))) * bogen(int(2.6 * SR), [(0, 0), (.95, 1), (1, 0)]), .12)), 1.2, .15, 3000)
    @klang("supernova_an", 1, -24, 0, True, ogg=True)
    def _(i): # warmer Akkord, eine Minute lang. Kein Knall, ein Leuchtturm: Alle vier Sekunden kommt das Licht vorbei
        s = 16.0; y = teich([(65.4, .8, 0, 4), (131, .8, -.3, 4), (196, .6, .4, 2), (262, .5, -.5, 4), (330, .42, .5, 3), (494, .22, -.2, 5), (587, .16, .3, 2), (784, .10, 0, 4)], s) * .5; licht = np.clip(kreis_welle(s, 4), 0, 1) ** 2
        for c in (0, 1): y[:, c] += kreis_rausch(s, lambda f: glocke(f, 1046, .05) + glocke(f, 1568, .04) + .6 * glocke(f, 2093, .04)) * licht * .5
        for _ in range(50): wo = zf(0, s); p = zf(0, 1); x = kalimba(penta(int(zf(8, 17))), .8, .5); g = zf(.02, .12); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        return y
    # ---------- Milben im All ----------
    halte = [("keeks", [(0, 494), (.5, 587), (1, 392)]), ("salTs", [(0, 494), (.4, 587), (1, 370)]), ("kaugumI", [(0, 494), (.4, 587), (1, 392)]), ("Slam", [(0, 440), (.4, 494), (1, 330)]), ("RoosaRooT", [(0, 494), (.5, 587), (1, 392)]), ("mYYlə", [(0, 494), (.5, 587), (1, 392)])] # Keks, Salz, Kaugummi, Schlamm, Rosarot, Mühle
    for k, (w, m) in enumerate(halte):
        @klang("bahn_ansage_%d" % k, 1, -18, 0.0)
        def _(i, k=k, w=w, m=m): # Dingdong. "Nächster Halt: Keks." Bei Keks, Kaugummi und Mühle kommt dazu: "Ausstieg unten."
            t = [(0, moden(1.0, [(hz(7), 1, .3), (hz(7) * 2, .3, .15)], .001), .5), (.32, moden(1.2, [(hz(4), 1, .35), (hz(4) * 2, .3, .15)], .001), .5), (.95, milbe("nExSTa-halT", [(0, 440), (.5, 494), (1, 415)], .95), 1), (2.05, milbe(w, m, .75), 1)]
            if k in (0, 2, 5): t.append((3.05, milbe("ausSTiig-unTən", [(0, 440), (.4, 466), (1, 330)], 1.0), .9))
            x = schaffner(mische(*t)); return raum2(mische((0, knack(900, 3000, .004), .2), (.02, x, 1)), 1.6, .16, 3000)
    for k, (w, m) in enumerate((("dRaaI-TswaaI-TswaaI-aaInS", [(0, 440), (.28, 494), (.6, 523), (.72, 587), (1, 784)]), ("dRaaI-TswaaI-aaInS", [(0, 440), (.45, 523), (1, 784)]), ("dRaaI-TswaaI-Too", [(0, 440), (.45, 523), (.7, 494), (1, 370)]))):
        @klang("countdown_%d" % k, 1, -18, 0.0)
        def _(i, k=k, w=w, m=m): # 0: "Drei, zwei, zwei, eins", 1: richtig gezählt, 2: "Drei, zwei, doo..." (hat vergessen, wie es weitergeht)
            x = milbe(w.replace("aaI", "aI"), m, .52, 1.6); return raum2(mische((0, schaffner(x), 1), (len(x) / SR + .05, mische(*[(.05 * q, seite(milbe("juhuu" if k < 2 else "hY", [(0, 494 * zf(.9, 1.2)), (.5, 740), (1, 587)], .7, zf(1.45, 1.8)), zf(-.7, .7)), .5) for q in range(4 if k < 2 else 2)]), .7)), 1.2, .14, 3200)
    @klang("rakete_brause", 2, -16, .03)
    def _(i): # Hustensaftkappe, gezündet mit Brausepulver
        s = 2.2; n = int(s * SR); f = bogen(n, [(0, 262), (.1, 330), (1, 1175 + 200 * i)]); return all_(mische((0, blase(196, .2, .01, .6, 0, .08, 1, 1), 1), (.06, koernig(2.0, 420, lambda u: tupf(zf(1800, 6500), zf(.001, .004)) * zf(.1, .9), lambda u: (1 - u) ** .8), .8), (.06, weit(lambda: wandernd(rausch(s), f * 1.8, 1.6) * bogen(n, [(0, 0), (.06, 1), (1, 0)])), .7), (.06, ton(f * (1 + .02 * ton(np.full(n, 13.)))) * bogen(n, [(0, 0), (.1, 1), (1, 0)]) ** 1.5, .28), (.9, milbe("juhuuu", [(0, 587), (.4, 880), (1, 660)], .6, 1.7), .22)), .2, 3.0, 3000)
    for k in range(8):
        @klang("sternbild_%d" % k, 1, -21, 0.0)
        def _(i, k=k): h = [0, 2, 4, 7, 9, 12, 14, 16][k]; return all_(mische((0, seite(triangel(hz(h + 12)), 0), 1), (.09, seite(triangel(hz(h + 12 + [7, 5, 3, 5, 3, 7, 5, 8][k]), 1.8), -.5 + .14 * k), .35), (.05, glitzer(.7, 30, 12, 20), .12)), .3, 4.0, 5200)
    @klang("komet_zieht", 1, -20, 0.0, ogg=True)
    def _(i): # langes Glitzern, von sehr weit rechts nach sehr weit links
        s = 14.0; n = int(s * SR); h = bogen(n, [(0, 0), (.5, 1), (1, 0)]) ** 1.5; p = np.linspace(.92, .08, n); y = np.zeros((n + SR, 2)); l = wandernd(rausch(s), bogen(n, [(0, 2600), (.5, 3600), (1, 1700)]), 2.2) * h * .5 + ton(bogen(n, [(0, 1175), (.5, 1047), (1, 784)]) * (1 + .003 * ton(np.full(n, 5.)))) * h * .07; y[:n, 0] = l * np.sqrt(1 - p); y[:n, 1] = l * np.sqrt(p)
        for _ in range(620):
            u = zf(0, 1)
            if zf(0, 1) < np.sin(np.pi * u) ** 2: x = tupf(penta(int(zf(9, 21))), zf(.008, .06)); a = int(u * s * SR); q = np.clip(p[min(n - 1, a)] + zf(-.15, .15), 0, 1); g = zf(.05, .5); x = x[:len(y) - a]; y[a:a + len(x), 0] += x * g * np.sqrt(1 - q); y[a:a + len(x), 1] += x * g * np.sqrt(q)
        return all_(y, .25, 4.0, 5200)
    @klang("finsternis", 1, -24, 0.0, ogg=True)
    def _(i): # 40 s. Ein einziger hoher Ton. In der Mitte gesellt sich ein zweiter dazu, sie schweben, und einer geht wieder
        s = 40.0; n = int(s * SR); t = np.arange(n) / SR; f1 = 784 * (1 + .0012 * np.sin(2 * np.pi * .23 * t)); f2 = 1174.7 * (1 + .0012 * np.sin(2 * np.pi * .19 * t + 1)); a = bogen(n, [(0, 0), (.12, .6), (.45, 1), (.85, .5), (1, 0)]); b = bogen(n, [(0, 0), (.34, 0), (.50, .8), (.75, .7), (.9, 0), (1, 0)])
        faeden = koernig(16.0, 2.4, lambda u: saite(hz([19, 24, 28, 31, 33][int(zf(0, 5))]), 2.0, .5, .997) * zf(.2, .8), lambda u: np.sin(np.pi * u), 1.0)                                # wie man über einen gespannten Faden streicht
        return all_(mische((0, seite((ton(f1) + ton(f1 * 1.0007)) * a, -.2), .5), (0, seite((ton(f2) + ton(f2 * 1.0006)) * b, .3), .34), (0, weit(lambda: wandernd(rausch(s), f1, 40) * a), .5), (15.0, faeden, .12), (0, ton(np.full(n, 65.4)) * bogen(n, [(0, 0), (.2, 1), (.85, 1), (1, 0)]), .10)), .35, 6.0, 3200)
    # ---------- Die Planetenparade ----------
    for k in range(7):
        @klang("parade_ton_%d" % k, 1, -20, 0.0)
        def _(i, k=k): # C-Dur-Tonleiter, der letzte Ton fehlt noch
            f = hz([-12, -10, -8, -7, -5, -3, -1][k]); return all_(mische((0, stein(f, 2.8), .8), (.0, orgelt(f, 2.4) * bogen(int(2.4 * SR), [(0, 0), (.05, 1), (.4, .5), (1, 0)]), .35), (0, triangel(f * 4, 1.6), .15), (0, blase(f, .2, .008, .6, 0, .1, .8, .9), .5)), .3, 4.0, 2600)
        @klang("klack_%d" % k, 1, -15 + .7 * k, 0.0, duckt=.04 * k)
        def _(i, k=k): # tiefer, tiefer. Der siebte ist der weiche mit dem Haar: kein Klack mehr, eher ein Mpf
            f = hz([0, -3, -5, -8, -12, -17, -24][k])
            if k == 6: return all_(mische((0, daunen(.5, .03), .8), (0, saettigen(ton(bogen(SR, [(0, 110), (.08, 62), (1, 49)])) * huelle(SR, .006, .25), 1.6), 1.1), (.03, blase(98, .4, .03, .5, .1, .18, .2, .9), .8)), .35, 5.0)
            return all_(mische((0, holz(f * 2, .3, .8), 1.0), (0, durchs_seil(knack(500, 4000, .006), 2200), 1.0), (0, stein(f, 1.6 + .2 * k), .9), (.0, ton(bogen(SR, [(0, f * .8), (.05, f * .5), (1, f * .45)])) * huelle(SR, .002, .12 + .04 * k), .7)), .35, 5.0)
    @klang("pock", 1, -14, 0.0, duckt=.5, ogg=True)
    def _(i): # ein Finger auf ein Kissen. Und das Kissen ist der Himmel
        return raum2(mische((0, blase(110, .22, .012, .5, 0, .07, .5, 1), 1.0), (0, tief(rausch(.2), 420) * huelle(int(.2 * SR), .004, .035), 2.2), (.02, ton(np.linspace(82, 49, SR)) * huelle(SR, .008, .16), .8), (.05, weit(lambda: tief(rausch(1.2), 500) * huelle(int(1.2 * SR), .05, .3)), .25)), 1.1, .10, 900)
    @klang("himmel_faltet", 1, -14, 0.0, duckt=.4, ogg=True)
    def _(i): # ein riesiges Bettlaken: Die Falte läuft einmal ringsum, dann schaukeln tausend Sterne an ihren Fäden
        s = 5.0; n = int(s * SR); p = .5 + .48 * np.sin(np.linspace(0, 2.2 * np.pi, n)); h = bogen(n, [(0, 0), (.06, 1), (.5, .6), (1, 0)]); y = (wandernd(rausch(s), bogen(n, [(0, 1300), (.2, 620), (1, 210)]), .9) * (.5 + .5 * np.abs(np.sin(2 * np.pi * np.cumsum(bogen(n, [(0, 6), (1, 1.4)])) / SR))) + .6 * tief(rausch(s), 160)) * h
        t = [(0, np.stack([y * np.sqrt(1 - p), y * np.sqrt(p)], 1), 1.0), (.1, flapp(.9, 300, 2.2), .5)]
        for q in range(26): f = penta(int(zf(9, 20))); a = .9 + zf(0, 3.4); g = zf(.05, .16); w = zf(.42, .6); x = seite(triangel(f, .8), zf(-.9, .9)); t += [(a + w * r, x, g * .6 ** r) for r in range(4)]                 # hin und her, jedes Mal leiser
        return raum2(mische(*t), 3.4, .25, 2600)
    # ---------- Der Urknall-Nieser ----------
    @klang("sterne_ziehen", 1, -22, 0.0, bus="Nieser", ogg=True)
    def _(i): # 10 s: alle Sterne nach innen, immer enger, immer leiser, bis zu einem Punkt. Den hört man
        s = 10.0; n = int(s * SR); u = np.linspace(0, 1, n); b = 1 - u ** 1.5; t = []
        for q in range(9): f = hz([-24, -17, -12, -5, 0, 7, 12, 16, 19][q]); g = f + (hz(24) - f) * np.clip((u - .25) / .72, 0, 1) ** 2.2; t.append((0, seite(ton(g) * bogen(n, [(0, 0), (.3, 1), (.95, .18), (.97, .12), (1, 0)]), [0, -.4, .4, -.7, .7, -.9, .9, -.5, .5][q] * b), .22 / (1 + .12 * q)))
        t += [(0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 300), (.9, 2400), (1, 2093)]), 1.6 + 0) * bogen(n, [(0, 0), (.7, .8), (.93, .1), (1, 0)])), .5), (9.75, tupf(hz(24), .05), .22)]; return mische(*t)
    @klang("stimme_ohoh", 1, -19, 0.0, bus="Nieser")
    def _(i): # sehr nah, verschlafen, freundlich, im selben Helm. In normaler Größe, zum ersten Mal
        rund = lambda x: x * bogen(len(x), [(0, 0), (.18, 1), (.55, .8), (1, 0)])
        return im_helm(mische((0, atemzug(.7, True), .22), (.62, rund(ich("oo", [(0, 208), (1, 196)], .55, None, .30)), .9), (1.04, rund(ich("ooo", [(0, 175), (.3, 165), (1, 139)], .45, None, .34)), 1.0)), .55)
    @klang("riese3_tschi_fern", 1, -27, 0.0, bus="Nieser", ogg=True)
    def _(i): # ganz weit weg. Kein Knall
        x = ich("TSii", [(0, 330), (1, 247)], .9, {1: 1.4}, .4, 1.2); return raum2(tief(mono(im_helm(x, .4)), 1900) * .5, 5.5, .8, 1700)
    for k in range(8):
        @klang("stern_plopp_%d" % k, 1, -22, 0.0)
        def _(i, k=k): f = penta(3 + k); return all_(mische((0, blase(f * .5, .2, .010, .5, .3, .08, .4, .6, .25), 1), (.02, triangel(f * 2, .9), .16), (.0, mische((0, holz(f * .75, .15, .3), 1)), .25)), .28, 2.6, 3600)
