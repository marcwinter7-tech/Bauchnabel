"""Klänge des Piercingrings (Schicht 13, Rocko): ein einziger riesiger Klangkörper. Alles, was ihn berührt, klingt in seinen Tönen. Wird von klaenge.py geladen.
Grundton C wie die fünf Brummspuren aus rocko.py. Nichts Schrilles: Nach einer halben Stunde muss es noch angenehm sein."""
from rocko import *
from salz import harfe
from haarspray import klirren, heult

def metall(f, s, an=0.003, warm=1.0):
    """Rohr aus Silber: tiefe Teiltöne schweben gegeneinander und halten lange, die hohen sind nach dem Anschlag weg."""
    return moden(s, [(f, 1, s * .32), (f * 1.003, .6, s * .30), (f * 2.0, .55, s * .22), (f * 2.76, .30 / warm, s * .10), (f * 4.0, .18 / warm, s * .07), (f * 5.4, .12 / warm, s * .035), (f * 8.9, .06 / warm, .03)], an)
def rost(ab=.004): f = zf(1300, 3800); return moden(.04, [(f, 1, ab), (f * 1.7, .6, ab * .6), (f * .45, .5, ab * 1.4)], .0002)

def anmelden(klang):
    for k in range(8):
        @klang("ring_antwort_%d" % k, 1, -17, 0.0)
        def _(i, k=k):
            # Er antwortet, statt angeschlagen zu werden: schwillt an und geht wieder
            f = 65.41 * [2, 3, 4, 5, 6, 8, 9, 10][k]; n = int(3.0 * SR); t = np.arange(n) / SR; h = bogen(n, [(0, 0), (.22, 1), (1, 0)]) ** 1.3
            return raum2(sum(seite((ton(np.full(n, f * w)) + .35 * ton(np.full(n, f * 2 * w)) + .12 * ton(np.full(n, f * 3 * w))) * h * (.85 + .15 * np.sin(2 * np.pi * 2 * t)), p) for w, p in ((1, -.6), (1.004, .6))), 2.5, .25, 4200)
    @klang("gabel_pling", 1, -17, 0.0, bus="Hand")
    def _(i): return schlauch(mische((0, moden(1.4, [(1046.5, 1, .30), (1048, .5, .28), (2920, .35, .06), (5700, .2, .02)], .0004), 1), (0, holz(700, .08), .6), (0, knack(2500, 9000, .002), .5)), .3, 1.7)
    @klang("gabel_ton", 1, -24, 0, True)
    def _(i): s = 4.0; w = .85 + .15 * kreis_welle(s, 4); return (.4 * kreis_welle(s, 1047) + kreis_welle(s, 2093) + .6 * kreis_welle(s, 2096) + .35 * kreis_welle(s, 4186) + .12 * kreis_welle(s, 6279)) * w + kreis_rausch(s, lambda f: glocke(f, 523, .03)) * .15
    @klang("gabel_tief", 1, -19, 0, True)
    def _(i): s = 4.0; w = .8 + .2 * kreis_welle(s, 8); return kreis_filter(saettigen(kreis_welle(s, 262) + .6 * kreis_welle(s, 264) + .8 * kreis_welle(s, 523) + .7 * kreis_welle(s, 785) + .4 * kreis_welle(s, 1569), 2.4), lambda f: 1 / (1 + (f / 3000) ** 4)) * w + kreis_rausch(s, lambda f: glocke(f, 196, .1)) * .25 * w
    @klang("gabel_hoch", 1, -27, 0, True)
    def _(i): s = 4.0; w = .75 + .25 * kreis_welle(s, 6); return (kreis_welle(s, 4186) + .6 * kreis_welle(s, 4190) + .35 * kreis_welle(s, 6279) + .3 * kreis_welle(s, 2093)) * w + kreis_rausch(s, lambda f: glocke(f, 1046.5, .01)) * .25

    # ---------- Rost ----------
    @klang("rost_surrt", 1, -25, 0, True)
    def _(i):
        s = 2.0; z = np.clip(kreis_welle(s, 131), 0, 1) ** 4; return (kreis_rausch(s, lambda f: glocke(f, 780, .3) + .8 * glocke(f, 1900, .3) + .3 * glocke(f, 3600, .3)) * z * 2 + .25 * kreis_welle(s, 262) + .12 * kreis_welle(s, 523)) * (.7 + .3 * kreis_welle(s, 14))
    @klang("rost_springt", 4, -13, 0.04)
    def _(i):
        f = [196, 220, 261.6, 164.8][i]; return raum2(dicht(mische((0, moden(.15, [(620 + 50 * i, 1, .012), (1450, .8, .008), (3100, .6, .004)], .0002), 1.2), (0, knack(1000, 8000, .005), 1.1), (0, ton(np.linspace(300, 90, 5000)) * huelle(5000, .0008, .035), 1.0), (.008, metall(f * 2, 1.4), .38), (.03, koernig(.7, 90, lambda u: rost(.005) * zf(.1, .7), lambda u: (1 - u) ** 1.6, .9), .8)), 1.4), .9, .14, 5000)
    @klang("rost_rieselt", 1, -26, 0, True)
    def _(i):
        s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 3000, .7)) * .06 * (.7 + .3 * kreis_welle(s, 3))
        for _ in range(420): kreis_dazu(y, zf(0, s), rost(zf(.001, .004)), zf(.04, .8) ** 1.8)
        return y
    @klang("rost_schritt", 5, -20, 0.05)
    def _(i): return raum2(mische((0, metall([196, 220, 175, 208, 185][i], .5), .25), (0, knack(900, 6500, .009), 1.5), (.004, koernig(.16, 130, lambda u: tupf(zf(2000, 6000), .0015) * zf(.1, .7), lambda u: 1 - u, .5), .9), (0, ton(np.linspace(130, 70, 5000)) * huelle(5000, .001, .035), .8)), .5, .12, 4600)
    for k in range(8):
        @klang("schuh_klack_%d" % k, 1, -17, 0.0)
        def _(i, k=k): f = [130.81, 146.83, 164.81, 196, 220, 261.63, 329.63, 392][k] * 2; return raum2(mische((0, moden(.08, [(1250, 1, .007), (2700, .7, .004), (520, .8, .012)], .0002), .9), (0, knack(1500, 7000, .003), .6), (.002, metall(f, 1.1), .55), (0, ton(np.linspace(180, 80, 4000)) * huelle(4000, .0008, .025), .7)), .7, .14, 5200)
    @klang("schuh_loest", 1, -17, 0.03)
    def _(i): n = int(.12 * SR); return raum2(mische((0, wandernd(rausch(.12), np.linspace(700, 2400, n), 3) * np.linspace(0, 1, n), .6), (.12, blase(196, .25, .015, .4, .3, .1, .8, .8, .7), 1), (.12, metall(523, .8), .25)), .6, .12, 5000)

    # ---------- Glocken ----------
    @klang("glocke_dong", 3, -9, 0.0, duckt=0.5)
    def _(i):
        f = [130.81, 130.81, 196][i]; n = int(5 * SR); return raum2(mische((0, metall(f, 5.0, .004, .7), 1.0), (0, moden(3.0, [(f * 3, .30, .7), (f * 5, .16, .45), (f * 8, .08, .3)], .02), 1.0), (0, moden(4.0, [(f * .5, 1, 1.4), (f * 1.5, .3, .8)], .01), .5), (0, resonanz(rausch(.2), 420, 1.5) * huelle(int(.2 * SR), .001, .025), .7), (.02, harfe(f * (8 if i != 1 else 10), 2.5, .01), .06)), 6.0, .30, 3800)
    @klang("glocke_klein", 3, -14, 0.0)
    def _(i): f = [523.25, 659.25, 783.99][i]; return raum2(mische((0, metall(f, 2.2, .001), 1.0), (0, knack(2000, 8000, .003), .4), (0, moden(1.5, [(f * .5, 1, .4)], .002), .35)), 1.4, .18, 5500)
    @klang("echo_ohr", 1, -24, 0.0)
    def _(i): x = mono(mische((0, metall(130.81, 4.0, .08, 2.5), 1.0), (.0, harfe(1046.5, 2.5, .2), .10))); return raum2(tief(x, 1300) * bogen(len(x), [(0, 0), (.12, 1), (1, .6)]), 6.0, .7, 1900)
    for k, (a, d, h) in enumerate(REFRAIN):
        @klang("buchstabe_%d" % k, 1, -14, 0.0)
        def _(i, h=h): f = hz(h); return raum2(mische((0, metall(f, 2.6, .004), 1.0), (.004, harfe(f * 2, 2.0, .004), .25), (0, tupf(f * 6, .004), .2)), 2.4, .24, 5500)

    # ---------- Milben am Seil, Bollerofen ----------
    @klang("seilschaft_hepp", 3, -19, 0.03)
    def _(i): h = [587, 659, 784][i]; return raum2(mische((0, mund("heP", [(0, h), (.5, h * 1.12), (1, h)], 1.6, .95), 1), (.12, moden(.1, [(2600, 1, .02), (4100, .6, .01)], .0002), .25)), .6, .14, 5500)
    @klang("seilschaft_kichern", 1, -21, 0.0)
    def _(i): return raum2(mische(*[(.21 * k + zf(0, .05), seite(mund("hihi" if k % 2 else "hehehi", [(0, 660 + 55 * k), (1, 560 + 50 * k)], 1.55 + .03 * k, 1.5), -.9 + .2 * k), .9 - .04 * k) for k in range(10)]), .8, .16, 5500)
    @klang("fresser_brummt", 1, -23, 0, True, bus="Hand")
    def _(i):
        s = 4.0; boll = .6 + .4 * np.clip(kreis_welle(s, 34), 0, 1) ** 2; y = kreis_rausch(s, lambda f: glocke(f, 130, .5) + .7 * glocke(f, 330, .4) + .15 * glocke(f, 1500, .6)) * boll + .35 * kreis_welle(s, 262) + .15 * kreis_welle(s, 523)
        for _ in range(26): kreis_dazu(y, zf(0, s), knack(900, 6000, zf(.001, .004)), zf(.3, 1.6))
        return y
    @klang("riesenrad", 1, -8, 0.0, duckt=0.2)
    def _(i):
        # Krrrrk, der Finger greift zu, dann ächzt der ganze Ring vierzehn Sekunden lang herum
        s = 14.0; n = int(s * SR); t = np.arange(n) / SR; tempo = bogen(n, [(0, 0), (.12, .5), (.4, 1), (.8, .8), (1, 0)]); krk = koernig(.7, 60, lambda u: holz(zf(200, 700), .08) * zf(.4, 1), lambda u: 1, .5)
        aechz = sum(seite(wandernd(saettigen(ton(f * (1 + .10 * np.sin(2 * np.pi * z * t + p) + .02 * tief(rng.standard_normal(n), 9) * 30)) + .6 * ton(f * 2.4 * (1 + .1 * np.sin(2 * np.pi * z * t + p))), 2.5), np.full(n, f * 3.1), 2) * np.clip(np.sin(2 * np.pi * z * t + p), 0, 1) ** .7, q) for f, z, p, q in ((98, .31, 0, -.6), (131, .23, 2, .5), (196, .37, 4, 0), (294, .19, 1, -.2)))
        roll = weit(lambda: wandernd(rausch(s), 90 + 160 * tempo, 2)); singt = seite(sum(a * ton(f * np.ones(n)) for f, a in ((130.81, 1), (196, .7), (261.63, .5), (329.6, .3))) * (.6 + .4 * np.sin(2 * np.pi * .5 * t)))
        regen = koernig(s, 30, lambda u: rost(.006) * zf(.1, .6), lambda u: np.sin(np.pi * u), 1.0)
        return raum2(mische((0, krk, 1.0), (.3, saettigen(ton(np.linspace(90, 45, SR)) * huelle(SR, .003, .25), 2), 1.2), (0, aechz * tempo[:, None], .5), (0, roll * tempo[:, None], 1.6), (0, singt * tempo[:, None], .28), (0, regen, .5), (13.6, metall(65.41, 4, .01, 1.5), 1.1)), 2.5, .2, 4000)
    @klang("milben_achterbahn", 1, -13, 0.0)
    def _(i): return raum2(chor("huuuIiiii", [[(0, 392), (.25, 587), (.55, 1175), (.8, 988), (1, 440)], [(0, 330), (.3, 494), (.6, 988), (.85, 784), (1, 392)]], 32, .12, tempo=.42, rauh=.15), 1.4, .18, 5500)
    @klang("magnetsturm", 1, -18, 0, True)
    def _(i):
        s = 4.0; w = .75 + .25 * kreis_welle(s, 3); y = kreis_filter(np.tanh(3 * sum(kreis_welle(s, 200 * k, k) / k for k in (2, 3, 4, 5, 6, 7, 9, 12))), lambda f: 1 / (1 + (f / 1500) ** 4)) * w * .5 + kreis_rausch(s, lambda f: glocke(f, 600, .8)) * .35 * w
        for _ in range(170): kreis_dazu(y, zf(0, s), rost(.004), zf(.05, .5))
        return y
    def schnarch(s, f, rein):
        n = int(s * SR); x = (np.cumsum(np.full(n, f)) / SR) % 1; x = np.where(x < .35, np.sin(np.pi * x / .35), 0); return np.tanh(wandernd(x, np.full(n, 330.), 3) * 3 + .7 * wandernd(x, np.full(n, 900.), 5)) + (0 if rein else .3 * ton(np.full(n, f * 4.24)))
    @klang("schnarch_falsch", 1, -17, 0, True)
    def _(i): s = 4.0; n = int(s * SR); return tief(schnarch(s, 69.25, False), 3000) * (.55 + .45 * kreis_welle(s, 2, -1.5)) + .16 * (kreis_welle(s, 1108) + kreis_welle(s, 1047)) * (.6 + .4 * kreis_welle(s, 2, -1.5))
    @klang("schnarch_richtig", 1, -15, 0.0)
    def _(i):
        n = int(2.2 * SR); f = bogen(n, [(0, 69.3), (.35, 65.41), (1, 65.41)]); x = (np.cumsum(f) / SR) % 1; x = np.where(x < .35, np.sin(np.pi * x / .35), 0); y = np.tanh(wandernd(x, np.full(n, 330.), 3) * 3 + .7 * wandernd(x, np.full(n, 900.), 5)) * bogen(n, [(0, 0), (.1, 1), (.6, .8), (1, 0)])
        return raum2(mische((0, tief(y, 2800), 1), *[(.75, metall(f, 2.4, .05), .22) for f in (261.63, 329.63, 392)], (1.3, chor("haaaə", [[(0, 523), (1, 330)], [(0, 392), (1, 262)]], 16, .08, tempo=.6, rauh=.4), .35)), 1.6, .2, 4600)
    for k in range(4):
        @klang("klang_prisma_%d" % k, 1, -14, 0.0)
        def _(i, k=k): f = [523.25, 659.25, 783.99, 1046.5][k]; n = int(.3 * SR); return raum2(mische((0, metall(f, 1.6, .002), 1), (0, seite(wandernd(rausch(.3), np.full(n, f * 3), 6) * huelle(n, .01, .06), np.linspace(-.8, .8, n)), .7), (.01, harfe(f * 2, 1.0, .002), .3)), 1.2, .2, 6000)

    # ---------- Er läutet ----------
    @klang("kugel_pendelt", 1, -21, 0, True)
    def _(i):
        s = 4.0; n = int(s * SR); u = np.arange(n) / n; h = np.abs(np.sin(2 * np.pi * u)) ** 2.5; y = np.zeros((n, 2)); p = np.sin(2 * np.pi * u - np.pi / 2)
        for c in range(2): y[:, c] = kreis_rausch(s, lambda f: glocke(f, 210, .7) + .5 * glocke(f, 620, .6)) * h * np.sqrt(1 + (p if c else -p) * .8) + .15 * kreis_welle(s, 200) * h
        return y
    @klang("kugel_ding", 1, -21, 0.0)
    def _(i): return raum2(mische((0, metall(523.25, 4.0, .004), 1), (0, metall(130.81, 4.0, .03, 2), .35)), 4.0, .30, 5500)
    @klang("der_grosse_schlag", 1, -5.5, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        # DONNNNNG. Weich im Anschlag, dann öffnet er sich von unten nach oben: Oktave, Quinte, Terz. Er schwebt langsam und braucht zwölf Sekunden, um zu gehen
        s = 11.0; n = int(s * SR); t = np.arange(n) / SR; y = np.zeros((n, 2))
        for f, a, auf, ab, z, p in ((65.41, 1.0, .010, 4.6, .5, 0), (65.62, .7, .02, 4.4, .37, 0), (130.81, 1.0, .015, 4.0, .6, -.3), (131.2, .7, .03, 3.8, .45, .3), (196.0, .60, .05, 3.3, .7, .5), (261.63, .80, .04, 3.1, .55, -.5), (329.63, .50, .12, 2.7, .8, .6), (392.0, .48, .10, 2.4, .65, -.6), (523.25, .44, .12, 2.1, .9, .2), (659.25, .22, .2, 1.7, 1.0, -.7), (1046.5, .14, .3, 1.4, 1.1, .7)):
            y += seite(np.sin(2 * np.pi * f * t) * a * (1 - np.exp(-t / auf)) * np.exp(-t / ab) * (1 + .22 * np.sin(2 * np.pi * z * t)), p)
        kopf = resonanz(rausch(.4), 330, 1.2) * huelle(int(.4 * SR), .004, .05) + .5 * resonanz(rausch(.4), 900, 1.5) * huelle(int(.4 * SR), .003, .03); rost_ab = koernig(3.5, 90, lambda u: rost(.006) * zf(.1, .7), lambda u: (1 - u) ** 1.5, 1.0)
        return raum2(mische((0, y, 1.0), (0, kopf, 1.2), (.05, rost_ab, .28)), 7.0, .35, 3600)
    @klang("rocko_geil", 1, -15, 0.0, bus="Nieser", duckt=0.2)
    def _(i): return raum2(rocko_sagt("gaaIII", [(0, 104), (.35, 131), (1, 73)], .48, hauch=.3), 2.6, .28, 3600)
    @klang("rocko_hihi", 1, -18, 0.03)
    def _(i): return raum2(mische((0, rocko_sagt("hihi", [(0, 208), (.5, 196), (1, 165)], .9, hauch=.4), 1), (.75, rocko_sagt("nohmaal", [(0, 123), (.5, 147), (1, 104)], .8, hauch=.35), .8)), 2.4, .28, 3400)
    @klang("zugabe", 1, -21, 0, True)
    def _(i):
        s = 2.5; y = kreis_rausch(s, lambda f: glocke(f, 500, .7)) * .06 # ZU-GA-BE, klatsch: vier Schläge bei 96, von sehr weit unten
        for k, (w, h) in enumerate((("Tsuu", 330), ("gaaa", 392), ("bəəə", 262))): x = mono(chor(w, [[(0, h), (1, h * .94)], [(0, h * .5), (1, h * .47)], [(0, h * 1.5), (1, h * 1.41)]], 34, .025, (1.0, 1.6), .72)); kreis_dazu(y, k * .625, x / np.std(x) * .2, 1.0)
        for k in range(4): kreis_dazu(y, k * .625 + .01, mono(klatsch(26)), .6 if k < 3 else 1.1)
        return kreis_filter(y, lambda f: 1 / (1 + (f / 1500) ** 2))
    @klang("hebebuehne", 1, -13, 0.0)
    def _(i):
        s = 4.0; n = int(s * SR); h = bogen(n, [(0, 0), (.08, 1), (.9, .9), (1, 0)]); return raum2(mische((0, holz(220, .2), 1.2), (0, weit(lambda: hoch(rausch(.5), 2500) * huelle(int(.5 * SR), .004, .12)), .5), (.1, (tief(saettigen(sum(ton(bogen(n, [(0, 98), (.1, 131), (1, 123)]) * k) / k for k in (1, 2, 3, 4, 6)), 1.5), 900) * .5 + wandernd(rausch(s), np.full(n, 700.), 2) * .4) * h, 1.0), (3.9, saettigen(ton(np.linspace(110, 45, 12000)) * huelle(12000, .002, .12), 2), 1.3), (4.0, weit(lambda: hoch(rausch(.8), 2000) * huelle(int(.8 * SR), .01, .2)), .4)), 1.4, .16, 4200)
