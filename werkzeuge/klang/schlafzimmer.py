"""Klänge von Brunos Schlafzimmer (Schicht 17): ein höfliches schwarzes Loch, Möbel aus Papier, Träume und ein leeres Zimmer. Wird von klaenge.py geladen.
Leise und freundlich, nichts bricht: Holz ächzt, Papier klappt, Stoff atmet."""
from riese3 import *
from urfussel import bruno_sagt

def zimmer(x, anteil=.12, nach=.7): return raum2(x, nach, anteil, 5000)                     # voll: Teppich, Bettzeug, Gardinen
def leer(x, anteil=.34, nach=1.9): return raum2(x, nach, anteil, 6200)                      # leer: kahle Wände. Jeder, der je ausgezogen ist, kennt das
def rueck(x): return x[::-1]
def flapp(s, f, dick=1.0):
    """Eine Fläche klappt um: erst zieht die Luft, dann liegt Karton auf Karton, das Bettlaken seufzt nach."""
    n = int(s * SR); m = int(.4 * SR); zug = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 380), (.9, 1500), (1, 1900)]), 1.3) * bogen(n, [(0, 0), (.8, 1), (.97, .7), (1, 0)]))
    knick = koernig(s, 38, lambda u: knack(900, 5200, zf(.001, .004)) * zf(.1, .8), lambda u: u, .8)
    schlag = mische((0, ton(f * (1 + 1.2 * np.exp(-np.arange(m) / SR / .014))) * huelle(m, .001, .10 * dick), 1.2), (0, moden(.4, [(f * 3.1, 1, .035), (f * 5.3, .6, .02), (f * 9.2, .3, .009)], .0004), .8), (0, weit(lambda: band(rausch(.2), 500, 3800) * huelle(int(.2 * SR), .0006, .022)), 1.2), (.02, weit(lambda: tief(hoch(rausch(.4), 300), 2100) * huelle(m, .02, .11)), .45 * dick))
    return mische((0, zug, .5), (0, knick, .55), (s - .012, schlag, 1.0))
def knarrt(s, von, bis, f=(240, 520, 1150)):
    """Altes Holz: lauter kleine Rucke, erst langsam, dann schneller."""
    n = int(s * SR); p = np.cumsum(bogen(n, [(0, von), (.7, bis), (1, von * 1.3)]) * (1 + .25 * tief(rng.standard_normal(n), 9) * 30)) / SR; ruck = np.diff(np.floor(p), prepend=0) * rng.uniform(.4, 1, n)
    return norm(sum(resonanz(ruck, q, w) * g for q, w, g in zip(f, (14, 18, 20), (1, .8, .5)))) * bogen(n, [(0, .3), (.3, 1), (.9, .8), (1, 0)])
def daunen(s, spitze=.1): n = int(s * SR); return weit(lambda: tief(hoch(rausch(s), 350), 1700) * bogen(n, [(0, 0), (spitze, 1), (.4, .3), (1, 0)]))
def unter_wasser(x, dumpf=1100, eiert=.012, je_s=.7):
    n = int(len(x) * 1.02); return spuren(lambda k: tief(k, dumpf), strecken(x, 1 + eiert * np.sin(2 * np.pi * je_s * np.arange(n) / SR)))
def teich(noten, s, anstieg=.35):
    """Weiche, langsam atmende Töne als Schleife: (Hz, Stärke, Platz, Wellen je Schleife)."""
    y = np.zeros((int(s * SR), 2))
    for q, (f, g, p, w) in enumerate(noten):
        k = round(f * s); y += seite((kreis_welle(s, k, q) + .6 * kreis_welle(s, k + 1 + q % 3, 2 * q) + .10 * kreis_welle(s, 2 * k, q)) * (.55 + .45 * kreis_welle(s, w, 1.7 * q)), p) * g
    return y

def glocke_blech_(f): return moden(.35, [(f, 1, .09), (f * 1.005, .6, .08), (f * 2.41, .6, .05), (f * 3.9, .35, .03), (f * 6.2, .2, .012)], .0003)

def anmelden(klang):
    # ---------- Das Loch im Beutel ----------
    @klang("loch_schluckt", 4, -19, .03, bus="Hand")
    def _(i): # derselbe Plopp wie immer, nur rückwärts: Erst kommt der Nachhall, dann springt der Ton ins Loch, und weg ist er
        f = [262, 330, 294, 392][i]; p = mono(raum(blase(f, .30, .014, .5, .1, .16, .8, .8, .5), .35, .5, 3000))[:int(.46 * SR)]; n = len(p); sog = wandernd(rausch(n / SR + .01)[:n], bogen(n, [(0, 500), (1, 2600)]), 3) * bogen(n, [(0, 0), (.9, 1), (1, 0)])
        return schlauch(mische((0, rueck(p), 1.0), (0, sog, .5), (n / SR - .006, tupf(f * 4, .004), .8), (n / SR - .006, knack(1200, 5000, .004), .5)), .22, 1.5)
    @klang("loch_zieht", 1, -30, 0, True, bus="Hand", ogg=True)
    def _(i): # hängt draußen und ist zufrieden: ein Summen in C, in das ringsum die Luft hineinfällt
        s = 4.0; w = .6 + .4 * kreis_welle(s, 6); return (kreis_welle(s, 524) + .5 * kreis_welle(s, 786, 1) + .30 * kreis_welle(s, 1048, 2) + .16 * kreis_welle(s, 1572, 3)) * (.8 + .2 * kreis_welle(s, 22)) * .5 + kreis_rausch(s, lambda f: glocke(f, 700, .8) + .30 * glocke(f, 2400, .6)) * w * .42
    @klang("beutel_raus", 2, -21, .04, bus="Hand")
    def _(i): n = int(.42 * SR); return schlauch(mische((0, weit(lambda: wandernd(rausch(.42), bogen(n, [(0, 700), (.3, 2600), (1, 900)]), 1.8) * bogen(n, [(0, 0), (.15, 1), (1, 0)])), .7), (0, koernig(.36, 70, lambda u: tupf(zf(1800, 3600), .002) * .5), .5), (.34, blase(196 + 20 * i, .2, .02, .5, .2, .1, .2, .8), .7)), .2, 1.5)
    @klang("beutel_schnapp", 2, -18, .03, bus="Hand")
    def _(i): n = int(.22 * SR); return schlauch(mische((0, faden(.22), .5), (0, ton(bogen(n, [(0, 330), (1, 620 + 40 * i)])) * bogen(n, [(0, 0), (.6, .6), (1, 0)]), .3), (.2, blase(523, .16, .008, .5, .1, .07, .7, .6), 1.0), (.205, knack(900, 5000, .005), .7)), .25, 1.4)
    def faden(s): n = int(s * SR); return wandernd(rausch(s), np.linspace(1400, 4600, n), 3) * bogen(n, [(0, 0), (.8, 1), (1, 0)])
    @klang("loch_gluckst", 5, -21, .05, bus="Hand")
    def _(i): # getunkt werden ist das Schönste. Blubbern wie ein kleiner Wasserkocher, oben kichert es
        t = [(.0 + .068 * k + zf(0, .012), blase([330, 392, 440, 523, 587, 659, 784][(k + i) % 7] * (.75 + .06 * k), .13, .012, .42, .35, .05, .3, .7, .4), .9 - .07 * k) for k in range(5 + i % 3)]
        return schlauch(mische(*t), .3, 1.6)
    @klang("loch_ruelpst", 3, -18, .03, bus="Hand")
    def _(i): s = [.34, .46, .26][i]; n = int(s * SR); f = bogen(n, [(0, 150), (.25, 210), (1, 120)]) * (1 + .10 * ton(np.full(n, 27.))); return zimmer(mische((0, blase(180, .2, .02, .5, 0, .1, .3, .9), .5), (.03, wandernd(saettigen(ton(f) + .6 * ton(2 * f), 2.5) + .3 * rausch(s), bogen(n, [(0, 500), (.4, 900), (1, 420)]), 3) * bogen(n, [(0, 0), (.1, 1), (.7, .8), (1, 0)]), 1.0)), .10)
    @klang("loch_tschuldigung", 2, -21, .02, bus="Hand")
    def _(i): return zimmer(mund(["tSuldiguN", "hopsala"][i].replace("t", "T").replace("p", "P"), [(0, 880), (.3, 1046), (.7, 784), (1, 659)], 2.0, 1.15, .12, .02, None, .5), .10)

    # ---------- Falten ----------
    for k in range(4):
        @klang("falten_%d" % k, 1, [-17, -16, -15.5, -14][k], .03)
        def _(i, k=k): # Türen, Seiten, Rückwand, Boden: jedes Mal größer und tiefer
            return zimmer(mische((0, knarrt([.22, .26, .30, .36][k], 26, 60, (300 - 25 * k, 640 - 50 * k, 1300)), .22), (.08, flapp([.20, .24, .28, .34][k], [147, 131, 110, 87][k], 1 + .25 * k), 1.0), *([(.52, flapp(.10, 98, .7), .5), (.66, daunen(.6), .3)] if k == 3 else [])), .13)
    @klang("buegel_segelt", 1, -24, .04)
    def _(i): t = []; a = 0.0; return zimmer(mische(*[(x, moden(.5, [(1568 * zf(.97, 1.03), 1, .10), (2510, .5, .06), (4300, .3, .03)], .0004), g) for x, g in ((.9, .7), (1.05, .5), (1.17, .35), (1.26, .25), (1.33, .15))], (0, fluegel(.95, 2.4, 1500, .1), .5)), .16)
    @klang("falten_haus", 1, -11, 0.0, duckt=.2, ogg=True)
    def _(i): # Wand, Wand, Dach, Giebel. Dann liegt es da wie ein zugeklapptes Buch, und eine Postkarte macht nicht mehr Lärm als eine Postkarte
        t = [(0, knarrt(.7, 14, 46, (180, 410, 900)), .35)]
        for a, s, f, d, g in ((.25, .5, 73, 1.8, 1.0), (1.05, .45, 82, 1.6, .9), (1.75, .40, 98, 1.5, .85), (2.35, .34, 110, 1.3, .8), (2.85, .2, 165, .8, .5), (3.10, .15, 247, .5, .32), (3.30, .10, 392, .3, .18)): t.append((a, flapp(s, f, d), g))
        return leer(mische(*t, (3.55, blase(784, .1, .006, .6, 0, .04, .5, .1), .12)), .2, 2.4)
    @klang("moebel_knarrt", 4, -21, .05)
    def _(i): return zimmer(mische((0, knarrt([.5, .7, .4, .9][i], [12, 9, 18, 7][i], [55, 40, 70, 60][i], [(240, 520, 1150), (190, 430, 980), (310, 660, 1400), (165, 390, 860)][i]), 1.0), (.0, tief(rausch(.3), 300) * huelle(int(.3 * SR), .02, .1), .4)), .12)
    @klang("treppenhaus", 3, -18, .02)
    def _(i): # drei Stockwerke Umzug
        w, m, v = [("kiP-iin", [(0, 392), (.5, 523), (1, 392)], .95), ("haP-IC", [(0, 440), (.5, 587), (1, 494)], 1.0), ("aaua", [(0, 659), (.3, 740), (1, 392)], .85)][i]
        return raum2(mische((0, holz(110, .3), 1.2), (.10, tief(rausch(.25), 700) * huelle(int(.25 * SR), .01, .06), .8), (.18, mund(w, m, 1.5, v, .14, .012, None, .6), .9), (.45, holz(131, .3), .7), (.62, holz(98, .3), .5)), 1.1, .28, 3000)
    @klang("paket_auf", 4, -17, .04)
    def _(i): return zimmer(mische((0, knack(1500, 7000, .004), .7), (.02, flapp(.09, [196, 220, 247, 294][i], .5), 1.0), (.14, kalimba([523, 587, 659, 784][i], .6), .5)), .12)
    # ---------- Haus ----------
    @klang("wecker_brunos", 1, -15, 0.0, duckt=.5, ogg=True)
    def _(i): # zwei Glocken, ein Hämmerchen, 14 Schläge je Sekunde. Die Feder läuft ab, die letzten kommen einzeln
        t = []; a = 0.0; k = 0
        while a < 7.8:
            u = a / 7.8; t.append((a, seite(glocke_blech_(1568 if k % 2 else 1318.5), .35 if k % 2 else -.35), (.8 + zf(0, .2)) * (1 - .55 * u ** 3))); t.append((a, knack(2500, 8000, .002), .25)); a += (1 / 14) * (1 + 3.5 * max(0, u - .82) ** 1.5 * 9); k += 1
        n = int(7.8 * SR); brumm = (.5 + .5 * np.sign(ton(np.full(n, 28.)))) * tief(rausch(7.8), 900) * bogen(n, [(0, 1), (.8, .8), (1, 0)])
        return zimmer(mische(*t, (0, brumm, .22)), .10)
    @klang("kissen_platzt", 3, -13, .04)
    def _(i): f = [98, 110, 87][i]; n = int(.4 * SR); return zimmer(mische((0, ton(f * (1 + 2.0 * np.exp(-np.arange(n) / SR / .016))) * huelle(n, .002, .10), 1.3), (0, weit(lambda: tief(hoch(rausch(.3), 250), 2400) * huelle(int(.3 * SR), .001, .035)), 1.5), (.02, daunen(.9, .06), .8), (.05, koernig(1.2, 22, lambda u: tief(rausch(.05), 2600) * huelle(int(.05 * SR), .01, .012) * zf(.1, .5), lambda u: 1 - u, 1.0), .7)), .10)
    @klang("feder_flug", 1, -31, 0, True, ogg=True)
    def _(i): s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 600, .8) + .35 * glocke(f, 2600, .7)) * (.6 + .25 * kreis_welle(s, 3) + .15 * kreis_welle(s, 7, 1)); [kreis_dazu(y, zf(0, s), tief(hoch(rausch(.12), 900), 4000) * bogen(int(.12 * SR), [(0, 0), (.4, 1), (1, 0)]), zf(.3, 1.4)) for _ in range(26)]; return y
    @klang("spieler_lacht", 3, -19, .02)
    def _(i): return zimmer(im_helm(ich_lache(i)), .08)
    @klang("kissen_erinnert", 1, -21, 0.0, duckt=.25, bus="Hand", ogg=True)
    def _(i): # Ohr am Stoff: Bruno schnarcht wie in Schicht 1, und ganz weit dahinter klingelt eine sehr kleine Mühle
        s = 8.0; n = int(s * SR); schn = spuren(lambda k: tief(k, 750), vorhanden("schnarchen")); m = vorhanden("muehle"); m = np.concatenate([m, m]); lied = [(1.9 + .52 * k, walze(hz(h + 24), 1.0, .5), 1.0) for k, h in enumerate((0, 7, 4, 7, 9, 7, 4, 2))]
        klein = band(mono(auf(mische((0, seite(gleich_laut(mono(m))), .25), *lied), n)), 900, 5200); h = bogen(n, [(0, 0), (.06, 1), (.85, 1), (1, 0)]); ohr = weit(lambda: tief(rausch(s), 400) + .15 * band(rausch(s), 1500, 4000) * np.clip(tief(rng.standard_normal(n), 2) * 60, 0, 1))
        return mische((0, auf(gleich_laut(schn), n) * h[:, None], .8), (0, raum2(klein * h, 1.2, .4, 3000), .26), (0, gleich_laut(ohr) * h[:, None], .10))
    @klang("telefon_klingelt", 1, -15, 0.0, duckt=.4, ogg=True)
    def _(i): t = [(a + k / 22, glocke_blech_(1046.5 if k % 2 else 1244.5), .8) for a in (0, 1.9) for k in range(22)]; return zimmer(mische(*t, *[(a + 1.0, moden(1.6, [(1046.5, 1, .4), (2520, .4, .2)], .002), .5) for a in (0, 1.9)]), .16, 1.1)
    @klang("bruno_anrufbeantworter", 1, -16, 0.0, duckt=.2, ogg=True)
    def _(i):
        def b(w, m, v): return gleich_laut(bruno_sagt(w, m, v), .2)
        s = mische((0, b("haa-lo-hiiR-isT-bRunoo", [(0, 131), (.2, 165), (.6, 139), (1, 123)], .8), 1), (2.25, b("unT", [(0, 123), (1, 131)], .55), .9), (3.7, b("wii-geeT-das-aaus", [(0, 139), (.6, 131), (1, 185)], .78), 1), (6.1, b("leenaa", [(0, 165), (.5, 208), (1, 165)], .62), 1), (6.95, b("wii-geeT-das-aaus", [(0, 139), (.5, 147), (1, 208)], .92), .9)); n = int(12.2 * SR); s = auf(mono(s), n)
        meer = band(rausch(12.2), 300, 3000) * (.35 + .65 * np.clip(np.sin(2 * np.pi * np.arange(n) / SR / 4.1 - .8), 0, 1) ** 1.5) * bogen(n, [(0, .2), (.6, .3), (.75, 1), (1, .8)])
        x = band(np.tanh(s * 3) * .5 + meer * .13 + rausch(12.2) * .012, 330, 2900, 3); x[int(11.7 * SR):] = 0
        return zimmer(mische((0, moden(.12, [(820, 1, .012), (2100, .6, .006)], .0003), .5), (.12, x, 1), (11.85, moden(.15, [(560, 1, .02), (1500, .6, .01)], .0003), .6), (12.1, ton(np.full(int(.35 * SR), 980.)) * bogen(int(.35 * SR), [(0, 0), (.05, 1), (.95, 1), (1, 0)]), .12)), .08)
    @klang("postkarte_segelt", 1, -20, 0.0, ogg=True)
    def _(i): # wiegt sich herunter wie ein Blatt: links, rechts, links, tapp
        t = [(.75 * k, seite(wandernd(rausch(.8), bogen(int(.8 * SR), [(0, 500), (.5, 1500 - 120 * k), (1, 450)]), 1.6) * bogen(int(.8 * SR), [(0, 0), (.5, 1), (1, 0)]), .75 * (-1) ** k), .9 - .08 * k) for k in range(6)]; return zimmer(mische(*t, *[(.75 * k + .35, knack(700, 2600, .01), .22) for k in range(6)], (4.75, flapp(.06, 220, .5), .55)), .14, 1.2)
    @klang("tuerklingel", 1, -15, 0.0)
    def _(i): f = lambda h: moden(2.2, [(h, 1, .55), (h * 1.002, .5, .5), (h * 2.76, .3, .15), (h * 5.4, .12, .04)], .0008); return zimmer(mische((0, holz(300, .1), .4), (.02, f(659.25), 1), (.62, f(523.25), 1)), .2, 1.4)
    @klang("fernbedienung", 1, -23, 0.0, bus="Hand")
    def _(i): return zimmer(mische((0, knack(1200, 5000, .003), 1), (.06, knack(900, 4000, .003), .7), (.9, spuren(lambda k: tief(k, 700), im_helm(mund("mhm", [(0, 523), (1, 659)], 1.5, .8))), .15)), .1)
    # ---------- Das leere Zimmer ----------
    @klang("leeres_zimmer", 1, -44, 0, True, ogg=True)
    def _(i): s = 9.0; return kreis_rausch(s, lambda f: glocke(f, 140, .6) + .28 * glocke(f, 420, .35) + .05 * glocke(f, 1900, .8)) * (.8 + .2 * kreis_welle(s, 2)) + .10 * kreis_welle(s, 131 * 9)
    @klang("schritt_hall", 5, -23, .04)
    def _(i): f = [118, 126, 109, 122, 131][i]; n = int(.12 * SR); return leer(mische((0, ton(np.linspace(f * 1.7, f, n)) * huelle(n, .0015, .025), 1), (0, moden(.12, [(f * 3.7, 1, .012), (f * 7.9, .5, .006)], .0004), .7), (0, band(rausch(.06), 700, 3500) * huelle(int(.06 * SR), .0008, .008), .5), (.075, band(rausch(.05), 600, 2500) * huelle(int(.05 * SR), .002, .008), .25)), .55, 1.9)
    @klang("schalter_klick", 1, -17, 0.0, duckt=0.0)
    def _(i): return leer(mische((0, moden(.1, [(640, 1, .010), (1900, .8, .005), (3700, .5, .003)], .0002), 1), (0, ton(np.linspace(210, 120, 2500)) * huelle(2500, .0008, .02), .8), (.045, moden(.08, [(520, 1, .008), (2300, .5, .004)], .0002), .35)), .5, 1.9)
    @klang("letztes_schnarchen", 1, -34, 0.0, duckt=0.0, ogg=True)
    def _(i): x = spuren(lambda k: tief(hoch(k, 140), 620), gleich_laut(vorhanden("schnarchen"))); n = len(x); return leer(x * bogen(n, [(0, 1), (.45, .9), (.8, .5), (1, 0)])[:, None], .5, 2.6)
    @klang("metronom", 1, -25, 0, True, ogg=True)
    def _(i):
        y = np.zeros(int(round(2.4 * SR))) # 100 Schläge, zwei Takte: tock, tick
        for k in range(4): kreis_dazu(y, .6 * k, mische((0, moden(.12, [(830 if k % 2 == 0 else 990, 1, .016), (2150, .5, .007), (3900, .3, .003)], .0002), 1), (0, holz(262, .1), .4)), 1 if k % 2 == 0 else .75)
        return y
    # ---------- Der größte Riese ----------
    @klang("riese3_atmet", 1, -25, 0, True, ogg=True)
    def _(i): # 5 Sekunden ergeben 18: genau der Atem aus dem Helm, 3,6-mal so groß
        x = atem_kreis(5.0, .8); n = int(18 * SR); y = np.stack([np.interp(np.arange(n) / 3.6 % len(x), np.arange(len(x) + 1), np.r_[x[:, c], x[0, c]]) for c in (0, 1)], 1); e = np.abs(np.sin(2 * np.pi * (np.arange(n) / n + .02)))
        return gleich_laut(np.stack([kreis_filter(y[:, c], lambda f: 1 / (1 + (f / 700) ** 3) * (1 + 1.6 * glocke(f, 90, .6))) for c in (0, 1)], 1)) + seite((kreis_welle(18, 18 * 49) + .6 * kreis_welle(18, 18 * 65 + 6)) * np.clip(-np.cos(2 * np.pi * np.arange(n) / n), 0, 1) ** 1.5, 0) * .10
    @klang("riese3_grunzt", 3, -15, .02)
    def _(i): return riesig(ich(["mhm", "hmmn", "nmnm"][i], [[(0, 220), (.5, 247), (1, 196)], [(0, 196), (.4, 262), (1, 175)], [(0, 233), (.5, 208), (1, 220)]][i], .7, None, .3), 3.2, 1100)
    @klang("riese3_dreht", 1, -11, 0.0, duckt=.4, ogg=True)
    def _(i): # "Umdrehen!" Er brummt, dann rutscht ein ganzer Himmel aus Stoff über einen Berg
        s = 6.0; n = int(s * SR); stoff = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 160), (.4, 620), (.75, 380), (1, 130)]), 1.0) * bogen(n, [(0, 0), (.25, .7), (.5, 1), (1, 0)]) * (.7 + .3 * tief(rng.standard_normal(n), 4) * 45))
        federn = [(1.2 + .8 * k + zf(0, .3), blase(zf(60, 95), .7, .06, .5, .3, .35, .05, 1.2, .3), .5) for k in range(4)]
        return raum2(mische((0, riesig(ich("mmhaam", [(0, 208), (.5, 262), (1, 175)], .75, None, .35), 3.2, 1000, .5, .1), .5), (.7, gleich_laut(stoff), 1.0), *federn, (5.6, ton(np.linspace(70, 38, SR)) * huelle(SR, .01, .3), .5)), 2.6, .22, 1600)
    # ---------- Träume ----------
    def lied(noten, abstand): return [(abstand * k, walze(hz(h + 12), 2.6, 1.4), 1.0) for k, h in enumerate(noten) if h is not None]
    @klang("traum_kommt", 1, -21, 0.0, duckt=.5, ogg=True)
    def _(i): # eine Spieluhr sinkt ins Wasser
        x = mische(*lied((0, 7, 4, 7, 9, 7, 4, 2), .34)); x = raum2(x, 2.0, .3, 5000); n = len(x); v = 1 + .30 * np.linspace(0, 1, int(1.3 * n)) ** 2 + .02 * np.sin(np.arange(int(1.3 * n)) / SR * 4.4); y = strecken(x, v); d = bogen(len(y), [(0, 5200), (.5, 1200), (1, 420)])
        y = np.stack([wandernd(y[:, c], d, .8, "tief") for c in (0, 1)], 1); return mische((0, y, 1), *[(1.2 + .3 * k + zf(0, .2), seite(blase(zf(300, 620), .2, .02, .4, .5, .09, .1, .5), zf(-.8, .8)), .07) for k in range(7)])
    def melodie_fern(y, s, noten, g, dumpf): # dieselbe Spieluhr, irgendwo hinter dem Traum
        x = mono(unter_wasser(mische(*lied(noten, s / 8)), dumpf)); [kreis_dazu(y[:, c], 0, x, g) for c in (0, 1)]; return y
    @klang("traum_schweben", 1, -29, 0, True, ogg=True)
    def _(i): s = 12.0; y = teich([(131, .8, 0, 2), (196, .7, -.6, 3), (294, .5, .7, 2), (392, .45, -.3, 5), (494, .30, .5, 3), (740, .10, -.8, 4)], s); return melodie_fern(y, s, (12, None, 7, 11, None, 9, 7, None), .5, 1600)
    @klang("traum_wind", 1, -28, 0, True, ogg=True)
    def _(i):
        s = 12.0; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 330, .8) + .4 * glocke(f, 900, .5)) * (.6 + .4 * kreis_welle(s, 2, p)) + sum(kreis_rausch(s, lambda f, q=q: glocke(f, q, .035)) * np.clip(kreis_welle(s, w, p + w), 0, 1) ** 2 * .5 for q, w in ((523, 3), (659, 2), (784, 5))) for p in (0, 1.5)], 1); return melodie_fern(y, s, (0, None, 4, 7, None, 9, None, 4), .5, 1300)
    @klang("traum_schnee", 1, -30, 0, True, ogg=True)
    def _(i): # alles hat eine Mütze auf: Watte dämpft, einzelne Flocken sind Töne
        s = 12.0; y = teich([(131, .5, 0, 2), (330, .35, -.5, 3), (392, .35, .5, 2), (587, .18, .2, 3)], s) + kreis_rausch(s, lambda f: glocke(f, 260, .7))[:, None] * .25
        for _ in range(34): k = tief(kalimba(penta(int(zf(3, 13))), 1.0, .3), 2400); wo = zf(0, s); g = zf(.05, .28); [kreis_dazu(y[:, c], wo, k, g * np.sqrt(p)) for c, p in enumerate((zf(.1, .9), zf(.1, .9)))]
        return y
    @klang("traum_blasen", 1, -29, 0, True, ogg=True)
    def _(i):
        s = 12.0; y = teich([(196, .2, 0, 3), (262, .2, -.5, 2), (440, .1, .6, 5)], s)
        for _ in range(46): x = blase(penta(int(zf(-3, 7))) * .5, .4, .05, .45, zf(.2, .8), .16, .05, .5, .15); wo = zf(0, s); g = zf(.1, .5); p = zf(0, 1); kreis_dazu(y[:, 0], wo, x, g * p); kreis_dazu(y[:, 1], wo, x, g * (1 - p))
        for _ in range(9): wo = zf(0, s); x = mische((0, tupf(zf(2500, 4200), .006), 1)); [kreis_dazu(y[:, c], wo, x, .35) for c in (0, 1)]
        return y
