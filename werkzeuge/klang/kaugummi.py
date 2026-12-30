"""Klänge der Kaugummihöhle: Frost, Glas, Gummi, Schmatzen, die Riesenblase. Wird von klaenge.py geladen.
Alles Klingende steht in der Tonart der Mühle (C-Dur-Fünftonleiter), damit eine Kette wie eine Tonleiter klingt."""
import numpy as np
from bausteine import *
from schichten import zufall
from nieser import stimme, A_LAUT

O_LAUT = [(420, 6, 1.0), (820, 8, 0.6), (2400, 9, 0.2)]
OI_LAUT = [(300, 6, 1.0), (1900, 9, 0.5), (2600, 9, 0.25)]

def norm(x): return x / (np.max(np.abs(x)) + 1e-9)

def glas(f, s=1.6, rau=0.0):
    """Angestoßenes Weinglas: wenige, leicht verstimmte Teiltöne, die schweben."""
    l = [(f, 1, 0.75), (f * 1.003, 0.6, 0.7), (f * 2.32, 0.42, 0.42), (f * 4.25, 0.22, 0.2), (f * 6.63, 0.12, 0.11), (f * 9.38, 0.06, 0.06)]
    return moden(s, l) + (hoch(rausch(s), 5000) * huelle(int(s * SR), 0.0004, 0.006) * rau if rau else 0)

def scherben(s, n, tief_f=1800, hoch_f=7600, kurve=2.0):
    """Viele kleine Scherben, erst dicht, dann einzelne."""
    t = []
    for _ in range(n):
        u = zufall(0, 1) ** kurve; f = zufall(tief_f, hoch_f)
        t.append((u * s, moden(0.16, [(f, 1, zufall(0.012, 0.05)), (f * 1.47, 0.5, 0.02)]), zufall(0.12, 0.6) * (1 - 0.7 * u)))
    return mische(*t)

def mund(f, s, von, nach, rauh=0.25):
    """Stimme, die beim Singen den Vokal wechselt: so macht man mit dem Mund ein Boing."""
    n = int(s * SR); a = norm(stimme(f, von, rauh)); b = norm(stimme(f, nach, rauh)); m = np.linspace(0, 1, n) ** 0.7
    return a * (1 - m) + b * m

def schmatz(s, f, nass=1.0):
    n = int(s * SR)
    zug = wandernd(rausch(s), bogen(n, [(0, f), (0.4, f * 2.6), (1, f * 1.4)]), 3) * bogen(n, [(0, 0), (0.15, 1), (0.35, 0.25), (0.6, 0.8), (1, 0)])
    return norm(zug) * 0.7 * nass + mische((s * 0.62, ton(np.linspace(f * 0.5, f * 1.3, 1500)) * huelle(1500, 0.001, 0.012), 0.8), (0, np.zeros(n), 1))[:n + 1500][:n]

def anmelden(klang):
    # ---------- Frost ----------
    @klang("frost_lauf", 1, -25, 0.0, schleife=True)
    def _(i):
        s = 3.0
        return kreis_rausch(s, lambda f: glocke(f, 5200, 0.7) + 0.35 * glocke(f, 1500, 0.8)) * (0.75 + 0.15 * kreis_welle(s, 11) + 0.1 * kreis_welle(s, 29)) + 0.02 * kreis_welle(s, 3 * 2093)

    @klang("frost_knistert", 1, -24, 0.0, schleife=True)
    def _(i):
        s = 4.0; n = int(s * SR); x = np.zeros(n)
        for _ in range(230):
            f = zufall(2200, 7800); y = moden(0.05, [(f, 1, zufall(0.003, 0.014)), (f * 1.6, 0.4, 0.004)]) * zufall(0.05, 1) ** 2
            kreis_dazu(x, zufall(0, s), y)
        for _ in range(9): # ab und zu zieht sich ein langer Riss durchs Eis
            a = zufall(0, s); m = int(0.16 * SR)
            kreis_dazu(x, a, ton(np.linspace(zufall(1500, 2600), zufall(300, 600), m)) * huelle(m, 0.001, 0.04) * 0.5)
        return x

    @klang("frost_voll", 3, -15, 0.0)
    def _(i):
        f = [1046.5, 1318.5, 1568.0][i]
        return raum(mische((0, glas(f, 2.2, 0.4), 1), (0.02, glas(f * 1.5, 1.6), 0.35), (0, scherben(0.25, 10, 3000, 9000), 0.3)), 1.8, 0.35, 6000)

    @klang("frost_taut", 3, -25, 0.05)
    def _(i):
        f = [900, 1080, 760][i]
        return raum(mische(*[(k * 0.16 + 0.02 * i, ton(np.linspace(f, f * 1.8, 1900)) * huelle(1900, 0.001, 0.016), 0.9 - 0.2 * k) for k in range(3)], (0, tief(rausch(0.4), 900) * huelle(int(0.4 * SR), 0.05, 0.1), 0.3)), 0.9, 0.3, 3800)

    @klang("eis_wurf", 2, -20, 0.05)
    def _(i):
        n = int(0.22 * SR)
        return mische((0, moden(0.06, [(1900 + 300 * i, 1, 0.006), (3700, 0.5, 0.004)]), 0.9), (0.01, wandernd(rausch(0.22), bogen(n, [(0, 900), (0.4, 3600), (1, 1500)]), 2) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.8))

    # ---------- Glas mit weichem Kern ----------
    @klang("splitter", 5, -11, 0.05)
    def _(i):
        kern = ton(np.linspace(210 - 12 * i, 72, 7000)) * huelle(7000, 0.001, 0.07)
        weich = schmatz(0.3, 320 + 40 * i)
        return raum(mische((0, hoch(rausch(0.12), 2400) * huelle(int(0.12 * SR), 0.0003, 0.02), 1.0), (0, scherben(1.1, 70, 1700, 8200, 2.6), 1.1), (0, glas([784, 880, 1046, 659, 988][i], 0.9), 0.35), (0, kern, 0.9), (0.03, weich, 0.4)), 1.3, 0.28, 5200)

    @klang("splitter_kette", 1, -15, 0.0)
    def _(i):
        return raum(mische((0, glas(523.25, 1.8, 0.6), 1), (0, moden(1.0, [(1046.5, 0.5, 0.35), (1568, 0.25, 0.2)]), 0.7), (0, scherben(0.3, 14, 3000, 9000), 0.35)), 1.7, 0.34, 6500)

    @klang("klumpen_faellt", 3, -12, 0.05)
    def _(i):
        n = int(0.7 * SR); f = [74, 66, 82][i]
        bumm = ton(bogen(n, [(0, f * 2.4), (0.1, f), (1, f * 0.8)])) * huelle(n, 0.002, 0.13)
        wabbel = ton(bogen(n, [(0, 150), (1, 110)]) * (1 + 0.25 * ton(np.full(n, 11.0)))) * bogen(n, [(0, 0), (0.15, 1), (1, 0)])
        return raum(mische((0, bumm, 1.3), (0, tief(rausch(0.3), 1400) * huelle(int(0.3 * SR), 0.001, 0.05), 0.9), (0.06, wabbel, 0.45), (0.1, schmatz(0.35, 260), 0.35)), 1.2, 0.3, 2600)

    # ---------- Gummi ----------
    @klang("faden_boing", 5, -13, 0.04)
    def _(i):
        s = 0.75; n = int(s * SR); f0 = [131, 147, 165, 123, 139][i]
        f = f0 * bogen(n, [(0, 0.75), (0.05, 1.9), (0.3, 1.35), (1, 1.05)]) * (1 + 0.10 * ton(bogen(n, [(0, 16), (1, 9)])) * np.linspace(1, 0.2, n))
        m = mund(f, s, O_LAUT, OI_LAUT, 0.12) * bogen(n, [(0, 0), (0.02, 1), (0.35, 0.6), (1, 0)])
        gummi = saettigen(ton(f * 0.5) * huelle(n, 0.002, 0.2), 2.0)
        return raum(mische((0, m, 1.0), (0, gummi, 0.7), (0, moden(0.1, [(420, 1, 0.012)]), 0.5)), 1.0, 0.24, 3600)

    @klang("faden_dehnt", 3, -21, 0.06)
    def _(i):
        s = 0.34; n = int(s * SR)
        f = bogen(n, [(0, 190 + 20 * i), (1, 95)])
        quietsch = wandernd(rausch(s), f * 7, 14); quietsch = norm(quietsch)
        return mische((0, ton(f) * bogen(n, [(0, 0), (0.2, 1), (1, 0)]), 0.7), (0, quietsch * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.35))

    @klang("faden_dehnt_sich", 1, -17, 0.03)
    def _(i):
        s = 2.4; n = int(s * SR); f = bogen(n, [(0, 90), (0.5, 210), (1, 120)]) * (1 + 0.04 * ton(np.full(n, 5.3)))
        knarz = norm(wandernd(rausch(s), f * 5, 12)) * (0.6 + 0.4 * ton(f / 7))
        return raum(mische((0, knarz * bogen(n, [(0, 0), (0.2, 1), (0.8, 0.8), (1, 0)]), 0.6), (0, norm(stimme(f, O_LAUT, 0.7)) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.4)), 1.4, 0.35, 2600)

    @klang("faden_reisst", 3, -15, 0.06)
    def _(i):
        n = int(0.5 * SR); f = [330, 392, 294][i]
        peitsche = hoch(rausch(0.1), 1500) * huelle(int(0.1 * SR), 0.0004, 0.012)
        wabbel = ton(bogen(n, [(0, f), (0.1, f * 0.6), (1, f * 0.4)]) * (1 + 0.3 * ton(bogen(n, [(0, 26), (1, 13)])))) * huelle(n, 0.002, 0.11)
        return raum(mische((0, peitsche, 1.0), (0.004, wabbel, 0.8)), 0.8, 0.22, 4200)

    @klang("kau_schritt", 5, -24, 0.08)
    def _(i): return raum(schmatz(0.2 + 0.02 * i, 420 + 50 * i), 0.4, 0.12, 3600)

    @klang("kau_klebt", 2, -18, 0.05)
    def _(i):
        n = int(0.2 * SR)
        return raum(mische((0, tief(rausch(0.2), 1300) * huelle(n, 0.002, 0.03), 1), (0.03, schmatz(0.24, 360 + 60 * i), 0.9)), 0.4, 0.12, 3200)

    @klang("kau_loest", 2, -18, 0.05)
    def _(i):
        s = 0.3; n = int(s * SR)
        zieh = norm(wandernd(rausch(s), bogen(n, [(0, 500), (1, 2600)]), 5)) * bogen(n, [(0, 0), (0.8, 1), (1, 0)])
        return raum(mische((0, zieh, 0.5), (s, moden(0.12, [(620 + 90 * i, 1, 0.02), (1240, 0.5, 0.012)]) + 0, 1.0), (s, ton(np.linspace(300, 760, 1800)) * huelle(1800, 0.001, 0.014), 0.9)), 0.5, 0.15, 4000)

    @klang("kugel_kullert", 3, -24, 0.1)
    def _(i):
        return raum(mische(*[(0.05 * k + 0.012 * k * k * 0.3, moden(0.06, [(zufall(900, 1900), 1, 0.008), (zufall(2200, 3600), 0.4, 0.005)]), 0.9 - 0.11 * k) for k in range(7)]), 0.4, 0.14, 4200)

    # ---------- Blasen ----------
    @klang("blase_pustet", 1, -18, 0.04)
    def _(i):
        s = 0.7; n = int(s * SR); f = bogen(n, [(0, 240), (1, 660)])
        return raum(mische((0, norm(wandernd(rausch(s), f * 2, 4)) * bogen(n, [(0, 0), (0.2, 1), (1, 0.1)]), 0.6), (0, norm(stimme(f, O_LAUT, 0.2)) * bogen(n, [(0, 0), (0.3, 1), (0.9, 0.7), (1, 0)]), 0.4)), 0.5, 0.15, 3600)

    @klang("blase_plopp", 3, -17, 0.08)
    def _(i):
        return raum(mische((0, moden(0.1, [(700 + 120 * i, 1, 0.012), (1500, 0.4, 0.007)]), 1), (0.002, ton(np.linspace(380, 900, 1500)) * huelle(1500, 0.001, 0.014), 0.8), (0.03, schmatz(0.2, 500), 0.4)), 0.5, 0.16, 4200)

    @klang("blase_hub", 3, -16, 0.03)
    def _(i):
        s = 0.8; n = int(s * SR)
        pf = norm(tief(hoch(rausch(s), 500), 3200)) * bogen(n, [(0, 0), (0.12, 1), (0.7, 0.5), (1, 0)])
        quietsch = norm(wandernd(rausch(s), bogen(n, [(0, 620 + 40 * i), (0.5, 900), (1, 760)]), 22)) * bogen(n, [(0, 0), (0.2, 1), (0.6, 0.3), (1, 0)])
        return raum(mische((0, pf, 0.7), (0, quietsch, 0.35), (0, moden(0.15, [(180, 1, 0.03), (415, 0.6, 0.02)]), 0.8), (0.62, moden(0.12, [(220, 1, 0.02), (510, 0.5, 0.015)]), 0.5)), 0.8, 0.22, 3400)

    @klang("blase_waechst", 1, -22, 0.0, schleife=True)
    def _(i):
        # Gummihaut, die unter Spannung singt. Das Spiel zieht die Tonhöhe mit der Größe hoch.
        s = 4.0
        haut = sum(a * kreis_welle(s, round(f * s), p) for f, a, p in [(98, 1, 0), (147, 0.6, 0.3), (196.5, 0.45, 0.6), (294, 0.25, 0.1)]) * (0.75 + 0.25 * kreis_welle(s, 13))
        reibt = kreis_rausch(s, lambda f: glocke(f, 640, 0.25) + 0.5 * glocke(f, 1310, 0.2)) * (0.5 + 0.5 * kreis_welle(s, 9)) ** 2
        return haut * 0.35 + reibt * 0.7

    @klang("blase_zittert", 1, -13, 0.0)
    def _(i):
        s = 2.6; n = int(s * SR); u = np.linspace(0, 1, n)
        f = bogen(n, [(0, 420), (0.6, 780), (1, 1480)]) * (1 + 0.05 * u * ton(bogen(n, [(0, 9), (1, 31)])))
        quietsch = norm(wandernd(rausch(s), f, 26))
        nnn = norm(stimme(bogen(n, [(0, 110), (1, 196)]), [(250, 5, 1.0), (1100, 9, 0.2)], 0.4))
        return raum(mische((0, quietsch * (0.25 + 0.75 * u), 0.7), (0, nnn * bogen(n, [(0, 0), (0.2, 0.6), (1, 1)]), 0.45)), 0.9, 0.2, 4200)

    @klang("riesenblase_platzt", 1, -7, 0.0)
    def _(i):
        # trocken, ganz ohne Hall: PATSCH. Danach ist es still, nur ein Fetzen tropft.
        n = int(0.5 * SR)
        x = mische((0, rausch(0.09) * huelle(int(0.09 * SR), 0.0002, 0.013), 1.4), (0, saettigen(ton(bogen(n, [(0, 330), (0.06, 95), (1, 48)])) * huelle(n, 0.0008, 0.09), 2.5), 1.2), (0.004, tief(rausch(0.2), 2200) * huelle(int(0.2 * SR), 0.0005, 0.03), 1.0), (0.05, schmatz(0.3, 280), 0.35),
            (1.25, schmatz(0.5, 240), 0.22), (1.9, ton(np.linspace(500, 900, 1900)) * huelle(1900, 0.001, 0.016), 0.12))
        return x

    # ---------- Der Sauger ----------
    @klang("verstopft", 1, -13, 0.03)
    def _(i):
        s = 1.5; n = int(s * SR); u = np.linspace(0, 1, n)
        gurgel = ton(bogen(n, [(0, 120), (1, 330)]) * (1 + 0.35 * ton(bogen(n, [(0, 9), (1, 24)])))) * bogen(n, [(0, 0), (0.05, 1), (0.95, 1), (1, 0)])
        druck = norm(wandernd(rausch(s), bogen(n, [(0, 400), (1, 2600)]), 5)) * u
        return mische((0, gurgel, 0.8), (0, druck, 0.45), (0, moden(0.2, [(150, 1, 0.04)]), 1.0))

    @klang("verstopft_frei", 1, -11, 0.03)
    def _(i):
        return raum(mische((0, moden(0.2, [(520, 1, 0.02), (1080, 0.6, 0.014), (1720, 0.3, 0.01)]), 1.1), (0, ton(np.linspace(180, 620, 2200)) * huelle(2200, 0.001, 0.02), 1.0), (0.02, tief(rausch(0.4), 2600) * huelle(int(0.4 * SR), 0.005, 0.08), 0.6)), 0.6, 0.18, 4200)

    @klang("blasen", 1, -22, 0.0, schleife=True)
    def _(i):
        s = 3.0
        return kreis_rausch(s, lambda f: glocke(f, 820, 0.9) + 0.4 * glocke(f, 3000, 0.8)) * (0.8 + 0.2 * kreis_welle(s, 17)) + 0.12 * kreis_welle(s, 3 * 174) + 0.06 * kreis_welle(s, 3 * 349)

    @klang("freund_fliegt", 2, -17, 0.05)
    def _(i):
        s = 1.3; n = int(s * SR)
        juchz = norm(stimme(bogen(n, [(0, 390 + 60 * i), (0.25, 880 + 90 * i), (1, 440)]), A_LAUT, 0.15)) * bogen(n, [(0, 0), (0.1, 1), (0.6, 0.5), (1, 0)])
        return raum(mische((0, norm(wandernd(rausch(0.6), np.linspace(500, 1800, int(0.6 * SR)), 2)) * huelle(int(0.6 * SR), 0.02, 0.15), 0.7), (0.12, juchz, 0.45)), 1.6, 0.45, 3000)

    # ---------- Überraschungskugel, Umbaubank, Eislawine, Presse ----------
    @klang("kugel_klack", 2, -15, 0.04)
    def _(i):
        return raum(mische((0, moden(0.12, [(1250 + 160 * i, 1, 0.012), (2700, 0.6, 0.007), (410, 0.6, 0.02)]), 1), (0.09, moden(0.12, [(1480, 1, 0.012), (3100, 0.5, 0.006)]), 0.8)), 0.4, 0.14, 5000)

    @klang("kugel_auf", 1, -13, 0.0)
    def _(i):
        # Fanfare auf Kamm und Papier
        t = []
        for a, f, d in [(0, 392, 0.13), (0.14, 523, 0.13), (0.28, 659, 0.13), (0.42, 784, 0.5)]:
            n = int(d * SR); y = saettigen(ton(np.full(n, f) * (1 + 0.012 * ton(np.full(n, 6.0)))) + 0.4 * ton(np.full(n, 2.0 * f)), 4)
            y = resonanz(y, 1700, 2) + 0.5 * resonanz(y, 3200, 3); t.append((a, norm(y) * bogen(n, [(0, 0), (0.06, 1), (0.8, 0.8), (1, 0)]), 0.7))
        return raum(mische(*t, (0, moden(0.1, [(1300, 1, 0.01)]), 0.8), (0.42, scherben(0.5, 16, 3000, 8000), 0.2)), 0.8, 0.22, 5000)

    @klang("umbau", 1, -13, 0.0)
    def _(i):
        t = []; k = 0; a = 0.0
        while a < 2.6: # Kurbel: Zähne einer Sperrklinke, immer schneller
            t.append((a, moden(0.08, [(zufall(900, 1200), 1, 0.008), (2400, 0.5, 0.005), (320, 0.6, 0.015)]), zufall(0.4, 0.8))); a += 0.13 - 0.028 * a; k += 1
        for a in [0.5, 1.1, 1.6, 2.0, 2.4]: t.append((a, moden(0.3, [(147, 1, 0.05), (331, 0.6, 0.04), (782, 0.3, 0.03)]), 0.9))
        n = int(2.8 * SR); dampf = hoch(rausch(2.8), 2500) * bogen(n, [(0, 0), (0.3, 0.1), (0.6, 0.25), (0.9, 0.8), (1, 0)])
        rumpel = tief(rausch(2.8), 160) * 3 * bogen(n, [(0, 0), (0.2, 0.6), (0.9, 1), (1, 0)])
        return raum(mische(*t, (0, dampf, 0.25), (0, rumpel, 0.6)), 0.7, 0.18, 4200)

    @klang("umbau_fertig", 1, -13, 0.0)
    def _(i):
        kl = [(2093, 1, 0.9), (2093 * 2.76, 0.4, 0.4), (2093 * 5.4, 0.15, 0.15)]
        return raum(mische((0, moden(0.3, [(196, 1, 0.05), (440, 0.5, 0.03)]), 1.0), (0.16, moden(1.8, kl), 0.8), (0.17, moden(0.05, [(4500, 1, 0.003)]), 0.4)), 1.2, 0.25, 7000)

    @klang("eislawine_start", 1, -14, 0.0)
    def _(i):
        s = 0.7; n = int(s * SR)
        return raum(mische((0, norm(wandernd(rausch(s), bogen(n, [(0, 300), (1, 2400)]), 2)) * bogen(n, [(0, 0), (0.8, 1), (1, 0.6)]), 0.9), (0.3, ton(bogen(int(0.4 * SR), [(0, 80), (1, 160)])) * bogen(int(0.4 * SR), [(0, 0), (0.7, 1), (1, 0)]), 0.7), (0.55, scherben(0.4, 24, 2500, 8000), 0.5)), 0.7, 0.2, 5000)

    @klang("eislawine_lauf", 1, -18, 0.0, schleife=True)
    def _(i):
        s = 3.0; n = int(s * SR); x = kreis_rausch(s, lambda f: glocke(f, 700, 1.0) + 0.6 * glocke(f, 4200, 0.8)) * (0.75 + 0.25 * kreis_welle(s, 7))
        for _ in range(90):
            f = zufall(2400, 7000); kreis_dazu(x, zufall(0, s), moden(0.08, [(f, 1, 0.015)]) * zufall(0.1, 0.5) * np.std(x) * 4)
        return x + kreis_rausch(s, lambda f: glocke(f, 85, 0.5)) * 0.8

    @klang("eislawine_stopp", 1, -18, 0.0)
    def _(i): return raum(mische((0, scherben(0.8, 30, 2500, 8000, 1.4), 0.6), (0, tief(rausch(0.5), 900) * huelle(int(0.5 * SR), 0.01, 0.1), 0.6)), 0.9, 0.25, 5000)

    @klang("presse_super", 2, -12, 0.02)
    def _(i):
        a, b = [(196, 294), (220, 330)][i]
        backe = lambda f: moden(0.5, [(f, 1, 0.09), (f * 2.4, 0.5, 0.05), (f * 4.1, 0.25, 0.03)])
        return raum(mische((0, backe(a), 0.8), (0.17, backe(b), 0.9), (0.36, ton(np.linspace(70, 190, 6000)) * huelle(6000, 0.003, 0.06), 1.3), (0.36, tief(rausch(0.2), 900) * huelle(int(0.2 * SR), 0.001, 0.04), 0.7)), 0.7, 0.2, 3200)

    # ---------- Bruno und das T-Shirt ----------
    @klang("bruno_kaut", 1, -17, 0.0, schleife=True)
    def _(i):
        s = 4.8; x = np.zeros(int(s * SR))
        for k in range(6):
            a = k * 0.8 + 0.05
            y = tief(schmatz(0.55, 170 + 20 * (k % 3)), 1500); kreis_dazu(x, a, y, 1.0)
            n = int(0.4 * SR); kreis_dazu(x, a + 0.1, ton(bogen(n, [(0, 62), (0.4, 48), (1, 58)])) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.7)
        for a in [1.9, 4.2]:
            n = int(0.6 * SR); kreis_dazu(x, a, norm(stimme(bogen(n, [(0, 88), (0.4, 104), (1, 80)]), [(260, 5, 1.0), (900, 8, 0.2)], 0.3)) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.45)
        return x

    for name, hin in [("shirt_kommt", True), ("shirt_geht", False)]:
        @klang(name, 1, -13, 0.0)
        def _(i, hin=hin):
            s = 3.0; n = int(s * SR); w = [(0, 0.4), (0.6, 1.0), (1, 0.2)] if hin else [(0, 0.3), (0.35, 1.0), (1, 0.1)]
            stoff = norm(wandernd(rausch(s), bogen(n, [(0, 1700), (1, 360)] if hin else [(0, 360), (1, 1900)]), 1.2)) * bogen(n, w)
            falten = [(0.25 * k, tief(rausch(0.3), 900) * huelle(int(0.3 * SR), 0.04, 0.06), zufall(0.4, 1)) for k in range(10)]
            wumms = ton(np.linspace(72, 40, int(0.6 * SR))) * huelle(int(0.6 * SR), 0.02, 0.12)
            return raum(mische((0, stoff, 0.7), *falten, (2.3 if hin else 0.1, wumms, 1.0)), 2.2, 0.4, 1900, 9)

    @klang("taschentuch", 3, -17, 0.04)
    def _(i):
        n = int(0.4 * SR)
        return raum(mische((0, moden(0.1, [(980 + 120 * i, 1, 0.01), (2300, 0.5, 0.006)]), 0.9), (0.05, tief(hoch(rausch(0.4), 400), 3500) * bogen(n, [(0, 0), (0.15, 1), (0.4, 0.3), (0.6, 0.7), (1, 0)]), 0.6)), 0.5, 0.15, 4000)

    @klang("stoppuhr", 1, -27, 0.0, schleife=True)
    def _(i):
        s = 1.0; x = np.zeros(int(s * SR))
        for k in range(4): kreis_dazu(x, 0.02 + k * 0.25, moden(0.05, [(2600 if k % 2 else 3100, 1, 0.005), (5200, 0.4, 0.003), (900, 0.4, 0.008)]))
        return x

    @klang("rutsche", 2, -17, 0.04)
    def _(i):
        s = 1.7; n = int(s * SR); f = bogen(n, [(0, 260), (0.3, 520 + 60 * i), (1, 300)])
        return raum(mische((0, norm(wandernd(rausch(s), f * 3, 5)) * bogen(n, [(0, 0), (0.1, 1), (0.8, 0.7), (1, 0)]), 0.6), (0, tief(schmatz(1.5, 300), 2400), 0.5), (0, ton(f * 0.5 * (1 + 0.08 * ton(np.full(n, 8.0)))) * bogen(n, [(0, 0), (0.2, 1), (1, 0)]), 0.3)), 0.8, 0.22, 3400)
