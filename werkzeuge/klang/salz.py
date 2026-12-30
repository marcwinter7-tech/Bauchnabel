"""Klänge der Salzkristalle (Schicht 9): sieben gläserne Töne, Licht, Spiegel, der leere Raum, Bruno summt den Hochzeitsmarsch ohne Schluss. Wird von klaenge.py geladen.
Weniger Geräusch, mehr Klang: Alles ist leise, sauber gestimmt und hallt vier Sekunden nach."""
from milben import *
from schlote import SCHLOT, orgel
from nieser import stimme, luftholen, A_LAUT

SALZ = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1318.51] # Fünftonleiter: Jede Kombination klingt gut
def kirche(x, anteil=0.30, nach=4.0): return raum2(x, nach, anteil, 6000)

def harfe(f, s=3.0, an=0.004):
    """Glasharfe: der nasse Finger bringt das Glas zum Singen, zwei Gläser schweben gegeneinander."""
    return moden(s, [(f, 1, s * 0.30), (f * 1.0018, 0.6, s * 0.28), (f * 2.0, 0.16, s * 0.16), (f * 2.92, 0.20, s * 0.10), (f * 5.4, 0.08, s * 0.03), (f * 8.6, 0.04, 0.02)], an)

def marsch(ende_=False):
    """Treulich geführt (Wagner, gemeinfrei). Ohne `ende_` fehlen die letzten zwei Töne, die Bruno im Schlaf nicht findet."""
    l = [(0, 1.0, -5), (1.0, 0.72, 0), (1.75, 0.22, 0), (2.0, 1.8, 0), (4.0, 1.0, -5), (5.0, 0.95, 2)]
    return l + [(6.0, 0.95, -1), (7.0, 2.6, 0)] if ende_ else l

def anmelden(klang):
    for k in range(7):
        @klang("salz_ton_%d" % k, 1, -18, 0.0)
        def _(i, k=k):
            f = SALZ[k]; return kirche(mische((0, harfe(f), 1.0), (0, tupf(f * 6.3, 0.003), 0.25), (0.004, moden(0.25, [(f * 4.0, 0.3, 0.05)]), 0.4)), 0.26)
        @klang("salz_summt_%d" % k, 1, -34, 0, schleife=True, gruppe="salz")
        def _(i, k=k):
            s = 6.0; f = round(SALZ[k] * s); return kreis_welle(s, f) * (0.7 + 0.3 * kreis_welle(s, 2, k)) + 0.5 * kreis_welle(s, f + 5) * (0.7 + 0.3 * kreis_welle(s, 3, k * 2)) + 0.08 * kreis_welle(s, f * 2) + kreis_rausch(s, lambda q: glocke(q, SALZ[k], 0.02)) * 0.16

    @klang("salz_rutscht", 3, -21, 0.03)
    def _(i):
        s = 0.8; n = int(s * SR); f = SALZ[i * 2]
        return kirche(mische((0, weit(lambda: wandernd(rausch(s), bogen(n, [(0, 2600), (0.6, 4200), (1, 3000)]), 2.5) * bogen(n, [(0, 0), (0.3, 1), (0.85, 0.7), (1, 0)])), 0.7), (0, wandernd(rausch(s), np.full(n, f * 2), 60) * bogen(n, [(0, 0), (0.6, 1), (1, 0)]), 2.0), (s - 0.05, tupf(f * 2, 0.01), 0.5)), 0.22)

    @klang("salz_zerspringt", 5, -17, 0.02)
    def _(i):
        # Kein Krach: ein heller Riss, dann rieselt das Glas als feiner Schnee, und jede Flocke hat einen Ton
        flocke = lambda u: moden(0.35, [((g := penta(int(zf(5, 14)))), 1, zf(0.02, 0.09)), (g * 2.76, 0.3, 0.015)], 0.0003) * zf(0.05, 0.6) ** 1.3
        schnee = weit(lambda: hoch(rausch(1.4), 4500) * bogen(int(1.4 * SR), [(0, 0), (0.04, 1), (0.3, 0.4), (1, 0)]))
        return kirche(mische((0, knack(2200, 9000, 0.004), 0.8), (0, moden(0.15, [(1900 + 130 * i, 1, 0.012), (3400, 0.6, 0.008)], 0.0002), 0.6), (0, harfe(SALZ[i], 1.5, 0.001), 0.5), (0.01, koernig(1.5, 75, flocke, lambda u: (1 - u) ** 1.6, 1.0), 1.0), (0, schnee, 0.07)), 0.24)

    # ---------- Laser und Spiegel ----------
    def klick(a, b): return mische((0, moden(0.05, [(a, 1, 0.004), (a * 2.1, 0.5, 0.002), (a * 0.35, 0.7, 0.006)], 0.0002), 1), (0.028, moden(0.05, [(b, 1, 0.004), (b * 2.2, 0.4, 0.002)], 0.0002), 0.7))
    @klang("laser_an", 1, -21, 0.0, bus="Hand")
    def _(i): n = int(0.22 * SR); return schlauch(mische((0, klick(2400, 1900), 1.0), (0.03, ton(bogen(n, [(0, 1046), (1, 2093)])) * bogen(n, [(0, 0), (0.4, 0.5), (1, 0)]), 0.18)), 0.2, 1.5)
    @klang("laser_lauf", 1, -37, 0, True, bus="Hand")
    def _(i):
        s = 4.0; return sum(a * kreis_welle(s, int(f * s)) * (0.7 + 0.3 * kreis_welle(s, z, z)) for f, a, z in ((2093, 1, 5), (2094.5, 0.7, 3), (3139.5, 0.3, 7), (1046.5, 0.3, 2))) + kreis_rausch(s, lambda q: glocke(q, 4200, 0.3)) * 0.15
    @klang("laser_aus", 1, -22, 0.0, bus="Hand")
    def _(i): return schlauch(klick(1900, 1400), 0.2, 1.5)
    @klang("laser_leer", 1, -18, 0.0, bus="Hand")
    def _(i): n = int(0.6 * SR); f = bogen(n, [(0, 1318), (0.3, 880), (1, 196)]) * (1 + 0.02 * ton(np.full(n, 9.0))); return schlauch(mische((0, (ton(f) + 0.25 * ton(f * 2)) * bogen(n, [(0, 0), (0.05, 1), (0.6, 0.6), (1, 0)]), 0.8), (0.55, klick(1200, 900), 0.5)), 0.25, 1.6)

    @klang("spiegel_setzt", 1, -16, 0.02)
    def _(i): return kirche(mische((0, blase(330, 0.16, 0.014, 0.5, 0, 0.08, 0.9, 0.7, 0.8), 1.0), (0.03, moden(1.2, [(1568, 1, 0.22), (3710, 0.4, 0.08)], 0.0005), 0.22)), 0.16)
    @klang("spiegel_rastet", 1, -16, 0.0)
    def _(i): return kirche(mische((0, klick(3000, 2300), 0.6), (0.02, harfe(1046.5, 2.0, 0.001), 0.7), (0.09, harfe(1567.98, 2.0, 0.001), 0.6)), 0.22)
    @klang("spiegel_dreht", 1, -29, 0, True)
    def _(i):
        s = 2.0; y = kreis_rausch(s, lambda f: glocke(f, 1568, 0.05) + 0.4 * glocke(f, 3100, 0.2)) * (0.6 + 0.4 * kreis_welle(s, 9))
        for k in range(16): kreis_dazu(y, k * s / 16, tupf(2600 + 200 * (k % 3), 0.003), 2.0)
        return y

    # ---------- Der Raum ----------
    @klang("salz_schritt", 5, -23, 0.04)
    def _(i): return kirche(mische((0, holz([392, 440, 349, 415, 370][i], 0.1, 1.4), 0.7), (0, knack(1200, 7000, 0.005), 0.7), (0.012, koernig(0.12, 120, lambda u: tupf(zf(2500, 6500), 0.002) * zf(0.1, 0.7), lambda u: 1 - u), 0.7), (0.05, knack(1500, 6000, 0.004), 0.25)), 0.34)
    @klang("koerner_rollen", 1, -26, 0, True)
    def _(i):
        s = 3.0; y = np.zeros(int(s * SR))
        for _ in range(300): f = penta(int(zf(9, 17))); kreis_dazu(y, zf(0, s), moden(0.08, [(f, 1, zf(0.006, 0.02)), (f * 2.3, 0.3, 0.004)], 0.0002), zf(0.05, 0.7) ** 1.6)
        return y + kreis_rausch(s, lambda f: glocke(f, 2800, 0.5)) * 0.02

    @klang("raum_stille", 1, -33, 0, True)
    def _(i):
        # Vierzig Sekunden fast nichts: Wind von fern, sechs Tropfen, und darunter etwas, das atmet. Man hält es für den Wind
        s = 40.0; atem = np.clip(kreis_welle(s, 5), 0, 1) ** 1.3 + 0.7 * np.clip(-kreis_welle(s, 5, 0.5), 0, 1) ** 1.6
        y = kreis_rausch(s, lambda f: glocke(f, 260, 0.8) + 0.12 * glocke(f, 1100, 0.5)) * (0.45 + 0.2 * kreis_welle(s, 3, zf(0, 6))) + kreis_rausch(s, lambda f: glocke(f, 130, 0.6) + 0.35 * glocke(f, 410, 0.4)) * atem * 0.75
        y += kreis_rausch(s, lambda f: glocke(f, 1046.5, 0.008) + glocke(f, 1568, 0.006)) * 0.05 * (0.5 + 0.5 * kreis_welle(s, 4, 1))
        for w, f in ((3.1, 1046), (9.7, 1318), (15.2, 880), (22.8, 1174), (29.4, 1046), (35.9, 1568)):
            n = int(0.08 * SR); x = np.concatenate([ton(np.linspace(f, f * 1.5, n)) * huelle(n, 0.001, 0.018), np.zeros(3 * SR)]); kreis_dazu(y, w, mono(kirche(x, 0.5, 3.0)), 1.6)
        return y

    @klang("segel_auf", 1, -16, 0.0)
    def _(i):
        n = int(0.4 * SR); t = [(0.022 * k, seite(moden(0.4, [(penta(4 + k), 1, 0.07), (penta(4 + k) * 2.76, 0.3, 0.02)], 0.0003), 0.9 * (-1) ** k * k / 14), 0.35) for k in range(13)]
        return kirche(mische((0, weit(lambda: wandernd(rausch(0.4), bogen(n, [(0, 900), (0.6, 4500), (1, 2500)]), 1.4) * bogen(n, [(0, 0), (0.6, 1), (1, 0)])), 0.8), *t, (0.3, ton(np.linspace(190, 110, 4000)) * huelle(4000, 0.003, 0.04), 0.7)), 0.18)
    @klang("segel", 1, -27, 0, True)
    def _(i): s = 5.0; return kreis_rausch(s, lambda f: glocke(f, 700, 0.8) + 0.3 * glocke(f, 2600, 0.6)) * (0.7 + 0.3 * kreis_welle(s, 3, zf(0, 6))) + kreis_rausch(s, lambda f: glocke(f, 1318.5, 0.02) + 0.5 * glocke(f, 1975, 0.015)) * 0.22 * (0.5 + 0.5 * kreis_welle(s, 4, zf(0, 6)))

    @klang("schlund", 3, -12, 0.02)
    def _(i): f = [110, 98, 123][i]; return raum2(mische((0, blase(f * 2, 0.45, 0.03, 0.35, 0, 0.2, 0.9, 1.0, 0.9), 1.2), (0.06, blase(f * 1.33, 0.4, 0.035, 0.4, 0, 0.2, 0.3, 1.0, 0.5), 0.9), (0.02, harfe(f * 8, 1.2, 0.002), 0.18)), 3.0, 0.32, 3800)

    @klang("regenbogenfussel", 1, -11, 0.0, duckt=0.2)
    def _(i):
        t = [(0.11 * k, seite(harfe(f, 2.4, 0.001), -0.9 + 0.3 * k), 0.42) for k, f in enumerate(SALZ)]
        funkeln = koernig(2.2, 38, lambda u: moden(0.5, [(penta(int(zf(10, 18))), 1, 0.09)], 0.0004) * zf(0.1, 0.5), lambda u: min(1, u * 3) * (1 - u), 1.0)
        n = int(2.8 * SR); chor_ = [(0.77, seite(sum(ton(np.full(n, f * v)) for v in (1, 1.003, 0.997)) * bogen(n, [(0, 0), (0.12, 1), (0.5, 0.6), (1, 0)]), p), 0.06) for f, p in ((261.63, 0), (392, -.5), (523.25, .5), (659.25, -.3), (783.99, .3))]
        return kirche(mische(*t, (0.77, harfe(2093, 2.6, 0.001), 0.35), (0.5, funkeln, 0.6), *chor_), 0.24)

    @klang("traenen", 1, -23, 0, True)
    def _(i):
        s = 5.0; y = np.zeros(int(s * SR))
        for _ in range(240):
            f = zf(500, 1400); n = int(0.06 * SR); kreis_dazu(y, zf(0, s), ton(np.linspace(f, f * 1.6, n)) * huelle(n, 0.001, 0.012), zf(0.1, 1) ** 2)
        for _ in range(70): kreis_dazu(y, zf(0, s), moden(0.5, [(penta(int(zf(6, 14))), 1, 0.08)], 0.0005), zf(0.05, 0.3))
        return y + kreis_rausch(s, lambda f: glocke(f, 1500, 0.9)) * 0.04
    @klang("salz_loest", 1, -26, 0, True)
    def _(i):
        s = 3.0; y = kreis_rausch(s, lambda f: glocke(f, 5200, 0.6)) * 0.12
        for _ in range(420): f = zf(1400, 5200); n = int(0.012 * SR); kreis_dazu(y, zf(0, s), ton(np.linspace(f, f * 1.5, n)) * huelle(n, 0.0005, 0.003), zf(0.05, 0.9) ** 1.6)
        return y

    @klang("sense_laedt", 1, -20, 0.0, bus="Hand")
    def _(i): s = 1.4; n = int(s * SR); g = np.linspace(0, 1, n); return seite(sum(a * ton(f * bogen(n, [(0, 0.5), (1, 1.0)])) * np.clip(g * 3 - k * 0.5, 0, 1) for k, (f, a) in enumerate(((1046.5, 1), (1050, .7), (1568, .6), (2093, .5), (3136, .25)))) * (0.75 + 0.25 * ton(np.linspace(8, 26, n))) * bogen(n, [(0, 0), (0.95, 1), (1, 0)]), 0)
    @klang("sense", 1, -10, 0.0, duckt=0.5)
    def _(i):
        # Ein einziger sauberer Schnitt von links nach rechts, eine Sekunde später merkt es das Salz
        s = 0.5; n = int(s * SR); schnitt = seite(wandernd(rausch(s), bogen(n, [(0, 1500), (0.35, 6500), (1, 2500)]), 2.2) * bogen(n, [(0, 0), (0.25, 1), (1, 0)]), np.linspace(-0.95, 0.95, n))
        stahl = moden(2.6, [(1568, 1, 0.6), (1573, 0.6, 0.55), (3710, 0.5, 0.3), (6900, 0.25, 0.1)], 0.0006)
        faellt = [(0.55 + 0.035 * k, seite(harfe(SALZ[(k * 3) % 7] * (1 if k % 3 else 0.5), 1.4, 0.0008), -0.9 + 1.8 * k / 15), 0.20) for k in range(16)]
        return kirche(mische((0, schnitt, 1.3), (0.10, stahl, 0.32), (0.08, ton(np.linspace(220, 65, 8000)) * huelle(8000, 0.002, 0.07), 0.6), *faellt), 0.2)
    @klang("peitsche_knall", 3, -11, 0.03, bus="Hand")
    def _(i):
        n = int(0.16 * SR); wusch = wandernd(rausch(0.16), np.linspace(700, 5000, n), 2) * np.linspace(0, 1, n) ** 2
        return raum2(dicht(mische((0, wusch, 0.7), (0.155, weit(lambda: hoch(rausch(0.06), 1100) * huelle(int(0.06 * SR), 0.0001, 0.006)), 1.3), (0.155, ton(np.linspace(700, 180, 2400)) * huelle(2400, 0.0005, 0.012), 1.0), (0.17, harfe(SALZ[i + 3], 0.8, 0.001), 0.15)), 1.6), 1.6, 0.14, 5200)

    # ---------- Bruno und die Milben ----------
    @klang("bruno_schnieft", 3, -20, 0.03)
    def _(i):
        s = 0.5 + 0.08 * i; n = int(s * SR); u = np.linspace(0, 1, n)
        return raum2(tief(mono(weit(lambda: wandernd(rausch(s), 700 + 1100 * u, 2.4) * (0.65 + 0.35 * ton(np.linspace(24, 46, n))))) * bogen(n, [(0, 0), (0.2, 0.7), (0.85, 1), (1, 0)]), 2600), 4.0, 0.55, 2400)

    @klang("bruno_summt", 1, -14, 0.0)
    def _(i):
        # Hochzeitsmarsch durch geschlossene Lippen. Nach dem vorletzten Takt sucht er den Schluss, brummt fragend und schläft weiter
        t = []
        for a, d, h in marsch():
            n = int((d + 0.12) * 0.62 * SR); f = hz(h - 24); fr = f * bogen(n, [(0, 0.97), (0.15, 1), (1, 1)]) * (1 + 0.008 * ton(np.full(n, 4.6)))
            t.append((a * 0.62, norm(stimme(fr, [(290, 4, 1.0), (820, 7, 0.4), (1600, 8, 0.15)], 0.08)) * bogen(n, [(0, 0), (0.12, 1), (0.8, 0.85), (1, 0)]), 1.0))
        t.append((4.9, norm(stimme(bogen(int(0.8 * SR), [(0, 82), (0.6, 92), (1, 110)]), [(270, 4, 1.0), (760, 7, 0.35)], 0.15)) * bogen(int(0.8 * SR), [(0, 0), (0.2, 0.7), (0.8, 0.6), (1, 0)]), 0.6))
        antwort = [(a * 0.62 + 0.35, seite(harfe(hz(h + 12), 1.8, 0.03), 0.7 * np.sin(a * 2.2)), 0.09) for a, d, h in marsch()] # die Kristalle singen nach
        return kirche(mische(*t, *antwort), 0.26)

    @klang("milben_schhh", 3, -24, 0.03)
    def _(i):
        t = [(abs(rng.normal(0, 0.06)), seite((lambda n, f: wandernd(rng.standard_normal(n), np.full(n, f), 1.8) * bogen(n, [(0, 0), (0.15, 1), (0.7, 0.8), (1, 0)]))(int(zf(0.4, 0.75) * SR), zf(2600, 4600)), zf(-1, 1)), zf(0.4, 1)) for _ in range(30)]
        return kirche(mische(*t), 0.2, 2.5)

    # ---------- Durchbruch ----------
    for k in range(5):
        @klang("fuenf_toene_%d" % k, 1, -15, 0.0)
        def _(i, k=k): f = SCHLOT[k] * 2; return kirche(mische((0, harfe(f, 4.5, 0.012), 1.0), (0, harfe(f * 2, 3.0, 0.02), 0.18), (0, harfe(f / 2, 3.0, 0.02), 0.25)), 0.34)

    @klang("regenbogen", 1, -9, 0.0, duckt=0.0)
    def _(i):
        # Die fünf Töne kommen zusammen, der Akkord dreht sich langsam einmal um einen herum, dann öffnet er sich nach oben
        s = 12.0; n = int(s * SR); t = np.arange(n) / SR; y = np.zeros((n, 2))
        for k, f in enumerate([x * 2 for x in SCHLOT] + [1046.5, 1318.5, 1568, 2093]):
            ein = 0.45 * min(k, 5) + (3.5 + 0.8 * (k - 5) if k > 4 else 0); h = np.clip((t - ein) / 1.6, 0, 1) ** 1.5 * np.clip((s - t) / 3.5, 0, 1); v = 0.7 + 0.3 * np.sin(2 * np.pi * (0.13 + 0.03 * k) * t + k)
            y += seite((np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.002 * t + 1) + 0.10 * np.sin(4 * np.pi * f * t) + 0.08 * np.sin(2 * np.pi * f * 2.92 * t)) * h * v, 0.9 * np.sin(2 * np.pi * t / 9.0 + k * 1.25)) * [1, .9, .8, .7, .7, .4, .35, .3, .2][k]
        warm = sum(np.sin(2 * np.pi * f * t) for f in (65.4, 130.8, 196)) * np.clip((t - 2) / 3, 0, 1) * np.clip((s - t) / 3, 0, 1)
        glitzer = koernig(s - 2, 14, lambda u: harfe(penta(int(zf(8, 18))), 0.8, 0.001) * zf(0.05, 0.3), lambda u: np.sin(np.pi * u), 1.0)
        return kirche(mische((0, y, 0.6), (0, seite(warm), 0.35), (1.5, glitzer, 0.8)), 0.3)

    @klang("scheibe_sinkt", 1, -13, 0.0)
    def _(i):
        s = 16.0; n = int(s * SR); laut = bogen(n, [(0, 0), (0.06, 1), (0.85, 0.75), (0.96, 1), (1, 0)]); ruck = 0.6 + 0.4 * tief(np.abs(rausch(s)), 5) * 1.2
        reib = weit(lambda: (wandernd(rausch(s), bogen(n, [(0, 190), (1, 85)]), 3) * 1.4 + 0.5 * wandernd(rausch(s), bogen(n, [(0, 680), (1, 300)]), 5) + 0.10 * wandernd(rausch(s), bogen(n, [(0, 2600), (1, 1400)]), 3)) * laut * ruck)
        singt = sum(wandernd(rausch(s), np.linspace(f, f / 2, n), 70) for f in (523.25, 783.99, 1046.5)) * laut
        return raum2(mische((0, reib, 1.0), (0, singt, 1.4), (15.4, saettigen(ton(np.linspace(160, 45, 22000)) * huelle(22000, 0.002, 0.2), 2), 1.3), (15.4, resonanz(rausch(0.4), 260, 2) * huelle(int(0.4 * SR), 0.001, 0.05), 1.0)), 3.5, 0.2, 3800)

    @klang("urfussel_atmet", 1, -24, 0, True)
    def _(i):
        s = 9.0; n = int(s * SR); u = np.arange(n) / n; ein = np.where(u < 0.42, np.sin(np.pi * u / 0.42) ** 1.5, 0); aus = np.where((u > 0.47) & (u < 0.93), np.sin(np.pi * np.clip((u - 0.47) / 0.46, 0, 1) ** 0.7) ** 1.4, 0)
        return kreis_rausch(s, lambda f: glocke(f, 330, 0.6) + 0.35 * glocke(f, 900, 0.5)) * ein * 0.8 + kreis_rausch(s, lambda f: glocke(f, 190, 0.6) + 0.3 * glocke(f, 560, 0.4)) * aus + 0.25 * np.sin(2 * np.pi * np.round(65.4 * s) / s * np.arange(n) / SR) * aus

    @klang("augen_auf", 1, -17, 0.0)
    def _(i):
        lid = lambda f: mische((0, blase(f, 0.2, 0.02, 0.45, 0.3, 0.09, 0.6, 0.5, 0.9), 1.0), (0.02, wandernd(rausch(0.18), np.linspace(600, 1900, int(0.18 * SR)), 4) * bogen(int(0.18 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.9))
        return raum2(mische((0, seite(lid(247), -0.6), 1.0), (0.22, seite(lid(277), 0.6), 0.9), (0.6, norm(stimme(bogen(int(1.0 * SR), [(0, 73), (0.5, 87), (1, 69)]), [(260, 4, 1), (640, 7, 0.4)], 0.2)) * bogen(int(1.0 * SR), [(0, 0), (0.3, 1), (1, 0)]), 0.4)), 3.0, 0.3, 3000)
