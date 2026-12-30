"""Saugen, Schlucken, Schießen: die Klänge, die man am häufigsten hört. Wird von klaenge.py geladen.
Aufbau jedes Schluckers: Schnalzer (hell, 5 ms) + Ton (mittel) + Bauch (tief). Erst alle drei zusammen fühlen sich nach etwas an.
Der Ton steigt im Spiel mit dem Füllstand des Tanks auf einer C-Dur-Fünftonleiter (siehe sogklang.gd)."""
from bausteine import *

C5 = 523.25

def anmelden(klang):
    # ---------- Schlucken ----------
    @klang("plopp_klein", 8, -21.5, 0.01, bus="Hand")
    def _(i):
        x = blase(C5, 0.17, [0.010, 0.013, 0.008, 0.016, 0.011, 0.009, 0.014, 0.012][i], [0.52, 0.45, 0.6, 0.42, 0.55, 0.5, 0.48, 0.58][i],
                  [0.0, 0.10, 0.05, 0.16, 0.0, 0.08, 0.12, 0.04][i], [0.075, 0.09, 0.07, 0.095, 0.08, 0.075, 0.09, 0.07][i], 0.5 + 0.05 * (i % 3), 0.62, 0.35)
        return schlauch(x, 0.25)

    @klang("plopp_gross", 5, -18.5, 0.02, bus="Hand")
    def _(i):
        # ein ganzer Brocken Fussel: erst drückt er sich in die Düse, dann GLOPP
        s = 0.34; n = int(s * SR); m = int(0.055 * SR)
        druck = wandernd(rausch(0.055), np.linspace(420, 1500, m), 3) * bogen(m, [(0, 0), (0.85, 1), (1, 0.2)])
        p = blase([262, 294, 247, 277, 233][i], 0.3, 0.022, 0.42, 0.22, 0.2, 0.6, 1.15, 0.6)
        nach = blase([523, 587, 494, 554, 466][i], 0.14, 0.01, 0.6, 0.1, 0.07, 0.25, 0.1, 0.2)
        return schlauch(mische((0, druck, 0.5), (0.045, p, 1.0), (0.13, nach, 0.28)), 0.32, 1.4)

    @klang("plopp_ton", 4, -26, 0.0, bus="Hand")
    def _(i):
        # das Daumenklavier unter jedem betonten Schlucker, trägt die steigende Leiter
        x = kalimba(C5, 0.45, [1.0, 0.7, 1.2, 0.85][i]) # kurz gedämpft, damit zwischen zwei Plopps Luft bleibt
        return schlauch(x * np.exp(-zeit(len(x) / SR + 0.001)[:len(x)] / 0.09), 0.2, 1.8)

    # Womit der Mund voll ist: je Schicht ein eigener Stoff, der zusammen mit dem Plopp klingt
    @klang("schluck_faden", 5, -27, 0.05, bus="Hand")
    def _(i):
        s = 0.12; n = int(s * SR); t = np.linspace(0, 1, n)
        zip_ = wandernd(rausch(s), 1100 + (3800 + 300 * i) * t ** 1.6, 5) * bogen(n, [(0, 0), (0.2, 0.7), (0.8, 1), (1, 0)])
        zahn = 0.45 + 0.55 * (ton(120 + 260 * t) > 0)
        return schlauch(mische((0, zip_ * zahn, 1.0), (0.09, band(rausch(0.02), 2500, 8000) * huelle(int(0.02 * SR), 0.0003, 0.006), 0.9)), 0.2)

    @klang("schluck_kruemel", 6, -24.5, 0.06, bus="Hand")
    def _(i):
        # knusprig: viele winzige Brüche, ein Biss vorneweg
        k = koernig(0.1, 330, lambda u: moden(0.03, [(rng.uniform(900, 2400), 1, 0.003), (rng.uniform(3000, 6800), 0.8, 0.0018)], 0.0001) * rng.uniform(0.2, 1) ** 1.5, lambda u: (1 - u) ** 1.3)
        biss = moden(0.05, [(620 + 45 * i, 1, 0.007), (1480, 0.7, 0.004), (4100, 0.5, 0.002)], 0.0002)
        return mische((0, biss, 0.9), (0.002, k, 1.0))[:int(0.17 * SR)]

    @klang("schluck_schlamm", 6, -23.5, 0.05, bus="Hand")
    def _(i):
        # nasses Schlürfen, dann ein dicker Tropfen
        s = 0.16; n = int(s * SR); t = np.linspace(0, 1, n)
        nass = wandernd(rausch(s) * (0.4 + 0.6 * (ton(np.linspace(34, 80, n)) > -0.2)), 340 + 900 * t ** 1.5 + 60 * i, 6) * bogen(n, [(0, 0), (0.25, 1), (0.8, 0.8), (1, 0)])
        return schlauch(mische((0, nass, 1.0), (0.1, blase(330 + 22 * i, 0.16, 0.02, 0.4, 0.5, 0.12, 0.2, 0.5, 0.3), 0.75)), 0.3, 1.3)

    @klang("schluck_gummi", 5, -23.5, 0.05, bus="Hand")
    def _(i):
        # Kaugummi schmatzt: zwei Lippen lösen sich, kurz danach federt es
        a = blase(700 + 50 * i, 0.09, 0.006, 0.4, 0.1, 0.05, 0.9, 0.1, 0.8)
        m = int(0.2 * SR); f = bogen(m, [(0, 210), (0.12, 420 + 20 * i), (1, 250)]) * (1 + 0.08 * ton(np.linspace(32, 20, m)))
        return schlauch(mische((0, a, 0.9), (0.045, a, 0.5), (0.05, saettigen(ton(f) * huelle(m, 0.003, 0.14), 1.6), 0.55)), 0.25)

    @klang("schluck_muenze", 6, -25, 0.01, bus="Hand")
    def _(i):
        f = [2093, 2349.3, 2637, 3136, 2093, 2637][i]
        k = moden(0.4, [(f, 1, 0.07), (f * 1.006, 0.6, 0.06), (f * 2.32, 0.5, 0.035), (f * 3.87, 0.3, 0.018)], 0.0003)
        return schlauch(mische((0, k, 1.0), (0.028 + 0.004 * i, k, 0.5), (0.062, k, 0.25)), 0.25, 1.6)

    @klang("schluck_kristall", 6, -25, 0.0, bus="Hand")
    def _(i):
        f = [1046.5, 1174.7, 1318.5, 1568, 1760, 2093][i]
        k = moden(0.9, [(f, 1, 0.2), (f * 1.003, 0.6, 0.18), (f * 2.76, 0.35, 0.08), (f * 5.4, 0.16, 0.03)], 0.0006)
        fein = koernig(0.06, 260, lambda u: moden(0.03, [(rng.uniform(4000, 9000), 1, 0.004)], 0.0001) * rng.random(), lambda u: 1 - u)
        return mische((0, schlauch(k, 0.25, 1.8), 1.0), (0, fein, 0.35))

    @klang("aufheben", 5, -23, 0.05, bus="Hand")
    def _(i):
        # die Hand drückt in warme Wolle: Knirschen der Fasern, weicher Griff, winziger Plopp
        s = 0.17; n = int(s * SR)
        wolle = koernig(0.09, 420, lambda u: band(rausch(0.006), 1500, 6000) * huelle(int(0.006 * SR), 0.0003, 0.002) * rng.uniform(0.2, 1), lambda u: np.sin(np.pi * u))
        griff = ton(np.linspace(190, 96, n)) * huelle(n, 0.007, 0.09) + tief(rausch(s), 700) * huelle(n, 0.01, 0.06) * 1.3
        return mische((0, wolle, 0.75), (0, griff, 0.9), (0.075, blase([440, 494, 392, 523, 466][i], 0.12, 0.01, 0.55, 0.1, 0.07, 0.25, 0.3, 0.2), 0.5))

    # ---------- Der Sauger selbst ----------
    @klang("sauger", 1, -29.5, 0, True, bus="Hand")
    def _(i):
        # Warmer Luftstrom statt Brummen: weiches Rauschen mit drei Rohr-Resonanzen in G und C, darunter leise der Motor
        s = 4.0; n = int(s * SR); t = np.arange(n) / SR
        def luft():
            return kreis_rausch(s, lambda f: (f / 300) ** -0.62 * (f > 90) / (1 + (f / 5200) ** 4) * (1 + 2.0 * glocke(f, 392, 0.16) + 1.7 * glocke(f, 784, 0.13) + 1.0 * glocke(f, 1568, 0.12)))
        atem = 0.93 + 0.07 * kreis_welle(s, 27) * (0.6 + 0.4 * kreis_welle(s, 5))
        motor = sum(a * np.sin(2 * np.pi * f * t + p + 0.12 * np.sin(2 * np.pi * 6 * t)) for f, a, p in ((65.5, 1.0, 0), (131, 0.85, 1.1), (196.5, 0.45, 2.0), (262, 0.32, 0.4), (393, 0.16, 2.7), (524, 0.09, 1.9)))
        turbine = 0.045 * np.sin(2 * np.pi * 1048 * t + 0.5 * np.sin(2 * np.pi * 4.5 * t)) * (0.8 + 0.2 * kreis_welle(s, 3))
        mitte = motor * 0.36 + turbine
        return zwei(luft() * atem * 0.62 + mitte, luft() * atem * 0.62 + mitte)

    @klang("sauger_zug", 1, -32, 0, True, bus="Hand")
    def _(i):
        # kommt dazu, sobald etwas in den Sog gerät: heller, dichter, mit feuchtem Flattern an der Düse
        s = 3.0
        def luft(ph):
            flattern = 0.72 + 0.28 * np.clip(kreis_welle(s, 69, ph) * 1.6, -1, 1) * (0.6 + 0.4 * kreis_welle(s, 7, ph))
            return kreis_rausch(s, lambda f: glocke(f, 1250, 0.55) + 0.55 * glocke(f, 2700, 0.5) + 0.22 * glocke(f, 5600, 0.6)) * flattern
        return zwei(luft(0.0), luft(0.9))

    @klang("sauger_futter", 1, -33, 0, True, bus="Hand")
    def _(i):
        # das Gerassel im Schlauch, wenn richtig viel kommt: dichter Regen aus kleinen weichen Schluckern
        s = 4.0; y = np.zeros((int(s * SR), 2))
        for k in range(230):
            f = C5 * 2 ** (rng.choice([-12, -8, -5, 0, 2, 4, 7]) / 12) * rng.uniform(0.98, 1.02)
            x = blase(f, 0.09, rng.uniform(0.006, 0.013), rng.uniform(0.45, 0.65), 0.1, rng.uniform(0.04, 0.08), rng.uniform(0.2, 0.7), 0.3, 0.5)
            wo = (k + rng.uniform(-0.45, 0.45)) * s / 230; g = rng.uniform(0.25, 1.0) ** 1.5; p = rng.uniform(-0.6, 0.6)
            for c in (0, 1): kreis_dazu(y[:, c], wo + c * 0.0004 * p, x, g * np.sqrt((1 + (p if c else -p)) / 2))
        return y

    @klang("sauger_an", 2, -23, 0.02, bus="Hand")
    def _(i):
        s = 0.5; n = int(s * SR)
        klack = moden(0.1, [(760 + 40 * i, 1, 0.009), (1900, 0.7, 0.005), (3900, 0.35, 0.003)], 0.0002)
        hoch_ = wandernd(rausch(s), bogen(n, [(0, 180), (0.6, 1300), (1, 1500)]), 1.6) * bogen(n, [(0, 0), (0.45, 1), (1, 0)])
        dreh = ton(bogen(n, [(0, 42), (0.6, 131), (1, 131)])) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])
        return schlauch(mische((0, klack, 0.75), (0.015, hoch_, 0.9), (0.01, dreh, 0.6)), 0.25, 1.5)

    @klang("sauger_aus", 2, -25, 0.02, bus="Hand")
    def _(i):
        # läuft aus und seufzt zufrieden
        s = 0.95; n = int(s * SR)
        fall = wandernd(rausch(s), bogen(n, [(0, 1300), (0.5, 520), (1, 220)]), 1.8) * bogen(n, [(0, 0.8), (0.1, 1), (0.55, 0.35), (1, 0)])
        dreh = saettigen(ton(bogen(n, [(0, 131), (1, 38)])), 1.4) * bogen(n, [(0, 0.7), (0.6, 0.35), (1, 0)])
        return schlauch(mische((0, fall, 1.0), (0, dreh, 0.45), (0.0, moden(0.08, [(520 + 30 * i, 1, 0.008), (1500, 0.5, 0.004)]), 0.5)), 0.25, 1.5)

    @klang("tank_voll", 2, -17, 0.0, bus="Hand")
    def _(i):
        # der letzte Bissen: Pfropfen sitzt, Deckel hüpft, dann "Satt!" als warmer Dreiklang nach oben
        zu = blase(156, 0.42, 0.03, 0.4, 0.1, 0.3, 0.9, 1.5, 0.9); m = int(0.3 * SR)
        pfft = wandernd(rausch(0.3), bogen(m, [(0, 3000), (0.4, 1300), (1, 500)]), 1.6) * bogen(m, [(0, 0), (0.06, 1), (0.4, 0.4), (1, 0)])
        deckel = lambda g: moden(0.12, [(1180, 1, 0.012), (2290, 0.6, 0.009), (3850, 0.35, 0.006)], 0.0003) * g
        teile = [(0, zu, 1.0), (0.02, pfft, 0.4)] + [(w, deckel(0.36 - 0.06 * k), 1.0) for k, w in enumerate((0.10, 0.17, 0.222, 0.258))]
        for k, h in enumerate(((0, 4, 7, 12), (0, 7, 12, 16))[i]): teile.append((0.20 + 0.055 * k, kalimba(C5 * 2 ** (h / 12), 1.3, 0.9), 0.42 + 0.05 * k))
        return raum2(mische(*teile), 0.7, 0.16)

    @klang("tank_leer", 2, -23, 0.02, bus="Hand")
    def _(i):
        # nur noch Luft: ein hohles Pff, dann tippt die Klappe zu
        s = 0.3; n = int(s * SR)
        luft = wandernd(rausch(s), bogen(n, [(0, 2600), (0.3, 1500), (1, 500)]), 1.5) * bogen(n, [(0, 0), (0.08, 1), (0.5, 0.4), (1, 0)])
        klappe = moden(0.12, [(310 + 25 * i, 1, 0.018), (720, 0.6, 0.01), (1650, 0.3, 0.005)], 0.0004)
        return schlauch(mische((0, luft, 1.0), (0.2, klappe, 0.8), (0.265, klappe, 0.35)), 0.3, 1.6)

    # ---------- Schießen und Treffen ----------
    @klang("schuss", 7, -22, 0.02, bus="Hand")
    def _(i):
        # Pomf! Filzkorken aus einem weichen Rohr
        s = 0.17; n = int(s * SR); t = np.arange(n) / SR
        bauch = ton(78 + (290 + 14 * i) * np.exp(-t / 0.011)) * huelle(n, 0.0009, 0.10)
        rohr = resonanz(rausch(s), 540 + 38 * i, 4) * huelle(n, 0.0006, 0.022) * 1.9
        klick = band(rausch(s), 1600, 7000) * huelle(n, 0.0002, 0.006) * 0.55
        luft = wandernd(rausch(s), np.linspace(3200, 700, n), 1.4) * bogen(n, [(0, 0), (0.12, 1), (0.6, 0.1), (1, 0)]) * 0.3
        return schlauch(saettigen(bauch * 1.1 + rohr + klick + luft, 1.6), 0.26, 1.2)

    @klang("schuss_strom", 1, -33, 0, True, bus="Hand")
    def _(i):
        # der Luftstrahl hinter einer langen Salve
        s = 3.0
        def luft(ph): return kreis_rausch(s, lambda f: glocke(f, 520, 0.7) + 0.6 * glocke(f, 1700, 0.7) + 0.2 * glocke(f, 4800, 0.6)) * (0.7 + 0.3 * kreis_welle(s, 45, ph))
        return zwei(luft(0), luft(1.2))

    @klang("werfen", 5, -25, 0.05, bus="Hand")
    def _(i):
        s = 0.22; n = int(s * SR)
        wusch = wandernd(rausch(s), bogen(n, [(0, 450), (0.35, 1700 + 160 * i), (1, 480)]), 2.4) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])
        return schlauch(mische((0, wusch, 1.0), (0.0, ton(np.linspace(210, 90, n)) * huelle(n, 0.004, 0.07), 0.55)), 0.2)

    @klang("trichter_fump", 7, -25, 0.05, bus="Welt")
    def _(i):
        # weich in Filz gelandet
        s = 0.2; n = int(s * SR); t = np.arange(n) / SR
        return ton(92 + 130 * np.exp(-t / 0.014)) * huelle(n, 0.0014, 0.10) + tief(rausch(s), 900) * huelle(n, 0.001, 0.035) * 1.1 + band(rausch(s), 1500, 5000) * huelle(n, 0.0005, 0.007) * 0.35

    @klang("muenz_strom", 1, -34, 0, True, bus="Welt")
    def _(i):
        # Kleingeld läuft in die Schale: gestimmt, damit aus viel Geld eine Spieluhr wird und kein Lärm
        s = 5.0; y = np.zeros(int(s * SR)); P = [1568, 1760, 2093, 2349.3, 2637, 3136]
        for k in range(120):
            f = P[int(rng.integers(6))]; m = moden(0.35, [(f, 1, 0.06), (f * 1.006, 0.6, 0.055), (f * 2.32, 0.45, 0.03), (f * 3.87, 0.2, 0.015)], 0.0003)
            kreis_dazu(y, (k + rng.random()) * s / 120, m, rng.uniform(0.15, 1) ** 1.6)
        return y + kreis_rausch(s, lambda f: glocke(f, 3600, 0.6)) * 0.03

    @klang("muenze", 6, -29, 0.0, bus="Welt")
    def _(i):
        f = [1568, 1760, 2093, 2349.3, 2637, 3136][i]
        k = moden(0.5, [(f, 1, 0.10), (f * 1.005, 0.7, 0.09), (f * 2.32, 0.5, 0.05), (f * 3.87, 0.3, 0.025), (f * 5.6, 0.12, 0.012)], 0.0003)
        return raum(mische((0, k, 1), (0.05 + 0.006 * i, k, 0.42), (0.09 + 0.004 * i, k, 0.18)), 0.35, 0.10, 6500)

    def kasse(noten, regen, tiefe):
        """Ka-tsching: Taste, Glocke, Schublade, Kleingeld. Je größer die Salve, desto mehr davon."""
        taste = moden(0.09, [(480, 1, 0.012), (1250, 0.8, 0.007), (3100, 0.5, 0.004)], 0.0002)
        m = int(0.16 * SR); lade = wandernd(rausch(0.16), np.linspace(500, 1700, m), 2) * bogen(m, [(0, 0), (0.8, 1), (1, 0)])
        teile = [(0, taste, 0.9), (0.0, lade, 0.35), (0.15, taste, 0.7), (0.15, ton(np.linspace(170, 70, 7000)) * huelle(7000, 0.001, 0.09), tiefe)]
        for k, h in enumerate(noten):
            f = C5 * 2 * 2 ** (h / 12)
            teile.append((0.15 + 0.045 * k, moden(1.6, [(f, 1, 0.32), (f * 1.004, 0.6, 0.3), (f * 2.76, 0.35, 0.12), (f * 5.4, 0.16, 0.05)], 0.0006), 0.34))
        def pling(u):
            f = rng.choice([1568, 1760, 2093, 2349.3, 2637, 3136]); return moden(0.3, [(f, 1, 0.05), (f * 2.32, 0.45, 0.03), (f * 3.87, 0.2, 0.015)], 0.0003) * rng.uniform(0.2, 1)
        if regen: teile.append((0.2, koernig(regen, 46, pling, lambda u: (1 - u) ** 1.2), 0.30))
        return raum2(mische(*teile), 0.8, 0.16, 5200)

    @klang("kasse_klein", 2, -21, 0.0, bus="Welt")
    def _(i): return kasse(((0, 7), (4, 7))[i], 0.35, 0.5)

    @klang("kasse_gross", 2, -17, 0.0, bus="Welt")
    def _(i): return kasse(((0, 4, 7, 12), (0, 7, 12, 16))[i], 1.1, 0.9)

    @klang("nest_schluck", 3, -15, 0.02, bus="Hand")
    def _(i):
        # Der große Schluck: Backen werden voll, Schlauch wölbt sich, GLUMM, und oben kullert der Rest hinterher
        s = 0.55; n = int(s * SR); t = np.linspace(0, 1, n)
        fl = 0.45 + 0.55 * (ton(16 + 46 * t) > -0.3)
        sog = wandernd(rausch(s) * fl, 320 + 1500 * t ** 2.2, 4) * bogen(n, [(0, 0), (0.88, 1), (1, 0)])
        glumm = blase([131, 147, 117][i], 0.55, 0.035, 0.36, 0.35, 0.36, 0.7, 1.8, 0.9)
        teile = [(0, schlauch(sog, 0.35, 1.4), 0.75), (s - 0.03, glumm, 1.0), (s + 0.17, blase([196, 220, 175][i], 0.3, 0.02, 0.45, 0.3, 0.2, 0.3, 0.8, 0.5), 0.45)]
        for k, h in enumerate([0, 4, 7, 9, 12, 16]):
            teile.append((s + 0.09 + k * 0.05, schlauch(blase(C5 * 2 ** (h / 12), 0.13, 0.01, 0.55, 0.05, 0.09, 0.4, 0.3, 0.3), 0.3), 0.3))
            teile.append((s + 0.09 + k * 0.05, kalimba(C5 * 2 ** (h / 12), 0.7), 0.13))
        return raum2(mische(*teile), 0.5, 0.14, 3600)

    @klang("fussel_faellt", 5, -31, 0.08, bus="Welt")
    def _(i):
        s = 0.12; n = int(s * SR)
        return tief(rausch(s), 1100) * huelle(n, 0.002, 0.03) + ton(np.linspace(230, 120, n)) * huelle(n, 0.002, 0.05) * 0.6
