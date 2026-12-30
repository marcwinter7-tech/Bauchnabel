"""Klänge für die Fundgrube (Schicht 6): Münzen, Magnet, Schwarm, Seile, Uhr, Murmel, Tresor. Wird von klaenge.py geladen.
Alles Metall ist auf eine D-Dur-Pentatonik gestimmt: Wenn sechzig Münzen klirren, wird daraus eine Spieluhr und kein Lärm."""
import numpy as np
from bausteine import *
from schichten import koerner, zufall, keks, filz
from nieser import stimme, A_LAUT

P = [1174.7, 1318.5, 1480.0, 1760.0, 1975.5, 2349.3, 2637.0, 2960.0]

def muenze(f, s=0.5, lang=1.0, laut=1.0):
    """Eine Münze: zwei dicht beieinanderliegende Töne schweben, darüber die schiefen Obertöne einer Scheibe."""
    return moden(s, [(f, 1.0, 0.11 * lang), (f * 1.006, 0.7, 0.10 * lang), (f * 2.32, 0.55, 0.06 * lang), (f * 3.87, 0.28, 0.035 * lang), (f * 5.5, 0.12, 0.02 * lang)], 0.0004) * laut

def kling(u=0.0): return muenze(P[int(zufall(0, 8))] * zufall(0.99, 1.01), 0.3, zufall(0.35, 0.9))
def holz(f=420, s=0.18): return moden(s, [(f, 1, 0.03), (f * 2.6, 0.5, 0.015), (f * 4.9, 0.2, 0.008)])

def feder(f, s, tempo=17.0):
    """Stahlfeder: Der Ton zittert erst schnell, dann immer langsamer."""
    n = int(s * SR); u = np.linspace(0, 1, n)
    wackel = np.sin(2 * np.pi * np.cumsum(tempo * (1.6 - u)) / SR)
    return saettigen(ton(f * (1 + 0.22 * wackel * (1 - u))) + 0.4 * ton(f * 2.76 * (1 + 0.16 * wackel * (1 - u))), 1.4) * huelle(n, 0.002, s * 0.45)

def pauke(f, s=0.9):
    n = int(s * SR)
    return saettigen(ton(bogen(n, [(0, f * 1.9), (0.06, f), (1, f * 0.88)])) * huelle(n, 0.002, s * 0.25), 1.8) + tief(rausch(s), 700) * huelle(n, 0.001, 0.02) * 0.9

def anmelden(klang):
    # ---------- Münzen und Haufen ----------
    @klang("muenze", 5, -23, 0.04)
    def _(i):
        return raum(mische((0, muenze(P[i + 1], 0.45, 0.7), 0.9), (0.055 + 0.01 * i, muenze(P[(i + 3) % 8], 0.3, 0.4), 0.35)), 0.5, 0.14, 5200)

    @klang("muenzlawine", 2, -14, 0.04)
    def _(i):
        s = 2.8; n = int(s * SR)
        rutsch = band(rausch(s), 1500, 6200) * bogen(n, [(0, 0), (0.12, 0.8), (0.5, 0.6), (1, 0)]) * 0.16
        grollen = tief(rausch(s), 180) * bogen(n, [(0, 0), (0.1, 1), (0.6, 0.5), (1, 0)]) * 2.2
        return raum(mische((0, koerner(s, 85, kling, lambda u: np.sin(np.pi * min(1, u * 1.15 + 0.08)) ** 1.3), 0.55), (0, rutsch, 1), (0, grollen, 1)), 1.4, 0.22, 4200, 9)

    @klang("muenzlawine_klein", 3, -20, 0.05)
    def _(i):
        s = 0.9
        return raum(mische((0, koerner(s, 60, kling, lambda u: (1 - u) ** 1.2), 0.6), (0, band(rausch(s), 1600, 5200) * huelle(int(s * SR), 0.03, 0.25) * 0.12, 1)), 0.8, 0.18, 4600)

    @klang("haufen_bricht", 4, -17, 0.04)
    def _(i):
        # altes Bonbon knackt, dann springt das Metall heraus
        return raum(mische((0, keks(0, 2.6), 1.0), (0.01, moden(0.3, [(233 + 30 * i, 1, 0.05), (587, 0.5, 0.03)]), 0.9), (0.03, koerner(0.7, 55, kling, lambda u: (1 - u) ** 1.6), 0.6), (0, pauke(92, 0.4), 0.7)), 0.7, 0.18, 4200)

    @klang("schritt_muenzen", 5, -27, 0.06)
    def _(i):
        return mische((0, filz(0, 0.9), 0.9), (0.012, koerner(0.14, 70, lambda u: muenze(P[int(zufall(0, 6))], 0.12, 0.25), lambda u: 1 - u), 0.38))

    @klang("kette_reisst", 2, -13, 0.03)
    def _(i):
        glieder = [(0.03 + 0.05 * k * (1 + 0.1 * k), moden(0.25, [(zufall(900, 1500), 1, 0.03), (zufall(2300, 3400), 0.6, 0.02)]), 0.8 - 0.07 * k) for k in range(9)]
        return raum(mische((0, moden(0.7, [(587, 1, 0.12), (1396, 0.7, 0.08), (2489, 0.4, 0.05)]), 1.2), (0, rausch(0.05) * huelle(int(0.05 * SR), 0.0004, 0.01), 0.8), *glieder), 1.1, 0.24, 4000)

    # ---------- Magnet und Schwarm ----------
    @klang("magnet_summt", 1, -25, 0.0, schleife=True)
    def _(i):
        s = 3.0; n = int(s * SR); t = np.arange(n) / SR
        grund = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(73.333, 1, 0), (74, 0.7, 1), (146.667, 0.55, 2), (220, 0.4, 0.4), (293.333, 0.2, 1.1), (440, 0.1, 0.7)])
        flimmer = np.sin(2 * np.pi * 1174.667 * t) * (0.5 + 0.5 * kreis_welle(s, 22)) * 0.05 + np.sin(2 * np.pi * 1760 * t) * (0.5 + 0.5 * kreis_welle(s, 31)) * 0.03
        return saettigen(grund * (0.8 + 0.2 * kreis_welle(s, 24)) * 0.5, 1.7) + flimmer

    @klang("schwarm_klirrt", 1, -26, 0.0, schleife=True)
    def _(i):
        s = 5.0; y = np.zeros(int(s * SR))
        for k in range(150): # Spieluhr aus hundertfünfzig winzigen Anschlägen, leise und dicht
            kreis_dazu(y, zufall(0, s), muenze(P[int(zufall(0, 8))] * (2 if k % 5 == 0 else 1), 0.4, zufall(0.4, 1.1)), zufall(0.1, 0.6) ** 1.4)
        return y + kreis_rausch(s, lambda f: glocke(f, 5200, 0.6)) * 0.02 * (0.7 + 0.3 * kreis_welle(s, 9))

    @klang("schwarm_pling", 4, -25, 0.0)
    def _(i):
        return muenze(P[0] * [1.0, 1.0, 2.0, 1.5][i], 0.35, [0.6, 0.8, 0.45, 0.6][i])

    @klang("schwarm_wurf", 2, -14, 0.03)
    def _(i):
        s = 1.0; n = int(s * SR)
        wusch = wandernd(rausch(s), bogen(n, [(0, 500), (0.25, 3200), (1, 700)]), 1.3) * bogen(n, [(0, 0), (0.12, 1), (1, 0)])
        return raum(mische((0, wusch, 1.1), (0.04, koerner(0.8, 90, kling, lambda u: (1 - u) ** 1.4), 0.6), (0, ton(bogen(n, [(0, 220), (1, 70)])) * huelle(n, 0.004, 0.15), 0.8)), 0.8, 0.2, 4600)

    # ---------- Inhalte ----------
    @klang("springfeder", 2, -12, 0.02)
    def _(i):
        return raum(mische((0, feder(147 + 18 * i, 1.7), 1.0), (0, holz(300), 0.6), (0.05, koerner(1.0, 40, kling, lambda u: (1 - u)), 0.4)), 1.0, 0.2, 3600)

    @klang("roentgen_auf", 1, -21, 0.0)
    def _(i):
        n = int(0.9 * SR)
        return raum(mische((0, tief(rausch(0.12), 1800) * huelle(int(0.12 * SR), 0.01, 0.04), 1.2), (0.1, ton(bogen(n, [(0, 293.7), (0.5, 587.3), (1, 880)])) * bogen(n, [(0, 0), (0.3, 0.6), (1, 0)]), 0.7), (0.1, ton(bogen(n, [(0, 440), (0.5, 880), (1, 1320)]) * (1 + 0.01 * ton(np.full(n, 9.0)))) * bogen(n, [(0, 0), (0.4, 0.4), (1, 0)]), 0.6)), 1.2, 0.3, 4200)

    @klang("roentgen_ab", 1, -23, 0.0)
    def _(i):
        n = int(0.5 * SR)
        return raum(mische((0, ton(bogen(n, [(0, 880), (1, 293.7)])) * bogen(n, [(0, 0.6), (1, 0)]), 0.7), (0.32, tief(rausch(0.1), 1500) * huelle(int(0.1 * SR), 0.005, 0.03), 1.2)), 0.8, 0.22, 3600)

    # ---------- Haken und Rakete ----------
    @klang("haken_schuss", 2, -17, 0.04)
    def _(i):
        n = int(0.5 * SR)
        return raum(mische((0, holz(520), 0.7), (0, moden(0.2, [(1480, 0.7, 0.03), (3300, 0.3, 0.02)]), 0.6), (0, wandernd(rausch(0.5), bogen(n, [(0, 800), (0.3, 3600), (1, 1400)]), 3) * bogen(n, [(0, 0), (0.1, 1), (1, 0)]), 0.9)), 0.4, 0.12, 4200)

    @klang("haken_trifft", 3, -17, 0.05)
    def _(i):
        return raum(mische((0, moden(0.4, [([880, 988, 784][i], 1, 0.07), ([2090, 2290, 1890][i], 0.6, 0.05)]), 1.0), (0, pauke(110, 0.25), 0.6)), 0.5, 0.15, 4000)

    @klang("haken_zieht", 1, -25, 0.0, schleife=True)
    def _(i):
        s = 1.6; y = np.zeros(int(s * SR))
        for k in range(40): kreis_dazu(y, k * s / 40, moden(0.05, [(1100 if k % 2 else 1240, 1, 0.006), (2700, 0.5, 0.004)]), 0.8 if k % 4 else 1.1)
        return y + kreis_rausch(s, lambda f: glocke(f, 900, 0.5)) * 0.25

    @klang("klatsch_ab", 1, -13, 0.0)
    def _(i):
        return raum(mische((0, band(rausch(0.12), 700, 5200) * huelle(int(0.12 * SR), 0.0005, 0.016), 1.3), (0.012, band(rausch(0.1), 900, 4000) * huelle(int(0.1 * SR), 0.0005, 0.014), 0.8), (0.03, moden(0.8, [(587, 0.5, 0.16), (880, 0.4, 0.14), (1175, 0.3, 0.1)]), 0.6)), 0.7, 0.2, 5000)

    @klang("rakete_schub", 1, -19, 0.0, schleife=True)
    def _(i):
        s = 2.0
        zisch = kreis_rausch(s, lambda f: glocke(f, 3800, 0.7) + 0.5 * glocke(f, 900, 0.6))
        return zisch * (0.85 + 0.15 * kreis_welle(s, 46)) + 0.05 * np.sin(2 * np.pi * 660 * np.arange(int(s * SR)) / SR)

    @klang("rakete_hustet", 2, -18, 0.05)
    def _(i):
        def pfft(d): return band(rausch(d), 900, 5200) * huelle(int(d * SR), 0.006, d * 0.3)
        return raum(mische((0, pfft(0.16), 1.0), (0.24, pfft(0.13), 0.8), (0.27, moden(0.2, [(523 - 60 * i, 0.5, 0.03)]), 0.6)), 0.4, 0.14, 3800)

    # ---------- Großfunde ----------
    @klang("trommel_schlag", 3, -13, 0.03)
    def _(i):
        return raum(mische((0, pauke([98, 87, 110][i]), 1.2), (0, tief(rausch(0.05), 1600) * huelle(int(0.05 * SR), 0.001, 0.012), 0.6)), 1.3, 0.26, 2000, 9)

    @klang("hauruck", 2, -15, 0.05)
    def _(i):
        # "Hau!" aus kleinen Kehlen, dazu knarrt das Seil
        n = int(0.42 * SR); f = bogen(n, [(0, [190, 230][i]), (0.3, [260, 310][i]), (1, [170, 205][i])])
        knarr = koerner(0.5, 45, lambda u: holz(zufall(240, 420), 0.05), lambda u: np.sin(np.pi * u))
        return raum(mische((0, stimme(f, A_LAUT, 0.2) * bogen(n, [(0, 0), (0.1, 1), (0.6, 0.7), (1, 0)]), 0.9), (0.02, knarr, 0.7)), 0.7, 0.2, 3400)

    @klang("grossfund_da", 1, -9, 0.0)
    def _(i):
        akkord = [146.8, 220, 293.7, 370, 440, 587.3, 880]
        n = int(1.0 * SR)
        return raum(mische((0, pauke(73, 1.6), 1.3), (0, koerner(2.0, 60, kling, lambda u: (1 - u) ** 1.2), 0.5), *[(0.05 + 0.09 * k, moden(2.2, [(f, 1, 0.6), (f * 2, 0.4, 0.4), (f * 3.01, 0.15, 0.2)], 0.004), 0.42) for k, f in enumerate(akkord)]), 2.6, 0.32, 4200, 9)

    @klang("uhr_schlaegt", 1, -13, 0.0)
    def _(i):
        return raum(moden(2.6, [(293.7, 1, 0.8), (587.3, 0.7, 0.6), (705, 0.4, 0.4), (881, 0.35, 0.3), (1420, 0.2, 0.15)], 0.002), 2.0, 0.28, 3600, 9)

    @klang("ritter_salut", 1, -14, 0.0)
    def _(i):
        def blech(f): return moden(0.4, [(f, 1, 0.06), (f * 1.52, 0.6, 0.05), (f * 2.9, 0.4, 0.03)])
        quiek = lambda a, b, d: ton(bogen(int(d * SR), [(0, a), (1, b)]) * (1 + 0.03 * ton(np.full(int(d * SR), 38.0)))) * bogen(int(d * SR), [(0, 0), (0.2, 0.5), (1, 0)])
        return raum(mische((0, quiek(700, 1250, 0.35), 0.5), (0.36, blech(392), 1.0), (0.62, blech(523), 0.9), (0.95, quiek(1200, 650, 0.3), 0.4), (1.25, blech(330), 1.1), (1.33, blech(370), 0.6)), 0.9, 0.2, 3600)

    @klang("kreisel_singt", 1, -22, 0.0, schleife=True)
    def _(i):
        s = 3.0; n = int(s * SR); t = np.arange(n) / SR
        return sum(a * np.sin(2 * np.pi * f * t + p) * (0.75 + 0.25 * kreis_welle(s, z, p)) for f, a, p, z in [(293.667, 1, 0, 11), (440, 0.8, 1, 13), (587.333, 0.5, 2, 17), (740, 0.35, 0.5, 19), (1174.667, 0.12, 1.4, 23)]) + kreis_rausch(s, lambda f: glocke(f, 1200, 0.5)) * 0.12

    # ---------- Karte, Trommel, Uhrfeder, Auktion, Maus ----------
    @klang("karte_teil", 2, -20, 0.04)
    def _(i):
        n = int(0.4 * SR)
        return raum(mische((0, koerner(0.35, 90, lambda u: band(rausch(0.02), 1800, 7000) * huelle(int(0.02 * SR), 0.0005, 0.005), lambda u: 1 - u), 0.9), (0.1, muenze(P[3 + i], 0.6, 1.2), 0.6), (0.2, muenze(P[5 + i], 0.6, 1.2), 0.5)), 0.7, 0.2, 4800)

    @klang("graben", 3, -20, 0.06)
    def _(i):
        n = int(0.3 * SR)
        return mische((0, wandernd(rausch(0.3), bogen(n, [(0, 900), (0.5, 2300), (1, 800)]), 1.2) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 1.0), (0.05, koerner(0.25, 60, kling, lambda u: 1 - u), 0.45))

    @klang("trommel_fell", 3, -14, 0.0)
    def _(i):
        return raum(mische((0, pauke([147, 165, 185][i], 0.6), 1.1), (0, holz(700, 0.08), 0.4)), 1.2, 0.26, 2600, 9)

    @klang("trommel_daneben", 1, -20, 0.0)
    def _(i):
        n = int(0.9 * SR)
        return raum(mische((0, wandernd(rausch(0.9), bogen(n, [(0, 1600), (1, 260)]), 2.5) * bogen(n, [(0, 0), (0.05, 1), (0.5, 0.4), (1, 0)]), 1.0), (0.1, ton(bogen(n, [(0, 233), (1, 110)]) * (1 + 0.03 * ton(np.full(n, 11.0)))) * bogen(n, [(0, 0), (0.1, 0.5), (1, 0)]), 0.6)), 0.7, 0.18, 2600)

    @klang("uhrfeder_los", 1, -10, 0.0)
    def _(i):
        # Rrrrrring: Ratsche läuft los, Glocke antwortet, Münzen regnen
        r = [(0.9 * (1 - (1 - k / 46.0) ** 1.5), moden(0.05, [(1500 + 14 * k, 1, 0.006), (3100, 0.5, 0.004)]), 0.7) for k in range(46)]
        g = [(0.05 * k, moden(0.5, [(1175, 1, 0.12), (1187, 0.7, 0.1), (2790, 0.5, 0.06)]), 0.35 * (1 - k / 26.0)) for k in range(24)]
        return raum(mische(*r, *[(0.35 + a, b, c) for a, b, c in g], (0.4, koerner(1.6, 70, kling, lambda u: (1 - u)), 0.5), (0.35, pauke(110, 0.8), 0.9)), 1.4, 0.24, 4600, 9)

    @klang("feder_tickt", 2, -29, 0.03)
    def _(i):
        return moden(0.08, [([1900, 1620][i], 1, 0.006), (4100, 0.4, 0.004), (620, 0.5, 0.01)])

    @klang("gebot", 3, -21, 0.03)
    def _(i):
        return raum(mische((0, band(rausch(0.06), 1500, 6000) * huelle(int(0.06 * SR), 0.002, 0.015), 0.8), (0.03, muenze(P[i * 2], 0.4, 0.8), 0.7)), 0.4, 0.12, 4800)

    @klang("auktion_hammer", 1, -12, 0.0)
    def _(i):
        return raum(mische(*[(0.34 * k, mische((0, holz(360, 0.3), 1.0), (0, pauke(130, 0.25), 0.6)), [0.7, 0.8, 1.2][k]) for k in range(3)]), 1.2, 0.26, 3000, 9)

    @klang("geldregen", 1, -13, 0.0)
    def _(i):
        # Einarmiger Bandit ganz ohne Maschine: fünf Glocken hinauf, dann prasselt es auf Helme
        return raum(mische(*[(0.09 * k, muenze(P[[0, 2, 3, 5, 7][k]], 0.8, 1.6), 0.7) for k in range(5)], (0.4, koerner(2.4, 75, kling, lambda u: np.sin(np.pi * min(1, u + 0.1)) ** 1.2), 0.55), (0.5, koerner(2.0, 14, lambda u: holz(zufall(700, 1100), 0.08), lambda u: 1 - u), 0.6)), 1.2, 0.22, 5000)

    @klang("maus_schnurrt", 1, -21, 0.0, schleife=True)
    def _(i):
        s = 1.5; y = np.zeros(int(s * SR))
        for k in range(54): kreis_dazu(y, k * s / 54, moden(0.04, [(820 if k % 2 else 910, 1, 0.006), (2300, 0.4, 0.004)]), 0.9)
        return y + kreis_rausch(s, lambda f: glocke(f, 500, 0.5)) * 0.25

    @klang("maus_quiekt", 2, -17, 0.05)
    def _(i):
        def q(a, b, d): return ton(bogen(int(d * SR), [(0, a), (0.4, b), (1, a * 0.9)])) * bogen(int(d * SR), [(0, 0), (0.15, 1), (1, 0)])
        return raum(mische((0, q(1500, 2300, 0.12), 0.8), (0.16, q(1700, 2700 + 200 * i, 0.16), 1.0)), 0.4, 0.14, 5200)

    @klang("matroschka", 1, -17, 0.0)
    def _(i):
        return raum(mische((0, koerner(0.4, 40, lambda u: holz(zufall(500, 700), 0.04), lambda u: 1), 0.6), (0.42, holz(620, 0.3), 1.0), (0.5, moden(0.9, [(P[1] / 2, 1, 0.2), (P[3] / 2, 0.7, 0.18)]), 0.6)), 0.7, 0.2, 4000)

    @klang("muenze_kreiselt", 1, -17, 0.0)
    def _(i):
        # Eine Münze dreht sich auf der Kante, immer schneller, immer flacher, bis sie liegt
        t, teile = 0.0, []
        for k in range(70):
            u = k / 70.0; teile.append((t, muenze(P[2] * (1 + 0.002 * (k % 2)), 0.25, 0.5 * (1 - 0.6 * u)), 0.8 * (1 - 0.75 * u) + 0.1)); t += 0.11 * (1 - u) ** 1.3 + 0.012
        return raum(mische(*teile), 0.8, 0.2, 5000)

    # ---------- Die Riesenmurmel ----------
    @klang("murmel_rollt", 1, -17, 0.0, schleife=True)
    def _(i):
        s = 4.0; n = int(s * SR); t = np.arange(n) / SR
        glas = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(73.5, 1, 0), (110.25, 0.5, 1), (147, 0.3, 2)]) * (0.8 + 0.2 * kreis_welle(s, 3))
        y = glas * 0.5 + kreis_rausch(s, lambda f: glocke(f, 130, 0.8)) * 0.9
        for k in range(60): kreis_dazu(y, zufall(0, s), kling(), zufall(0.03, 0.16))
        return y

    @klang("murmel_schaukelt", 1, -17, 0.03)
    def _(i):
        return raum(mische((0, pauke(65, 1.0), 1.2), (0.03, koerner(0.6, 40, kling, lambda u: 1 - u), 0.35)), 1.2, 0.24, 2400, 9)

    @klang("murmel_passt", 1, -10, 0.0)
    def _(i):
        return raum(mische((0, pauke(55, 1.8), 1.4), (0, moden(3.0, [(220, 1, 0.9), (441, 0.7, 0.8), (663, 0.4, 0.6), (1108, 0.25, 0.4), (1870, 0.12, 0.25)], 0.003), 0.8)), 2.6, 0.32, 3200, 9)

    @klang("schloss_klick", 3, -10, 0.0)
    def _(i):
        f = [392, 294, 196][i]
        return raum(mische((0, moden(0.9, [(f, 1, 0.12), (f * 2.4, 0.6, 0.07), (f * 5.2, 0.3, 0.03)]), 1.2), (0.004, pauke(f / 4, 0.7), 1.2), (0, rausch(0.02) * huelle(int(0.02 * SR), 0.0003, 0.004), 0.8)), 1.8, 0.3, 3400, 9)

    @klang("riegel_faehrt", 3, -17, 0.05)
    def _(i):
        n = int(0.5 * SR)
        return raum(mische((0, wandernd(rausch(0.5), bogen(n, [(0, 400), (1, 900)]), 2) * bogen(n, [(0, 0), (0.1, 1), (0.9, 0.8), (1, 0)]), 1.0), (0.44, moden(0.5, [([147, 165, 131][i], 1, 0.09), (560, 0.5, 0.05)]), 1.2)), 1.2, 0.24, 2600, 9)

    @klang("hauptgewinn", 1, -8, 0.0)
    def _(i):
        # Die größte Hauptgewinn-Melodie des Spiels: Fanfare aus Münzglocken und Pauken, darunter rutscht alles Kleingeld der Welt
        d = 0.16; lied = [(0, 5), (1, 5), (2, 5), (3, 7), (5, 5), (6, 7), (8, 9), (12, 7), (13, 9), (14, 10), (16, 12), (20, 14)]
        stufen = [0, 2, 4, 7, 9]
        def f(k): return 293.7 * 2 ** ((stufen[k % 5] + 12 * (k // 5)) / 12.0)
        toene = []
        for wo, k in lied:
            for m, a in [(1, 0.6), (2, 0.35), (0.5, 0.35)]: toene.append((wo * d, moden(1.4, [(f(k - 5) * m, 1, 0.4), (f(k - 5) * m * 2, 0.5, 0.25), (f(k - 5) * m * 3.01, 0.2, 0.12)], 0.003), 0.5 * a))
        schlaege = [(wo * d, pauke(73.4 if wo % 8 == 0 else 110, 1.0), 0.9) for wo in (0, 3, 5, 8, 12, 16, 20)]
        return raum(mische(*toene, *schlaege, (0.3, koerner(5.2, 95, kling, lambda u: np.sin(np.pi * min(1, u * 0.9 + 0.1)) ** 0.8), 0.5)), 2.6, 0.3, 5200, 9)
