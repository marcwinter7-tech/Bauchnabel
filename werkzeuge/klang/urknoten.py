"""Klänge des Ur-Knotens (Schicht 21) und des Schlusses. ACHTUNG, NICHT VERRATEN: siehe riese3.py.
Regel für den Schluss: Was unten im Nabel geschieht, ist winzig und weit weg. Was man selbst tut, ist nah, hell und trocken, denn zum ersten Mal ist man draußen. Und dazwischen ist es still. Wird von klaenge.py geladen."""
from riese3 import *
from schlafzimmer import daunen, flapp, knarrt

def pfeift(f, d):
    from musik import pfeifen; return pfeifen(f, d)  # musik.py braucht selbst klaenge.py

def garn(x, anteil=.16, nach=1.6): return raum2(x, nach, anteil, 2600)                                                                  # ein Raum aus Wolle: warm, schluckt die Höhen
def wiese(x, anteil=.05, nach=.5): return raum2(x, nach, anteil, 6000)                                                                  # draußen: kaum Hall
def von_draussen(x): m = mono(x); return raum2(tief(m, 1500) + .12 * band(m, 1500, 3200), 2.6, .5, 1300)                                 # durch Stoff und Bauch gehört
def zahnrad(s, von, bis, hell=1.0): n = int(s * SR); f = bogen(n, [(0, von), (1, bis)]); return wandernd(rausch(s), 900 * hell + 9 * f, 3) * (.25 + .75 * np.clip(ton(f), 0, 1) ** 2)
def glas_ton(f, s): n = int(s * SR); t = np.arange(n) / SR; return (ton(f * (1 + .002 * np.sin(2 * np.pi * 5 * t))) + .25 * ton(np.full(n, 2.0 * f)) + .10 * ton(np.full(n, 3.01 * f)) + .25 * wandernd(rausch(s), np.full(n, f), 45)) * bogen(n, [(0, 0), (.16, 1), (.5, .8), (1, 0)]) ** 1.3
def amsel(k): # drei kleine Strophen, jede endet mit einem Zwitschern
    noten = [[(0, .22, 2350, 2050), (.26, .18, 1960, 2350), (.48, .30, 2640, 2093)], [(0, .30, 2093, 2093), (.36, .16, 2640, 2350), (.56, .26, 1760, 2093)], [(0, .16, 1760, 2093), (.2, .16, 2093, 2350), (.4, .34, 2793, 2350)]][k % 3]; t = []
    for a, d, f0, f1 in noten: n = int(d * SR); t.append((a, ton(bogen(n, [(0, f0), (.7, f1), (1, f1 * .97)]) * (1 + .012 * ton(np.full(n, 27.)))) * bogen(n, [(0, 0), (.12, 1), (.8, .8), (1, 0)]), 1))
    for j in range(5): n = int(.045 * SR); t.append((.92 + .06 * j, ton(np.linspace(zf(4200, 5600), zf(3000, 4000), n)) * np.hanning(n), .35))
    return mische(*t)
def herz_(g=1.0): return mische((0, ton(np.linspace(72, 48, 9000)) * huelle(9000, .006, .06), g), (.22, ton(np.linspace(64, 44, 9000)) * huelle(9000, .006, .05), .6 * g))
def haa(k): return ich(["ha", "haa", "haaa", "haaaa"][k], [(0, 196), (.6, 220 + 14 * k), (1, 247 + 22 * k)], .62, {j: 1.2 + .15 * k for j in range(1, 5)}, .22 + .03 * k)

def anmelden(klang):
    # ---------- Schere, Faden, Knoten ----------
    @klang("schnipp_gold", 5, -18.5, .02, bus="Hand")
    def _(i): f = hz([12, 16, 19, 21, 24][i]); return mische((0, vorhanden("schere_%d" % i), 1.0), (.076, seite(moden(1.4, [(f, 1, .32), (f * 2.76, .4, .14), (f * 5.4, .2, .05)], .0006), .15), .22), (.13, seite(moden(1.2, [(f * 1.5, 1, .26), (f * 4.1, .3, .08)], .0006), -.35), .12), (.076, glitzer(.5, 40, 12, 20), .06))
    @klang("faden_folgt", 1, -24, 0, True, bus="Hand")
    def _(i): # Reißverschluss aus Seide. Schneller folgen heißt höher
        s = 1.6; n = int(s * SR); z = np.clip(kreis_welle(s, 72), 0, 1) ** 2; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 1500, .45) + .3 * glocke(f, 4200, .4)) * (.3 + .7 * z) * (.8 + .2 * kreis_welle(s, 3, c)) + kreis_rausch(s, lambda f: glocke(f, 420, .5)) * .35 for c in (0, 1)], 1); return y + (.05 * kreis_welle(s, round(262 * s)) + .035 * kreis_welle(s, round(392 * s), 1))[:, None]
    for k in range(5):
        @klang("faden_singt_%d" % k, 1, -20, 0.0)
        def _(i, k=k): f = hz([0, 4, 7, 9, 12][k]); return garn(mische((0, seite(glas_ton(f, 3.0), -.15), 1), (.02, seite(glas_ton(f * 1.0015, 3.0), .2), .6)), .3, 3.0)
    for k in range(4):
        @klang("knoten_locker_%d" % k, 1, [-17, -16, -15, -13][k], .02, duckt=.15, bus="Hand")
        def _(i, k=k): # Nachgeben. Rutschen. Schneller. Ffffft
            t = [(0, blase([131, 147, 165, 196][k], .3, .02, .5, .2, .14, .4, .9), .9), (.0, wandernd(rausch(.2), np.linspace(260, 420, int(.2 * SR)), 5) * bogen(int(.2 * SR), [(0, 0), (.8, 1), (1, 0)]), .9)]
            if k == 0: t.append((.12, zahnrad(.30, 26, 14, .7) * huelle(int(.3 * SR), .02, .12), .8))
            if k == 1: t += [(.10, zahnrad(.55, 18, 44) * bogen(int(.55 * SR), [(0, 0), (.3, 1), (1, 0)]), 1.0), (.62, daunen(.3, .05), .4)]
            if k == 2: t += [(.06, zahnrad(.62, 30, 110) * bogen(int(.62 * SR), [(0, 0), (.6, 1), (1, 0)]), 1.1), (.64, blase(262, .2, .01, .5, .4, .08, .9, .9), .7)]
            if k == 3: n = int(.7 * SR); t += [(.03, weit(lambda: wandernd(rausch(.7), bogen(n, [(0, 700), (.7, 4200), (1, 5600)]), 2.2) * bogen(n, [(0, 0), (.15, .6), (.7, 1), (1, 0)])), 1.3), (.03, zahnrad(.6, 60, 260) * bogen(int(.6 * SR), [(0, 0), (.8, 1), (1, 0)]), .6), (.66, blase(392, .24, .008, .5, .5, .10, 1, .9), 1.0), (.68, moden(1.4, [(hz(0), 1, .4), (hz(7), .5, .3)], .003), .30)]
            return garn(mische(*t), .10)
    @klang("strang_frei", 3, -15, .03, duckt=.2)
    def _(i): # schwingt aus wie eine Wäscheleine im Wind, Fusseln stieben ab
        t = [(0, saite(hz([-24, -19, -17][i]), 2.6, .35, .996) * huelle(int(2.6 * SR), .003, .8), .7)]; a = 0
        for k in range(7): d = .34 + .05 * k; t += [(a, seite(mische((0, wandernd(rausch(d), bogen(int(d * SR), [(0, 260), (.5, 900 - 80 * k), (1, 240)]), 1.6) * np.hanning(int(d * SR)), 1), (d * .45, flapp(.16, 460, 1.2), .35)), .7 * (-1) ** k), .95 * .74 ** k)]; a += d
        return garn(mische(*t, (.05, koernig(1.4, 40, lambda u: blase(penta(int(zf(3, 11))) * .5, .12, .008, .5, .3, .04, .4, .4) * zf(.1, .5), lambda u: 1 - u), .35)), .2, 2.4)
    @klang("kette_schnurrt", 1, -14, 0.0, duckt=.3)
    def _(i): # ein ganzer Strang in 3 s: zehn Stellen, zehn Töne, immer schneller, dann das Ende
        t = [(0, zahnrad(3.0, 30, 420) * bogen(3 * SR, [(0, 0), (.1, .4), (.95, 1), (1, 0)]), .8)]
        for k in range(10): t.append((3.0 * (1 - (1 - (k + .3) / 10.3) ** 1.7), seite(mische((0, blase(penta(k) * .5, .22, .01, .5, .4, .08, .9, .8), 1), (.01, kalimba(penta(k), .9, .6), .5)), .5 * np.sin(2 * k)), .55 + .05 * k))
        return garn(mische(*t, (2.98, vorhanden("haar_weg_1"), 1.4), (3.1, moden(2.0, [(hz(0), 1, .6), (hz(4), .7, .5), (hz(7), .7, .5), (hz(12), .5, .4)], .003), .4)), .15, 2.0)
    @klang("knoten_ruck", 1, -11, 0.0, duckt=.5, ogg=True)
    def _(i): # alles gibt auf einmal nach und legt sich nebeneinander wie gekämmtes Haar
        n = int(4.2 * SR); return garn(mische((0, saettigen(ton(bogen(SR, [(0, 98), (.08, 55), (1, 41)])) * huelle(SR, .006, .3), 1.8), 1.2), (0, knarrt(.6, 12, 40), .5), (.25, weit(lambda: wandernd(rausch(4.2), bogen(n, [(0, 1500), (.3, 900), (1, 260)]), .9) * bogen(n, [(0, 0), (.12, 1), (.5, .6), (1, 0)])), .9), *[(.5 + .13 * k, seite(saite(hz([-12, -8, -5, 0, 4, 7, 12, 16][k % 8]), 2.4, .3, .997) * huelle(int(2.4 * SR), .003, .7), -.9 + .09 * k), .16) for k in range(21)]), .28, 3.4)
    @klang("schere_rutscht", 2, -21, .03, bus="Hand")
    def _(i): n = int(.26 * SR); return mische((0, wandernd(rausch(.26), bogen(n, [(0, 5200), (.5, 2600), (1, 3900 + 500 * i)]), 7) * bogen(n, [(0, 0), (.1, 1), (1, 0)]), .9), (.02, blase(220, .2, .01, .5, .6, .08, .5, .9), .8), (.24, holz(560, .08), .3))
    # ---------- Zeit ----------
    @klang("rueckspulen", 1, -18, 0.0, bus="Hand", ogg=True)
    def _(i): # Tonband: 3 s rückwärts durch alles, was eben geschah, am Ende rastet die Taste ein
        teile = [vorhanden(n) for n in ("knoten_locker_3", "naht_stich_2", "plopp_klein_3", "strang_frei_0", "schere_1", "plopp_klein_6", "knoten_locker_1", "glas_klappert", "plopp_klein_1")]; band_ = mische(*[(.36 * k, gleich_laut(x, .12), .8) for k, x in enumerate(teile)])[::-1]
        n = int(3.0 * SR); v = bogen(n, [(0, .35), (.12, 1.7), (.8, 1.9), (1, .3)]); wo = np.cumsum(v) % (len(band_) - 1); y = np.stack([np.interp(wo, np.arange(len(band_)), band_[:, c]) for c in (0, 1)], 1); huit = ton(bogen(n, [(0, 300), (.12, 1900), (.8, 2300), (1, 260)]) * (1 + .05 * ton(np.full(n, 11.)))) * bogen(n, [(0, 0), (.1, 1), (.9, 1), (1, 0)])
        return mische((0, holz(300, .1), .8), (0, knack(900, 5000, .003), .7), (.03, y, 1.6), (.03, seite(huit, 0), .05), (.03, weit(lambda: band(rausch(3.0), 1800, 6000) * bogen(n, [(0, 0), (.1, 1), (.9, 1), (1, 0)])), .06), (3.03, holz(240, .1), 1.0), (3.03, knack(900, 5000, .003), .9))
    @klang("zeitlupe_an", 1, -17, 0.0, duckt=.6)
    def _(i): n = int(1.3 * SR); x = np.concatenate([mono(vorhanden("muehle"))[:int(1.2 * SR)]]); v = bogen(n, [(0, 1.0), (.8, .22), (1, .2)]); y = np.interp(np.cumsum(v), np.arange(len(x)), x); return garn(mische((0, tief(y, 1400) * bogen(n, [(0, 1), (.8, .8), (1, 0)]), 1.2), (0, ton(bogen(n, [(0, 392), (.8, 82), (1, 65)])) * bogen(n, [(0, 0), (.05, 1), (1, 0)]), .5), (0, weit(lambda: wandernd(rausch(1.3), bogen(n, [(0, 3000), (.7, 240), (1, 180)]), 1.4) * bogen(n, [(0, 0), (.1, 1), (1, 0)])), .8), (.95, herz_(), .8)), .2, 2.4)
    @klang("zeitlupe_aus", 1, -18, 0.0)
    def _(i): n = int(.7 * SR); return garn(mische((0, ton(bogen(n, [(0, 82), (1, 523)])) * bogen(n, [(0, 0), (.85, 1), (1, 0)]), .5), (0, weit(lambda: wandernd(rausch(.7), bogen(n, [(0, 200), (1, 4200)]), 1.4) * bogen(n, [(0, 0), (.9, 1), (1, 0)])), .8), (.68, blase(523, .2, .008, .5, .4, .07, 1, .7), .9), (.69, kalimba(hz(12), 1.0, .6), .3)), .12)
    @klang("heimweg", 1, -17, 0.0, bus="Hand")
    def _(i): n = int(.8 * SR); return garn(mische((0, blase(196, .2, .01, .5, .5, .08, 1, 1), 1), (.02, zahnrad(.78, 50, 300) * bogen(int(.78 * SR), [(0, 0), (.4, 1), (.9, .8), (1, 0)]), .9), (.02, weit(lambda: wandernd(rausch(.8), bogen(n, [(0, 500), (.7, 2600), (1, 900)]), 1.6) * bogen(n, [(0, 0), (.6, 1), (1, 0)])), .7), (.80, blase(330, .24, .01, .5, .3, .1, .8, 1), 1.0), (.82, walze(hz(12), 1.4), .3)), .12)
    # ---------- Alle zusammen ----------
    for k in range(3):
        @klang("hau_ruck_%d" % k, 1, [-16, -15, -13.5][k], 0.0, duckt=.2)
        def _(i, k=k): # Hau ... ruck: Der Ruck sitzt bei 1,20 s. Hohe Milben, zwei tiefe Roadies, ein Urfussel, ein Wurm
            f = [220, 247, 294][k]; hau = [seite(mund("hauu", [(0, f * h * zf(.97, 1.03)), (.5, f * h * 1.06), (1, f * h)], g, .45, .2, .02, None, .5), zf(-.8, .8)) for h, g in [(2, 1.6)] * 7 + [(1, 1.2)] * 3 + [(.5, .95)] * 2]
            ruck = [seite(mund("Ruggg", [(0, f * h * 1.35 * zf(.97, 1.03)), (1, f * h)], g, .8, .3, .02, None, .8), zf(-.8, .8)) for h, g in [(2, 1.6)] * 7 + [(1, 1.2)] * 3 + [(.5, .95)] * 2]
            return garn(mische(*[(zf(0, .05), x, .30) for x in hau], *[(1.18 + zf(0, .035), x, .42) for x in ruck], (1.2, saettigen(ton(np.linspace(90, 52, 20000)) * huelle(20000, .004, .1), 1.6), .9), (1.2, trappel_(k), .5), (1.24, saite(hz(-12 + [0, 4, 7][k]), 1.2, .4, .993) * huelle(int(1.2 * SR), .002, .3), .4)), .14, 1.4)
    def trappel_(k): return koernig(.4, 60, lambda u: holz(zf(180, 420), .08) * zf(.2, .8), lambda u: 1 - u)
    @klang("teller_schiebt", 1, -21, 0.0)
    def _(i): # Porzellan auf Holz, dann ein Löffel. Es wird nichts gesagt
        n = int(.9 * SR); return garn(mische((0, wandernd(rausch(.9), bogen(n, [(0, 700), (.6, 1100), (1, 800)]), 4) * bogen(n, [(0, 0), (.2, 1), (.8, .8), (1, 0)]) * (.6 + .4 * np.clip(tief(rng.standard_normal(n), 40) * 12, 0, 1)), .7), (.88, holz(330, .12), .5), (.88, moden(.5, [(1980, 1, .07), (3350, .5, .04), (5100, .3, .02)], .0004), .35), (1.35, moden(.8, [(2637, 1, .12), (4900, .4, .04)], .0004), .22), (1.42, moden(.5, [(2637, 1, .07), (4900, .4, .03)], .0004), .12)), .12, .9)
    @klang("alle_da", 1, -14, 0.0, duckt=.2)
    def _(i): return garn(mische((0, mund("alə-daaa", [(0, 330), (.4, 392), (.55, 349), (1, 262)], 1.18, .62, .14, .016), 1.0), (1.35, volk("jaaa", [[(0, 523), (1, 494)], [(0, 659), (1, 659)], [(0, 392), (1, 392)]], 14, .9), .25)), .16, 1.6)
    @klang("lachen_nah", 3, -11, 0.0, duckt=.4, ogg=True)
    def _(i): # dasselbe Lachen wie in der Kissenschlacht, doppelt so langsam und direkt über einem
        x = strecken(im_helm(ich_lache(i), .7), 2.1); return raum2(mische((0, dicht(x, 1.5), 1.0), (0, spuren(lambda k: tief(k, 220), x), 1.2)), 1.6, .16, 2600)
    # ---------- Von draußen, sehr leise. Ohne Erklärung ----------
    for k in range(6):
        @klang("draussen_%d" % k, 1, -34, 0.0, ogg=True)
        def _(i, k=k): # Vogel, Thermobecher, jemand pfeift, Wind im Gras, Reißverschluss, Schritte
            if k == 0: x = mische((0, amsel(0), 1), (2.3, amsel(1), .8))
            if k == 1: x = mische(*[(.55 * q, zahnrad(.42, 34, 26, 1.2) * np.hanning(int(.42 * SR)), .8) for q in range(3)], (1.7, holz(260, .2), 1.0), (1.7, knack(500, 3000, .008), 1.0), (2.4, blase(180, .3, .05, .5, .2, .1, .3, 1), .5))
            if k == 2: x = mische(*[(.42 * a, pfeift(hz(h + 12), .42 * l * .95), 1) for a, l, h in ((0, 1, 0), (1, 1, 7), (2, 1, 4), (3, 1, 7), (4, 1, 9), (5, 1, 7), (6, 1, 4), (7, 2, 2))])
            if k == 3: n = 5 * SR; x = weit(lambda: hoch(rausch(5.0), 700) * (.2 + .8 * np.clip(tief(rng.standard_normal(n), 1.2) * 90, 0, 1)) * np.sin(np.linspace(0, np.pi, n)))
            if k == 4: x = gleich_laut(vorhanden("reissverschluss"))
            if k == 5: x = mische(*[(.62 * q, mische((0, tief(rausch(.2), 500) * huelle(int(.2 * SR), .008, .05), 1.4), (.03, koernig(.2, 160, lambda u: knack(1500, 5000, .002) * zf(.1, .6), lambda u: 1 - u), .5)), .5 + .12 * q) for q in range(5)])
            return von_draussen(x)
    # ---------- Bild 1: das Spaghetti ----------
    @klang("mh_frage", 1, -20, 0.0, bus="Hand")
    def _(i): return mische((0, tief(mund("mm", [(0, 147), (.5, 156), (1, 262)], .95, .33, .14, .012, None, .3), 1500) * 1.0, 1), (.30, blase(262, .16, .02, .5, .7, .05, .2, .8), .35))
    @klang("spaghetti_alles", 1, -17, 0.0, bus="Hand", ogg=True)
    def _(i): # Das Haar aus Schicht 1. Dieselbe Rechnung wie haar_schluerfen, nur dass es nicht aufhört: 70 s, höher und höher, Masche für Masche
        s = 70.0; n = int(s * SR); u = np.linspace(0, 1, n); t = bogen(n, [(0, 0), (.007, .45), (.25, .60), (.5, .80), (.75, 1.05), (1, 1.6)]); schwer = tief(rng.standard_normal(n), .7) * 60
        flatter = ton(26 + 60 * t * t + 70 * u ** 3 + 2 * schwer); auf_ = .5 + .5 * np.clip(flatter * 1.8 + .2, -1, 1); f1 = 420 + 1100 * t ** 1.7 + 90 * flatter + 40 * schwer; f2 = 1500 + 1700 * t ** 1.4
        y = weit(lambda: (lambda luft: wandernd(luft, f1, 7) * 1.2 + wandernd(luft, np.minimum(f2, 5200), 5) * .55)(rausch(s) * (.25 + .75 * auf_))) + seite(ton(150 + 330 * t ** 1.8) * auf_ * .16, 0)
        y = y * bogen(n, [(0, 0), (.0006, .55), (.005, .8), (.05, .45), (.5, .60), (.85, 1.0), (1, 1.7)])[:, None]; rand = int(.015 * SR); y[-rand:] *= np.linspace(1, 0, rand)[:, None]; t_ = [(0, y, 1)]; maschen = np.zeros((n + SR, 2)); a = .8
        while a < s - .05: # jede Masche ein kleiner Tupf, erst sechs, am Ende sechzig in der Sekunde
            q = a / s; x = mische((0, tupf(zf(1500, 2600) * (1 + .6 * q), .003), 1), (0, blase(262 * 2 ** (1.6 * q) * zf(.97, 1.03), .05, .004, .6, .3, .015, .4, .5), .7)); p = zf(0, 1); g = zf(.2, .5) * (.6 + .5 * q); w = int(a * SR); maschen[w:w + len(x), 0] += x * g * p; maschen[w:w + len(x), 1] += x * g * (1 - p); a += 1 / (6 + 54 * q ** 1.8)
        t_.append((0, maschen[:n], .30))
        for k in range(21): t_.append((1.2 + 67.5 * (k / 21) ** .92, seite(mische((0, blase(penta(k - 8), .30, .012, .5, .45, .12, 1.0, .9), 1), (.01, kalimba(penta(k - 3), 1.4, .6), .35)), .6 * np.sin(1.7 * k)), .95)) # 21 Farben, jede ein Plopp, jede eine Stufe höher
        return schlauch_(mische(*t_))[:n]
    def schlauch_(x): return spuren(lambda k: k + .28 * resonanz(k, 300, 3) + .15 * resonanz(k, 900, 4), x)
    @klang("knopf_klackt", 1, -17, 0.0, bus="Hand")
    def _(i): return mische((0, moden(.25, [(880, 1, .025), (2100, .6, .012), (4300, .35, .006)], .0002), 1), (0, knack(900, 6000, .004), .9), (.09, moden(.2, [(910, 1, .018), (2150, .5, .010)], .0002), .4), (.15, moden(.2, [(900, 1, .016)], .0002), .2))
    @klang("sauger_trudelt_aus", 1, -21, 0.0, bus="Hand", ogg=True)
    def _(i): s = 5.5; n = int(s * SR); f = bogen(n, [(0, 165), (.35, 92), (.8, 40), (1, 22)]); h = bogen(n, [(0, 1), (.5, .5), (1, 0)]); return mische((0, seite((saettigen(ton(f) + .5 * ton(2 * f) + .3 * ton(3 * f), 1.5) * .6 + wandernd(rausch(s), 5 * f, 2)) * h * (.7 + .3 * ton(f / 9)), 0), 1)) # danach ist es weiß und still
    # ---------- Bild 2 und 3: Weiß, und jemand atmet ein ----------
    @klang("und_jetzt", 1, -21, 0.0)
    def _(i): x = mund("unT-jeTsT", [(0, 392), (.38, 400), (.46, 440), (.72, 698), (1, 698)], 1.62, .55, .14, .014, None, .5); return seite(x, .15) # mitten im Weiß: kein Raum, kein Hall
    @klang("atem_eigen", 1, -25, 0.0, ogg=True)
    def _(i): # Der erste Zug ist unverändert der Atem aus der ersten Minute. Beim Ausatmen kommt er näher. Der zweite ist der eigene, im Helm
        alt = np.roll(vorhanden("atem"), int(1.25 * SR), 0); neu = np.roll(atem_kreis(5.0), int(1.25 * SR), 0); alt = gleich_laut(alt, .075); neu = gleich_laut(neu, .16); n = len(alt); y = np.concatenate([alt, alt, alt]); z = np.concatenate([neu, neu, neu]); w = bogen(3 * n, [(0, 0), (.165, 0), (.36, 1), (1, 1)])[:, None]
        y = y * np.sqrt(1 - w) + z * np.sqrt(w); return y * bogen(3 * n, [(0, 0), (.012, 1), (1, 1)])[:, None]
    @klang("atem_eigen_ruhe", 1, -28, 0, True, ogg=True)
    def _(i): return np.roll(atem_kreis(5.0), int(1.25 * SR), 0)                                                                        # beginnt mit dem Einatmen, schließt an atem_eigen genau an
    @klang("morgen", 1, -37, 0, True, ogg=True)
    def _(i): # draußen, wirklich draußen: Gras, ganz wenig Wind, zwei Vögel, die sich nicht eilen
        s = 24.0; y = np.stack([kreis_rausch(s, lambda f: glocke(f, 520, .8) + .35 * glocke(f, 3200, .7)) * (.5 + .3 * kreis_welle(s, 2, c) + .2 * kreis_welle(s, 5, 2 * c)) for c in (0, 1)], 1) * .10
        for a, k, p, g in ((3.1, 0, .25, 1.0), (9.4, 2, .8, .45), (15.2, 1, .3, .85), (20.6, 0, .85, .4)): x = raum2(amsel(k), 1.2, .25, 5000); [kreis_dazu(y[:, c], a, x[:, c], g * (p if c else 1 - p)) for c in (0, 1)]
        return y
    @klang("lider", 1, -31, 0.0)
    def _(i): return im_helm(mische((0, tief(rausch(.3), 900) * np.hanning(int(.3 * SR)), 1), (.55, tief(rausch(.14), 1100) * np.hanning(int(.14 * SR)), .8), (.55, tupf(420, .008), .15), (.95, tief(rausch(.14), 1100) * np.hanning(int(.14 * SR)), .7), (.95, tupf(440, .008), .12)), .5)
    @klang("visier_wischen", 2, -23, .02, bus="Hand")
    def _(i): s = .9; n = int(s * SR); f = bogen(n, [(0, 640), (.45, 980 + 90 * i), (.55, 900), (1, 600)]); return im_helm(mische((0, weit(lambda: band(rausch(s), 500, 3600) * bogen(n, [(0, 0), (.2, 1), (.48, .5), (.6, 1), (1, 0)])), .9), (0, saettigen(ton(f) + .4 * ton(2 * f), 2) * np.clip(ton(np.full(n, 38.)), 0, 1) * bogen(n, [(0, 0), (.3, .5), (.45, 1), (.52, 0), (.7, .7), (1, 0)]), .20)), .7)
    @klang("decke_raschelt", 3, -25, .03)
    def _(i): s = 1.1 + .15 * i; n = int(s * SR); return wiese(weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 700), (.4, 1600), (1, 600)]), 1.1) + .35 * hoch(rausch(s), 3500)) * bogen(n, [(0, 0), (.2, 1), (.4, .4), (.6, .9), (1, 0)]) * (.4 + .6 * np.clip(tief(rng.standard_normal(n), 22) * 16, 0, 1))))
    # ---------- Bild 4: unten ----------
    @klang("winken_unten", 1, -33, 0.0, ogg=True)
    def _(i): # sehr viele, sehr klein, sehr weit weg
        t = [(zf(0, 1.8), seite(mund(["huhuu", "haaloo", "juhuu", "hiia"][k % 4], [(0, (f := zf(700, 1150))), (.45, f * 1.3), (1, f)], zf(1.8, 2.3), .8, .12, .02, None, .4), zf(-.35, .35)), zf(.2, .8)) for k in range(34)]; return raum2(hoch(mono(mische(*t, (.3, glitzer(2.6, 26, 14, 21), .10))), 900), .5, .3, 6000)
    @klang("brief_landet", 1, -30, 0.0)
    def _(i): return wiese(mische((0, wandernd(rausch(.5), bogen(int(.5 * SR), [(0, 2600), (1, 1700)]), 5) * np.hanning(int(.5 * SR)), .5), (.5, tupf(1400, .004), .8), (.56, tupf(1700, .003), .35)))
    # ---------- Bild 5: die Nase ----------
    @klang("nase_kitzelt", 1, -27, 0.0, ogg=True)
    def _(i): # der Fussel tanzt am Visier vorbei. Eine Feder, die weiß, was sie tut
        s = 4.0; n = int(s * SR); p = np.sin(2 * np.pi * np.linspace(0, 2.3, n)); return im_helm(mische((0, seite(wandernd(rausch(s), 2600 + 900 * np.sin(2 * np.pi * np.linspace(0, 5.3, n)), 3.5) * (.3 + .7 * np.abs(p)) * bogen(n, [(0, 0), (.1, 1), (.9, 1), (1, 0)]), 0), 1), (0, koernig(s, 22, lambda u: tupf(penta(int(zf(12, 19))), .006) * zf(.1, .5), lambda u: 1), .4)), .4)
    for k in range(4):
        @klang("ha_eigen_%d" % k, 1, [-20, -18, -16, -14][k], 0.0)
        def _(i, k=k): x = haa(k); z = .5 + .12 * k; n = int(z * SR); return im_helm(mische((0, wandernd(rausch(z), np.linspace(600, 1500 + 200 * k, n), 1.6) * bogen(n, [(0, 0), (.85, 1), (1, .3)]), .5), (z - .06, x * bogen(len(x), [(0, 0), (.08, 1), (.9, .9), (1, 0)]), 1.0)), .8) # dieselben Silben wie beim Niesen in Schicht 18, nur nicht verlangsamt
    @klang("nase_haelt", 1, -24, 0, True, ogg=True)
    def _(i): # Druck auf den Ohren: alles dumpf, das Herz im Kopf, ein Zittern, und eine Stimme, die nicht hinausdarf
        s = 4.0; n = int(s * SR); y = np.stack([kreis_rausch(s, lambda f: glocke(f, 110, .7) + .25 * glocke(f, 420, .4)) for _ in (0, 1)], 1) * .5
        for k in range(5): [kreis_dazu(y[:, c], .8 * k, herz_(), .9) for c in (0, 1)]
        z = .5 + .5 * kreis_welle(s, 44); return y + seite((sum(a * kreis_welle(s, round(220 * q * s), q) for q, a in ((1, 1), (2, .4), (3, .15))) * z * (.7 + .3 * kreis_welle(s, 3)) + kreis_rausch(s, lambda f: glocke(f, 700, .3)) * z * .6) * .16, 0)
    @klang("nase_vorbei", 1, -24, 0.0, ogg=True)
    def _(i): # langes Ausatmen. Dann anderthalb Sekunden wirklich nichts. Dann ein Vogel
        x = im_helm(mische((0, atemzug(3.6, False), 1.0), (.1, tief(ich("haa", [(0, 196), (1, 124)], .30, None, .5), 1300) * .5, .35)), .8); return mische((0, x, 1), (5.4, seite(raum2(amsel(0), 1.2, .2, 5000), .4), .16))
    @klang("huete", 1, -32, 0.0, ogg=True)
    def _(i): t = [(zf(.2, 2.2), seite(blase(zf(900, 2100), .09, .004, .5, .5, .03, .5, .4), zf(-.4, .4)), zf(.1, .4)) for _ in range(46)] + [(zf(.1, 1.2), seite(mund("juhuuu", [(0, (f := zf(760, 1200))), (.4, f * 1.4), (1, f * 1.1)], zf(1.9, 2.4), .7, .12, .02, None, .4), zf(-.4, .4)), zf(.2, .6)) for _ in range(26)]; return raum2(hoch(mono(mische(*t)), 800), .5, .3, 6000)
    # ---------- Bild 6: der Knopf ----------
    for k in range(4):
        @klang("stich_%d" % k, 1, -23, 0.0, bus="Hand")
        def _(i, k=k): # Nadel durch Stoff, der Faden zieht langsam nach. Jeder Stich ein Ton wärmer
            n = int(.95 * SR); return wiese(mische((0, tief(knack(700, 4200, .006), 3600), 1.0), (0, blase([196, 220, 247, 262][k], .14, .008, .5, .2, .05, .5, .9), .7), (.14, wandernd(rausch(.95), bogen(n, [(0, 1500), (.6, 2600), (1, 1900)]), 5) * (.45 + .55 * np.clip(ton(bogen(n, [(0, 60), (.6, 95), (1, 50)])), 0, 1)) * bogen(n, [(0, 0), (.25, 1), (.8, .7), (1, 0)]), .75), (1.08, tupf(380, .012), .4), (1.05, summen(hz([-12, -8, -5, 0][k]), 1.9, .9) * bogen(int(1.9 * SR), [(0, 0), (.1, 1), (.4, .5), (1, 0)]), .13)))
    @klang("klopf_innen", 1, -37, 0.0)
    def _(i): # zweimal, ganz leise, von innen
        k = lambda g: mische((0, blase(196, .14, .006, .5, 0, .045, .5, 1), g), (0, tief(rausch(.08), 600) * huelle(int(.08 * SR), .002, .014), .8 * g)); return mische((0, k(1.0), 1), (.42, k(.85), 1))
    # ---------- Bild 7: zwei Uhr ----------
    @klang("tock_tock", 1, -17, 0.0)
    def _(i): k = lambda f: mische((0, moden(.2, [(f, 1, .022), (f * 2.3, .6, .010), (f * 3.9, .4, .005)], .0002), 1), (0, knack(700, 4200, .004), .8)); return im_helm(mische((0, k(520), 1), (.21, k(500), .9)), 1.0)
    @klang("uhr_zwei", 1, -28, 0.0, ogg=True)
    def _(i): g = lambda: moden(5.0, [(262, .5, 1.6), (523, 1, 1.3), (622, .5, .7), (784, .35, .6), (1046, .5, .5), (1430, .2, .2)], .003); return raum2(tief(mische((0, g(), 1), (1.9, g(), 1)), 1600), 4.0, .5, 1800)
    @klang("aufstehen", 1, -21, 0.0, ogg=True)
    def _(i): # Decke, Hosenboden abklopfen, Rucksacksauger auf den Rücken, Schnalle zu
        return wiese(mische((0, vorhanden("decke_raschelt_0"), .5), (1.2, tief(rausch(.1), 900) * huelle(int(.1 * SR), .001, .02), .9), (1.45, tief(rausch(.1), 900) * huelle(int(.1 * SR), .001, .02), .8), (2.2, daunen(.6, .3), .5), (2.75, tief(rausch(.2), 300) * huelle(int(.2 * SR), .003, .04), 1.6), (3.3, moden(.12, [(1700, 1, .008), (3900, .6, .004)], .0002), .8), (3.36, moden(.12, [(1300, 1, .008), (2900, .6, .004)], .0002), .7)))
