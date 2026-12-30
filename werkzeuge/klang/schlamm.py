"""Klänge für den Schlammsee (Schicht 4): Blubbern, Bäche, Schaum, Ente, Stöpsel. Wird von klaenge.py geladen.
Blasen sind gestimmt (C-Dur-Pentatonik, tief), damit der See unter der Musik mitsingt."""
import numpy as np
import bausteine as B
from bausteine import *
from schichten import koerner, zufall
from nieser import stimme, A_LAUT

NOTEN = [98.0, 130.8, 146.8, 110.0, 164.8, 87.3, 196.0]

def blase(f, s=0.16, zaeh=1.0):
    """Eine platzende Blase: Ton rutscht nach oben, je zäher, desto langsamer."""
    n = int(s * SR); u = np.linspace(0, 1, n)
    y = ton(f * (0.75 + 0.9 * u ** (1.6 * zaeh))) * np.sin(np.pi * u ** 0.55) ** 2 * np.exp(-2.2 * u)
    return y + tief(rausch(s), 420) * huelle(n, 0.002, 0.018) * 0.9

def matsch(s, dunkel=500):
    n = int(s * SR)
    return wandernd(rausch(s), bogen(n, [(0, dunkel * 1.8), (0.3, dunkel), (1, dunkel * 0.5)]), 1.6) * bogen(n, [(0, 0), (0.1, 1), (0.5, 0.45), (1, 0)])

def schaumperlen(s, dichte, laut=1.0):
    y = np.zeros(int(s * SR))
    for _ in range(int(dichte * s)):
        f = zufall(2200, 7800); k = zufall(0.004, 0.014)
        kreis_dazu(y, zufall(0, s), moden(k * 4, [(f, 1, k)]), laut * zufall(0.1, 1) ** 2)
    return y

def quietsch(noten, s, laut=1.0):
    """Gummi: Ton mit Obertönen, der sich verbiegt, dazu etwas Luft."""
    n = int(s * SR); f = bogen(n, noten) * (1 + 0.02 * ton(np.full(n, 23.0)))
    y = ton(f) + 0.6 * ton(f * 2.01) + 0.35 * ton(f * 3.02) + 0.2 * ton(f * 4.1)
    return (saettigen(y, 1.4) * 0.7 + wandernd(rausch(s), f * 2, 6) * 0.35) * bogen(n, [(0, 0), (0.06, 1), (0.7, 0.8), (1, 0)]) * laut

def anmelden(klang):
    @klang("schlamm_blase", 7, -25, 0.03)
    def _(i):
        f = NOTEN[i]
        return raum(mische((0, blase(f, zufall(0.16, 0.26), zufall(0.8, 1.5)), 1), (zufall(0.09, 0.15), blase(f * 1.5, 0.09), 0.35 * (i % 2))), 0.5, 0.16, 1700)

    @klang("schlamm_schritt", 5, -28, 0.07)
    def _(i):
        return raum(mische((0, matsch(0.2, zufall(380, 620)), 1), (0.10, blase(NOTEN[i] * 1.5, 0.10), 0.5), (0.13, matsch(0.13, 1100), 0.35)), 0.3, 0.08, 1900)

    @klang("schlamm_eintauchen", 1, -14, 0.0)
    def _(i):
        n = int(0.6 * SR)
        plump = ton(bogen(n, [(0, 150), (0.12, 62), (1, 44)])) * huelle(n, 0.003, 0.16) * 1.5
        return raum(mische((0, plump, 1), (0, matsch(0.55, 420), 1.4), *[(0.28 + k * zufall(0.09, 0.15), blase(NOTEN[k % 5] * 1.5, 0.15), 0.8 - 0.1 * k) for k in range(6)]), 0.9, 0.22, 1500)

    @klang("schlamm_bach", 1, -26, 0.0, schleife=True)
    def _(i):
        s = 5.0
        y = kreis_rausch(s, lambda f: glocke(f, 330, 0.9) + 0.25 * glocke(f, 950, 0.7)) * (0.55 + 0.25 * kreis_welle(s, 7) + 0.2 * kreis_welle(s, 17, 1.1)) * 0.32
        for k in range(46):
            kreis_dazu(y, zufall(0, s), blase(NOTEN[k % 7] * zufall(1.9, 4.2), zufall(0.05, 0.11)), zufall(0.15, 0.65))
        return y

    @klang("insel_sackt", 3, -18, 0.04)
    def _(i):
        s = 1.7; n = int(s * SR)
        schlurp = wandernd(rausch(s), bogen(n, [(0, 1500), (0.35, 620), (0.7, 260), (1, 170)]), 2.6) * bogen(n, [(0, 0), (0.08, 1), (0.6, 0.55), (1, 0)]) * 1.6
        seufz = resonanz(tief(rausch(s), 900), 330 - 30 * i, 5) * bogen(n, [(0, 0), (0.45, 0), (0.62, 0.8), (1, 0)])
        gurgel = 0.65 + 0.35 * ton(bogen(n, [(0, 19), (1, 7)]))
        return raum(mische((0, schlurp * gurgel, 1), (0, seufz, 0.8), (0, ton(bogen(n, [(0, 98), (1, 49)])) * bogen(n, [(0, 0), (0.1, 0.7), (1, 0)]), 0.6), (1.25, blase(130.8, 0.24), 1.0), (1.5, blase(98, 0.24), 0.7)), 1.0, 0.22, 1700)

    @klang("spiegel_sinkt", 2, -23, 0.03)
    def _(i):
        return raum(mische(*[(k * 0.17 + zufall(0, 0.04), blase([196, 164.8, 130.8, 110, 98][k] * (1 + i * 0.12), 0.24, 1.3), 1 - 0.1 * k) for k in range(5)]), 1.4, 0.35, 1500, 9)

    @klang("schaum_lauf", 1, -23, 0.0, schleife=True)
    def _(i):
        s = 3.0
        sp = kreis_rausch(s, lambda f: glocke(f, 1700, 1.0) + 0.5 * glocke(f, 4800, 0.8)) * (0.7 + 0.2 * kreis_welle(s, 39) + 0.1 * kreis_welle(s, 67))
        blub = kreis_rausch(s, lambda f: glocke(f, 260, 0.6)) * (0.5 + 0.5 * kreis_welle(s, 33)) * 0.9
        return sp * 0.55 + blub * 0.5 + schaumperlen(s, 150, 1.3)

    @klang("schaum_frisst", 1, -31, 0.0, schleife=True)
    def _(i):
        s = 4.0
        return schaumperlen(s, 260, 1.0) + kreis_rausch(s, lambda f: glocke(f, 6500, 0.6)) * 0.03

    @klang("flutwelle", 1, -14, 0.0)
    def _(i):
        s = 2.0; n = int(s * SR)
        rollt = wandernd(rausch(s), bogen(n, [(0, 700), (0.2, 2600), (1, 600)]), 0.9) * bogen(n, [(0, 0), (0.12, 1), (0.6, 0.5), (1, 0)])
        return raum(mische((0, rollt, 1.2), (0, ton(bogen(n, [(0, 120), (0.3, 65), (1, 45)])) * bogen(n, [(0, 0), (0.05, 1), (1, 0)]), 0.9), (0, schaumperlen(s, 300) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.7)), 1.2, 0.25, 2800)

    @klang("ente_quietscht", 3, -15, 0.02)
    def _(i):
        t = [262, 294, 233][i]
        return raum(mische((0, quietsch([(0, t * 0.8), (0.25, t * 1.5), (1, t * 1.35)], 0.34), 1), (0.42, quietsch([(0, t * 1.3), (0.4, t * 0.9), (1, t * 0.62)], 0.62), 0.9)), 1.6, 0.34, 2600, 9)

    @klang("stoepsel_ruck", 3, -16, 0.03)
    def _(i):
        s = 1.1; f = [110, 123.5, 146.8][i]; n = int(s * SR)
        knarz = quietsch([(0, f), (0.5, f * 1.4), (1, f * 1.25)], s) * (0.6 + 0.4 * ton(bogen(n, [(0, 14), (1, 34)])))
        return raum(mische((0, knarz, 0.9), (0.0, moden(0.5, [(1318, 0.4, 0.05), (1976, 0.3, 0.04), (2637, 0.2, 0.03)]), 0.5), (0.12, moden(0.4, [(1568, 0.4, 0.04), (2349, 0.2, 0.03)]), 0.35), (0, tief(rausch(s), 100) * 4 * bogen(n, [(0, 0), (0.4, 1), (1, 0)]), 0.5)), 1.0, 0.24, 2200)

    @klang("stoepsel_plopp", 1, -8, 0.0)
    def _(i):
        n = int(0.5 * SR)
        return mische((0, ton(bogen(n, [(0, 90), (0.03, 420), (0.09, 160), (1, 55)])) * huelle(n, 0.0006, 0.06), 1.4), (0, rausch(0.04) * huelle(int(0.04 * SR), 0.0002, 0.006), 0.8), (0.004, ton(np.linspace(75, 40, n)) * huelle(n, 0.001, 0.12), 0.9))

    @klang("strudel", 1, -13, 0.0)
    def _(i):
        s = 5.0; n = int(s * SR)
        dreh = 0.5 + 0.5 * ton(bogen(n, [(0, 0.8), (0.6, 3.2), (1, 9)]))
        sog = wandernd(rausch(s), 260 + 900 * dreh * bogen(n, [(0, 0.2), (1, 1)]), 1.8) * bogen(n, [(0, 0), (0.15, 0.6), (0.85, 1), (1, 0.15)])
        schlund = ton(bogen(n, [(0, 49), (0.8, 98), (1, 196)])) * dreh * bogen(n, [(0, 0), (0.3, 0.5), (0.95, 0.9), (1, 0)])
        return raum(mische((0, sog, 1.4), (0, schlund, 0.6), *[(1.6 + k * 0.42, blase(NOTEN[k % 7] * 1.3, 0.25), 0.6 + 0.06 * k) for k in range(8)]), 1.4, 0.25, 2000)

    @klang("abfluss_ruelps", 1, -11, 0.0)
    def _(i):
        s = 2.4; n = int(s * SR)
        f = bogen(n, [(0, 82), (0.2, 98), (0.6, 73), (1, 49)]) * (1 + 0.06 * tief(rausch(s), 14) * 6)
        st = stimme(f, A_LAUT, 0.9); st /= np.max(np.abs(st))
        rattern = 0.45 + 0.55 * np.maximum(0, ton(bogen(n, [(0, 21), (0.6, 15), (1, 8)])))
        gluck = [(k * 0.24, blase([98, 110, 130.8][k], 0.24, 1.2), 1.1) for k in range(3)]
        return raum(mische(*gluck, (0.95, st * rattern * bogen(n, [(0, 0), (0.05, 1), (0.7, 0.8), (1, 0)]), 1.6), (0.95, tief(rausch(s), 110) * 5 * bogen(n, [(0, 0), (0.1, 1), (1, 0)]), 0.8)), 2.6, 0.42, 1500, 9)

    # ---------- Tauchpumpe ----------
    @klang("pumpe_wurf", 1, -12, 0.03)
    def _(i):
        n = int(0.5 * SR)
        glocke_ = moden(0.9, [(392, 0.5, 0.22), (1046, 0.25, 0.12), (1865, 0.12, 0.06)])
        return raum(mische((0, matsch(0.5, 520), 1.5), (0, ton(bogen(n, [(0, 170), (0.12, 70), (1, 46)])) * huelle(n, 0.002, 0.14), 1.4), (0.02, glocke_, 0.45), *[(0.24 + 0.1 * k, blase(NOTEN[k] * 2, 0.12), 0.7 - 0.12 * k) for k in range(5)]), 0.9, 0.22, 1900)

    @klang("pumpe_lauf", 1, -21, 0.0, schleife=True)
    def _(i):
        s = 3.2; y = np.zeros(int(s * SR))          # vier Schlucke, jeder "ba-dumm, gluck"
        for k in range(4):
            t = k * 0.8
            n = int(0.3 * SR)
            kreis_dazu(y, t, ton(bogen(n, [(0, 92), (0.2, 58), (1, 46)])) * huelle(n, 0.006, 0.07), 1.0)
            kreis_dazu(y, t + 0.19, ton(bogen(n, [(0, 116), (0.2, 74), (1, 55)])) * huelle(n, 0.006, 0.055), 0.7)
            kreis_dazu(y, t + 0.33, blase([196, 220, 196, 261.6][k], 0.17, 0.8), 0.75)
            kreis_dazu(y, t + 0.05, matsch(0.34, 700), 0.35)
        return y + kreis_rausch(s, lambda f: glocke(f, 420, 0.8)) * (0.5 + 0.5 * kreis_welle(s, 4)) * 0.05

    @klang("pumpe_hustet", 3, -17, 0.05)
    def _(i):
        huster = lambda f, s: resonanz(tief(rausch(s), 2200), f, 3) * bogen(int(s * SR), [(0, 0), (0.05, 1), (0.4, 0.5), (1, 0)])
        return raum(mische((0, huster(520 - 40 * i, 0.16), 1.2), (0.2, huster(430, 0.2), 1.0), (0.42, huster(610 + 50 * i, 0.12), 0.7), (0.0, moden(0.4, [(392, 0.3, 0.05), (1046, 0.2, 0.03)]), 0.5)), 0.4, 0.12, 2600)

    # ---------- Schrubbi: gepfiffen, nicht elektronisch ----------
    def pfiff(noten, s, luft=0.10):
        n = int(s * SR)
        f = bogen(n, noten) * (1 + 0.012 * ton(np.full(n, 6.5)) * np.linspace(0, 1, n))
        y = ton(f) + 0.06 * ton(f * 2)
        hauch = wandernd(rausch(s), f, 9) * luft * 6
        blech = resonanz(y + hauch, 1240, 4) * 0.25          # es klingt aus einer Dose
        return (y * 0.8 + hauch + blech) * bogen(n, [(0, 0), (0.12, 1), (0.75, 0.85), (1, 0)])

    P = [1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0]
    REDEN = [[(0, 2, 3), (.2, 4, 3), (.42, 2, 2)], [(0, 3, 3), (.13, 3, 3), (.26, 1, 4)], [(0, 4, 1), (.3, 2, 2)], [(0, 1, 2), (.16, 2, 3), (.32, 3, 5)],
             [(0, 5, 3), (.18, 3, 4), (.36, 0, 0)], [(0, 2, 2), (.12, 2, 2), (.24, 4, 4), (.42, 3, 1)], [(0, 0, 4)], [(0, 3, 1), (.2, 3, 1), (.4, 1, 5)]]

    @klang("schrubbi_piep", 8, -20, 0.02)
    def _(i):
        return raum(mische(*[(t, pfiff([(0, P[a]), (0.3, P[a] * 1.03), (1, P[b])], zufall(0.13, 0.2) if len(REDEN[i]) > 1 else 0.42), zufall(0.75, 1)) for t, a, b in REDEN[i]]), 0.7, 0.2, 4200)

    @klang("schrubbi_freut", 3, -18, 0.02)
    def _(i):
        l = [[0, 2, 3, 5], [2, 3, 4, 5, 5], [3, 1, 3, 5]][i]
        return raum(mische(*[(k * 0.095, pfiff([(0, P[a] * 0.94), (0.4, P[a]), (1, P[a] * 1.04)], 0.13 if k < len(l) - 1 else 0.36), 0.9) for k, a in enumerate(l)], (len(l) * 0.095, moden(0.6, [(2093, 0.3, 0.14), (3136, 0.2, 0.09)]), 0.4)), 0.8, 0.22, 5200)

    @klang("schrubbi_hilfe", 2, -17, 0.02)
    def _(i):
        klapper = [(0.5 + 0.11 * k, moden(0.12, [(zufall(700, 900), 0.6, 0.02), (zufall(1700, 2100), 0.4, 0.012)]), 0.6) for k in range(7)]
        return raum(mische((0, moden(0.5, [(330, 0.8, 0.08), (870, 0.5, 0.05), (1940, 0.3, 0.03)]), 1.1), (0.16, pfiff([(0, P[5]), (0.2, P[5] * 1.05), (1, P[0] * 0.8)], 0.55), 1.0), (0.85, pfiff([(0, P[2]), (0.5, P[4]), (1, P[2])], 0.24), 0.8), *klapper), 0.7, 0.18, 4200)

    @klang("schrubbi_start", 1, -14, 0.0)
    def _(i):
        return raum(mische(*[(k * 0.42, pfiff([(0, P[1]), (1, P[1])], 0.2), 0.9) for k in range(2)], (0.84, pfiff([(0, P[4] * 0.9), (0.15, P[5]), (1, P[5] * 1.02)], 0.6), 1.2)), 0.9, 0.24, 4800)

    @klang("buersten", 1, -28, 0.0, schleife=True)
    def _(i):
        s = 2.0; y = np.zeros(int(s * SR))
        for k in range(12):
            d = 0.15
            n = int(d * SR)
            strich = wandernd(rausch(d), bogen(n, [(0, 1700 if k % 3 else 2500), (1, 3400 if k % 3 else 1500)]), 1.3) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])
            kreis_dazu(y, k * s / 12, strich, [1.0, 0.65, 0.8][k % 3])
        return y

    # ---------- Boot und Saugmobil ----------
    def blech(f, s, laut=1.0):
        return moden(s, [(f, 0.9, 0.16), (f * 1.52, 0.5, 0.11), (f * 2.31, 0.35, 0.07), (f * 3.63, 0.2, 0.04)]) * laut

    @klang("boot_paddel", 3, -21, 0.05)
    def _(i):
        return raum(mische((0, matsch(0.34, 560 + 70 * i), 1.3), (0.02, blech([392, 440, 349][i], 0.25), 0.18), (0.22, blase(NOTEN[i] * 2, 0.12), 0.5), (0.3, matsch(0.2, 1500), 0.3)), 0.4, 0.12, 2200)

    @klang("boot_schub", 1, -14, 0.03)
    def _(i):
        n = int(0.9 * SR)
        return raum(mische((0, wandernd(rausch(0.9), bogen(n, [(0, 500), (0.25, 2200), (1, 500)]), 1.1) * bogen(n, [(0, 0), (0.1, 1), (1, 0)]), 1.3), (0, matsch(0.6, 700), 1.0), (0.03, blech(523, 0.6), 0.25)), 0.8, 0.2, 2600)

    @klang("boot_rammt", 3, -12, 0.05)
    def _(i):
        n = int(0.7 * SR); f = [294, 262, 330][i]
        return raum(mische((0, blech(f, 1.0), 0.8), (0.004, blech(f * 1.06, 0.8), 0.4), (0, ton(bogen(n, [(0, 130), (0.1, 62), (1, 42)])) * huelle(n, 0.002, 0.13), 1.6), (0.01, matsch(0.5, 480), 1.4), (0.2, blase(NOTEN[i], 0.2), 0.6)), 0.9, 0.22, 2600)

    @klang("mobil_motor", 1, -22, 0.0, schleife=True)
    def _(i):
        s = 3.0; n = int(s * SR); t = np.arange(n) / SR          # tuckert wie ein gemütlicher Traktor, 14 Schläge je Sekunde
        grund = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(56, 1, 0), (84, 0.6, 1), (112, 0.45, 2), (168, 0.25, 0.4), (224, 0.12, 1.7)])
        tuck = 0.55 + 0.45 * np.maximum(0, np.sin(2 * np.pi * 14 * t)) ** 2 + 0.12 * kreis_welle(s, 7)
        luft = kreis_rausch(s, lambda f: glocke(f, 620, 0.8) + 0.3 * glocke(f, 2100, 0.7)) * 0.16
        return saettigen(grund * tuck * 0.55, 1.3) + luft * (0.7 + 0.3 * kreis_welle(s, 42))

    @klang("mobil_hupe", 1, -14, 0.0)
    def _(i):
        q = lambda s: quietsch([(0, 233), (0.15, 311), (0.8, 300), (1, 220)], s) * (0.75 + 0.25 * ton(np.full(int(s * SR), 31.0)))
        return raum(mische((0, q(0.18), 1), (0.24, q(0.42), 1.1)), 1.1, 0.26, 2800)

    @klang("reifen_auf", 1, -17, 0.03)
    def _(i):
        s = 0.75; n = int(s * SR)
        return raum(mische((0, wandernd(rausch(s), bogen(n, [(0, 900), (1, 3800)]), 2) * bogen(n, [(0, 0), (0.1, 1), (0.9, 0.9), (1, 0)]), 0.8), (0, quietsch([(0, 180), (1, 520)], s), 0.35), (0.72, moden(0.25, [(520, 1, 0.05), (1040, 0.4, 0.03)]), 0.9)), 0.6, 0.16, 3600)

    @klang("reifen_ab", 1, -19, 0.03)
    def _(i):
        s = 0.9; n = int(s * SR)
        flattern = 0.5 + 0.5 * ton(bogen(n, [(0, 46), (1, 16)]))
        return raum(mische((0, quietsch([(0, 420), (0.5, 300), (1, 130)], s) * flattern, 0.8), (0, wandernd(rausch(s), bogen(n, [(0, 3600), (1, 700)]), 1.6) * bogen(n, [(0, 0), (0.05, 1), (1, 0)]), 0.7)), 0.6, 0.16, 3200)

