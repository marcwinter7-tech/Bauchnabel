"""Klänge der Kleinstadt (Schicht 18): ein Kinderzimmer am Aufräumtag. Die Hand ist riesig und freundlich, die Häuser sind aus Pappe, alle rufen vergnügt aus Ballons. Kein Klang deutet Schaden an. Wird von klaenge.py geladen."""
from riese3 import *
from schlafzimmer import flapp, knarrt, daunen, glocke_blech_
from rocko import klatsch, trommel

LATERNEN = [0, 2, 4, 7, 9, 12, 14, 16]
def gasse(x, anteil=.15, nach=1.0): return raum2(x, nach, anteil, 4600)                    # Hauswände links und rechts
def abend(x, anteil=.2, nach=2.4): return raum2(x, nach, anteil, 3400)                      # weit, über den Dächern
def ziegel(gross=1.0): f = zf(620, 1500) / gross; return moden(.12, [(f, 1, .014 * gross), (f * 1.83, .7, .010), (f * 3.1, .4, .005)], .0002)
def pappe(f, d=1.0): n = int(.3 * SR); return mische((0, ton(f * (1 + 1.0 * np.exp(-np.arange(n) / SR / .012))) * huelle(n, .001, .07 * d), 1.1), (0, moden(.25, [(f * 2.7, 1, .03), (f * 4.9, .6, .018), (f * 8.1, .35, .008)], .0004), .9), (0, band(rausch(.12), 700, 4200) * huelle(int(.12 * SR), .0004, .012), .9))
def trichter(x): m = mono(x); y = band(np.tanh(gleich_laut(m, .5) * 2.2), 420, 3100, 3); return y + .5 * resonanz(y, 1050, 4) # Flüstertüte
def handschuh(s, form): n = int(s * SR); return weit(lambda: (wandernd(rausch(s), 420 + 700 * bogen(n, form), 1.2) + .3 * band(rausch(s), 1500, 4200)) * bogen(n, form))

def anmelden(klang):
    # ---------- Juckpulver und die Hand ----------
    @klang("pulver_streut", 1, -27, 0, True, bus="Hand")
    def _(i): # Salz auf Trommelfell, im Takt der Streubewegung (0,4 s)
        s = 1.6; y = np.zeros(int(s * SR))
        for _ in range(520): a = zf(0, s); u = a % .4 / .4; kreis_dazu(y, a, moden(.02, [(zf(3200, 7800), 1, zf(.0008, .003)), (zf(240, 420), .5, .006)], .0002), zf(.1, 1) * (.25 + .75 * np.exp(-u / .3)))
        for k in range(4): kreis_dazu(y, .4 * k, tief(rausch(.1), 1500) * huelle(int(.1 * SR), .01, .03), 1.0)
        return y
    @klang("pulver_kribbelt", 1, -31, 0, True)
    def _(i): # tausend kleine Füße, die nicht wissen, wohin, und dabei kichern
        s = 4.0; y = np.zeros(int(s * SR))
        for _ in range(900): a = zf(0, s); kreis_dazu(y, a, tupf(zf(900, 3200), zf(.002, .005)), zf(.05, .7) * (.6 + .4 * np.sin(2 * np.pi * a * 3 / s * 2)))
        for _ in range(44): kreis_dazu(y, zf(0, s), tupf(penta(int(zf(9, 18))), zf(.02, .05)), zf(.1, .5))
        return y
    @klang("pulver_klecks", 4, -20, .05, bus="Hand")
    def _(i): return schlauch(mische((0, mono(koernig(.22, 260, lambda u: moden(.02, [(zf(3000, 7500), 1, .002), (zf(260, 420), .5, .006)], .0002) * zf(.2, 1), lambda u: 1 - u)), .9), (0, blase([392, 440, 523, 587][i], .14, .01, .5, .2, .06, .6, .5), .6), (.05, glitzer(.4, 40), .35)), .25, 1.4)
    @klang("finger_pfeifen", 1, -14, 0.0)
    def _(i): # die Luft aus Schicht 2 (gleicher Zufall, gleicher Klang), nur der letzte Augenblick davon. Bei 0,8 s ist die Hand da
        saat(sum(map(ord, "finger_kommt")) * 7); s = 5.6; n = int(s * SR); luft = (tief(rausch(s), 170, 3) * 6 * np.linspace(0, 1, n) ** 2.2)[-int(.8 * SR):]; m = len(luft)
        pfeif = wandernd(rausch(.8), bogen(m, [(0, 1500), (1, 620)]), 9) * bogen(m, [(0, 0), (.7, 1), (.97, .8), (1, 0)]); return raum2(mische((0, luft * bogen(m, [(0, 0), (.3, 1), (.97, 1), (1, 0)]), 1), (0, pfeif, 1.1), (0, weit(lambda: wandernd(rausch(.8), bogen(m, [(0, 300), (1, 900)]), 1.1) * bogen(m, [(0, 0), (.9, 1), (1, 0)])), .6)), 1.8, .21, 3800)
    @klang("hand_kratzt", 1, -18, 0, True, ogg=True)
    def _(i): # Handschuhstoff auf Dachpappe, ein Zug je Sekunde, hin und her
        s = 2.0; y = np.zeros((int(s * SR), 2))
        for k in range(2):
            n = int(.86 * SR); u = np.linspace(0, 1, n); rillen = .3 + .7 * np.clip(ton(30 + 26 * np.sin(np.pi * u)), 0, 1) ** .6; x = handschuh(.86, [(0, 0), (.15, .8), (.6, 1), (1, 0)]) * rillen[:, None] + (ton(np.full(n, 82.)) * rillen * np.sin(np.pi * u) * .35)[:, None]; [kreis_dazu(y[:, c], k + .04, x[:, c], 1) for c in (0, 1)]
            for _ in range(26): a = k + zf(.1, .95); p = zf(0, 1); x = ziegel(zf(.9, 1.8)); kreis_dazu(y[:, 0], a, x, .45 * p); kreis_dazu(y[:, 1], a, x, .45 * (1 - p))
        return y
    @klang("hand_furche", 1, -18, 0, True, ogg=True)
    def _(i): # vier Finger ziehen lange Furchen, alles kullert hinterher
        s = 2.4; y = np.zeros((int(s * SR), 2))
        for k in range(2):
            n = int(1.1 * SR); u = np.linspace(0, 1, n); x = handschuh(1.1, [(0, 0), (.2, 1), (.8, .8), (1, 0)]) + sum(seite(wandernd(rausch(1.1), 300 + 60 * q + 500 * u, 5) * np.sin(np.pi * u), -.7 + .45 * q) for q in range(4)) * .6 + seite(ton(np.full(n, 73.4)) * np.sin(np.pi * u) * .5, 0); [kreis_dazu(y[:, c], 1.2 * k, x[:, c], 1) for c in (0, 1)]
            for _ in range(34): a = 1.2 * k + zf(.25, 1.25); p = zf(0, 1); x = pappe(zf(180, 380), .4) if zf(0, 1) < .25 else ziegel(zf(.8, 1.6)); kreis_dazu(y[:, 0], a, x, .4 * p); kreis_dazu(y[:, 1], a, x, .4 * (1 - p))
        return y
    @klang("hand_schnipst", 2, -7.5, .02, duckt=.5)
    def _(i): # Daumen und Zeigefinger legen sich aneinander, Gummi und Stoff spannen sich. Bei genau 0,70 s: SCHNIPP
        n = int(.62 * SR); spannt = (wandernd(rausch(.62), bogen(n, [(0, 500), (1, 1500)]), 5) + .4 * ton(bogen(n, [(0, 131), (1, 294)]))) * np.clip(ton(bogen(n, [(0, 14), (1, 40)])), 0, 1) * bogen(n, [(0, 0), (.9, 1), (1, .8)]); m = int(1.4 * SR)
        schnipp = mische((0, knack(700, 5200, .008), 2.2), (0, moden(.3, [(740, 1, .03), (1250, .9, .022), (2100, .5, .012)], .0002), 1.6), (0, saettigen(ton(bogen(m, [(0, 290), (.03, 98), (.3, 55), (1, 42)])) * huelle(m, .0008, .30), 2.4), 1.5), (.004, weit(lambda: wandernd(rausch(1.4), bogen(m, [(0, 2600), (.1, 900), (1, 200)]), .9) * huelle(m, .002, .22)), 1.1))
        return abend(mische((.06, spannt, .22), (.70, dicht(schnipp, 2.2), 1.0)), .24, 2.6)
    @klang("hand_ueberlegt", 1, -19, 0.0)
    def _(i): return abend(mische((0, ballon(98, 131, .5, .5), .7), (.62, ballon(139, 110, .55, .5), .7), (.3, spuren(lambda k: tief(k, 900), strecken(ich("hm", [(0, 208), (.6, 233), (1, 311)], .7), 3.0)), .45)), .18)
    @klang("hand_klatscht_ab", 1, -9, 0.0)
    def _(i): n = int(.8 * SR); return abend(mische((0, dicht(mische((0, weit(lambda: band(rausch(.3), 350, 3200) * huelle(int(.3 * SR), .0008, .03)), 1.6), (0, ton(bogen(n, [(0, 230), (.06, 98), (1, 65)])) * huelle(n, .002, .16), 1.4)), 2), 1), (.35, fluegel(.5, 2, 380), .25), (.12, koernig(.9, 16, lambda u: ziegel(1.2) * zf(.1, .4), lambda u: 1 - u, .9), .4)), .22)
    @klang("hand_boing", 2, -17, .03)
    def _(i): n = int(.55 * SR); return gasse(mische((0, daunen(.25, .05), .6), (0, ton(131 * (1 + .5 * np.exp(-np.arange(n) / SR / .05)) * (1 + .12 * ton(np.linspace(17, 11, n)) * np.linspace(1, .1, n))) * huelle(n, .004, .16), 1), (0, ton(262 * (1 + .12 * ton(np.linspace(17, 11, n)))) * huelle(n, .004, .12), .4)))
    # ---------- Häuser ----------
    @klang("haus_wackelt", 3, -18, .04)
    def _(i): t = [(a + zf(0, .02), pappe(zf(300, 520), .5), zf(.4, .9)) for a in np.arange(0, .7, .085)]; return gasse(mische(*[(a, seite(x, .6 * (-1) ** k), g) for k, (a, x, g) in enumerate(t)], (0, knarrt(.7, 14, 34, (260, 560, 1200)), .5), (.1, koernig(.7, 26, lambda u: moden(.1, [(zf(2300, 4200), 1, .015)], .0003) * zf(.1, .5)), .35)))
    @klang("haus_schub_0", 1, -14, .03)
    def _(i): # das Dach rutscht herunter: Ziegel wie Dominosteine, dann schlägt die Dachrinne an
        return gasse(mische((0, koernig(.75, 60, lambda u: ziegel(1.0 + u) * zf(.3, 1), lambda u: min(1, .2 + u * 1.4), .9), .85), (0, weit(lambda: wandernd(rausch(.75), np.linspace(900, 2200, int(.75 * SR)), 1.4) * bogen(int(.75 * SR), [(0, 0), (.9, 1), (1, 0)])), .4), (.74, flapp(.03, 131, 1.0), 1.0), (.78, moden(.6, [(392, 1, .12), (930, .5, .06), (1710, .3, .03)], .0005), .3)))
    @klang("haus_schub_1", 1, -13.5, .03)
    def _(i): return gasse(mische((0, flapp(.24, 110, 1.3), 1.0), (.33, pappe(196), .5), (.42, pappe(165), .5), (.3, daunen(.6), .5), (.3, koernig(.7, 22, lambda u: holz(zf(300, 900), .06) * zf(.2, .8), lambda u: 1 - u), .5), (.55, moden(.5, [(784, 1, .10), (1980, .4, .04)], .0004), .15)))
    @klang("haus_schub_2", 1, -13, .03)
    def _(i): return gasse(mische((0, flapp(.28, 87, 1.6), 1.1), (.36, pappe(131), .7), (.48, pappe(110), .7), (.60, pappe(98), .6), (.35, daunen(.8), .5), (.4, koernig(.8, 20, lambda u: mische((0, moden(.15, [(zf(1500, 3000), 1, .03), (zf(3000, 5200), .5, .015)], .0003), 1)) * zf(.1, .5), lambda u: 1 - u), .5)))
    @klang("haus_schub_3", 1, -13, .03)
    def _(i): return gasse(mische((0, knarrt(.4, 18, 50, (180, 400, 900)), .5), (.36, ton(np.linspace(150, 62, 12000)) * huelle(12000, .002, .12), 1.3), (.36, flapp(.02, 73, 1.6), .9), (.62, blase(147, .4, .03, .4, .2, .2, .4, 1.3, .8), .9)), .2)
    @klang("haus_keller", 2, -14, .02)
    def _(i): # der Korken zuerst, dann das Weinregal, und eine Flasche rollt noch
        flasche = lambda f: moden(.4, [(f, 1, .09), (f * 2.3, .5, .04), (f * 4.1, .25, .015)], .0004)
        return gasse(mische((0, blase([196, 220][i], .34, .024, .4, .25, .2, 1.4, 1.2, .9), 1.2), *[(.12 + .07 * k + zf(0, .02), seite(flasche(hz([12, 7, 16, 9, 14, 19][k]) * .5), zf(-.7, .7)), .45) for k in range(6)], *[(.7 + .13 * k * (1 + .1 * k), flasche(620 - 12 * k), .22 * .8 ** k) for k in range(7)]), .2)
    @klang("dreirad", 1, -19, .02)
    def _(i): return gasse(mische((0, ballon(880, 1320, .28, .5), .8), (.30, ballon(1175, 780, .22, .5), .5), (.1, moden(.8, [(2093, 1, .2), (5200, .3, .05)], .0005), .25)))
    @klang("dachlawine", 1, -11, .03)
    def _(i): return abend(mische((0, blase(110, .4, .02, .5, 0, .2, .5, 1.3, .6), .9), (.15, koernig(2.2, 75, lambda u: ziegel(zf(.8, 1.8)) * zf(.3, 1), lambda u: np.sin(np.pi * min(1, u * 1.15)) ** .8, 1.0), 1.1), (.15, weit(lambda: wandernd(rausch(2.3), bogen(int(2.3 * SR), [(0, 300), (.5, 1200), (1, 300)]), 1) * bogen(int(2.3 * SR), [(0, 0), (.5, 1), (1, 0)])), .9), (2.3, daunen(.9), .8), (2.3, ton(np.linspace(120, 55, 9000)) * huelle(9000, .002, .1), 1)), .2)
    # ---------- Straßen ----------
    @klang("strasse_schluerf", 3, -14, .03, bus="Hand")
    def _(i): # das allererste Haar, nur als Straße: dasselbe Flattern, eine Oktave tiefer, viel länger, und am Ende peitscht sie
        s = 2.2 + .15 * i; n = int(s * SR); t = np.linspace(0, 1, n); flatter = ton(15 + 46 * t * t + 3 * i); offen = .5 + .5 * np.clip(flatter * 1.8 + .2, -1, 1); luft = rausch(s) * (.25 + .75 * offen)
        y = wandernd(luft, 230 + 900 * t ** 1.9 + 50 * flatter, 7) * 1.2 + wandernd(luft, 900 + 1700 * t ** 1.5, 5) * .55 + ton(75 + 210 * t ** 1.9) * offen * .30; y = y * bogen(n, [(0, 0), (.05, .55), (.85, 1), (1, 0)]); split = mono(koernig(s, 55, lambda u: tupf(zf(500, 2300), .004) * zf(.2, 1), lambda u: .3 + .7 * u))
        ende_ = mische((0, vorhanden("haar_schlaegt_auf_0"), 1.0), (0, knack(900, 7000, .006), .8), (.01, blase(165, .34, .022, .42, .2, .2, .8, 1.2, .8), 1.0)); return schlauch(mische((0, y / np.std(y) * .2, 1), (0, split, .22), (s - .03, ende_, .9)), .28, 1.8)
    for k in range(8):
        @klang("laterne_plopp_%d" % k, 1, -18, 0.0, bus="Hand")
        def _(i, k=k): f = hz(LATERNEN[k]); return schlauch(mische((0, blase(f, .16, .009, .5, .15, .08, .7, .7), 1), (.008, moden(.7, [(f * 2, 1, .16), (f * 5.5, .25, .03)], .001), .45), (.05, moden(.09, [(3100, 1, .01), (5200, .6, .006)], .0002), .25)), .28, 1.5)
    @klang("auto_hupt", 4, -20, .02, bus="Hand")
    def _(i): # klein und empört
        a, b = [(523, 659), (587, 494), (440, 554), (698, 698)][i]; n = int(.13 * SR); h = lambda f: tief(np.tanh(sum(ton(np.full(n, f * q)) / q for q in (1, 2, 3, 4, 5)) * 1.5), 3200) * bogen(n, [(0, 0), (.08, 1), (.85, .9), (1, 0)]); return schlauch(mische((0, h(a), .7), (0, h(a * 1.26), .4), ([.17, .16, .2, .15][i], h(b), .8), ([.17, .16, .2, .15][i], h(b * 1.26), .4)), .25, 1.5)
    # ---------- Ballons und Ansagen ----------
    @klang("ballons_jubeln", 3, -17, .02)
    def _(i): # von oben, aus vielen Richtungen, jeder Korb für sich
        t = [(abs(rng.normal(0, .22)), seite(tief(mund(["juhuu", "jeeI", "hujuu", "bRaawo"][k % 4], [(0, (h := zf(420, 820))), (.5, h * zf(1.25, 1.5)), (1, h)], zf(1.35, 1.7), zf(.65, .9), .15), zf(2200, 4500), 1), zf(-1, 1)), zf(.2, .8)) for k in range(26)]; return abend(mische(*t, (.35, menge(60, 1.8, lambda u: min(1, u * 5) * (1 - u)), .5), *[(.5 + .5 * i, moden(.8, [(1568, 1, .15), (3950, .3, .04)], .0005), .10)]), .3, 2.6)
    ansagen = [[(0, "wiiR", [(0, 262), (1, 294)], .85), (.42, "wEəRən-dan", [(0, 294), (1, 262)], 1.0), (1.35, "soo-waIT", [(0, 311), (.3, 330), (1, 247)], .8)],
               [(0, "nooIn", [(0, 294), (.5, 330), (1, 294)], .75), (.62, "koma", [(0, 262), (1, 262)], .95), (1.15, "fünf", [(0, 392), (.4, 415), (1, 294)], .62)],
               [(0, "fiiR", [(0, 262), (1, 277)], .85), (.75, "fünf", [(0, 277), (1, 294)], .85), (2.0, "nox-maal", [(0, 294), (.6, 247), (1, 233)], .9), (2.85, "fon-foRn", [(0, 247), (1, 196)], .85)],
               [(0, "süüT", [(0, 330), (1, 330)], .72), (.45, "haNg", [(0, 392), (.3, 415), (1, 330)], .62)],
               [(0, "hERTsliC", [(0, 262), (.4, 311), (1, 262)], .95), (.72, "wIl-komən", [(0, 294), (.5, 330), (1, 262)], .9), (1.75, "PuTs-TRuP", [(0, 330), (.4, 392), (1, 262)], .85)]]
    for k in range(5):
        @klang("lautsprecher_%d" % k, 1, -17, 0.0)
        def _(i, k=k):
            y = mische(*[(.22 + a, mund(w, [(q, f * .75) for q, f in m], 1.22, v, .10, .012, None, .7), 1) for a, w, m, v in ansagen[k]]); x = trichter(y); return abend(mische((0, knack(900, 3000, .004), .25), (.03, ton(np.linspace(1100, 1500, 4000)) * huelle(4000, .02, .03), .05), (0, seite(x, .2), 1), (.21, seite(tief(x, 1800), -.8), .28), (.37, seite(tief(x, 1400), .8), .16)), .22, 2.4)
    # ---------- Fahren, Uhr, Stern ----------
    @klang("strassenbahn", 1, -25, 0, True, ogg=True)
    def _(i):
        s = 4.8; y = kreis_rausch(s, lambda f: glocke(f, 160, .6) + .4 * glocke(f, 620, .5)) * .3 + .25 * kreis_welle(s, round(131 * s)) + .12 * kreis_welle(s, round(196 * s), 1)
        for k in range(8):
            for d, g in ((0, 1), (.11, .8)): kreis_dazu(y, .6 * k + d, mische((0, moden(.2, [(210, 1, .03), (640, .6, .02), (1650, .3, .01)], .0005), 1)), g)
        return y
    @klang("strassenbahn_klingel", 2, -17, .01)
    def _(i): return gasse(mische(*[(.13 * k, glocke_blech_(1046.5 if i == 0 else 1174.7), g) for k, g in enumerate((1, .8) if i == 0 else (1, .7, 1))], *[(.13 * k, moden(1.4, [(1046.5 if i == 0 else 1174.7, 1, .35)], .002), .4) for k in range(2)]), .15)
    @klang("turmuhr_schlag", 1, -12, 0.0, duckt=.7, ogg=True)
    def _(i): f = 196.0; return abend(mische((0, moden(5.0, [(f * .5, .5, 1.5), (f, 1, 1.2), (f * 1.004, .6, 1.1), (f * 1.19, .5, .8), (f * 1.5, .35, .6), (f * 2, .7, .6), (f * 2.51, .3, .3), (f * 3.01, .3, .25), (f * 4.2, .2, .12)], .002), 1), (0, knack(400, 2500, .012), .7), (-0, moden(.2, [(320, 1, .03)], .0005), .4)), .25, 3.0)
    @klang("zeiger_dreht", 1, -23, 0, True, ogg=True)
    def _(i):
        s = 2.4; y = kreis_rausch(s, lambda f: glocke(f, 240, .6)) * .12
        for k in range(24): kreis_dazu(y, .1 * k, moden(.09, [([392, 440, 330][k % 3], 1, .014), (1250, .7, .008), (2900, .4, .004)], .0002), .8 if k % 4 == 0 else .45)
        for k in range(4): kreis_dazu(y, .6 * k + .3, knarrt(.3, 30, 55, (300, 700, 1500)), .35)
        return y
    @klang("stern_entsteht", 1, -13, 0.0, duckt=.3, ogg=True)
    def _(i): # hundert kleine Töne laufen zusammen, werden still, und dann geht er auf wie eine Blume
        t = [(1.7 * u ** .6, seite(glanz(hz([0, 4, 7, 9, 12, 16, 19][int(zf(0, 7))] + 12), .6), zf(-.9, .9) * (1 - u)), .10 + .12 * u) for u in np.linspace(0, 1, 60)]; n = int(1.9 * SR); zug = weit(lambda: wandernd(rausch(1.9), bogen(n, [(0, 400), (1, 3200)]), 1.6) * bogen(n, [(0, 0), (.95, 1), (1, 0)]))
        m = int(4.2 * SR); auf_ = [(2.05 + .05 * k, seite(harfe(hz(h), 4.2, .03 + .02 * k), .7 * np.sin(k * 2)), .5 - .03 * k) for k, h in enumerate((-12, -5, 0, 4, 7, 11, 14, 19))]; return abend(mische((0, zug, .45), *t, *auf_, (2.05, ton(np.full(m, 65.4)) * bogen(m, [(0, 0), (.06, 1), (.4, .5), (1, 0)]), .9), (2.05, glitzer(1.8, 50), .4)), .28, 3.0)
    def glanz(f, s): return moden(s, [(f, 1, .09), (f * 2.76, .2, .02)], .001)
    @klang("stern", 1, -32, 0, True, ogg=True)
    def _(i): s = 6.0; w = [.7 + .3 * kreis_welle(s, q, q) for q in (2, 3, 1, 4, 3)]; return sum(a * (kreis_welle(s, round(f * s), p) + .5 * kreis_welle(s, round(f * s) + 1, p + 1)) * w[p] for p, (f, a) in enumerate(((131, 1), (196, .7), (330, .5), (494, .25), (784, .12)))) * .4 + kreis_rausch(s, lambda f: glocke(f, 420, .8) + .2 * glocke(f, 2600, .7)) * .25
    # ---------- Fenster und Erinnerungen ----------
    @klang("fenster_quietscht", 4, -21, .05)
    def _(i): s = [.42, .34, .5, .3][i]; n = int(s * SR); f = bogen(n, [[(0, 620), (.5, 1180), (1, 760)], [(0, 1080), (1, 640)], [(0, 560), (.4, 1000), (.7, 840), (1, 1320)], [(0, 800), (1, 1400)]][i]); return gasse(mische((0, (saettigen(ton(f) + .4 * ton(2.02 * f), 2) * tief(np.clip(ton(np.full(n, 47.)), 0, 1), 200, 1) * .5 + wandernd(rausch(s), f * 1.5, 6)) * bogen(n, [(0, 0), (.1, 1), (.9, .7), (1, 0)]), .8), (0, tief(rausch(s), 1200) * bogen(n, [(0, 0), (.5, 1), (1, 0)]), .3)), .12)
    def floete(f, d, schief=0): n = int(d * SR); v = np.full(n, f * 2 ** (schief / 1200)) * (1 + .006 * tief(rng.standard_normal(n), 8) * 30); return (ton(v) + .12 * ton(2 * v) + .06 * ton(3 * v) + .9 * wandernd(rausch(d)[:n], v, 14) + .1 * band(rausch(d)[:n], 2000, 6000)) * bogen(n, [(0, 0), (min(.3, .04 / d), 1), (.85, .8), (1, 0)])
    def kind(w, m, v=.85): return mund(w, m, 1.34, v, .14, .012, None, .5)
    def frau(w, m, v=.85): return mund(w, m, 1.18, v, .22, .010, None, .5)
    def mann(w, m, v=.85): return mund(w, m, 1.0, v, .2, .008, None, .5)
    szenen = [
        lambda: mische((0, moden(.12, [(1500, 1, .008), (420, .8, .015)], .0002), .5), (.7, mann("wIlsTduu", [(0, 123), (.6, 139), (1, 165)], .85), .7), (1.7, frau("jaa", [(0, 247), (.3, 330), (1, 262)], .6), .9), (2.2, moden(1.5, [(1568, 1, .4), (4320, .3, .1)], .001), .25)),
        lambda: mische(*[(a * .42, floete(hz(h + 12), l * .40, zf(-45, 45)), .7) for a, l, h in zip([0, 2, 3.2, 5.1, 6.3], [2, 1, 2, 1, 1.6], [7, 4, 7, 9, 7.8])], (3.5, holz(196, .3), .8), (3.7, holz(196, .3), .8), (3.9, holz(196, .3), .9)),
        lambda: mische(*[(.32 * k, mische((0, moden(.15, [(880, 1, .012), (2700, .6, .006), (240, .8, .02)], .0002), 1)), .8) for k in range(3)], (1.3, moden(1.6, [(784, 1, .3), (1950, .4, .1)], .001), .3), (1.6, frau("sooo", [(0, 247), (.4, 294), (1, 220)], .6), .8), (2.4, summen(hz(-5), .6, 1.17), .4), (3.0, summen(hz(-8), .8, 1.17), .4)),
        lambda: mische(*[(.6 * k, holz(700 if k % 2 else 800, .06), .35) for k in range(6)], (.8, im_helm(atemzug(1.2, True, .6)), .25), (2.2, im_helm(atemzug(1.4, False, .6)), .25)),
        lambda: mische(*[(a, mische((0, blase(131, .2, .01, .6, 0, .08, .5, .9), .8), (0, band(rausch(.05), 400, 2500) * huelle(int(.05 * SR), .0005, .01), .5)), g) for a, g in ((0, 1), (.62, .8), (1.08, .65), (1.42, .5), (1.66, .4))], (.5, kind("hihihii", [(0, 520), (.5, 620), (1, 440)], 1.1), .5), (1.9, kind("nox-maal", [(0, 440), (.5, 587), (1, 440)]), .6)),
        lambda: mische((0, koernig(3.6, 55, lambda u: tropfen_(zf(1100, 2600)) * zf(.1, .7)), .5), *[(.5 + .75 * k, summen(hz(h - 12), .75, 1.17), .55) for k, h in enumerate((7, 4, 0, 2))]),
        lambda: mische(*[(a, moden(.06, [(1900, 1, .004), (620, .8, .008), (3900, .5, .002)], .0002), zf(.5, .9)) for a in np.cumsum(rng.uniform(.09, .22, 14))], (2.6, moden(1.0, [(2637, 1, .25), (6900, .2, .04)], .0008), .5), (2.95, koernig(.4, 90, lambda u: tupf(2200, .002)), .5)),
        lambda: mische(*[(.7 * k, moden(.4, [(2350, 1, .06), (5100, .5, .03), (3600, .4, .03)], .0003), .4) for k in range(4)], (.35, wandernd(rausch(.4), np.linspace(700, 2200, int(.4 * SR)), 4) * bogen(int(.4 * SR), [(0, 0), (.8, 1), (1, 0)]), .5), (1.0, band(mische(*[(.26 * k, blech(hz(h), .24), 1) for k, h in enumerate((0, 4, 7, 4, 9, 7, 4, 2, 0))]), 500, 2200), .05), (2.6, mann("mmm", [(0, 131), (.5, 147), (1, 123)], .5), .6)),
        lambda: mische(*[(.36 * k, zupf(hz([-12, -5, -8][k % 3] if k % 3 else [-24, -29, -27, -24][k // 3]), .6), .4 if k % 3 else .7) for k in range(12)], *[(.36 * a, summen(hz(h), .36 * l, 1.1), .35) for a, l, h in ((0, 2, 4), (2, 1, 5), (3, 3, 7), (6, 2, 9), (8, 1, 7), (9, 3, 4))], *[(.36 * k, tief(rausch(.12), 1400) * huelle(int(.12 * SR), .01, .03), .35) for k in range(12)]),
        lambda: mische((0, mono(vorhanden("ur_schnurrt"))[:int(3.2 * SR)] * bogen(int(3.2 * SR), [(0, 0), (.1, 1), (.85, 1), (1, 0)]), 1.5), (1.4, mund("miIaau", [(0, 587), (.4, 784), (1, 440)], 1.5, .7, .1), .4)),
        lambda: mische((0, wandernd(rausch(.7), np.linspace(900, 1600, int(.7 * SR)), 1.5) * bogen(int(.7 * SR), [(0, 0), (.6, 1), (1, 0)]), .8), (.95, klatsch(12), .9), (1.2, klatsch(12), .8), (1.42, klatsch(12), .8), (1.0, chor("jeeI", [[(0, 440), (.5, 587), (1, 494)], [(0, 262), (.5, 330), (1, 294)]], 7, .05, (1.0, 1.5)), .5)),
        lambda: mische((0, frau("guuTə-naxT", [(0, 262), (.4, 294), (1, 196)], .7), .8), (1.7, kind("naxT", [(0, 392), (1, 294)], .7), .6), (2.6, moden(.08, [(900, 1, .008), (2300, .6, .004)], .0002), .8), (2.9, tief(rausch(.8), 500) * bogen(int(.8 * SR), [(0, 0), (.3, 1), (1, 0)]), .3))]
    def tropfen_(f): return ton(np.linspace(f, f * 1.7, 2200)) * huelle(2200, .0008, .013)
    for k in range(12):
        @klang("szene_%d" % k, 1, -24, 0.0, duckt=.4, ogg=True)
        def _(i, k=k): # wie es dort einmal war: hinter Glas, ein bisschen vergilbt
            x = szenen[k](); x = spuren(lambda q: tief(hoch(q, 170), 2700), x if x.ndim == 2 else seite(x)); return raum2(x, 1.5, .34, 2800)
    # ---------- Achterbahn, Umzug, Strickmilbe ----------
    @klang("bahn_faehrt", 1, -21, 0, True, bus="Hand", ogg=True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 210, .6) + .5 * glocke(f, 760, .6) + .15 * glocke(f, 3000, .7)) * (.75 + .25 * kreis_welle(s, 48))
        for k in range(12): kreis_dazu(y, .25 * k, moden(.12, [(330, 1, .02), (880, .5, .01), (2100, .3, .005)], .0003), 1.2 if k % 2 == 0 else .7)
        return y
    @klang("bahn_juhu", 3, -16, .03, bus="Hand")
    def _(i): return raum2(mische(*[(.07 * k, seite(mund(["wuhuuu", "jiiiii", "huuuuu"][i], [(0, (f := zf(480, 820))), (.35, f * 1.5), (.7, f * 1.35), (1, f * .8)], zf(1.35, 1.7), .55, .16, .03), zf(-.8, .8)), .7) for k in range(6)]), .7, .12, 5000)
    @klang("kapelle", 1, -21, 0, True, ogg=True)
    def _(i): # Marsch in C, 112 Schläge. Jeder kann seine Stimme. Fast
        v = 60 / 112; s = Spur(0, 32 * v); lied = [(0, 1, 7), (1, .5, 7), (1.5, .5, 9), (2, 1, 7), (3, 1, 4), (4, 1, 0), (5, .5, 2), (5.5, .5, 4), (6, 2, 2), (8, 1, 5), (9, .5, 5), (9.5, .5, 7), (10, 1, 9), (11, 1, 5), (12, 1, 4), (13, .5, 2), (13.5, .5, 4), (14, 2, 0)]
        for q in (0, 16):
            for a, d, h in lied:
                for o, g, p, c in ((0, .5, .35, 9), (-3 if h in (0, 7) else -4 if h in (4, 9) else -5, .35, -.35, -14), (12, .16, .6, 22)): fehler = (h == 5 and a > 9 and o == 0 and q); s.dazu((q + a) * v + zf(-.012, .018), blech(hz(h + o + fehler) * 2 ** (zf(-abs(c), abs(c)) / 1200), d * v * .88), g * .5, p)
        for t in range(8):
            am = [0, 0, -7, -5, 0, 0, -7, 0][t]
            for b in range(4):
                w = (4 * t + b) * v
                if b % 2 == 0: s.dazu(w, tuba(hz(am - 24 + (7 if b and am == 0 else 0)), .38), .9, -.1); s.dazu(w, trommel("kick"), .8)
                else: [s.dazu(w + .008 * j, blech(hz(am + z - 12), .15), .22, -.6 + .3 * j) for j, z in enumerate((12, 16, 19))]; s.dazu(w, trommel("snare"), .45, .4); s.dazu(w, trommel("becken")[:int(.35 * SR)] * np.linspace(1, 0, int(.35 * SR))[:, None], .22)
            if t == 6: s.dazu((4 * t + 3.6) * v, moden(1.0, [(2093, 1, .25), (4900, .3, .05)], .0005), .7, -.7) # die ernste Triangel, einen Schlag zu spät, sehr überzeugt
        return s.y
    @klang("stricknadeln", 1, -27, 0, True)
    def _(i): # klick, klick, und manchmal zieht sie Wolle nach
        s = 3.2; y = np.zeros(int(s * SR))
        for a in (0, .28, .56, .84, 1.12, 1.62, 1.90, 2.18, 2.46): kreis_dazu(y, a + zf(0, .02), moden(.08, [(zf(1850, 2050), 1, .010), (4300, .5, .005), (760, .4, .008)], .0002), zf(.6, 1)); kreis_dazu(y, a + .09, moden(.06, [(2400, 1, .006)], .0002), .3)
        kreis_dazu(y, 2.7, tief(hoch(rausch(.4), 600), 2600) * bogen(int(.4 * SR), [(0, 0), (.4, 1), (1, 0)]), .35); return y
    @klang("strickmilbe", 3, -19, 0.0)
    def _(i): # sehr alt, sehr freundlich, die Stimme wackelt ein bisschen
        s = [[(0, "ax", [(0, 392), (1, 330)], .6), (.62, "IsT-EsSon", [(0, 330), (.6, 370), (1, 349)], .85), (1.65, "hoIITə", [(0, 392), (.4, 494), (1, 440)], .7)], [(0, "guuTə-naxT", [(0, 370), (.5, 392), (1, 262)], .66), (1.35, "haus", [(0, 330), (1, 247)], .6)], [(0, "naa-dan", [(0, 370), (.5, 415), (1, 330)], .7), (1.0, "wol-mə-maal", [(0, 330), (.6, 392), (1, 294)], .75)]][i]
        return gasse(mische(*[(a, mund(w, m, 1.42, v, .30, .035, None, .5), 1) for a, w, m, v in s]), .10)
    # ---------- Das Rathaus ----------
    for k in range(6):
        @klang("seil_%d" % k, 1, -16, 0.0)
        def _(i, k=k): f = hz([-12, -10, -8, -5, -3, 0][k]); return gasse(mische((0, knarrt(.45, 20, 46 + 5 * k, (260 + 20 * k, 600 + 30 * k, 1300)), .5), (.40, zupf(f, 1.4, .6), 1.0), (.40, pappe(131 + 12 * k), .7), (.5, koernig(.4, 24, lambda u: ziegel() * zf(.1, .5)), .3 + .06 * k)), .2, 1.6)
    @klang("rathaus_knirscht", 1, -13, 0.0, duckt=.4, ogg=True)
    def _(i): # es hebt sich, es sinkt wieder. Stille
        s = 4.2; n = int(s * SR); return abend(mische((0, knarrt(s, 5, 26, (110, 270, 640)), 1.0), (.4, knarrt(3.4, 7, 30, (180, 420, 980)), .5), (.3, ton(bogen(n, [(0, 49), (.6, 65), (1, 49)])) * bogen(n, [(0, 0), (.6, 1), (.9, .3), (1, 0)]), .6), (.8, koernig(2.8, 14, lambda u: ziegel(1.3) * zf(.1, .6), lambda u: np.sin(np.pi * u)), .5), (3.9, pappe(65, 2.5), 1.5), (3.95, moden(2.5, [(98, 1, .5), (196, .5, .5), (233, .3, .3)], .003), .4)), .24)
    @klang("rathaus_steigt", 1, -12, 0.0, duckt=.0, ogg=True)
    def _(i): # Wind unter den Ballons, die Glocke wandert nach oben, unten rufen alle durcheinander Namen und Adressen, immer ferner
        s = 12.0; n = int(s * SR); t = [(0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 220), (.3, 600), (1, 1500)]), .9) * bogen(n, [(0, 0), (.15, 1), (.6, .7), (1, 0)])), .55), (0, knarrt(2.4, 24, 9, (150, 360, 820)) * np.linspace(1, 0, int(2.4 * SR)), .5)]
        for k in range(5): f = 196 * [1, 1, 1, 1.5, 1][k]; t.append((.9 + 2.1 * k, seite(tief(moden(3.6, [(f, 1, .9), (f * 1.19, .5, .6), (f * 2, .7, .5), (f * 2.5, .3, .25), (f * 4.2, .2, .1)], .003), 4000 - 650 * k), .25 * (-1) ** k), .5 - .07 * k))
        for k in range(26): u = zf(.05, .95); f = zf(300, 800); t.append((u * 10.5, seite(tief(mund(["haloo", "hiiR", "looTTə", "gaaRTənsTRaasə", "numəR-naIn", "bIs-daan", "maksi", "juhuu"][k % 8], [(0, f), (.5, f * 1.25), (1, f)], zf(1.3, 1.7), .9, .12), 4200 - 3000 * u), zf(-1, 1)), (.45 - .33 * u) * zf(.5, 1)))
        for k, h in enumerate((-12, -5, 0, 4, 7, 12, 16)): m = int((8.5 - .6 * k) * SR); t.append((2.4 + 1.0 * k, seite(gestrichen(hz(h), m / SR + .001)[:m] * bogen(m, [(0, 0), (.35, 1), (.75, .8), (1, 0)]), .6 * np.sin(2 * k)), .13))
        t.append((9.6, menge(90, 2.0, lambda u: np.sin(np.pi * u)), .22)); return abend(mische(*t), .3, 3.0)
    @klang("stein_faellt", 1, -21, 0.0, duckt=0.0, ogg=True)
    def _(i): n = int(5.0 * SR); return raum2(mische((0, holz(330, .15), .8), (.28, holz(294, .15), .6), (.5, seite(ton(bogen(n, [(0, 1760), (.3, 900), (1, 196)])) * bogen(n, [(0, 0), (.03, 1), (.5, .35), (1, 0)]), 0), .35), (.5, wandernd(rausch(5.0), bogen(n, [(0, 1500), (1, 300)]), 2) * bogen(n, [(0, 0), (.05, 1), (1, 0)]), .4)), 3.0, .35, 2800)
    # ---------- Der neunte Nieser, wie unter einem Helm ----------
    def haa(w, m, v, d): return im_helm(ich(w, m, v, d, .5), .9)
    @klang("riese3_niest_0", 1, -13, 0.0, duckt=0.0, bus="Nieser", ogg=True)
    def _(i): # ein einziger Zug von zehn Sekunden. Dumpf und nah zugleich
        s = 10.0; n = int(s * SR); x = strecken(mische((0, im_helm(atemzug(3.0, True)), .9), (.9, haa("haaaa", [(0, 196), (.6, 233), (1, 277)], .62, {2: 1.6, 3: 1.6}), .8)), 3.3); x = auf(spuren(lambda k: tief(k, 1700), x), n) * bogen(n, [(0, .15), (.3, .5), (.97, 1), (1, 0)])[:, None]
        zug = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 180), (1, 900)]), .9) * bogen(n, [(0, 0), (.95, 1), (1, 0)])); leinen = koernig(9.6, 12, lambda u: holz(zf(200, 600), .1) * zf(.1, .6) * u, lambda u: u, 1.0); return raum2(mische((0, gleich_laut(x), 1), (0, gleich_laut(zug), .7), (0, leinen, .5)), .8, .12, 1800)
    @klang("riese3_niest_1", 1, -6.5, 0.0, duckt=0.0, bus="Nieser", ogg=True)
    def _(i): # "-tschpf." Höflich, hinter der Hand. Der Himmel wackelt trotzdem
        s = 6.0; n = int(s * SR); x = riesig(im_helm(ich("TSPf", [(0, 277), (1, 175)], .75, {1: 1.2, 3: 2.0}, .5, 1.4), .9), 2.6, 2600, 1.0, .2); wumm = saettigen(ton(bogen(n, [(0, 150), (.03, 62), (.4, 41), (1, 33)])) * huelle(n, .01, .9), 2.0)
        stoff = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 900), (.2, 420), (1, 160)]), .9) * bogen(n, [(0, 0), (.04, 1), (.3, .6), (1, 0)]) * (.6 + .4 * np.abs(np.sin(2 * np.pi * np.cumsum(bogen(n, [(0, 5), (1, 1.2)])) / SR)))); return raum2(dicht(mische((0, gleich_laut(x), 1.0), (.10, wumm, .8), (.10, stoff, .9)), 1.8), 3.4, .3, 1800)
    @klang("riese3_niest_2", 1, -18, 0.0, bus="Nieser", ogg=True)
    def _(i): return raum2(mische((0, spuren(lambda k: tief(k, 1500), strecken(im_helm(mische((0, wandernd(rausch(.4), np.linspace(700, 1900, int(.4 * SR)), 2.6) * bogen(int(.4 * SR), [(0, 0), (.8, 1), (1, 0)]), 1.0), (.75, ich("hmm", [(0, 208), (.4, 233), (1, 175)], .7, None, .35), .8)), .9), 3.0)), 1)), 2.6, .25, 1600)
    @klang("visier_beschlaegt", 1, -24, 0.0, ogg=True)
    def _(i): s = 5.0; n = int(s * SR); return raum2(mische((0, weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 380), (.2, 620), (1, 260)]), 1.0) + .12 * hoch(rausch(s), 4000)) * bogen(n, [(0, 0), (.18, 1), (.4, .25), (1, 0)])), 1), (1.6, ballon(180, 230, 1.0, 1.5), .06)), 2.6, .3, 2200)
    # ---------- Echoantwort ----------
    @klang("hallo_rufen", 1, -14, 0.0)
    def _(i): x = ich("halooo", [(0, 262), (.3, 330), (.9, 330), (1, 392)], .72, None, .14); return raum2(mische((0, x, 1), (.55, tief(x, 1500), .25), (1.1, tief(x, 900), .13)), 3.2, .3, 3000)
    @klang("echoantwort", 2, -10, 0.0, duckt=.5, ogg=True)
    def _(i): return raum2(mische((0, riesig(ich(["looo", "aloo"][i], [(0, 247), (.4, 294), (1, 220)], .55, None, .4), 3.2, 1300, 3.0, .35), 1), (.2, koernig(3.2, 20, lambda u: ziegel(1.3) * zf(.05, .4), lambda u: np.sin(np.pi * u), 1.0), .18), (.0, ton(np.full(int(3.4 * SR), 49.)) * np.sin(np.linspace(0, np.pi, int(3.4 * SR))), .15)), 1.0, .1, 1800)
