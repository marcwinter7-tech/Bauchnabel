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
    h = resonanz(rausch(s), form[1][0], 3); h = h / np.max(np.abs(h))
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
        return raum(mische(*[(k * 0.17, ha(f, 0.16, nase, 0.35), 1.0 - 0.08 * k) for k, f in enumerate(l)], (len(l) * 0.17 + 0.05, tief(hoch(rausch(0.4), 500), 2200) * bogen(int(0.4 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.35)), 1.2, 0.3, 1900, 9)

    @klang("bruno_lacht", 1, -9, 0.0)
    def _(i):
        t = []
        for z in range(7):
            grund = [98, 110, 131, 123, 147, 131, 110][z]
            for k in range(5):
                t.append((z * 2.7 + k * 0.36, ha(grund * [1.0, 1.12, 1.06, 0.94, 0.84][k], 0.33, A_LAUT if z % 3 else E_LAUT if z == 0 else A_LAUT), 1.0 - 0.06 * k))
            if z < 6:
                x = luftholen(0.72, bogen(int(0.72 * SR), [(0, 150), (1, 262)]), [(0, 0), (0.3, 0.7), (0.9, 1), (1, 0)], 0.5)
                t.append((z * 2.7 + 1.9, x / np.max(np.abs(x)), 0.42))
        bauch = np.zeros(int(19.6 * SR))
        for z in range(7):
            for k in range(5):
                m = int(0.3 * SR); a = int((z * 2.7 + k * 0.36) * SR)
                bauch[a:a + m] += ton(bogen(m, [(0, 74), (0.3, 46), (1, 38)])) * huelle(m, 0.004, 0.09)
        return raum(mische(*t, (0, bauch, 0.8)), 2.4, 0.34, 2400, 9)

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
        return raum(mische(*t), 2.2, 0.3, 1700, 9)

    @klang("angel_wurf", 1, -17, 0.03)
    def _(i):
        n = int(0.4 * SR)
        klick = [(0.3 + 0.022 * k + 0.0009 * k * k, moden(0.03, [(1900, 1, 0.004), (3400, 0.5, 0.003)]), 0.35 * (1 - k / 26)) for k in range(24)]
        return raum(mische((0, wandernd(rausch(0.4), bogen(n, [(0, 600), (0.6, 2600), (1, 1200)]), 2) * bogen(n, [(0, 0), (0.6, 1), (1, 0)]), 1), *klick), 0.4, 0.12, 4000)

    @klang("angel_biss", 1, -13, 0.0)
    def _(i):
        return raum(mische((0, moden(0.9, [(1568, 1, 0.25), (3136, 0.4, 0.13), (4710, 0.2, 0.07)]), 0.8), (0.11, moden(0.9, [(2093, 1, 0.3), (4186, 0.4, 0.14)]), 0.9), (0, ton(np.linspace(260, 90, 4000)) * huelle(4000, 0.001, 0.04), 0.8)), 0.8, 0.22, 5000)

    @klang("angel_schnur", 1, -25, 0.0, schleife=True)
    def _(i):
        s = 2.0; t = np.arange(int(s * SR)) / SR
        return sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(440, 1, 0), (880, 0.5, 1), (1320, 0.3, 2), (1762, 0.15, 0.4)]) * (0.6 + 0.4 * kreis_welle(s, 23)) * 0.5 + kreis_rausch(s, lambda f: glocke(f, 2600, 0.6)) * 0.12

    @klang("angel_fang", 1, -14, 0.0)
    def _(i):
        n = int(0.5 * SR)
        return raum(mische((0, tief(rausch(0.5), 900) * bogen(n, [(0, 0), (0.1, 1), (1, 0)]) * 2, 1), *[(0.1 + k * 0.09, moden(0.6, [(f, 1, 0.18), (f * 2, 0.4, 0.1)]), 0.6) for k, f in enumerate([523, 659, 784, 1046])]), 0.9, 0.24, 4200)

    @klang("angel_reisst", 1, -14, 0.0)
    def _(i):
        return raum(mische((0, moden(0.4, [(1320, 1, 0.03), (2870, 0.7, 0.02)]), 1.2), (0.01, wandernd(rausch(0.3), np.linspace(3000, 500, int(0.3 * SR)), 2) * huelle(int(0.3 * SR), 0.001, 0.06), 0.8), (0.25, ton(np.linspace(220, 130, 9000)) * huelle(9000, 0.02, 0.09), 0.4)), 0.5, 0.15, 4000)
