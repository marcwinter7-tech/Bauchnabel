"""Klänge der Pupsschlote (Schicht 8): fünf Schlote, die zusammen eine Orgel sind, Gasballon, Knall, Laufsauger, der Akkord. Wird von klaenge.py geladen.
Albern, aber nie eklig: Ein Puff klingt wie ein Atemzug über einen Flaschenhals mit einem Hauch Tuba."""
from milben import *
from milben import Spur

SCHLOT = [130.81, 196.0, 261.63, 329.63, 392.0] # C G C E G. Dieselben fünf Töne singen in Schicht 9 aus Glas und läuten in Schicht 10 die Hochzeit ein

def tuba(f, s, brummt=0.35):
    n = int(s * SR); fr = f * (1 - 0.10 * np.exp(-np.arange(n) / SR / 0.035))
    lippe = saettigen(sum(ton(fr * k) / k ** 1.25 for k in range(1, 9)), 1.6)
    flasche = ton(fr) + 0.10 * ton(fr * 3) + 1.6 * wandernd(rausch(s), fr, 12) + 0.5 * wandernd(rausch(s), fr * 3, 8)
    return flasche * 0.8 + tief(lippe, f * 5) * brummt

def orgel(f, n, hell=1.0):
    """Eine Taste, viele Pfeifen: Prinzipal, Gedackt, Oktaven und eine Schwebung, dazu der Wind im Pfeifenmund."""
    y = np.zeros((n, 2)); t = np.arange(n) / SR
    for fuss, a in ((0.5, .55), (1, 1.0), (1.0025, .55), (2, .6 * hell), (3, .22 * hell), (4, .34 * hell), (5, .08 * hell), (6, .14 * hell), (8, .18 * hell), (12, .06 * hell), (16, .07 * hell)):
        for ober, b in ((1, 1.0), (2, .22), (3, .10)):
            g = f * fuss * ober
            if g > 9000: continue
            z = np.sin(2 * np.pi * g * t + zf(0, 6.28)); p = zf(-0.8, 0.8) if fuss > 0.9 else 0.0
            y += seite(z, p) * a * b
    return y + weit(lambda: wandernd(rng.standard_normal(n), np.full(n, min(6000, f * 5)), 2)) * 0.10

def knall(f, s=1.4, rund=2.2, hell=0.6):
    n = int(s * SR)
    druck = saettigen(ton(f * (1 + 4.5 * np.exp(-np.arange(n) / SR / 0.022))) * huelle(n, 0.0025, s * 0.22), rund)
    wolke = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 1900), (0.1, 700), (1, 140)]), 0.8) * huelle(n, 0.004, s * 0.25))
    return mische((0, druck, 1.4), (0, wolke, 0.9), (0, band(rausch(0.06), 500, 4500) * huelle(int(0.06 * SR), 0.0006, 0.011), hell))

def ballon(von, bis, s, nass=1.0):
    n = int(s * SR); f = bogen(n, [(0, von), (0.6, bis), (1, bis * 0.94)]) * (1 + 0.02 * tief(rng.standard_normal(n), 22) * 20)
    ruck = 0.55 + 0.45 * np.sign(ton(bogen(n, [(0, 26), (1, 48)])))
    return (saettigen(ton(f) + 0.6 * ton(2.01 * f) + 0.4 * ton(3.03 * f), 1.8) * 0.5 + wandernd(rausch(s), f * 2, 10) * nass) * tief(ruck, 200, 1) * bogen(n, [(0, 0), (0.08, 1), (0.85, 0.9), (1, 0)])

def anmelden(klang):
    for k in range(5):
        @klang("schlot_puff_%d" % k, 1, -18, 0.0)
        def _(i, k=k):
            # Pfuuu: Luft kommt, der Ton rastet ein, ein weicher Nachschnaufer
            f = SCHLOT[k]; s = 0.85 - 0.06 * k; n = int(s * SR)
            luft = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 700), (0.2, 1900), (1, 500)]), 1.0) * bogen(n, [(0, 0), (0.12, 1), (0.6, 0.45), (1, 0)]))
            return raum2(mische((0.02, tuba(f, s) * bogen(n, [(0, 0), (0.07, 1), (0.55, 0.75), (1, 0)]), 1.0), (0, luft, 0.42), (0.02, blase(f * 2, 0.16, 0.014, 0.5, 0, 0.08, 0.5, 0.6, 0.6), 0.45)), 1.0, 0.14, 4600)

    @klang("schlot_piep", 1, -22, 0.03)
    def _(i): return schlauch(mische((0, tuba(1046.5, 0.13, 0.1) * bogen(int(0.13 * SR), [(0, 0), (0.15, 1), (0.6, 0.7), (1, 0)]), 1), (0.17, band(rausch(0.05), 1500, 5000) * huelle(int(0.05 * SR), 0.004, 0.01), 0.15)), 0.25, 1.6)

    @klang("schlot_verschluckt", 1, -16, 0.02)
    def _(i):
        n = int(0.16 * SR); hick = tuba(262, 0.16) * bogen(n, [(0, 0), (0.1, 1), (0.8, 1), (1, 0)])
        return raum2(mische((0, hick, 0.8), (0.18, blase(330, 0.15, 0.018, 0.35, 0.2, 0.08), 1.0), (0.32, blase(247, 0.17, 0.02, 0.35, 0.1, 0.09), 1.0), (0.50, blase(165, 0.22, 0.025, 0.35, 0, 0.12), 0.9), (0.80, band(rausch(0.35), 500, 2600) * bogen(int(0.35 * SR), [(0, 0), (0.2, 1), (1, 0)]), 0.35)), 0.8, 0.13, 4200)

    @klang("gas_treibt", 1, -31, 0, True)
    def _(i):
        s = 6.0; return kreis_rausch(s, lambda f: glocke(f, 420, 0.8) + 0.25 * glocke(f, 1700, 0.7)) * (0.55 + 0.45 * kreis_welle(s, 2)) + 0.10 * kreis_rausch(s, lambda f: glocke(f, 261.6, 0.03)) * (0.5 + 0.5 * kreis_welle(s, 3, 1))

    @klang("gas_sickert", 1, -33, 0, True)
    def _(i):
        s = 4.0; y = kreis_rausch(s, lambda f: glocke(f, 4300, 0.45) + 0.4 * glocke(f, 2100, 0.4)) * (0.6 + 0.25 * kreis_welle(s, 3) + 0.15 * kreis_welle(s, 11, 2))
        for _ in range(26): x = blase(zf(500, 1100), 0.08, 0.008, 0.5, 0.3, 0.03); kreis_dazu(y, zf(0, s), x, zf(0.3, 1.2))
        return y

    @klang("ballon_fuellt", 1, -21, 0, True, bus="Hand")
    def _(i):
        # Gummihaut unter Spannung, das Spiel zieht die Tonhöhe mit der Füllung hoch
        s = 3.0; reibt = kreis_rausch(s, lambda f: glocke(f, 1046, 0.10) + 0.6 * glocke(f, 2093, 0.08) + 0.3 * glocke(f, 3140, 0.08)) * (0.45 + 0.55 * np.clip(kreis_welle(s, 57), 0, 1)) * (0.75 + 0.25 * kreis_welle(s, 5))
        return reibt * 0.5 + kreis_rausch(s, lambda f: glocke(f, 1500, 0.8)) * 0.35 * (0.8 + 0.2 * kreis_welle(s, 6)) + 0.35 * (kreis_welle(s, 392) + 0.5 * kreis_welle(s, 785))

    @klang("ballon_quietscht", 4, -21, 0.04, bus="Hand")
    def _(i): a, b, s = [(520, 880, .22), (900, 620, .26), (660, 1180, .18), (780, 1040, .32)][i]; return schlauch(ballon(a, b, s), 0.2, 1.4)

    @klang("ballon_los", 1, -15, 0.02, bus="Hand")
    def _(i):
        # Die Schnur saust durch die Finger, unten flattert das Mundstück: Prrrrt
        s = 1.0; n = int(s * SR); f = bogen(n, [(0, 330), (0.25, 520), (1, 196)]); lappen = np.clip(ton(bogen(n, [(0, 58), (0.3, 74), (1, 30)])), 0, 1) ** 0.6
        y = (saettigen(ton(f) + 0.5 * ton(f * 2.02) + 0.35 * ton(f * 3.05), 2) * 0.5 + wandernd(rausch(s), f * 4, 3) * 0.9) * lappen * bogen(n, [(0, 0), (0.03, 1), (0.6, 0.5), (1, 0)])
        schnur = wandernd(rausch(0.5), np.linspace(1500, 5800, int(0.5 * SR)), 4) * bogen(int(0.5 * SR), [(0, 0), (0.2, 1), (1, 0)])
        return raum2(mische((0, seite(y, np.linspace(-0.2, 0.8, n) * np.cos(np.linspace(0, 14, n))), 1.0), (0, schnur, 0.7), (0, blase(392, 0.15), 0.8)), 0.6, 0.10, 5000)

    # ---------- Funke und Knall ----------
    @klang("funke", 3, -17, 0.04, bus="Hand")
    def _(i):
        s = 0.16; n = int(s * SR); reibt = wandernd(rausch(s), np.linspace(2300, 5200, n), 2) * bogen(n, [(0, 0), (0.7, 1), (1, 0)]) * (0.55 + 0.45 * ton(np.full(n, 95.0 + 12 * i)))
        return schlauch(mische((0, reibt, 1.0), (0.15, knack(1800, 9000, 0.004), 1.2), (0.15, moden(0.3, [(3136, .4, .06), (4699, .25, .04)]), 0.5), (0.16, koernig(0.35, 90, lambda u: tupf(zf(3000, 6500), 0.0015) * zf(0.1, 0.6), lambda u: 1 - u, 0.95), 0.7)), 0.2, 1.4)

    @klang("gas_faengt", 3, -13, 0.03)
    def _(i):
        # Wuuusch, das nach innen zieht: wird lauter und heller und reißt ab, damit der Knall Platz hat
        s = 0.55 + 0.06 * i; n = int(s * SR)
        sog = weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 240), (0.8, 1500), (1, 2900)]), 1.3) + 0.35 * wandernd(rausch(s), bogen(n, [(0, 900), (1, 5600)]), 2)) * np.linspace(0, 1, n) ** 1.8)
        flamme = ton(bogen(n, [(0, 55), (1, 131)]) * (1 + 0.08 * tief(rausch(s)[:n], 30) * 14)) * np.linspace(0, 1, n) ** 2
        return ende(mische((0, sog, 1.0), (0, flamme, 0.5)), 0.012)

    for k in range(5):
        @klang("knall_%d" % k, 1, -9, 0.0, duckt=0.6)
        def _(i, k=k):
            f = [49, 55, 61.7, 65.4, 73.4][k]; prassel = koernig(1.4, 90, lambda u: holz(zf(350, 1300), 0.05) * zf(0.1, 0.7), lambda u: min(1, u * 9) * (1 - u) ** 1.5, 0.95)
            return raum2(dicht(mische((0, knall(f), 1.0), (0.003, tuba(SCHLOT[k], 0.5, 0.6) * huelle(int(0.5 * SR), 0.004, 0.14), 0.55), (0.05, prassel, 0.55)), 2.0), 2.2, 0.20, 3200)

    @klang("rums", 1, -7.4, 0.0, duckt=0.2)
    def _(i):
        # Drei Herzschläge, eine halbe Sekunde nichts, dann eine Wand
        def herz(g): n = int(0.4 * SR); x = saettigen(ton(62 * (1 + 1.2 * np.exp(-np.arange(n) / SR / 0.02))) * huelle(n, 0.003, 0.09), 2); return mische((0, x, g), (0.17, x, g * 0.6), (0, resonanz(rausch(0.1), 240, 3) * huelle(int(0.1 * SR), 0.002, 0.02), g * 0.8))
        wand = mische((0, knall(41, 3.0, 2.8, 1.0), 1.0), (0.02, knall(55, 2.4, 2.2, 0.7), 0.7), (0.05, knall(73, 1.8), 0.5), (0.05, koernig(2.6, 120, lambda u: holz(zf(250, 1500), 0.06) * zf(0.1, 0.8), lambda u: (1 - u) ** 1.3, 1.0), 0.5), *[(0.06, tuba(f, 1.8, 0.7) * huelle(int(1.8 * SR), 0.01, 0.6), 0.22) for f in SCHLOT[:3]])
        return raum2(mische((0, herz(0.45), 1), (0.62, herz(0.6), 1), (1.24, herz(0.8), 1), (2.2, dicht(wand, 2.4), 1.15)), 3.2, 0.22, 3200)

    @klang("froesche", 1, -13, 0.0)
    def _(i):
        # Knallfrösche: Prasseln, Hüpfen, und einer, der zu spät kommt
        def patsch(g): f = zf(500, 1500); return mische((0, knack(900, 8500, zf(0.004, 0.009)), 1.0), (0, moden(0.08, [(f, 1, 0.012), (f * 2.3, 0.5, 0.007)], 0.0002), 0.8), (0, ton(np.linspace(300, 110, 2400)) * huelle(2400, 0.0008, 0.016), 0.8)) * g
        t = []; a = 0.0
        while a < 2.5: t.append((a, seite(patsch(zf(0.4, 1.0)), 0.9 * np.sin(a * 5.3)), 0.9)); a += zf(0.025, 0.13) * (1 + a * 0.5)
        n = int(0.35 * SR); zisch = wandernd(rausch(0.35), np.linspace(2500, 5200, n), 3) * np.linspace(0, 1, n) * 0.5
        return raum2(mische(*t, (3.25, seite(zisch, 0.5), 0.6), (3.6, seite(patsch(1.4), 0.6), 1.1)), 0.7, 0.12, 5000)

    @klang("kruste_hebt", 3, -16, 0.04)
    def _(i):
        s = 0.7; f = [150, 170, 135][i]; n = int(s * SR)
        knaeck = koernig(s, 75, lambda u: moden(0.05, [(zf(800, 2600), 1, 0.006), (zf(2800, 5200), 0.6, 0.003)], 0.0002) * zf(0.2, 1), lambda u: 0.3 + 0.7 * u, 0.9)
        return raum2(mische((0, knaeck, 0.9), (0, resonanz(rausch(s), f, 6) * bogen(n, [(0, 0), (0.8, 1), (1, 0)]), 1.0), (s, moden(0.2, [(f * 2, 1, 0.04), (f * 4.7, 0.7, 0.02), (f * 11, 0.4, 0.008)], 0.0002), 1.1)), 0.6, 0.12, 4600)

    @klang("surf_hoch", 1, -12, 0.0)
    def _(i):
        s = 1.3; n = int(s * SR); wind = weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 500), (0.2, 2600), (1, 900)]), 1.3) + 0.4 * wandernd(rausch(s), bogen(n, [(0, 1500), (0.2, 6000), (1, 2200)]), 1.6)) * bogen(n, [(0, 0), (0.05, 1), (0.5, 0.6), (1, 0)]))
        pfeif = ton(bogen(n, [(0, 262), (0.5, 1046.5), (1, 1318.5)]) * (1 + 0.008 * ton(np.full(n, 7.0)))) * bogen(n, [(0, 0), (0.1, 1), (0.5, 0.5), (1, 0)])
        return raum2(mische((0, blase(196, 0.4, 0.02, 0.35, 0.2, 0.2, 0.9, 0.5, 0.9), 1.3), (0, wind, 1.0), (0, pfeif, 0.22)), 1.0, 0.13, 5000)

    @klang("surf", 1, -23, 0, True)
    def _(i):
        s = 6.0; y = kreis_rausch(s, lambda f: glocke(f, 520, 0.9) + 0.4 * glocke(f, 1900, 0.7)) * (0.7 + 0.2 * kreis_welle(s, 4, zf(0, 6)) + 0.1 * kreis_welle(s, 13, zf(0, 6)))
        juchz = tief(mund("juhuu", [(0, 523), (0.4, 880), (1, 659)], 1.15, 0.8), 2600); kreis_dazu(y, 2.6, juchz / np.std(juchz), 0.45)
        return y

    # ---------- Laufsauger ----------
    @klang("laeufer_schritt", 4, -13, 0.03)
    def _(i):
        # Klick wie ein Kugelschreiber, Zisch, dann der Stampfer
        f = [65.4, 73.4, 61.7, 69.3][i]; klick = mische((0, moden(0.05, [(2600, 1, 0.004), (4700, 0.6, 0.002), (900, 0.7, 0.006)], 0.0002), 1), (0.04, moden(0.05, [(1900, 1, 0.004), (3500, 0.5, 0.002)], 0.0002), 0.7))
        n = int(0.5 * SR); stampf = saettigen(ton(f * (1 + 2.6 * np.exp(-np.arange(n) / SR / 0.018))) * huelle(n, 0.001, 0.12), 2.2) + 0.7 * resonanz(rausch(0.5), 290, 2.5) * huelle(n, 0.0008, 0.035)
        return raum2(dicht(mische((0, klick, 0.5), (0.05, band(rausch(0.09), 1500, 6000) * bogen(int(0.09 * SR), [(0, 0), (0.6, 1), (1, 0)]), 0.18), (0.13, stampf, 1.3), (0.13, knack(700, 5000, 0.006), 0.7), (0.15, koernig(0.3, 60, lambda u: tupf(zf(700, 2600), 0.004) * zf(0.1, 0.6), lambda u: 1 - u), 0.5)), 1.4), 0.7, 0.12, 4200)

    @klang("laeufer_motor", 1, -23, 0, True)
    def _(i):
        # Ein Staubsauger, der Bass singt: C2 mit Vokalen
        s = 4.0; n = int(s * SR); t = np.arange(n) / SR; f = 65.5
        y = sum(np.sin(2 * np.pi * f * k * t + k) / k ** 0.8 for k in range(1, 40)); a = kreis_filter(y, lambda q: glocke(q, 420, 0.35) + 0.5 * glocke(q, 820, 0.3) + 0.12 * glocke(q, 2500, 0.4)); o = kreis_filter(y, lambda q: glocke(q, 300, 0.35) + 0.25 * glocke(q, 650, 0.3) + 0.06 * glocke(q, 2300, 0.4))
        m = 0.5 + 0.5 * kreis_welle(s, 4); y = a / np.std(a) * m + o / np.std(o) * (1 - m)
        return y * 0.8 + 0.6 * np.sin(2 * np.pi * f * t) + kreis_rausch(s, lambda q: glocke(q, 1500, 0.8)) * 0.16 * (0.8 + 0.2 * kreis_welle(s, 8))

    @klang("laeufer_huch", 1, -15, 0.02)
    def _(i): return raum2(mische((0, mund("huiiI", [(0, 330), (0.35, 784), (0.7, 988), (1, 700)], 1.1, 0.75, 0.2), 1.0), (0.1, ballon(700, 1250, 0.3), 0.3)), 0.7, 0.13, 5000)

    # ---------- Bohne ----------
    @klang("bohne_schuss", 1, -11.5, 0.0)
    def _(i):
        n = int(0.7 * SR); pf = weit(lambda: wandernd(rausch(0.7), bogen(n, [(0, 3200), (0.2, 1200), (1, 400)]), 1.0) * huelle(n, 0.004, 0.18))
        return raum2(dicht(mische((0, blase(147, 0.4, 0.02, 0.35, 0, 0.2, 1.0, 0.6, 1.0), 1.5), (0, pf, 1.5), (0, knack(900, 7000, 0.008), 1.0), (0, saettigen(ton(np.linspace(260, 48, n)) * huelle(n, 0.001, 0.15), 2.2), 1.1), (0.02, tuba(98, 0.4, 0.8) * huelle(int(0.4 * SR), 0.004, 0.12), 0.5)), 1.7), 1.0, 0.14, 4200)

    @klang("bohne_klappert", 1, -17, 0.0)
    def _(i):
        # Murmel im Rohr, immer weiter weg: das Rohr wird länger, die Töne dumpfer, die Pausen größer
        t = []; a = 0.0; k = 0
        while a < 4.6:
            u = a / 4.6; f = [523, 659, 784, 587, 880][k % 5] * (1 + 0.25 * u); x = moden(0.25, [(f, 1, 0.05), (f * 2.4, 0.6, 0.03), (f * 4.6, 0.4, 0.012)], 0.0002)
            t.append((a, seite(tief(x, 7000 * (1 - u) ** 2 + 500, 1), 0.7 * (-1) ** k * (1 - u)), (1 - u) ** 1.7 + 0.03)); a += 0.07 + 0.14 * u + zf(0, 0.05); k += 1
        return raum2(mische(*t), 2.4, 0.35, 2600)

    @klang("bohne_glupp", 1, -21, 0.0)
    def _(i): return raum2(tief(blase(247, 0.3, 0.03, 0.35, 0, 0.14, 0.4, 0.9, 0.4), 1500), 3.0, 0.5, 1800)

    @klang("bauch_rumpelt", 1, -13, 0.0)
    def _(i):
        # Zwölf Sekunden: gluckert hoch oben los, wandert herunter, kommt an und drückt gegen die Sohlen
        s = 12.0; n = int(s * SR); hoehe = bogen(n, [(0, 520), (0.5, 210), (0.9, 85), (1, 70)]); laut = bogen(n, [(0, 0), (0.08, 0.12), (0.5, 0.25), (0.8, 0.55), (0.94, 1.0), (1, 0)]); wabbel = 0.5 + 0.5 * ton(bogen(n, [(0, 6), (0.7, 9), (1, 15)]))
        roll = weit(lambda: (wandernd(rausch(s), hoehe, 3) * 1.6 + 0.4 * wandernd(rausch(s), hoehe * 3.1, 3)) * (0.35 + 0.65 * wabbel)); roll = roll / np.sqrt(np.maximum(tief(np.mean(roll ** 2, axis=1), 0.7, 1), 1e-6))[:, None] * laut[:, None]; teile = []; a = 0.3
        while a < 11.4:
            u = a / s; f = 480 * (1 - u) ** 1.2 + 90; teile.append((a, seite(blase(f * zf(0.85, 1.2), 0.22, 0.02, 0.4, 0.1, 0.11, 0.5, 0.7, 0.7), 0.8 * np.sin(a * 3)), 0.5 + 1.2 * u * u)); a += zf(0.16, 0.5)
        return raum2(mische((0, roll, 1.0), *teile), 1.4, 0.14, 3800)

    @klang("presse_mega", 3, -11, 0.0, duckt=0.6)
    def _(i):
        # Drei Backen, drei Töne, dann zischt die Glut
        g = [0, 2, 4][i]; z = weit(lambda: hoch(rausch(0.9), 2600) * bogen(int(0.9 * SR), [(0, 0), (0.05, 1), (0.4, 0.4), (1, 0)]))
        backen = [(0.17 * k, mische((0, moden(0.6, [(hz(h + g - 12), 1, 0.12), (hz(h + g), 0.7, 0.10), (hz(h + g) * 2.7, 0.35, 0.04)], 0.0003), 0.9), (0, knack(900, 6500, 0.006), 0.8), (0, ton(np.linspace(230, 70, 6000)) * huelle(6000, 0.001, 0.06), 1.2)), 0.7 + 0.15 * k) for k, h in enumerate((0, 4, 7))]
        return raum2(dicht(mische(*backen, (0.52, knall(58, 0.8, 2.0, 0.8), 0.9), (0.53, z, 0.30), *[(0.55 + 0.03 * k, seite(kalimba(hz(h + g + 12), 1.0), p), 0.3) for k, (h, p) in enumerate(((0, -.5), (4, .5), (7, 0), (12, .3)))]), 1.4), 0.9, 0.13, 5200)

    # ---------- Der Akkord ----------
    for k in range(5):
        @klang("korken_rein_%d" % k, 1, -13, 0.0)
        def _(i, k=k):
            n = int(0.4 * SR); f = SCHLOT[k]
            return raum2(dicht(mische((0, holz(f * 1.5, 0.2), 1.0), (0, knack(900, 6500, 0.007), 1.8), (0, saettigen(ton(np.linspace(300, 65, n)) * huelle(n, 0.001, 0.1), 2.2), 0.8), (0, holz(f * 4, 0.12, 1.5), 1.2), (0.03, ballon(f * 1.5, f * 2, 0.16), 0.5), (0.12, tuba(f, 0.4, 0.8) * bogen(n, [(0, 0), (0.3, 1), (1, 0)]), 0.5)), 1.5), 0.9, 0.13, 4200)

    for k in range(5):
        @klang("schlot_brummt_%d" % k, 1, -28 - 0.5 * k, 0, schleife=True, gruppe="schlote")
        def _(i, k=k):
            # Derselbe Ton unter Druck: er zittert und will heraus
            s = 4.0; n = int(s * SR); t = np.arange(n) / SR; f = round(SCHLOT[k] * s) / s; zit = 1 + 0.35 * kreis_welle(s, 46 + 6 * k) + 0.2 * kreis_welle(s, 5 + k)
            y = saettigen(sum(np.sin(2 * np.pi * f * h * t + h) / h ** 1.1 for h in range(1, 12)), 1.5) * zit
            return y * 0.6 + kreis_rausch(s, lambda q: glocke(q, f * 4, 0.6)) * 0.22 * zit

    @klang("schnur_brennt", 1, -23, 0, True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 4800, 0.6)) * 0.16 * (0.75 + 0.25 * kreis_welle(s, 7))
        for _ in range(330): kreis_dazu(y, zf(0, s), tupf(zf(2200, 6500), zf(0.001, 0.003)), zf(0.05, 1) ** 2 * 1.6)
        for _ in range(12): kreis_dazu(y, zf(0, s), kalimba(penta(int(zf(5, 12))), 0.3, 0.6), zf(0.05, 0.16))
        return y

    @klang("orgel_akkord", 1, -6.5, 0.0, bus="Nieser", duckt=0.0)
    def _(i):
        # Fünf Töne nacheinander in einer halben Sekunde, dann steht volles C-Dur, atmet, wächst noch einmal und verhallt in sechs Sekunden
        s = 9.0; teile = []
        for k, f in enumerate(SCHLOT + [523.25, 659.25, 783.99]):
            a = 0.10 * min(k, 5); n = int((s - a) * SR); teile.append((a, orgel(f, n, 1.0 if k < 5 else 0.6) * bogen(n, [(0, 0), (0.02, 0.85), (0.15, 0.75), (0.55, 1.0), (0.9, 0.9), (1, 0)])[:, None], [.8, .75, .7, .6, .6, .35, .28, .28][k]))
        n = int(s * SR); sub = seite(ton(np.full(n, 65.4)) + 0.6 * ton(np.full(n, 32.7)), 0) * bogen(n, [(0, 0), (0.03, 1), (0.9, 0.9), (1, 0)])[:, None]
        wind = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 500), (0.05, 2600), (1, 700)]), 0.9) * bogen(n, [(0, 0), (0.02, 1), (0.2, 0.25), (1, 0)]))
        korken = [(0.10 * k, blase(SCHLOT[k] * 1.5, 0.3, 0.02, 0.35, 0.1, 0.16, 1.2, 0.8, 0.9), 3.0) for k in range(5)]
        y = mische(*teile, (0, sub, 0.7), (0, wind, 1.8), *korken); y = y + 1.2 * np.stack([hoch(y[:, 0], 900, 1), hoch(y[:, 1], 900, 1)], 1) # strahlen soll er, nicht brummen
        return raum2(dicht(y, 1.5), 6.0, 0.55, 5200)
