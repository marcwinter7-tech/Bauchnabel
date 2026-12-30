"""Klänge für den Großen Nieser: Pfefferkanone, Brunos Luftholen, der Knall und die Ruhe danach.
Wird von klaenge.py geladen. Bruno singt auch beim Niesen in C: Ha (C2), Haa (E2), Haaa (G2), Tschi (C3).
Die Längen der drei Atemzüge und des Knalls gehören zur Uhr in src/welt/niesanfall.gd."""
import numpy as np
import bausteine as B
from bausteine import *
from schichten import koerner, zufall

def norm(x): return x / (np.max(np.abs(x)) + 1e-9)

def stimme(f, formanten, rauh=0.15):
    """Kehle eines Riesen: weicher Puls mit Grundton f (Array), geformt vom Mundraum. Der schnelle Stimmschluss macht sie auch auf kleinen Boxen hörbar."""
    n = len(f)
    ph = np.cumsum(f * (1 + 0.012 * tief(B.rng.standard_normal(n), 18) * 8)) / SR
    p = ph % 1.0
    puls = np.where(p < 0.62, np.sin(np.pi * (p / 0.62) ** 1.35) ** 2, 0) - 0.31
    puls = np.diff(puls, prepend=puls[0]) * 7 + puls * 0.32 + rauh * B.rng.standard_normal(n) * np.where(p < 0.4, 1, 0.2)
    y = sum(resonanz(puls, ff, q) * g for ff, q, g in formanten)
    return y + 0.22 * formanten[1][2] * resonanz(puls, 3100, 6) # Glanz der Stimme

A_LAUT = [(560, 5, 1.0), (930, 7, 0.7), (2050, 9, 0.3)]
I_LAUT = [(265, 5, 1.0), (1900, 9, 0.7), (2600, 10, 0.5), (3300, 10, 0.25)]

def luftholen(s, f, laut, zittern):
    """Riesiges Einatmen: Luft strömt links und rechts vorbei in Nase und Rachen, darin eine Stimme, die sich hochschraubt."""
    n = int(s * SR); u = np.linspace(0, 1, n)
    kurve = bogen(n, laut)
    beben = 1 - zittern * (0.5 + 0.5 * ton(bogen(n, [(0, 5), (1, 13)])))
    def luft(): return wandernd(rausch(s), 480 + 1300 * u, 1.3) * 1.2 + resonanz(rausch(s), 930, 4) * 0.55 + wandernd(rausch(s), 2300 + 2400 * u, 2.2) * 0.42
    st = norm(stimme(f, A_LAUT, 0.5)) * 0.8 * (0.4 + 0.6 * u)
    brust = tief(rausch(s), 90) * 2.2 * u
    return (weit(luft) * 0.6 + (st + brust * 0.5)[:, None]) * (kurve * beben)[:, None]

def koerniger_pfeffer(s, je, fall=1.6, lo=1500):
    def korn(u):
        f = zufall(lo, 6800); return moden(0.02, [(f, 1, zufall(0.0015, 0.006)), (f * 1.7, 0.4, 0.002)], 0.0002) * zufall(0.1, 1) ** 1.6
    return koernig(s, je, korn, lambda u: (1 - u) ** fall, 0.95)

def tropfen(f, s=0.07):
    n = int(s * SR); return ton(np.linspace(f, f * 1.75, n)) * huelle(n, 0.0008, 0.018) + band(rausch(s), 2500, 8000) * huelle(n, 0.0002, 0.004) * 0.3

def anmelden(klang):
    @klang("kanone_laden", 1, -18, 0.0)
    def _(i):
        # Riesige Pfeffermühle: Klappe auf, drei Körner poltern hinein, vier Kurbelschläge knirschen eine Tonleiter hoch, Klappe schnappt zu
        def korn(f): return mische((0, moden(0.25, [(f, 1, 0.045), (f * 2.3, 0.5, 0.025), (f * 5.1, 0.25, 0.008)], 0.0003), 1), (0, band(rausch(0.02), 1500, 7000) * huelle(882, 0.0002, 0.003), 0.5), (0.095, moden(0.15, [(f * 1.1, 1, 0.025), (f * 2.6, 0.4, 0.01)]), 0.4), (0.15, moden(0.12, [(f * 1.16, 1, 0.02)]), 0.2))
        def knirsch(k):
            zaehne = [(0.022 * z, moden(0.05, [(1250 + 110 * z, 1, 0.005), (2900 + 160 * z, 0.6, 0.003), (430, 0.6, 0.012)], 0.0002), 0.55 + 0.05 * z) for z in range(7)]
            return mische((0, koerniger_pfeffer(0.18, 190, 0.5), 1.1), *zaehne, (0.15, kalimba([523.25, 587.33, 659.25, 783.99][k], 0.5), 0.32))
        def klapp(tief_): return mische((0, moden(0.5, [(392, 1, 0.07), (1046.5, 0.6, 0.09), (2637, 0.35, 0.07), (4186, 0.12, 0.04)], 0.0002), 0.8), (0, ton(np.linspace(170, 78, 5200)) * huelle(5200, 0.001, 0.05), tief_))
        return raum2(mische((0, klapp(0.2), 0.6), (0.18, seite(korn(294), -0.5), 0.8), (0.38, seite(korn(330), 0.5), 0.8), (0.55, korn(262), 0.9),
            *[([0.72, 0.95, 1.18, 1.40][k], knirsch(k), 0.8 + 0.08 * k) for k in range(4)], (1.68, klapp(1.1), 1.0)), 0.5, 0.10, 5200)

    @klang("kanone_schuss", 1, -8.5, 0.0, bus="Nieser")
    def _(i):
        # FUMP wie ein Riesenkorken: Knall, Lippenplopp, Druckwelle, hinterher rieselt Pfeffer
        n = int(1.4 * SR)
        knall = weit(lambda: band(rausch(0.2), 900, 9000) * huelle(int(0.2 * SR), 0.0002, 0.022))
        bumm = saettigen(ton(bogen(n, [(0, 300), (0.03, 92), (0.3, 52), (1, 41)])) * huelle(n, 0.0008, 0.36), 2.6)
        korken = blase(294, 0.35, 0.018, 0.4, 0.0, 0.2, 1.2, 0.2, 1.3)
        wolke = weit(lambda: wandernd(rausch(1.1), bogen(int(1.1 * SR), [(0, 3400), (0.2, 1500), (1, 420)]), 0.9) * huelle(int(1.1 * SR), 0.004, 0.3))
        rohr = moden(0.6, [(98, 1, 0.16), (196, 0.7, 0.12), (311, 0.35, 0.07), (587, 0.25, 0.05)])
        return raum2(dicht(mische((0, knall, 1.0), (0, bumm, 1.35), (0.002, korken, 1.7), (0.004, wolke, 1.8), (0, rohr, 0.8), (0.05, koerniger_pfeffer(1.1, 120), 0.7)), 2.6), 2.0, 0.24, 4200)

    @klang("pfeffer_flug", 1, -19, 0.0, bus="Nieser")
    def _(i):
        # Ein Pfeifen fliegt in hohem Bogen von links nach rechts davon, hinter ihm rieselt es
        s = 2.2; n = int(s * SR); f = bogen(n, [(0, 523), (0.4, 1175), (1, 784)]) * (1 + 0.010 * ton(np.full(n, 6.5)))
        laut = bogen(n, [(0, 0), (0.06, 1), (0.5, 0.45), (1, 0.03)])
        pfiff = (ton(f) + 0.12 * ton(f * 2)) * 0.45 + wandernd(rausch(s), np.clip(f * 2, 0, 6500), 6) * 0.9
        return raum2(mische((0, seite(pfiff * laut, np.linspace(-0.7, 0.75, n)), 1), (0.05, koerniger_pfeffer(1.6, 60, 1.0, 2500), 0.35)), 1.8, 0.3, 5200)

    @klang("pfeffer_pff", 1, -16, 0.0, bus="Nieser")
    def _(i):
        # Trifft genau die Nase: weiches Pfff, das in einer Wolke aus Körnchen zerstiebt
        s = 1.1; n = int(s * SR)
        pff = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 3000), (0.15, 1500), (1, 420)]), 0.9) * huelle(n, 0.003, 0.24))
        return raum2(mische((0, pff, 1.2), (0, blase(262, 0.25, 0.014, 0.5, 0, 0.13, 0.5, 0.7, 0.6), 0.7), (0.02, koerniger_pfeffer(1.2, 130, 1.3, 1100), 0.45)), 1.6, 0.28, 5000)

    @klang("nase_schnieft", 3, -16, 0.03, bus="Nieser")
    def _(i):
        # Kurzes nasses Schniefen: Luft reißt an zwei Nasenlöchern vorbei, die Flügel flattern, am Ende ein kleiner Schnalzer
        s = 0.34 + 0.06 * i; n = int(s * SR); u = np.linspace(0, 1, n)
        flattern = 0.62 + 0.38 * ton(np.linspace(30, 58, n))
        def loch(): return wandernd(rausch(s), 900 + 1500 * u ** 1.4 + 250 * i, 2.6) + 0.55 * resonanz(rausch(s), 480 + 40 * i, 5) * flattern + 0.18 * wandernd(rausch(s), 3000 + 1200 * u, 2)
        zug = weit(loch) * bogen(n, [(0, 0), (0.18, 0.75), (0.85, 1), (1, 0)])[:, None]
        return raum2(mische((0, zug, 1), (s - 0.02, tropfen(620 + 120 * i, 0.06), 0.6)), 1.4, 0.2, 4200)

    @klang("bruno_ha1", 1, -14, 0.0, bus="Nieser")
    def _(i):
        s = 1.2; n = int(s * SR)
        return raum2(luftholen(s, bogen(n, [(0, 58), (1, 73.4)]), [(0, 0), (0.3, 0.6), (0.85, 1), (1, 0)], 0.1), 2.0, 0.24, 3600)

    @klang("bruno_ha2", 1, -12, 0.0, bus="Nieser")
    def _(i):
        s = 1.9; n = int(s * SR)
        klirren = koernig(1.5, 26, lambda u: moden(0.12, [(zufall(1700, 4200), 1, 0.02)]) * zufall(0.2, 1) * u, lambda u: u, 0.9)
        return raum2(mische((0, luftholen(s, bogen(n, [(0, 65.4), (0.5, 73.4), (1, 98)]), [(0, 0), (0.25, 0.5), (0.9, 1), (1, 0)], 0.2), 1), (0.4, klirren, 0.10)), 2.2, 0.26, 3800)

    @klang("bruno_ha3", 1, -9.5, 0.0, bus="Nieser")
    def _(i):
        # Das ganz lange: Der Bauch hebt sich, das ganze Lager klirrt mit, ein Pfeifen schraubt sich durch die Tonleiter hoch, dann reißt alles schlagartig ab
        s = 4.0; n = int(s * SR); u = np.linspace(0, 1, n)
        y = luftholen(s, bogen(n, [(0, 65.4), (0.4, 82.4), (0.8, 110), (1, 139)]), [(0, 0), (0.12, 0.45), (0.6, 0.75), (0.985, 1), (1, 0)], 0.35)
        def pfeif(v):
            f = bogen(n, [(0, 330), (0.5, 523), (1, 1046.5)]) * v * (1 + 0.012 * u * ton(np.full(n, 8.0)))
            return ton(f) * bogen(n, [(0, 0), (0.4, 0.1), (0.98, 0.5), (1, 0)])
        geschirr = np.zeros((n, 2)); a = 1.0 # Töpfe und Münzen im Lager zittern immer schneller
        while a < 3.93:
            v = (a - 1) / 3; x = moden(0.09, [(zufall(900, 1500), 0.6, 0.02), (zufall(2100, 4800), 1, 0.014)], 0.0002); k = int(a * SR); x = seite(x, zufall(-0.9, 0.9))[:n - k]
            geschirr[k:k + len(x)] += x * (0.15 + 0.85 * v ** 1.5) * zufall(0.4, 1); a += 0.13 * (1 - 0.8 * v)
        erde = saettigen(ton(bogen(n, [(0, 36), (1, 55)])) * (0.7 + 0.3 * ton(bogen(n, [(0, 6), (1, 17)]))), 1.5) * u ** 1.5
        aus = saettigen(y / np.max(np.abs(y)) * 1.3, 1.3) + zwei(pfeif(1.0), pfeif(1.004)) * 0.16 + geschirr * 0.24 + erde[:, None] * 0.17
        return ende(aus, 0.02) # kein Nachhall: danach ist es totenstill

    @klang("tschi", 1, -4.5, 0.0, bus="Nieser")
    def _(i):
        s = 5.0; n = int(s * SR); q = int(1.5 * SR)
        schlag = saettigen(ton(bogen(n, [(0, 240), (0.012, 104), (0.1, 58), (0.5, 38), (1, 31)])) * huelle(n, 0.0005, 0.95, 0.12), 3.2)
        knall = weit(lambda: hoch(rausch(0.4), 300) * huelle(int(0.4 * SR), 0.0002, 0.05, 0.008))
        m = int(0.5 * SR); tsch = weit(lambda: (band(rausch(0.5), 1700, 8500) + 0.8 * resonanz(rausch(0.5), 2700, 2)) * bogen(m, [(0, 1), (0.4, 0.95), (1, 0)]))
        def iii(v): # zwei Kehlen, leicht verstimmt, macht den Schrei riesig
            x = norm(stimme(bogen(q, [(0, 147), (0.12, 262), (0.45, 196), (1, 98)]) * v, I_LAUT, 0.9)); return saettigen(x * 2.2, 1.6) * bogen(q, [(0, 0), (0.05, 1), (0.5, 0.75), (1, 0)])
        schrei = zwei(iii(1.0), iii(1.007))
        def orkan(): return wandernd(rausch(s), bogen(n, [(0, 3200), (0.08, 2000), (0.4, 850), (1, 220)]), 0.8) * bogen(n, [(0, 0), (0.015, 1), (0.25, 0.75), (1, 0)])
        spritzer = koernig(1.5, 75, lambda u: tropfen(zufall(480, 1700)) * zufall(0.2, 1), lambda u: (1 - u) ** 1.3, 1.0)
        # Alles, was nicht festgenagelt ist, fliegt vorbei: Fetzen flattern von der Mitte nach außen
        fetzen = []
        for k in range(15):
            d = zufall(0.25, 0.55); w = int(d * SR); f0 = zufall(700, 2200); r = 1 if k % 2 else -1
            x = wandernd(rausch(d), bogen(w, [(0, f0), (0.4, f0 * 1.7), (1, f0 * 0.6)]), 3) * bogen(w, [(0, 0), (0.45, 1), (1, 0)]) * (0.6 + 0.4 * ton(np.full(w, zufall(18, 34))))
            fetzen.append((0.12 + 0.17 * k + zufall(0, 0.1), seite(x, np.linspace(0.1 * r, 0.95 * r, w)), 0.9 * (1 - k / 19)))
        echo = tief(mono(tsch), 2600) * 1.0 # von der Schlafzimmerwand kommt es zurück
        topf = mische(*[(sum(0.23 * 0.8 ** j for j in range(k)), seite(moden(0.4, [(784, 1, 0.09), (1870, 0.6, 0.06), (3320, 0.3, 0.03)], 0.0003), 0.5), 0.8 ** k) for k in range(9)]) # ein Topfdeckel kommt zur Ruhe
        return raum2(dicht(mische((0, knall, 1.25), (0, schlag, 1.55), (0.015, tsch, 1.0), (0.10, schrei, 0.8), (0.02, weit(orkan), 1.5), (0.08, spritzer, 0.5), *fetzen, (0.95, seite(echo, -0.6), 0.16), (1.35, seite(echo, 0.6), 0.09), (3.0, topf, 0.10)), 2.8), 3.4, 0.28, 4200)

    @klang("sturm", 1, -17, 0, True, bus="Nieser")
    def _(i):
        # Wind, der einem um die Ohren zieht, mit zwei Pfeiftönen aus Brunos Nase
        s = 5.0
        def ohr(p):
            grund = kreis_rausch(s, lambda f: glocke(f, 300, 1.1) + 0.55 * glocke(f, 1000, 0.8) + 0.2 * glocke(f, 3400, 0.8)) * (0.68 + 0.2 * kreis_welle(s, 3, p) + 0.14 * kreis_welle(s, 7, 1.0 + p))
            pfiff = kreis_rausch(s, lambda f: glocke(f, 784, 0.03)) * (0.5 + 0.5 * kreis_welle(s, 4, p)) ** 2 + 0.6 * kreis_rausch(s, lambda f: glocke(f, 1175, 0.025)) * (0.5 + 0.5 * kreis_welle(s, 5, p + 2)) ** 2
            return grund + 0.22 * pfiff
        return zwei(ohr(0.0), ohr(1.6))

    @klang("schnief", 1, -19, 0.0, bus="Nieser")
    def _(i):
        # Danach: einmal hochziehen, ein kleines zufriedenes Hmm
        a = 0.6; n = int(a * SR); u = np.linspace(0, 1, n)
        zieh = weit(lambda: wandernd(rausch(a), 800 + 1900 * u ** 2, 2.6) + 0.7 * resonanz(rausch(a), 430, 5) * (0.5 + 0.5 * ton(np.linspace(28, 60, n)))) * bogen(n, [(0, 0), (0.7, 0.8), (0.95, 1), (1, 0)])[:, None]
        m = int(1.1 * SR); f = bogen(m, [(0, 82.4), (0.3, 98), (1, 65.4)])
        hm = norm(stimme(f, [(280, 4, 1.0), (760, 7, 0.35), (1500, 8, 0.12)], 0.12)) * bogen(m, [(0, 0), (0.2, 1), (0.7, 0.7), (1, 0)])
        return raum2(mische((0, zieh, 1.0), (0.585, tropfen(700), 0.6), (1.0, hm, 0.6)), 1.8, 0.22, 3600)

    @klang("rieseln", 1, -31, 0, True)
    def _(i):
        # Goldener Staub: lauter winzige Glöckchen, jedes an seinem Platz
        s = 6.0; l, r = [kreis_rausch(s, lambda f: glocke(f, 6500, 0.6)) * 0.05 * (0.7 + 0.3 * kreis_welle(s, 2, p)) for p in (0, 2)]
        for k in range(40):
            f = [1046.5, 1174.7, 1318.5, 1568, 1760, 2093, 2637][k % 7]; g = zufall(0.08, 0.45); p = zufall(-0.9, 0.9); wo = zufall(0, s)
            x = moden(0.7, [(f, 1, 0.13), (f * 2.76, 0.22, 0.04), (f * 5.4, 0.08, 0.012)]) * g
            kreis_dazu(l, wo, x, np.sqrt((1 - p) / 2)); kreis_dazu(r, wo, x, np.sqrt((1 + p) / 2))
        return zwei(l, r)

    @klang("hatschi_nehmen", 1, -16, 0.0, duckt=0.25)
    def _(i):
        # Das Kostbarste im Spiel: Tropfen, Glasglocke und ein Funkeln, das nach oben wegfliegt (C5, das Spiel zieht jeden weiteren höher)
        glas = moden(1.6, [(523.25, 1, 0.36), (524.6, 0.5, 0.33), (1046.5, 0.6, 0.28), (1568, 0.35, 0.2), (2110, 0.25, 0.1), (3950, 0.10, 0.04)], 0.0008)
        funkeln = [(0.05 + 0.045 * k, seite(moden(0.35, [(f, 1, 0.07), (f * 2.76, 0.2, 0.02)]), 0.7 * np.sin(k * 2.3)), 0.24 - 0.025 * k) for k, f in enumerate([1046.5, 1318.5, 1568, 2093, 2637, 3136])]
        return raum2(mische((0, blase(523.25, 0.16, 0.01, 0.5, 0.15, 0.08, 0.5, 0.35, 0.3), 0.75), (0.018, glas, 0.75), *funkeln), 1.2, 0.18, 6500)

    @klang("rueckkauf", 4, -19, 0.0)
    def _(i):
        # Eine Naht schnalzt fest, auf jedem Schritt ein Ton der Tonleiter: Fadenzug, Stich, Holzton
        n = int(0.04 * SR)
        zug = wandernd(rausch(0.04), np.linspace(1800, 5200, n), 4) * bogen(n, [(0, 0), (0.8, 1), (1, 0)])
        return schlauch(mische((0, zug, 0.5), (0.034, band(rausch(0.03), 1500, 8000) * huelle(int(0.03 * SR), 0.0002, 0.004), 0.7), (0.034, kalimba(261.63, 0.6), 0.8), (0.034, kalimba(523.25, 0.5), 0.45), (0.034, saite(523.25, 0.4, 0.9), 0.6), (0.034, ton(np.linspace(210, 95, 3500)) * huelle(3500, 0.001, 0.03), 0.6)), 0.22, 1.6)

    @klang("motor_auf", 1, -13, 0.0, duckt=0.4)
    def _(i):
        # Der Sauger dreht hoch: Wrrrrrumm bis zum stolzen Ton, dann rastet er satt ein und strahlt
        s = 1.35; n = int(s * SR); f = bogen(n, [(0, 65.4), (0.6, 196), (0.86, 268), (1, 261.6)])
        def motor(v): return tief(sum(ton(f * v * k * (1 + 0.002 * k)) / k ** 1.05 for k in range(1, 14)), 3200) * (0.8 + 0.2 * ton(f / 4)) * 0.42 + wandernd(rausch(s), f * 9, 1.8) * 0.7
        dreh = zwei(motor(1.0), motor(1.004)) * bogen(n, [(0, 0), (0.1, 0.5), (0.85, 1), (1, 0)])[:, None]
        klack = mische((0, band(rausch(0.03), 1500, 8000) * huelle(int(0.03 * SR), 0.0002, 0.005), 0.9), (0, moden(0.3, [(330, 1, 0.04), (870, 0.7, 0.03), (2100, 0.4, 0.015)], 0.0003), 0.9), (0, ton(np.linspace(180, 62, 9000)) * huelle(9000, 0.001, 0.08), 1.3))
        akkord = [(1.26 + 0.035 * k, seite(moden(1.5, [(h, 1, 0.42), (h * 2, 0.25, 0.2), (h * 5.4, 0.08, 0.03)], 0.001), [-0.5, 0.5, -0.2, 0.3][k]), 0.42) for k, h in enumerate([523.25, 659.25, 783.99, 1046.5])]
        return raum2(mische((0, dreh, 1.0), (1.25, klack, 1.0), *akkord), 0.9, 0.14, 5200)

    @klang("wurzel_waechst", 1, -17, 0.02)
    def _(i):
        # Der Stängel knarzt und streckt sich, Blätter klappen auf, die Blüte geht mit einem Tropfen und zwei Glocken auf
        s = 0.8; n = int(s * SR)
        knarz = band(rausch(s), 700, 3600) * np.clip(ton(bogen(n, [(0, 20), (1, 74)])), 0, 1) ** 4 * bogen(n, [(0, 0), (0.2, 1), (0.8, 0.8), (1, 0)])
        zug = ton(bogen(n, [(0, 196), (1, 523.25)]) * (1 + 0.012 * ton(np.full(n, 9.0)))) * bogen(n, [(0, 0), (0.5, 0.6), (1, 0)])
        blatt = [(0.25 + 0.17 * k, seite(blase(f, 0.12, 0.009, 0.5, 0.1, 0.06, 0.4, 0.3, 0.5), [-0.7, 0.7, -0.3][k]), 0.5) for k, f in enumerate([392, 440, 523.25])]
        return raum2(mische((0, knarz, 0.9), (0, zug, 0.32), *blatt, (0.76, blase(784, 0.16, 0.008, 0.5, 0.1, 0.08, 0.5, 0.4, 0.3), 0.9), (0.775, kalimba(784, 1.0), 0.7), (0.86, kalimba(1046.5, 1.1), 0.5)), 0.8, 0.14, 5600)

    @klang("rakete_spannt", 1, -16, 0.0)
    def _(i):
        # Gummi knarzt beim Ziehen immer enger, wie ein Luftballon zwischen den Fingern
        s = 1.0; n = int(s * SR); f = bogen(n, [(0, 98), (1, 294)])
        takt = np.clip(ton(bogen(n, [(0, 13), (1, 44)])), 0, 1) ** 2
        quietsch = norm(wandernd(rausch(s), f * 6, 13)) * 0.6 + norm(ton(f * 2) + 0.5 * ton(f * 4.02) + 0.3 * ton(f * 6.05)) * 0.5
        return schlauch(mische((0, quietsch * (0.25 + 0.75 * takt) * bogen(n, [(0, 0), (0.1, 0.5), (0.97, 1), (1, 0)]), 1), (0, band(rausch(s), 1500, 5000) * takt * bogen(n, [(0, 0.2), (0.95, 1), (1, 0)]), 0.25)), 0.25, 1.5)

    @klang("rakete_flitscht", 2, -12, 0.03)
    def _(i):
        # FLITSCH: Gummi knallt, der Boing eiert, der Fahrtwind zieht vorbei
        s = 0.9; n = int(s * SR)
        boing = ton(bogen(n, [(0, 131), (0.06, 523), (1, 165)]) * (1 + 0.10 * ton(np.linspace(38, 13, n)))) * huelle(n, 0.001, 0.26)
        wind = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 900), (0.15, 3800), (1, 600)]), 1.3) * huelle(n, 0.01, 0.28))
        return raum2(dicht(mische((0, band(rausch(0.05), 1200, 9000) * huelle(int(0.05 * SR), 0.0002, 0.007), 1.2), (0, saettigen(boing, 1.6), 0.9), (0, wind, 1.0), (0, ton(np.linspace(260, 80, 5000)) * huelle(5000, 0.001, 0.05), 1.2)), 1.8), 0.8, 0.12, 4600)

    @klang("rakete_klebt", 2, -16, 0.05)
    def _(i):
        # SPLATSCH: nasser Klatscher, dann schmatzt es fest
        n = int(0.3 * SR)
        nass = weit(lambda: band(rausch(0.12), 900, 7000) * huelle(int(0.12 * SR), 0.0004, 0.018))
        schmatz = wandernd(rausch(0.3), bogen(n, [(0, 600), (1, 2300)]), 5) * huelle(n, 0.03, 0.07)
        return raum2(dicht(mische((0, nass, 0.9), (0, ton(bogen(n, [(0, 392), (0.2, 131), (1, 98)])) * huelle(n, 0.0009, 0.07), 1.1), (0.05, schmatz, 1.1), (0.16, blase(330 + 60 * i, 0.12, 0.012, 0.4, 0.2, 0.05), 0.5)), 2.0), 0.5, 0.1, 4600)
