"""Klänge rund um den Kitzelrausch: Feder, Kichern, Lachen, Schnaufen. Und die Angel. Wird von klaenge.py geladen.
Der Lachtakt steht auch in src/welt/kitzelrausch.gd: fünf "Ha" im Abstand von 0,36 s, alle 2,7 s Luft holen."""
import numpy as np
import bausteine as B
from bausteine import *
from schichten import zufall
from nieser import stimme, luftholen, A_LAUT, I_LAUT

E_LAUT = [(430, 5, 1.0), (1650, 8, 0.6), (2350, 9, 0.35)]

def ha(f0, s, form=A_LAUT, hauch=0.5):
    """Ein Lacher aus tiefer Brust: Hauch, Stimmstoß, Abfall."""
    n = int(s * SR)
    f = f0 * bogen(n, [(0, 1.12), (0.25, 1.06), (1, 0.86)])
    st = stimme(f, form, 0.35); st = st / np.max(np.abs(st))
    h = resonanz(rausch(s), form[1][0], 3) + 0.35 * resonanz(rausch(s), form[2][0], 3); h = h / np.max(np.abs(h))
    return st * bogen(n, [(0, 0), (0.12, 0.5), (0.24, 1), (0.6, 0.6), (1, 0)]) + h * hauch * bogen(n, [(0, 0), (0.08, 1), (0.35, 0.25), (1, 0)])

def anmelden(klang):
    @klang("feder", 4, -27, 0.05)
    def _(i):
        s = 0.5; n = int(s * SR); hin = [(0, 1500), (0.5, 4200), (1, 2100)] if i % 2 else [(0, 3800), (0.5, 1700), (1, 4400)]
        fein = wandernd(rausch(s), bogen(n, hin), 1.5) * (0.7 + 0.3 * tief(rausch(s), 60) * 5)
        return fein * bogen(n, [(0, 0), (0.3, 1), (0.6, 0.7), (1, 0)])

    @klang("bruno_kichert", 4, -16, 0.03)
    def _(i):
        # geschlossener Mund: nur Nase und Brust, unterdrückte kleine Stöße
        nase = [(270, 5, 1.0), (620, 7, 0.45), (1100, 9, 0.15)]
        l = [[131, 131, 147, 131], [147, 131, 131, 110, 131], [110, 131, 147], [131, 165, 147, 131, 131, 110]][i]
        return raum2(mische(*[(k * 0.17, ha(f, 0.16, nase, 0.35), 1.0 - 0.08 * k) for k, f in enumerate(l)], (len(l) * 0.17 + 0.05, tief(hoch(rausch(0.4), 500), 2200) * bogen(int(0.4 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.35)), 1.2, 0.21, 3800)

    @klang("bruno_lacht", 1, -11, 0.0, bus="Hand") # trocken: der Hall des Nabels machte aus dem Lachen einen Klangbrei
    def _(i):
        t = []; laut = [1.0, 0.72, 0.62, 0.55, 0.62, 0.5, 0.42] # die erste Salve ist die lauteste, danach muss man die eigenen Plopps wieder hören
        for z in range(7):
            grund = [98, 110, 131, 123, 147, 131, 110][z]
            for k in range(5):
                t.append((z * 2.7 + k * 0.36, ha(grund * [1.0, 1.12, 1.06, 0.94, 0.84][k], 0.33, A_LAUT if z % 3 else E_LAUT if z == 0 else A_LAUT), (1.0 - 0.06 * k) * laut[z]))
            if z < 6:
                x = luftholen(0.72, bogen(int(0.72 * SR), [(0, 150), (1, 262)]), [(0, 0), (0.3, 0.7), (0.9, 1), (1, 0)], 0.5)
                t.append((z * 2.7 + 1.9, x / np.max(np.abs(x)), 0.42 * laut[z]))
        bauch = np.zeros(int(19.6 * SR))
        for z in range(7):
            for k in range(5):
                m = int(0.3 * SR); a = int((z * 2.7 + k * 0.36) * SR)
                bauch[a:a + m] += ton(bogen(m, [(0, 74), (0.3, 46), (1, 38)])) * huelle(m, 0.004, 0.09) * laut[z]
        return raum2(mische(*t, (0, bauch, 0.6)), 1.6, 0.12, 3800)

    @klang("bruno_erschoepft", 1, -15, 0.0)
    def _(i):
        t = []
        for k in range(4):
            s = 1.15; n = int(s * SR)
            aus = resonanz(rausch(s), 560, 3) + resonanz(rausch(s), 930, 4) * 0.6
            aus = aus / np.max(np.abs(aus)) * bogen(n, [(0, 0), (0.2, 1), (1, 0)])
            st = stimme(bogen(n, [(0, 104), (1, 70)]), A_LAUT, 0.7); st = st / np.max(np.abs(st)) * bogen(n, [(0, 0), (0.15, 0.6), (0.6, 0.2), (1, 0)])
            ein = tief(hoch(rausch(0.8), 300), 1500) * bogen(int(0.8 * SR), [(0, 0), (0.7, 1), (1, 0)])
            t += [(k * 2.2, ein, 0.5), (k * 2.2 + 0.85, aus, 0.8 - 0.12 * k), (k * 2.2 + 0.85, st, 0.5 - 0.1 * k)]
        return raum2(mische(*t), 2.2, 0.21, 3800)

    @klang("angel_wurf", 1, -17, 0.03)
    def _(i):
        n = int(0.4 * SR)
        klick = [(0.3 + 0.022 * k + 0.0009 * k * k, moden(0.03, [(1900, 1, 0.004), (3400, 0.5, 0.003)]), 0.35 * (1 - k / 26)) for k in range(24)]
        return raum2(mische((0, wandernd(rausch(0.4), bogen(n, [(0, 600), (0.6, 2600), (1, 1200)]), 2) * bogen(n, [(0, 0), (0.6, 1), (1, 0)]), 1), *klick), 0.4, 0.08, 6400)

    @klang("angel_biss", 1, -13, 0.0)
    def _(i):
        return raum2(mische((0, moden(0.9, [(1568, 1, 0.25), (3136, 0.4, 0.13), (4710, 0.2, 0.07)]), 0.8), (0.11, moden(0.9, [(2093, 1, 0.3), (4186, 0.4, 0.14)]), 0.9), (0, ton(np.linspace(260, 90, 4000)) * huelle(4000, 0.001, 0.04), 0.8)), 0.8, 0.15, 6500)

    @klang("angel_schnur", 1, -25, 0.0, schleife=True)
    def _(i):
        s = 2.0; t = np.arange(int(s * SR)) / SR
        return sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(440, 1, 0), (880, 0.5, 1), (1320, 0.3, 2), (1762, 0.15, 0.4)]) * (0.6 + 0.4 * kreis_welle(s, 23)) * 0.5 + kreis_rausch(s, lambda f: glocke(f, 2600, 0.6)) * 0.12

    @klang("angel_fang", 1, -14, 0.0)
    def _(i):
        n = int(0.5 * SR)
        return raum2(mische((0, tief(rausch(0.5), 900) * bogen(n, [(0, 0), (0.1, 1), (1, 0)]) * 2, 1), *[(0.1 + k * 0.09, moden(0.6, [(f, 1, 0.18), (f * 2, 0.4, 0.1)]), 0.6) for k, f in enumerate([523, 659, 784, 1046])]), 0.9, 0.17, 6500)

    @klang("angel_reisst", 1, -14, 0.0)
    def _(i):
        return raum2(mische((0, moden(0.4, [(1320, 1, 0.03), (2870, 0.7, 0.02)]), 1.2), (0.01, wandernd(rausch(0.3), np.linspace(3000, 500, int(0.3 * SR)), 2) * huelle(int(0.3 * SR), 0.001, 0.06), 0.8), (0.25, ton(np.linspace(220, 130, 9000)) * huelle(9000, 0.02, 0.09), 0.4)), 0.5, 0.1, 6400)

    # ---------- Wetter, Blasen und Kugeln im Schlammsee ----------
    @klang("blase_steigt", 3, -23, 0.08)
    def _(i):
        n = int(0.5 * SR)
        return raum2(mische(*[(k * 0.09, ton(bogen(int(0.13 * SR), [(0, 360 + 90 * k + 40 * i), (1, 720 + 130 * k)])) * bogen(int(0.13 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.8 - 0.15 * k) for k in range(4)]), 0.6, 0.14, 6400)

    @klang("blase_platzt", 4, -19, 0.08)
    def _(i):
        # Seifenblase: winziges helles "Pit", ein Tropfenton, feiner Sprühnebel links und rechts
        f = [1046.5, 1174.7, 1318.5, 1568][i]
        nebel = weit(lambda: band(rausch(0.16), 2500, 8000) * huelle(int(0.16 * SR), 0.002, 0.03))
        return raum2(mische((0, hoch(rausch(0.03), 2500) * huelle(int(0.03 * SR), 0.0002, 0.004), 0.8), (0, ton(np.linspace(f, f * 1.5, 3000)) * huelle(3000, 0.0007, 0.022), 1.0), (0, moden(0.3, [(f * 2, 0.3, 0.05)]), 0.6), (0.004, nebel, 0.22)), 0.6, 0.14, 6000)

    def _(i):
        return raum2(mische((0, moden(0.12, [(1480 + 190 * i, 1, 0.012), (2900 + 260 * i, 0.5, 0.007)]), 1), (0, hoch(rausch(0.05), 2500) * huelle(int(0.05 * SR), 0.0005, 0.008), 0.7), (0.03, tief(rausch(0.22), 1500) * huelle(int(0.22 * SR), 0.01, 0.05), 0.4)), 0.7, 0.17, 6500)

    @klang("schweiss_kommt", 1, -15, 0.0)
    def _(i):
        t = []
        for k in range(6): # er hechelt im Traum, immer schneller
            s = 0.34 - 0.02 * k; n = int(s * SR); a = sum(0.42 - 0.025 * q for q in range(k))
            aus = resonanz(rausch(s), 700, 3); aus /= np.max(np.abs(aus))
            t.append((a, aus * bogen(n, [(0, 0), (0.25, 1), (1, 0)]), 0.6 + 0.07 * k))
            st = stimme(bogen(n, [(0, 118), (1, 92)]), A_LAUT, 0.8); st /= np.max(np.abs(st))
            t.append((a, st * bogen(n, [(0, 0), (0.2, 1), (0.6, 0.2), (1, 0)]), 0.3))
        return raum2(mische(*t), 2, 0.22, 3800)

    @klang("schweiss_regen", 1, -21, 0.0, schleife=True)
    def _(i):
        s = 5.0; n = int(s * SR); x = np.zeros(n)
        for _ in range(210): # viele einzelne dicke Tropfen statt Rauschen
            f = zufall(420, 1500); m = int(0.07 * SR); a = int(zufall(0, n)); st = zufall(0.15, 1) ** 2
            tr = ton(np.linspace(f, f * zufall(1.2, 1.8), m)) * huelle(m, 0.001, 0.014) * st
            idx = (a + np.arange(m)) % n; x[idx] += tr
        return x + kreis_rausch(s, lambda f: glocke(f, 1500, 0.9)) * 0.05

    @klang("tropfen_klatscht", 5, -22, 0.12)
    def _(i):
        f = [520, 610, 450, 700, 560][i]
        return raum2(mische((0, tief(rausch(0.1), 2400) * huelle(int(0.1 * SR), 0.001, 0.018), 0.8), (0.012, ton(np.linspace(f, f * 1.7, 2600)) * huelle(2600, 0.002, 0.02), 0.7)), 0.5, 0.13, 5700)

    @klang("schirm_auf", 1, -17, 0.03)
    def _(i):
        n = int(0.4 * SR)
        falten = [(0.02 * k, hoch(rausch(0.05), 1200) * huelle(int(0.05 * SR), 0.001, 0.012), 0.35 + 0.05 * k) for k in range(9)]
        return raum2(mische(*falten, (0.19, tief(rausch(0.2), 1100) * huelle(int(0.2 * SR), 0.002, 0.04), 1.6), (0.2, moden(0.3, [(330, 1, 0.05), (870, 0.5, 0.03)]), 0.7)), 0.3, 0.07, 6500)

    @klang("kugel_schlaegt", 4, -12, 0.06)
    def _(i):
        # Bowlingkugel in den Schlamm: harter Klack, satter Druck, Schlamm spritzt nach beiden Seiten
        n = int(0.4 * SR); f = [96, 84, 104, 90][i]
        spritzt = weit(lambda: wandernd(rausch(0.4), bogen(n, [(0, 2600), (1, 700)]), 1.4) * bogen(n, [(0, 0), (0.06, 1), (1, 0)]))
        return raum2(dicht(mische((0, band(rausch(0.04), 1200, 8000) * huelle(int(0.04 * SR), 0.0002, 0.005), 1.0), (0, saettigen(ton(bogen(n, [(0, f * 3.2), (0.07, f), (1, f * 0.7)])) * huelle(n, 0.0008, 0.11), 2), 1.3), (0, moden(0.9, [(262, 0.7, 0.2), (523, 0.5, 0.14), (988, 0.3, 0.08), (2310, 0.18, 0.03)], 0.0003), 0.7), (0.015, spritzt, 0.8), (0.12, koernig(0.4, 45, lambda u: ton(np.linspace(900, 1500, 900)) * huelle(900, 0.0005, 0.006) * zufall(0.2, 1), lambda u: 1 - u, 0.9), 0.4)), 1.7), 0.8, 0.12, 4600)

    def _(i):
        n = int(0.4 * SR); f = [96, 84, 104, 90][i]
        return raum2(mische((0, ton(bogen(n, [(0, f * 1.9), (0.12, f), (1, f * 0.7)])) * huelle(n, 0.001, 0.1), 1.2), (0, tief(rausch(0.12), 1800) * huelle(int(0.12 * SR), 0.0005, 0.02), 1.0), (0, moden(0.9, [(212, 0.6, 0.22), (467, 0.35, 0.16), (838, 0.2, 0.1)]), 0.7), (0.06, tief(rausch(0.4), 700) * bogen(n, [(0, 0), (0.1, 1), (1, 0)]), 0.5)), 0.9, 0.15, 4800)

    @klang("sauger_verschluckt", 3, -13, 0.05)
    def _(i):
        n = int(0.55 * SR); f0 = [92, 104, 82][i]
        gluck = [(0.0 + 0.11 * k, ton(bogen(int(0.1 * SR), [(0, 240 - 20 * k), (1, 420 - 30 * k)])) * bogen(int(0.1 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.6) for k in range(3)]
        oe = [(420, 5, 1.0), (1150, 7, 0.5), (2100, 9, 0.2)]
        r = stimme(bogen(n, [(0, f0 * 0.8), (0.3, f0 * 1.25), (1, f0 * 0.6)]), oe, 0.9); r /= np.max(np.abs(r))
        platsch = tief(rausch(0.25), 1500) * huelle(int(0.25 * SR), 0.002, 0.05)
        return raum2(mische(*gluck, (0.34, r * bogen(n, [(0, 0), (0.08, 1), (0.7, 0.6), (1, 0)]), 1.1), (0.8, platsch, 1.2)), 0.4, 0.08, 4800)
