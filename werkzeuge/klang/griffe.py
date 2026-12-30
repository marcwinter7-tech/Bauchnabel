"""Alles, was man selbst anfasst oder sich verdient: Schere, Rasierer, Hammer, Kekse, Schritte, Kaufen, Funde, Pressen.
Wird von klaenge.py geladen. Regel für jeden Treffer: heller Anschlag in den ersten 10 ms, Körper in der Mitte, Druck unten, dann Nachspiel."""
from bausteine import *

C5 = 523.25
def hz(h): return C5 * 2 ** (h / 12)
def zf(a, b): return rng.uniform(a, b)

def druck(von, bis, s=0.12, fall=0.012):
    n = int(s * SR); t = np.arange(n) / SR
    return ton(bis + (von - bis) * np.exp(-t / fall)) * huelle(n, 0.0009, s * 0.8)

def schnalz(lo, hi, ab, s=0.05): return band(rausch(s), lo, hi) * huelle(int(s * SR), 0.0002, ab)

def faser(s, n, lo=1400, hi=6500):
    """Einzelne Fasern reißen: knisternd, erst dicht, dann dünn."""
    return koernig(s, n / s, lambda u: schnalz(lo, hi, zf(0.002, 0.007), 0.012) * zf(0.2, 1) ** 1.4, lambda u: (1 - u) ** 0.8)

def bruch(gross=1.0):
    """Ein Stück Gebäck bricht: trockener Knack mit Hohlraum."""
    f = zf(700, 2300) / gross; s = 0.07 * gross
    return moden(s, [(f, 1, 0.010 * gross), (f * 1.7, 0.7, 0.007 * gross), (f * 2.9, 0.5, 0.004 * gross), (f * 5.1, 0.3, 0.002)], 0.0002) + schnalz(1500 / gross ** 0.5, 8000, 0.007 * gross, s) * 0.9

def glocke_warm(f, s=1.8, lang=1.0):
    """Zwischen Daumenklavier und Glöckchen, für alles Verdiente."""
    a = 0.42 * lang * (C5 / f) ** 0.4
    return moden(s, [(f, 1, a), (f * 1.003, 0.5, a * 0.9), (f * 2.003, 0.2, a * 0.6), (f * 3.01, 0.07, a * 0.4), (f * 5.4, 0.12, 0.05), (f * 8.9, 0.05, 0.02)], 0.001)

def lauf(noten, abstand, laut=0.4, lang=1.0):
    y = np.zeros((1, 2)); teile = []
    for k, h in enumerate(noten):
        p = 0.5 + 0.28 * np.sin(k * 2.1); x = glocke_warm(hz(h), 1.9, lang)
        teile.append((k * abstand, zwei(x * np.sqrt(1 - p), x * np.sqrt(p)) * 1.4, laut))
    return teile

def anmelden(klang):
    # ---------- Haare ----------
    @klang("schere", 5, -20.5, 0.025, bus="Hand")
    def _(i):
        # Schnnn-ZACK: Klingen gleiten aneinander, der Biss sitzt trocken, das Haar reißt knackig, Stahl singt nach
        a = 0.075; na = int(a * SR)
        gleiten = wandernd(rausch(a), np.linspace(2300, 6200, na), 5) * bogen(na, [(0, 0), (0.75, 1), (1, 0.7)])
        zack = mische((0, schnalz(1800, 9000, 0.006), 1.5), (0, moden(0.1, [(1180 + 30 * i, 1, 0.010), (2450, 0.8, 0.007), (4300, 0.6, 0.004)], 0.0002), 0.9), (0, druck(330, 105, 0.14), 1.3))
        stahl = moden(0.7, [(2790 + 36 * i, 0.55, 0.17), (4160, 0.4, 0.12), (5830, 0.25, 0.07)], 0.0006)
        return schlauch(mische((0, gleiten, 0.42), (a, zack, 1.0), (a, stahl, 0.16), (a + 0.004, mono(faser(0.09, 26)), 0.85)), 0.2, 1.4)

    @klang("rasierer", 1, -26, 0, True, bus="Hand")
    def _(i):
        # Haarschneider wie beim Friseur: weiches Summen, darüber feines Prickeln statt Säge
        s = 3.0; n = int(s * SR); t = np.arange(n) / SR; zyk = 98.0
        ph = (t * zyk) % 1.0
        takt = np.exp(-ph / 0.07) - 0.6 * np.exp(-((ph - 0.5) % 1.0) / 0.09)
        korpus = kreis_filter(takt, lambda f: 1.0 * glocke(f, 210, 0.6) + 0.42 * glocke(f, 900, 0.5) + 0.2 * glocke(f, 2900, 0.6))
        korpus = korpus / np.std(korpus) * (0.93 + 0.07 * kreis_welle(s, 13))
        summen = np.sin(2 * np.pi * zyk * t) + 0.45 * np.sin(2 * np.pi * zyk * 2 * t + 1) + 0.18 * np.sin(2 * np.pi * zyk * 4 * t + 2)
        def prickeln(): return kreis_rausch(s, lambda f: glocke(f, 4600, 0.6) + 0.5 * glocke(f, 2100, 0.5)) * (0.45 + 0.55 * np.exp(-ph / 0.14))
        m = korpus * 0.36 + summen * 0.34
        return zwei(m + prickeln() * 0.24, m + prickeln() * 0.24)

    @klang("haar_knickt", 6, -20, 0.06)
    def _(i):
        # knarrt, knackt, ploppt aus der Pore
        y = koernig(0.14, 120, lambda u: moden(0.03, [(zf(380, 560), 1, 0.012), (zf(1100, 1700), 0.8, 0.006), (zf(2800, 4200), 0.5, 0.003)], 0.0002) * (0.25 + 0.75 * u), lambda u: 0.4 + 0.6 * u, 0.4)
        knack = mische((0, bruch(1.6), 1.0), (0, druck(300, 95, 0.13), 1.2), (0, schnalz(1500, 8000, 0.008), 0.9))
        return raum2(mische((0, y, 0.55), (0.135 + 0.008 * i, knack, 1.0), (0.15, blase(330 + 25 * i, 0.12, 0.012, 0.45, 0.1, 0.08, 0.2, 0.3, 0.2), 0.4)), 0.35, 0.12, 4200)

    @klang("haar_schlaegt_auf", 5, -21, 0.06)
    def _(i):
        # Fwump auf Haut, danach rascheln die Nachbarn
        w = mische((0, druck(210, 72, 0.22, 0.02), 0.8), (0, band(rausch(0.12), 350, 3200) * huelle(int(0.12 * SR), 0.0008, 0.04), 1.5), (0, schnalz(2000, 8000, 0.008), 0.8))
        return raum2(mische((0, w, 1.0), (0.035, faser(0.4, 60, 1800, 7000), 0.32), (0.11, druck(130, 62, 0.14), 0.4)), 0.4, 0.12, 3600)

    @klang("haar_weg", 4, -19, 0.04, bus="Hand")
    def _(i):
        # Pt-FLUTSCH: das Ende peitscht durch die Düse
        m = int(0.16 * SR)
        flutsch = wandernd(rausch(0.16), bogen(m, [(0, 600), (0.7, 3800), (1, 5200)]), 3.2) * bogen(m, [(0, 0), (0.7, 1), (1, 0)])
        return schlauch(mische((0, flutsch, 0.7), (0.13, blase([392, 440, 349, 494][i], 0.2, 0.014, 0.42, 0.18, 0.14, 0.9, 0.9, 0.5), 1.0)), 0.3, 1.3)

    # ---------- Schritte ----------
    @klang("schritt", 7, -31, 0.05, bus="Hand")
    def _(i):
        # Gummistiefel auf warmer Haut: weicher Ballen, ganz leises Lösen
        s = 0.16; n = int(s * SR)
        loesen = wandernd(rausch(s), np.linspace(1100, 2600, n), 6) * bogen(n, [(0, 0), (0.45, 0), (0.6, 0.5), (0.78, 0), (1, 0)])
        return mische((0, druck(150, 66, 0.11), 0.9), (0, band(rausch(s), 260, 1700) * huelle(n, 0.004, 0.045), 0.9), (0, loesen, 0.35), (0.055, band(rausch(0.06), 400, 2200) * huelle(int(0.06 * SR), 0.004, 0.02), 0.4))

    @klang("landen", 4, -23, 0.05, bus="Hand")
    def _(i):
        n = int(0.4 * SR); t = np.arange(n) / SR
        wabbel = ton(54 + 110 * np.exp(-t / 0.022) + 7 * np.sin(2 * np.pi * 12 * t) * np.exp(-t / 0.1)) * huelle(n, 0.002, 0.3)
        return schlauch(mische((0, wabbel, 1.1), (0, band(rausch(0.12), 300, 2600) * huelle(int(0.12 * SR), 0.001, 0.04), 0.9), (0.05, band(rausch(0.1), 500, 3200) * huelle(int(0.1 * SR), 0.004, 0.03), 0.35)), 0.2, 1.4)

    @klang("springen", 4, -28, 0.05, bus="Hand")
    def _(i):
        n = int(0.18 * SR)
        return schlauch(mische((0, wandernd(rausch(0.18), np.linspace(600, 2100, n), 2.2) * bogen(n, [(0, 0), (0.25, 1), (1, 0)]), 0.9), (0, ton(np.linspace(150, 330, n)) * huelle(n, 0.005, 0.1), 0.6)), 0.2)

    @klang("werkzeug_ziehen", 4, -24, 0.04, bus="Hand")
    def _(i):
        n = int(0.2 * SR)
        stoff = wandernd(rausch(0.2), bogen(n, [(0, 700), (0.6, 3000), (1, 1400)]), 2) * bogen(n, [(0, 0), (0.5, 1), (1, 0)])
        klack = mische((0, moden(0.12, [(620 + 30 * i, 1, 0.014), (1530, 0.8, 0.009), (3400, 0.5, 0.005)], 0.0002), 1.0), (0, druck(240, 120, 0.07), 0.8))
        return schlauch(mische((0, stoff, 0.6), (0.15, klack, 0.9), (0.205, klack, 0.45)), 0.25)

    # ---------- Stein, Keks, Lawine ----------
    @klang("hammer_schlag", 6, -17, 0.03, bus="Hand")
    def _(i):
        # TOCK: Spitzhacke in Zwieback. Stahl tippt hell an, der Brocken antwortet hohl, Krümel spritzen
        stahl = moden(0.16, [(2350 + 60 * i, 0.7, 0.020), (3720, 0.5, 0.013), (5900, 0.3, 0.007)], 0.0002)
        hohl = moden(0.2, [(330 + 16 * i, 1.0, 0.030), (705, 0.8, 0.018), (1290, 0.5, 0.010)], 0.0003)
        kr = koernig(0.22, 130, lambda u: bruch(zf(0.4, 0.9)) * zf(0.15, 0.8), lambda u: (1 - u) ** 2)
        return schlauch(mische((0, stahl, 0.75), (0, hohl, 1.0), (0, druck(260, 82, 0.16, 0.014), 1.4), (0, schnalz(1500, 8500, 0.006), 0.9), (0.012, mono(kr), 0.55)), 0.22, 1.4)

    @klang("keks_bricht", 5, -18, 0.05)
    def _(i):
        # KNUSP: großer Biss, der Riss läuft weiter, Krümel rieseln
        riss = [(0.018 * k + zf(0, 0.012), bruch(2.6 - 0.28 * k), 1.0 - 0.13 * k) for k in range(6)]
        kr = koernig(0.6, 95, lambda u: bruch(zf(0.4, 1.3)) * zf(0.15, 1), lambda u: (1 - u) ** 1.8)
        return raum2(mische(*riss, (0, druck(230, 74, 0.2, 0.018), 1.3), (0.03, kr, 0.5)), 0.5, 0.14, 4200)

    @klang("geroell_klein", 5, -18, 0.05)
    def _(i):
        kr = koernig(0.8, 60, lambda u: bruch(zf(0.7, 1.9)) * zf(0.2, 1), lambda u: (1 - u) ** 1.4)
        return raum2(mische((0, bruch(3.0), 1.0), (0.02, bruch(2.2), 0.7), (0, druck(190, 66, 0.26, 0.02), 1.3), (0.03, kr, 0.7)), 0.6, 0.15, 3800)

    @klang("geroell", 3, -14, 0.02, duckt=0.55)
    def _(i):
        # der ganze Hang kommt: Knacken, ein Atemzug Stille, dann Bass und tausend Kekse, zum Schluss kullern einzelne nach
        s = 3.2; n = int(s * SR)
        knack = [(0.045 * k ** 1.25, bruch(4.0 - 0.5 * k), 1.1 - 0.12 * k) for k in range(5)]
        bass = saettigen(ton(bogen(n, [(0, 118), (0.22, 65.4), (1, 44)])) * bogen(n, [(0, 0), (0.05, 1), (0.35, 0.75), (1, 0)]), 1.8)
        wusch = band(rausch(s), 160, 1500) * bogen(n, [(0, 0), (0.14, 1), (0.45, 0.45), (1, 0)])
        kr = koernig(3.0, 210, lambda u: bruch(zf(0.7, 3.2) * (1 - 0.4 * u)) * zf(0.15, 1) ** 1.3, lambda u: min(1, 5 * u) * (1 - u) ** 1.5)
        return raum2(mische(*knack, (0.2, bass, 0.34), (0.22, wusch, 1.0), (0.24, kr, 0.75)), 1.5, 0.22, 3400)

    def ballen(gross=1.0):
        """Ein Wollballen plumpst auf andere: dumpf, aber mit Fasern."""
        s = 0.11 * gross; m = int(s * SR)
        return mische((0, tief(rausch(s), zf(500, 1300) / gross ** 0.5) * huelle(m, 0.002, 0.05 * gross), 1.0), (0, druck(210 / gross, 78 / gross ** 0.5, 0.1 * gross), 0.6), (0, schnalz(1800, 6500, 0.004, s), 0.25))

    @klang("lawine_klein", 5, -19, 0.05)
    def _(i):
        n = int(0.9 * SR); w = wandernd(rausch(0.9), bogen(n, [(0, 300), (0.2, 1300), (1, 260)]), 1.3) * bogen(n, [(0, 0), (0.1, 1), (1, 0)])
        return raum2(mische((0, w, 0.8), (0, druck(150, 58, 0.26, 0.03), 1.0), (0.02, koernig(0.75, 34, lambda u: ballen(zf(0.8, 1.6)) * zf(0.3, 1), lambda u: 1 - u), 0.8), (0.02, faser(0.6, 70), 0.3)), 0.6, 0.15, 3000)

    @klang("lawine", 3, -13, 0.02, duckt=0.55)
    def _(i):
        # Ratsch, Luftholen, WUUUSCH: ein Hang aus Wolle. Unten plumpsen die letzten Ballen einzeln
        s = 3.4; n = int(s * SR)
        def wusch(): return wandernd(rausch(s), bogen(n, [(0, 200), (0.25, 1500), (0.55, 750), (1, 180)]), 1.1) * bogen(n, [(0, 0), (0.1, 0.35), (0.28, 1), (0.6, 0.45), (1, 0)])
        bass = saettigen(ton(bogen(n, [(0, 104), (0.28, 65.4), (1, 46)])) * bogen(n, [(0, 0), (0.1, 0.8), (0.35, 1), (1, 0)]), 1.6)
        b = koernig(3.2, 62, lambda u: ballen(zf(0.9, 2.4)) * zf(0.25, 1), lambda u: np.sin(np.pi * min(1, u * 1.25 + 0.05)) if u < 0.7 else (1.05 - u))
        return raum2(mische((0, faser(0.35, 90, 900, 6500), 1.0), (0, druck(260, 90, 0.2), 0.9), (0.08, zwei(wusch(), wusch()), 1.2), (0.05, bass, 0.3), (0.2, b, 0.85), (0.3, faser(2.4, 260), 0.25)), 1.7, 0.24, 2800)

    @klang("frost_start", 3, -20, 0.04)
    def _(i):
        # krrk-ting: Eis greift zu
        k = koernig(0.16, 170, lambda u: moden(0.04, [(zf(2400, 6800), 1, 0.005), (zf(900, 1800), 0.4, 0.004)], 0.0002) * zf(0.2, 1), lambda u: 0.3 + 0.7 * u)
        return raum2(mische((0, k, 0.8), (0.14, moden(0.8, [(hz([19, 24, 16][i]), 1, 0.16), (hz([19, 24, 16][i]) * 2.76, 0.35, 0.06)], 0.0005), 0.4)), 0.6, 0.18, 7000)

    # ---------- Menü und Knopftafel ----------
    @klang("ui_drueber", 3, -33, 0.03, bus="Hand")
    def _(i): return mische((0, moden(0.05, [(1320 + 60 * i, 1, 0.006), (2900, 0.4, 0.003)], 0.0003), 0.8), (0, tief(rausch(0.03), 3000) * huelle(int(0.03 * SR), 0.0008, 0.008), 0.5))

    @klang("ui_klick", 3, -23, 0.02, bus="Hand")
    def _(i):
        # Druckknopf: zu, und federt zurück
        return schlauch(mische((0, moden(0.1, [(690 + 25 * i, 1, 0.012), (1720, 0.8, 0.007), (3600, 0.5, 0.003)], 0.0002), 1.0), (0, druck(260, 130, 0.07), 0.9), (0.062, moden(0.07, [(1040, 1, 0.008), (2500, 0.6, 0.004)], 0.0002), 0.4)), 0.15)

    @klang("ui_nein", 2, -23, 0.0, bus="Hand")
    def _(i):
        # zwei stumpfe Zupfer, freundliches Kopfschütteln
        z = lambda f: mische((0, moden(0.2, [(f, 1, 0.045), (f * 2.01, 0.35, 0.025), (f * 3.2, 0.2, 0.012)], 0.0008), 1.0), (0, schnalz(600, 3000, 0.006), 0.3))
        return schlauch(mische((0, z(233), 1.0), (0.115, z(196), 1.0)), 0.2)

    @klang("tafel_auf", 2, -22, 0.02, bus="Hand")
    def _(i):
        n = int(0.3 * SR)
        tuch = wandernd(rausch(0.3), bogen(n, [(0, 450), (0.6, 2600), (1, 1300)]), 1.7) * bogen(n, [(0, 0), (0.55, 1), (1, 0)])
        return schlauch(mische((0, tuch, 0.8), (0.2, druck(170, 90, 0.12), 0.9), (0.2, moden(0.12, [(520, 1, 0.016), (1250, 0.6, 0.009)], 0.0003), 0.6), *[(0.21 + 0.04 * k, kalimba(hz(h), 0.8, 0.6), 0.2) for k, h in enumerate((0, 7))]), 0.25, 1.4)

    @klang("tafel_zu", 2, -23, 0.02, bus="Hand")
    def _(i):
        n = int(0.24 * SR)
        tuch = wandernd(rausch(0.24), bogen(n, [(0, 2400), (1, 500)]), 1.7) * bogen(n, [(0, 0), (0.3, 1), (1, 0)])
        return schlauch(mische((0, tuch, 0.8), (0.14, druck(200, 80, 0.13), 1.0), (0.14, moden(0.1, [(430, 1, 0.014), (1010, 0.6, 0.008)], 0.0003), 0.7), (0.14, kalimba(hz(-5), 0.6, 0.5), 0.16)), 0.25, 1.4)

    @klang("naht_stich", 5, -21, 0.015, bus="Hand")
    def _(i):
        # Nadel ploppt durch Filz, der Faden zischt hinterher
        n = int(0.15 * SR); f = bogen(n, [(0, 1100), (0.7, 3000 + 160 * i), (1, 2600)])
        faden = wandernd(rausch(0.15), f, 4) * (0.45 + 0.55 * (ton(f * 0.06) > 0)) * bogen(n, [(0, 0), (0.15, 1), (0.7, 0.7), (1, 0)])
        return schlauch(mische((0, blase(392, 0.13, 0.007, 0.5, 0.0, 0.07, 0.7, 0.8, 0.3), 1.0), (0.03, faden, 0.5)), 0.2)

    @klang("naht_fest", 3, -18, 0.0, bus="Hand")
    def _(i):
        # Zzzip, WUMM: Der Knopf sitzt
        n = int(0.09 * SR)
        zip_ = wandernd(rausch(0.09), np.linspace(1500, 5200, n), 4) * bogen(n, [(0, 0), (0.8, 1), (1, 0)])
        sitz = mische((0, druck(230, 70, 0.24, 0.018), 1.5), (0, moden(0.2, [(262, 0.8, 0.035), (524, 0.5, 0.02), (1420 + 40 * i, 0.5, 0.009)], 0.0004), 0.9), (0, schnalz(1500, 7500, 0.006), 0.8))
        return schlauch(mische((0, zip_, 0.5), (0.085, sitz, 1.0)), 0.25, 1.4)

    @klang("kauf", 3, -17, 0.0, bus="Hand", leiter=[0, 2, 4, 7, 9, 12, 14, 16])
    def _(i):
        # der Akkord zum Knopf. Wer mehrmals schnell kauft, klettert mit jedem Kauf eine Stufe höher (Leiter in klang.gd)
        t = lauf(((0, 4, 7, 12), (0, 4, 9, 12), (0, 5, 7, 12))[i], 0.042, 0.4, 0.8)
        glitzer = koernig(0.5, 34, lambda u: moden(0.25, [(hz(rng.choice([24, 28, 31, 36])), 1, 0.05)], 0.0004) * zf(0.2, 1), lambda u: 1 - u, 0.9)
        return raum2(mische(*[(w + 0.09, x, g) for w, x, g in t], (0.09, kalimba(hz(-12), 1.0, 0.5), 0.35), (0.26, glitzer, 0.10)), 0.9, 0.18, 5200)

    # ---------- Verdientes ----------
    @klang("presse_fertig", 3, -17, 0.015, bus="Hand")
    def _(i):
        # knirsch, knirsch, knirsch, PFUMP, und der fertige Knödel glöckelt
        knirsch = [(0.075 * k, faser(0.09, 42, 700, 4200), 0.55 + 0.15 * k) for k in range(4)]
        pf = mische((0, druck(290, 62, 0.3, 0.022), 1.5), (0, blase(196, 0.22, 0.02, 0.45, 0.2, 0.16, 0.8, 0.6, 0.6), 0.9), (0, schnalz(900, 6000, 0.012), 0.8))
        return raum2(mische(*knirsch, (0.31, pf, 1.0), *[(w + 0.37, x, g) for w, x, g in lauf((12, 16, 19), 0.05, 0.2, 0.6)]), 0.5, 0.14, 4600)

    @klang("presse_super", 2, -13.5, 0.0, bus="Hand", duckt=0.6)
    def _(i):
        knirsch = [(0.06 * k, faser(0.09, 60, 600, 5000), 0.5 + 0.12 * k) for k in range(6)]
        n = int(0.4 * SR); lad = wandernd(rausch(0.4), np.linspace(300, 2600, n), 3) * bogen(n, [(0, 0), (0.95, 1), (1, 0)])
        pf = mische((0, druck(340, 49, 0.6, 0.035), 1.8), (0, blase(131, 0.4, 0.03, 0.4, 0.25, 0.3, 1.0, 1.0, 0.8), 1.0), (0, schnalz(700, 7000, 0.02), 1.0))
        return raum2(mische(*knirsch, (0, lad, 0.4), (0.4, pf, 1.0), *[(w + 0.46, x, g) for w, x, g in lauf((0, 7, 12, 16, 19, 24), 0.048, 0.24, 0.9)]), 1.0, 0.2, 4600)

    @klang("knistern_gold", 4, -22, 0.0)
    def _(i):
        g = koernig(0.7, 42, lambda u: moden(0.35, [(hz(rng.choice([24, 28, 31, 33, 36])), 1, zf(0.03, 0.09)), (hz(48), 0.15, 0.02)], 0.0004) * zf(0.15, 1), lambda u: (1 - u) ** 0.8, 0.9)
        return raum2(mische((0, g, 1.0), (0, glocke_warm(hz([19, 24, 16, 21][i]), 0.9, 0.5), 0.3)), 0.8, 0.2, 7000)

    @klang("fund", 1, -18, 0.0, duckt=0.5)
    def _(i):
        # Oh, da ist was!
        return raum2(mische(*lauf((7, 12, 16, 19, 24), 0.07, 0.4, 1.0), (0.3, koernig(0.9, 30, lambda u: moden(0.3, [(hz(rng.choice([31, 36, 40, 43])), 1, 0.06)], 0.0004) * zf(0.2, 1), lambda u: 1 - u, 0.9), 0.14)), 1.3, 0.24, 6000)

    @klang("fund_nehmen", 1, -15.5, 0.0, duckt=0.35)
    def _(i):
        # Tadaa im Kleinen: Griff, Anlauf, breiter Schlussakkord
        t = lauf((0, 4, 7), 0.085, 0.36, 0.7) + [(w + 0.30, x, g) for w, x, g in lauf((12, 16, 19, 24), 0.03, 0.42, 1.6)]
        t += [(0.30, kalimba(hz(h), 1.9, 0.4), 0.5) for h in (-24, -12, -5)] + [(0.30, druck(180, 65.4, 0.5, 0.03), 0.8), (0, blase(392, 0.16, 0.01, 0.5, 0.1, 0.1, 0.6, 0.6), 0.5)]
        t.append((0.4, koernig(1.4, 32, lambda u: moden(0.3, [(hz(rng.choice([24, 28, 31, 36, 40])), 1, 0.07)], 0.0004) * zf(0.2, 1), lambda u: 1 - u, 0.95), 0.16))
        return raum2(mische(*t), 1.5, 0.24, 5600)

    @klang("bereit", 1, -15, 0.0, duckt=0.3)
    def _(i):
        # die Schicht ist reif: Hörner aus der Tiefe, darüber steigt die Leiter, die man vom Saugen kennt
        t = lauf((0, 2, 4, 7, 9, 12), 0.07, 0.3, 0.8) + [(w + 0.44, x, g) for w, x, g in lauf((16, 19, 24), 0.05, 0.42, 1.7)]
        for h, p in ((-24, 0.5), (-17, 0.3), (-12, 0.7), (-8, 0.4)):
            n = int(2.2 * SR); f = hz(h) * (1 + 0.004 * ton(np.full(n, 5.1)))
            horn = tief(sum(ton(f * k) / k ** 1.1 for k in range(1, 8)), 1500) * bogen(n, [(0, 0), (0.22, 1), (0.6, 0.7), (1, 0)])
            t.append((0.12, zwei(horn * (1 - p), horn * p), 0.22))
        return raum2(mische(*t, (0.44, druck(150, 65.4, 0.7, 0.04), 0.7)), 1.6, 0.26, 5000)
