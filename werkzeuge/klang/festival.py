"""Klänge des Milben-Festivals (Schicht 15, Rocko): Samt, Seide und tausend kleine Stimmen. Nichts geht kaputt, alles kommt freiwillig mit. Wird von klaenge.py geladen."""
from rocko import *
from schlote import ballon
from salz import harfe
from haarspray import klirren, LEITER
from boxengraben import halle, menge, rufe, wumm
from ohrwurm import wiege, zupf, summen, TOENE, VOR, S, walze
from glitzer import glitzer

V = 60 / 104
def fluegel(s, tempo, f=420, staub=.25):
    """Samtene Flügel: jeder Schlag ein weicher Luftstoß, keiner ganz wie der davor."""
    n = int(s * SR); u = np.cumsum(tempo * (1 + .10 * tief(rng.standard_normal(n), 5) * 40)) / SR if s > .5 else np.arange(n) / SR * tempo; h = np.clip(np.sin(2 * np.pi * u), 0, 1) ** 1.6
    return wandernd(rausch(s), np.full(n, f) * (1 + .5 * h), 1.4) * h + staub * tief(hoch(rausch(s), 1800), 5000) * h ** 3
def seide(s, von, bis, dichte=.5): n = int(s * SR); return weit(lambda: wandernd(rausch(s), bogen(n, [(0, von), (1, bis)]), 1.5) * (dichte + (1 - dichte) * np.clip(tief(rng.standard_normal(n), 30) * 14, 0, 1.4)))
def draussen(x, nach=1.1, anteil=.13): return raum2(x, nach, anteil, 4800)                  # offene Wiese: kurzer, heller Raum
def volk(silbe, noten, zahl, tempo, streu=.05, dehnen=None, breite=(1.2, 1.8)): return chor(silbe, noten, zahl, streu, breite, tempo, dehnen, .12, .5)

def anmelden(klang):
    # ---------- Menge ----------
    @klang("menge", 1, -27, 0, True)
    def _(i):
        # Einzelne Stimmen statt Rauschen: Gemurmel in C-Dur, ab und zu ein Lacher, ein Prosten
        s = 8.0; y = np.zeros(int(s * SR)); silben = ["bamala", "dodo", "hehe", "nalumi", "oho", "lalo", "ajaja", "munəmu", "gogobi", "wowa"]
        for k in range(120): h = hz([-12, -8, -5, 0, 4, 7][k % 6]) * zf(.95, 1.05); x = mund(silben[k % 10], [(0, h), (zf(.3, .7), h * zf(1.05, 1.35)), (1, h * zf(.8, 1.0))], zf(1.3, 1.85), zf(.8, 1.3), .12); kreis_dazu(y, zf(0, s), tief(x, zf(900, 3200)) / np.std(x) * .2, zf(.06, .34) ** 1.2)
        for _ in range(9): kreis_dazu(y, zf(0, s), moden(.5, [((f := zf(1700, 2600)), 1, .08), (f * 1.5, .5, .05)], .0004), zf(.02, .06))
        return y
    @klang("menge_ooh", 1, -15, 0.0)
    def _(i): return draussen(volk("ooooooo", [[(0, h), (.3, h * 1.5), (.55, h * 1.45), (1, h * .8)] for h in (262, 330, 392, 196, 523)], 60, .42, .06), 1.6, .18)
    @klang("menge_jubel_gross", 1, -10, 0.0, ogg=True)
    def _(i): return draussen(mische((0, menge(700, 6.0, lambda u: min(1, u * 9) * (1 - u) ** .6), .55), *rufe(90, 4.2), (.04, volk("jaaaaa", [[(0, h), (.25, h * 1.5), (1, h * 1.2)] for h in (262, 330, 392, 523)], 60, .42, .09), .7), (1.8, volk("juhuuu", [[(0, 523), (.5, 784), (1, 659)], [(0, 392), (.5, 659), (1, 523)]], 24, .6, .2), .4), (3.4, volk("heI", [[(0, 523), (.3, 784), (1, 587)]], 30, 1.0, .02), .4)), 2.0, .2)
    @klang("menge_laola", 1, -13, 0.0)
    def _(i):
        t = [] # läuft von links nach rechts, jeder steht auf, ruft und setzt sich
        for k in range(110): u = k / 109; h = hz([-12, -8, -5, 0][k % 4]); x = mund("oola", [(0, h * .8), (.5, h * 1.5), (1, h)], zf(1.25, 1.8), zf(.55, .8), .12, zisch=.5); t.append((.05 + 2.3 * u + abs(rng.normal(0, .05)), seite(x, -1 + 2 * u), zf(.4, 1) * (.5 + .7 * np.sin(np.pi * u))))
        n = int(3.0 * SR); return draussen(mische(*t, (0, seite(wandernd(rausch(3.0), bogen(n, [(0, 350), (.5, 1100), (1, 400)]), 1.2) * bogen(n, [(0, 0), (.5, 1), (1, 0)]), np.linspace(-1, 1, n)), .55)), 1.5, .17)
    # ---------- Motten ----------
    @klang("motte_flattert", 1, -28, 0, True)
    def _(i): s = 2.9; n = int(s * SR); h = np.clip(kreis_welle(s, 20), 0, 1) ** 1.6; return kreis_rausch(s, lambda f: glocke(f, 480, .7) + .3 * glocke(f, 2600, .6)) * h * (.75 + .25 * kreis_welle(s, 3))
    @klang("motte_huch", 4, -18, .03)
    def _(i): h = [740, 622, 880, 698][i]; return draussen(mische((0, mund("huuxx" if i % 2 == 0 else "hux", [(0, h * .75), (.35, h * 1.35), (1, h)], 1.75, .85, .22, .02, {1: 1.3}, .6), 1), (.12, mono(fluegel(.3, 26.)), .35)), .8, .13)
    @klang("motte_schnarcht", 1, -25, .04)
    def _(i): s = 1.7; n = int(s * SR); u = np.linspace(0, 1, n); return draussen(mische((0, (tief(rausch(s), 900) * 2 + .3 * ton(np.full(n, 262.))) * (.5 + .5 * ton(np.full(n, 23.))) * bogen(n, [(0, 0), (.3, 1), (.5, 0), (1, 0)]), 1), (.95, pfeif(698, .6), .20)), .9, .14)
    def pfeif(f, d): n = int(d * SR); return (ton(f * np.linspace(1.1, .8, n)) + .4 * wandernd(rausch(d), np.full(n, f), 12)) * bogen(n, [(0, 0), (.3, 1), (1, 0)])
    @klang("schwarm", 1, -23, 0, True)
    def _(i):
        s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 420, .6)) * .12 * (.7 + .3 * kreis_welle(s, 7)) # hundert Fächer im Takt der Wiese
        for _ in range(260): d = zf(.05, .11); n = int(d * SR); kreis_dazu(y, zf(0, s), tief(hoch(rausch(d), 220), zf(900, 2600)) * bogen(n, [(0, 0), (.35, 1), (1, 0)])[:n], zf(.15, .8))
        return y
    # ---------- Lampe und Nester ----------
    @klang("lampe_an", 1, -17, .0, bus="Hand")
    def _(i): return schlauch(mische((0, moden(.12, [(620, 1, .016), (1500, .5, .008)], .0004), 1), (.02, kalimba(1046.5, .9, .4), .5), (.03, kalimba(1318.5, .9, .3), .4), (.02, summen(261.6, .6, 1.0, .1), .3)), .25, 1.5)
    @klang("lampe_aus", 1, -18, .0, bus="Hand")
    def _(i): return schlauch(mische((0, moden(.1, [(470, 1, .016), (1150, .5, .008)], .0004), 1), (.01, kalimba(783.99, .5, .3), .45)), .25, 1.5)
    @klang("lampe_summt", 1, -30, 0, True, bus="Hand")
    def _(i): s = 4.0; w = .8 + .2 * kreis_welle(s, 4); return (kreis_welle(s, 1046) + .5 * kreis_welle(s, 1048) + .45 * kreis_welle(s, 1569) + .3 * kreis_welle(s, 2093) + .15 * kreis_welle(s, 2616)) * w + kreis_rausch(s, lambda f: glocke(f, 523, .1)) * .25
    @klang("nest_raschelt", 1, -25, 0, True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 3200, .7)) * .04
        for _ in range(240): kreis_dazu(y, zf(0, s) if _ % 3 else zf(0, .8), band(rausch(.03), 1600, 6500) * huelle(int(.03 * SR), .001, zf(.002, .007)), zf(.1, .8)) # Seidenpapier
        for _ in range(10): kreis_dazu(y, zf(0, s), mono(fluegel(.2, 30., 500)), zf(.4, 1))
        return y
    for k in range(4):
        @klang("nest_schub_%d" % k, 1, -15, .0)
        def _(i, k=k): # Reißverschluss aus Seide, jeder Schub höher, dann Flügel
            s = .55; n = int(s * SR); zahn = koernig(s, 150, lambda u: moden(.02, [(1200 + 1700 * u + 250 * k, 1, .003)], .0003) * .6, breite=.4); f = LEITER[[0, 2, 3, 5][k]]
            return draussen(mische((0, seide(s, 900 + 200 * k, 3000 + 300 * k) * bogen(n, [(0, 0), (.2, 1), (.9, .9), (1, 0)])[:, None], .8), (0, zahn, .8), (.42, blase(f / 2, .25, .015, .5, .2, .1, .3), .8), (.42, harfe(f, 1.2, .004), .35), (.5, weit(lambda: fluegel(.7, 22.) * np.linspace(1, 0, int(.7 * SR))), .8)), 1.0, .14)
    for k in range(8):
        @klang("laterne_an_%d" % k, 1, -18, .0)
        def _(i, k=k): f = LEITER[k]; return draussen(mische((0, tief(rausch(.3), 900) * bogen(int(.3 * SR), [(0, 0), (.3, 1), (1, 0)]), .5), (.12, harfe(f, 2.4, .03), 1.0), (.12, harfe(f * 1.5, 2.0, .06), .35), (.13, kalimba(f / 2, .9, .3), .6)), 1.8, .2)
    rufe_ = [("mainəSuuə", (587, 880, 659)), ("maInTsElT", (523, 784, 587)), ("ooma", (698, 1046, 784)), ("maInhuuT", (494, 740, 587)), ("dawaResjaa", (587, 784, 988)), ("maInəgiTaRə", (523, 698, 880))]
    @klang("meine_schuhe", 6, -17, .02)
    def _(i): w, (a, b, c) = rufe_[i]; return draussen(mische((0, mund(w, [(0, a), (.55, b), (1, c)], 1.55 + .04 * i, .95, .1, .012, None, .55), 1), (.75, menge(24, .8, lambda u: 1 - u), .15)), 1.0, .15)
    # ---------- Stände, Glut, Feuerwerk ----------
    @klang("stand_bestellt", 4, -18, .02)
    def _(i): w, m = [("aInmaalRosa", [(0, 523), (.5, 659), (1, 784)]), ("TswaImaalbiTə", [(0, 587), (.5, 698), (1, 587)]), ("füRdiiooma", [(0, 494), (.5, 740), (1, 659)]), ("noxaInə", [(0, 659), (.4, 880), (1, 740)])][i]; return draussen(mische((0, mund(w, m, 1.6, 1.0, .1, zisch=.55), 1), (.95, moden(.7, [(2093, 1, .10), (3136, .6, .07), (4186, .3, .04)], .0004), .22)), .8, .13) # am Ende klingelt die Kasse
    @klang("glut_zischt", 1, -15, .03)
    def _(i): n = int(1.4 * SR); return draussen(mische((0, weit(lambda: hoch(rausch(1.4), 2200) * bogen(n, [(0, 0), (.02, 1), (.2, .45), (1, 0)]) * (.7 + .3 * tief(rausch(1.4), 40) * 12)), .6), (0, blase(165, .5, .03, .5, .3, .2, .3, 1, .9), 1.0), (.05, koernig(1.2, 60, lambda u: tropfen_(zf(500, 1500)) * zf(.1, .7), lambda u: (1 - u) ** 1.5, .9), .8), (.1, summen(130.8, 1.0, 1, .1), .4)), 1.0, .14)
    def tropfen_(f): return ton(np.linspace(f, f * 1.7, 2200)) * huelle(2200, .0008, .013)
    @klang("glut", 1, -28, 0, True)
    def _(i):
        s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 160, .6) + .15 * glocke(f, 700, .5)) * .30 * (.8 + .2 * kreis_welle(s, 3)) + .12 * kreis_welle(s, 523) + .08 * kreis_welle(s, 785)
        for _ in range(60): kreis_dazu(y, zf(0, s), knack(900, 5000, zf(.001, .004)), zf(.2, 1.4) ** 1.5)
        return y
    @klang("rakete_start", 1, -13, .02)
    def _(i):
        s = 1.6; n = int(s * SR); f = bogen(n, [(0, 520), (.7, 1750), (1, 2100)]) * (1 + .02 * np.sin(2 * np.pi * 9 * np.arange(n) / SR)); return draussen(mische((0, moden(.1, [(900, 1, .01)], .0004), .6), (.02, hoch(rausch(.35), 1500) * huelle(int(.35 * SR), .01, .08), .7), (.25, seite((ton(f) + .15 * ton(2 * f)) * bogen(n, [(0, 0), (.1, .8), (.8, .5), (1, 0)]), np.linspace(-.2, .3, n)), .45), (.25, weit(lambda: wandernd(rausch(s), f * .8, 1.4) * bogen(n, [(0, 0), (.08, 1), (1, 0)])), .8)), 1.4, .16)
    for k in range(4):
        @klang("rakete_blueht_%d" % k, 1, -11, .0)
        def _(i, k=k): # Milbe, Herz, Rocko, Fussel: erst ein weicher Bauch, dann regnet ein Akkord herunter
            ak = [(0, 4, 7, 12), (5, 9, 12, 16), (0, 3, 7, 10), (7, 11, 14, 19)][k]; n = int(1.4 * SR); t = [(.05 + .11 * j, seite(harfe(hz(h + 12 * (j // 4)), 2.2, .002), -.8 + .2 * j), .26 - .015 * j) for j, h in enumerate(ak + ak)]
            return draussen(dicht(mische((0, wumm(62 + 8 * k, .8, .5, 1.2), .9), (0, weit(lambda: wandernd(rausch(1.4), bogen(n, [(0, 2600), (1, 400)]), .9) * huelle(n, .02, .3)), .8), *t, (.1, glitzer(2.4, 70, 8, 18), .7), (.9, koernig(1.6, 60, lambda u: knack(1500, 6000, .002) * zf(.1, .5), lambda u: np.sin(np.pi * u), 1.0), .5)), 1.3), 2.0, .2)
    # ---------- Surfen, Türsteher, Regen, Kind ----------
    @klang("welle_traegt", 1, -19, 0, True)
    def _(i):
        s = 4 * V; y = np.zeros((int(s * SR), 2)) # Hopp, hopp, hopp auf jeden Schlag, die Hände darunter
        for k in range(4):
            x = volk("hoP", [[(0, h), (1, h)] for h in ([392, 262, 523] if k % 2 == 0 else [440, 330, 523])], 22, 1.15, .012); j = (int(k * V * SR) + np.arange(len(x))) % len(y); np.add.at(y, j, x / np.std(x) * .2)
        for _ in range(90): x = seite(tief(rausch(.05), 1500) * huelle(int(.05 * SR), .002, .01), zf(-1, 1)); j = (int(zf(0, s) * SR) + np.arange(len(x))) % len(y); np.add.at(y, j, x * zf(.2, .7))
        return y + np.stack([kreis_rausch(s, lambda f: glocke(f, 600, .8)) for _ in (0, 1)], 1) * .06
    @klang("kordel", 1, -19, .03, bus="Hand")
    def _(i): return schlauch(mische((0, moden(.2, [(1568, 1, .03), (2637, .6, .02), (880, .4, .02)], .0003), 1), (.07, tief(rausch(.2), 1400) * bogen(int(.2 * SR), [(0, 0), (.3, 1), (1, 0)]), .5)), .25, 1.5)
    @klang("bitte_sehr", 3, -19, .02, bus="Hand")
    def _(i): return schlauch(mund(["biTəseeR", "naaIn", "deRnEkSTə"][i], [[(0, 440), (.4, 523), (1, 392)], [(0, 415), (.5, 440), (1, 294)], [(0, 392), (.5, 494), (1, 370)]][i], 1.5, .95, .06, .004, None, .5), .25, 1.5)
    @klang("regen_warm", 1, -24, 0, True)
    def _(i):
        s = 5.0; y = kreis_rausch(s, lambda f: glocke(f, 1100, .9) + .3 * glocke(f, 300, .5)) * .10
        for _ in range(420): f = zf(220, 800); kreis_dazu(y, zf(0, s), (ton(np.linspace(f * 1.3, f, 1800)) * huelle(1800, .0006, .010) + tief(rng.standard_normal(1800), 2200) * huelle(1800, .0005, .005)), zf(.05, .6) ** 1.3) # dicke Tropfen auf Zelttuch
        for _ in range(16): kreis_dazu(y, zf(0, s), blase(zf(300, 600), .12, .01, .5, .4, .05), zf(.1, .3))
        return y
    @klang("kind_kopfhoerer", 3, -20, .02)
    def _(i): return draussen(mische((0, mund(["mhmhm", "daa", "hihihi"][i], [[(0, 988), (.5, 1175), (1, 988)], [(0, 880), (.4, 1318), (1, 1046)], [(0, 1046), (.5, 1318), (1, 1175)]][i], 1.9, .8, .12), 1), *[(j * V / 2, band(rausch(.03), 3000, 8000) * huelle(int(.03 * SR), .0005, .004), .10) for j in range(3)]), .7, .12) # aus den Kopfhörern zischelt der Takt
    @klang("familie", 1, -15, 0.0)
    def _(i): return draussen(mische((0, volk("daaaa", [[(0, h), (.4, h * 1.5), (1, h * 1.25)] for h in (392, 523, 659, 330)], 26, .55, .07), 1), (.8, mund("daabisTduuja", [(0, 659), (.4, 880), (1, 587)], 1.45, .95), .6), (1.5, mund("mamaa", [(0, 1175), (.5, 1480), (1, 1175)], 1.9, .8), .8), (2.1, volk("hehehe", [[(0, h), (1, h * .85)] for h in (440, 587, 698)], 16, 1.1, .12), .5), *[(2.0 + .15 * k, tief(rausch(.08), 1200) * huelle(int(.08 * SR), .002, .015), .5) for k in range(6)]), 1.3, .16)
    @klang("finger_faellt", 1, -12, 0.0)
    def _(i): return draussen(mische((0, volk("aaaaaa", [[(0, h), (.3, h * 1.4), (1, h * 1.2)] for h in (523, 659, 440)], 40, .6, .05), .7), (.9, wumm(44, 1.0, .5, 1.4), 1.2), (.9, blase(110, .6, .04, .4, 0, .2, .2, 1.1, 1), .7), (1.0, menge(50, .5, lambda u: 1 - u, 500, 1500), .5), (2.6, husten(), .20)), 1.6, .18)
    def husten(): return mund("əh", [(0, 740), (1, 520)], 1.65, 1.3, .5)
    @klang("finger_getragen", 1, -16, 0, True)
    def _(i):
        s = 4 * V; y = np.zeros(int(s * SR))
        for k in range(4): x = mono(volk("hoo" if k % 2 == 0 else "hooP", [[(0, h), (1, h * [1.25, .9][k % 2])] for h in (392, 262, 330, 523)], 26, .85, .02)); kreis_dazu(y, k * V, x / np.std(x) * .2, 1)
        for _ in range(16): h = zf(420, 800); x = mund(["hihi", "hehe", "hahaha"][_ % 3], [(0, h), (1, h * .85)], zf(1.4, 1.8), 1.3); kreis_dazu(y, zf(0, s), x / np.std(x) * .2, zf(.1, .35))
        kreis_dazu(y, .3, rocko_sagt("hehehe", [(0, 165), (1, 131)], 1.0, hauch=.4), .6); return y
    # ---------- Die Große Motte ----------
    @klang("ketten_aus", 1, -17, 0.0, duckt=0.0)
    def _(i): return draussen(mische(*[(.34 * k * (1 - .012 * k), seite(mische((0, moden(.12, [(1300 - 60 * k, 1, .012), (2600 - 90 * k, .5, .006)], .0003), 1), (.01, harfe(LEITER[7 - k % 8] / (1 if k < 8 else 2), 1.0, .004), .22 * (1 - k / 16))), .8 * np.sin(k * 1.3)), 1 - .04 * k) for k in range(12)], (3.6, summen(130.8, 1.8, 1, .1) * np.linspace(1, 0, int(1.8 * SR)), .25)), 2.0, .24)
    @klang("motte_gross_fliegt", 1, -19, 0, True)
    def _(i):
        s = 4.0; n = int(s * SR); u = (np.arange(n) / n * 2) % 1; h = np.sin(np.pi * u ** .7) ** 2; return kreis_rausch(s, lambda f: glocke(f, 150, .8) + .5 * glocke(f, 420, .6)) * (.12 + h) + kreis_rausch(s, lambda f: glocke(f, 2400, .6)) * .10 * h ** 2 + .12 * kreis_welle(s, 392) * h + .08 * kreis_welle(s, 1047) * (.5 + .5 * kreis_welle(s, 5)) * h
    @klang("motte_gross_gurrt", 3, -14, .02)
    def _(i):
        s = [1.6, 1.3, 1.9][i]; n = int(s * SR); f = bogen(n, [[(0, 131), (.4, 165), (1, 131)], [(0, 147), (.5, 196), (1, 165)], [(0, 131), (.3, 196), (.7, 175), (1, 131)]][i]); r = .62 + .38 * ton(bogen(n, [(0, 24), (1, 17)]))
        return draussen(mische((0, (sum(ton(f * k) / k ** 1.5 for k in range(1, 7)) + .5 * wandernd(rausch(s), f * 3, 5)) * r * bogen(n, [(0, 0), (.15, 1), (.8, .8), (1, 0)]), 1), (.05, harfe(1046.5, 1.5, .2), .06)), 1.8, .22)
    for k in range(8):
        @klang("licht_hoch_%d" % k, 1, -17, .0)
        def _(i, k=k): f = LEITER[k] / 2; return draussen(mische((0, moden(.08, [(900, 1, .01)], .0004), .3), (.02, harfe(f * 2, 2.6, .08), .8), (.02, mono(volk("aaaa", [[(0, f * .97), (.1, f), (1, f)], [(0, f * 1.94), (.1, f * 2), (1, f * 2)]], 10, .5, .06)), .5)), 2.2, .24)
    @klang("mond_haengt", 1, -11, 0.0)
    def _(i): return draussen(mische((0, moden(.6, [(330, 1, .06), (870, .8, .05), (2100, .5, .03)], .0003), 1.2), (.05, wumm(65, .5, .7, .4), .5), (.35, saettigen(ton(np.full(SR, 65.4)) + .5 * ton(np.full(SR, 130.8)), 1.5) * bogen(SR, [(0, 0), (.1, 1), (1, 0)]), .4), *[(.4 + .05 * j, seite(harfe(hz(h), 4.0, .05), -.7 + .2 * j), .30) for j, h in enumerate((-12, -5, 0, 4, 7, 12, 16, 19))], (.6, glitzer(2.0, 40, 10, 18), .3)), 2.4, .22)
    # ---------- Es fängt an ----------
    @klang("ohrwurm_fern", 1, -33, 0, True)
    def _(i):
        s = 8.0; y = np.zeros(int(s * SR)) # die acht Töne, tief unten im Loch, danach vier Sekunden nichts
        for k, a in enumerate(VOR): x = tief(summen(hz(TOENE[k] - 12), .55 if k < 7 else 1.0, 1.2, .3, .05), 700); kreis_dazu(y, a * S, x / np.std(x) * .2, 1); kreis_dazu(y, a * S + .33, tief(x, 450) / np.std(x) * .2, .5); kreis_dazu(y, a * S + .71, tief(x, 350) / np.std(x) * .2, .3)
        return y
    @klang("milben_summen_an", 1, -15, 0.0, duckt=0.0, ogg=True)
    def _(i):
        t = [] # erst eine, dann zwei, dann alle. Und keiner kann aufhören
        for r, wer in enumerate((1, 2, 7, 40)):
            for k, a in enumerate(VOR):
                d = (.5 if k < 7 else 1.0); f = hz(TOENE[k])
                for q in range(wer): o = [1, 1, .5][q % 3]; g = zf(1.4, 1.8); w = r * 4.0 + a * S + (abs(rng.normal(0, .02)) if wer > 1 else 0); x = summen(f * o * 2 ** (zf(-.2, .2) / 12), d, g, .3, .05) if r < 3 else mund("la", [(0, f * o * .95), (.2, f * o), (1, f * o)], g, 1.0, .1, .01, {1: (d - .055) / .11}, .5); t.append((w, seite(x / (np.std(x) + 1e-9) * .2, zf(-.9, .9) if wer > 1 else .1), [.7, .55, .32, .20][r]))
        return draussen(mische(*t), 1.4, .17)
    @klang("musik_15_ballade", 1, -20, 0.0, bus="Rocko", ogg=True)
    def _(i):
        v = .86; s = Spur(0, 48.0); akk = [(-24, -17, -12, -8, -5, 0), (-27, -20, -15, -12, -8, 0), (-31, -19, -15, -12, -7, 0), (-29, -17, -13, -10, -5, 2)]
        for t in range(12):
            a = akk[t % 4] if t < 11 else akk[0]
            for j, g in enumerate((0, 2, 3, 4, 5, 4, 3, 2)): s.dazu((t * 4 + j * .5) * v + .008 * np.sin(j * 3 + t), zupf(hz(a[g]), 2.4, .4), .55 if j == 0 else .28, -.15 + .05 * j)
        for h in (-24, -17, -12, -8, -5, 0): s.dazu(48 * v + .06 * (h + 24) / 5, zupf(hz(h), 4.0), .5)
        for q in (16, 32): # der Refrain, halb geflüstert, beim zweiten Mal mit Terzen
            for a, d, h in REFRAIN:
                for w, m, g in ((h - 12, 6, 1.0), (h, 6, .6), *(((h - 8 if h in (0, 7) else h - 9, 5, .5),) if q == 32 else ())): s.dazu((q + a) * v, chor("huu" if d > 1 else "hu", [[(0, hz(w) * .97), (.1, hz(w)), (1, hz(w))]], m, .04, (1.15, 1.6), 1.0, {1: d * v / (.24 if d > 1 else .125), 2: d * v / .24} if d > 1 else {1: d * v / .125}, .25, .5), g * .22)
        return raum2(s.y, 2.0, .16, 4200)
