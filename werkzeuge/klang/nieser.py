"""Klänge für den Großen Nieser: Pfefferkanone, Brunos Luftholen, der Knall und die Ruhe danach.
Wird von klaenge.py geladen. Bruno singt auch beim Niesen in C: Ha (C2), Haa (E2), Haaa (G2), Tschi (C3)."""
import numpy as np
import bausteine as B
from bausteine import *
from schichten import koerner, keks, filz, zufall

def stimme(f, formanten, rauh=0.15):
    """Kehle eines Riesen: weicher Puls mit Grundton f (Array), geformt vom Mundraum."""
    ph = np.cumsum(f * (1 + 0.012 * tief(B.rng.standard_normal(len(f)), 18) * 8)) / SR
    p = ph % 1.0
    puls = np.where(p < 0.62, np.sin(np.pi * p / 0.62) ** 2, 0) - 0.31
    puls = np.diff(puls, prepend=puls[0]) * 6 + puls * 0.35 + rauh * B.rng.standard_normal(len(f)) * np.where(p < 0.4, 1, 0.2)
    return sum(resonanz(puls, ff, q) * g for ff, q, g in formanten)

A_LAUT = [(560, 5, 1.0), (930, 7, 0.7), (2050, 9, 0.3)]
I_LAUT = [(265, 5, 1.0), (1900, 9, 0.7), (2600, 10, 0.5), (3300, 10, 0.25)]

def luftholen(s, f, laut, zittern):
    """Riesiges Einatmen: Luft strömt durch Rachen und Nase, darüber eine Stimme, die sich hochschraubt."""
    n = int(s * SR); u = np.linspace(0, 1, n)
    kurve = bogen(n, laut)
    beben = 1 - zittern * (0.5 + 0.5 * ton(bogen(n, [(0, 5), (1, 13)])))
    luft = wandernd(rausch(s), 420 + 900 * u, 1.1) * 1.3 + resonanz(rausch(s), 930, 4) * 0.7 + hoch(rausch(s), 2600) * 0.10
    st = stimme(f, A_LAUT, 0.5)
    st = st / np.max(np.abs(st))
    brust = tief(rausch(s), 90) * 5 * u
    return (luft * 0.55 + st * 0.75 * (0.4 + 0.6 * u) + brust * 0.5) * kurve * beben

def anmelden(klang):
    @klang("kanone_laden", 1, -19, 0.0)
    def _(i):
        # Pfeffermühle: Klappe auf, drei Körner poltern hinein, vier knirschende Kurbelschläge, Klappe zu
        def korn(f): return mische((0, moden(0.3, [(f, 1, 0.03), (f * 2.3, 0.5, 0.02)]), 1), (0, filz(0, 1.2), 0.6), (0.11, moden(0.2, [(f * 1.1, 1, 0.02)]), 0.4))
        def knirsch(): return koerner(0.2, 160, lambda u: keks(u, zufall(0.4, 1.3)), lambda u: np.sin(np.pi * min(1, u + 0.05)))
        klapp = moden(0.4, [(392, 1, 0.05), (1046, 0.5, 0.04), (2637, 0.3, 0.03)])
        return raum(mische((0, klapp, 0.6), (0.18, korn(294), 0.8), (0.38, korn(330), 0.8), (0.55, korn(262), 0.9),
            (0.72, knirsch(), 0.9), (0.95, knirsch(), 1.0), (1.18, knirsch(), 1.0), (1.40, knirsch(), 1.1), (1.68, klapp, 1.0), (1.69, ton(np.linspace(150, 80, 5000)) * huelle(5000, 0.001, 0.05), 1.0)), 0.6, 0.14, 3200)

    @klang("kanone_schuss", 1, -9, 0.0, bus="Nieser")
    def _(i):
        n = int(1.6 * SR)
        bumm = saettigen(ton(bogen(n, [(0, 262), (0.05, 82), (1, 41)])) * huelle(n, 0.001, 0.32), 2.8)
        knall = rausch(0.3) * huelle(int(0.3 * SR), 0.0003, 0.03)
        holz = moden(0.5, [(196, 1, 0.08), (311, 0.5, 0.06), (587, 0.3, 0.04)])
        return raum(mische((0, knall, 1.0), (0, bumm, 1.5), (0, holz, 0.6), (0.05, koerner(1.0, 60, lambda u: keks(u, zufall(0.3, 0.8)), lambda u: (1 - u) ** 2), 0.35)), 2.2, 0.36, 2200, 9)

    @klang("pfeffer_flug", 1, -20, 0.0, bus="Nieser")
    def _(i):
        # ein Pfeifen, das wegfliegt, immer höher und leiser
        s = 2.2; n = int(s * SR); f = bogen(n, [(0, 520), (0.4, 1175), (1, 784)])
        return raum(ton(f * (1 + 0.012 * ton(np.full(n, 7.0)))) * bogen(n, [(0, 0), (0.06, 1), (0.5, 0.4), (1, 0.05)]) * 0.5 + wandernd(rausch(s), f * 1.2, 5) * bogen(n, [(0, 0), (0.05, 1), (1, 0.05)]), 1.6, 0.4, 3000, 9)

    @klang("pfeffer_pff", 1, -17, 0.0, bus="Nieser")
    def _(i):
        s = 1.2; n = int(s * SR)
        return raum(mische((0, wandernd(rausch(s), bogen(n, [(0, 2600), (0.2, 1100), (1, 350)]), 1.0) * huelle(n, 0.004, 0.25), 1.3), (0, moden(0.3, [(330, 1, 0.05), (494, 0.6, 0.04)]), 0.7), (0.1, koerner(0.9, 55, lambda u: keks(u, 0.3), lambda u: 1 - u), 0.2)), 1.8, 0.4, 2600, 9)

    @klang("nase_schnieft", 3, -17, 0.03, bus="Nieser")
    def _(i):
        # kurzes nasses Schniefen: Luft durch ein enges Nasenloch
        s = 0.34 + 0.06 * i; n = int(s * SR); u = np.linspace(0, 1, n)
        y = wandernd(rausch(s), 700 + 900 * u + 200 * i, 2.4) + 0.7 * resonanz(rausch(s), 420, 5) * (0.6 + 0.4 * ton(np.linspace(34, 52, n)))
        return raum(y * bogen(n, [(0, 0), (0.25, 0.8), (0.8, 1), (1, 0)]), 1.4, 0.3, 2000, 9)

    @klang("bruno_ha1", 1, -14, 0.0, bus="Nieser")
    def _(i):
        s = 1.2; n = int(s * SR)
        return raum(luftholen(s, bogen(n, [(0, 58), (1, 73.4)]), [(0, 0), (0.3, 0.6), (0.85, 1), (1, 0)], 0.1), 2.0, 0.3, 1700, 9)

    @klang("bruno_ha2", 1, -12, 0.0, bus="Nieser")
    def _(i):
        s = 1.9; n = int(s * SR)
        return raum(luftholen(s, bogen(n, [(0, 65.4), (0.5, 73.4), (1, 98)]), [(0, 0), (0.25, 0.5), (0.9, 1), (1, 0)], 0.2), 2.2, 0.32, 1900, 9)

    @klang("bruno_ha3", 1, -9.5, 0.0, bus="Nieser")
    def _(i):
        # das ganz lange: der Bauch hebt sich, am Ende zittert alles und reißt schlagartig ab
        s = 4.0; n = int(s * SR)
        y = luftholen(s, bogen(n, [(0, 65.4), (0.4, 82.4), (0.8, 110), (1, 139)]), [(0, 0), (0.12, 0.45), (0.6, 0.75), (0.985, 1), (1, 0)], 0.35)
        pfeif = ton(bogen(n, [(0, 330), (0.5, 494), (1, 932)]) * (1 + 0.01 * ton(np.full(n, 8.0)))) * bogen(n, [(0, 0), (0.4, 0.1), (0.98, 0.5), (1, 0)])
        return ende(saettigen(y / np.max(np.abs(y)) * 1.3, 1.3) + 0.16 * pfeif, 0.02) # kein Nachhall: danach ist es totenstill

    @klang("tschi", 1, -4.5, 0.0, bus="Nieser")
    def _(i):
        s = 5.0; n = int(s * SR); t = np.arange(n) / SR
        schlag = saettigen(ton(bogen(n, [(0, 220), (0.02, 98), (0.12, 55), (0.5, 36), (1, 30)])) * huelle(n, 0.0006, 1.0, 0.12), 3.2)
        knall = rausch(0.5) * huelle(int(0.5 * SR), 0.0002, 0.05, 0.01)
        m = int(0.42 * SR); tsch = band(rausch(0.42), 1500, 7500) * bogen(m, [(0, 1), (0.5, 0.9), (1, 0)])
        q = int(1.5 * SR); fi = bogen(q, [(0, 147), (0.12, 262), (0.45, 196), (1, 98)])
        iii = stimme(fi, I_LAUT, 0.9); iii = saettigen(iii / np.max(np.abs(iii)) * 2.0, 1.6) * bogen(q, [(0, 0), (0.05, 1), (0.5, 0.75), (1, 0)])
        sturm = wandernd(rausch(s), bogen(n, [(0, 1900), (0.1, 1300), (0.4, 600), (1, 160)]), 0.8) * bogen(n, [(0, 0), (0.02, 1), (0.25, 0.8), (1, 0)])
        haut = koerner(3.0, 90, lambda u: filz(u, zufall(1, 3)), lambda u: (1 - u) ** 1.6)
        return raum(mische((0, knall, 1.4), (0, schlag, 1.7), (0.02, tsch, 0.9), (0.10, iii, 0.85), (0.03, sturm, 1.7), (0.2, haut, 0.5)), 3.6, 0.4, 2600, 9)

    @klang("sturm", 1, -17, 0, True, bus="Nieser")
    def _(i):
        s = 5.0
        y = kreis_rausch(s, lambda f: glocke(f, 260, 1.1) + 0.5 * glocke(f, 900, 0.8) + 0.12 * glocke(f, 3200, 0.8))
        return y * (0.7 + 0.2 * kreis_welle(s, 3) + 0.15 * kreis_welle(s, 7, 1.0))

    @klang("schnief", 1, -20, 0.0, bus="Nieser")
    def _(i):
        # danach: einmal hochziehen, ein kleines zufriedenes Hmm
        a = 0.6; n = int(a * SR); u = np.linspace(0, 1, n)
        zieh = (wandernd(rausch(a), 600 + 1100 * u ** 2, 2.6) + 0.8 * resonanz(rausch(a), 380, 5) * (0.5 + 0.5 * ton(np.linspace(28, 60, n)))) * bogen(n, [(0, 0), (0.7, 0.8), (0.95, 1), (1, 0)])
        m = int(1.1 * SR); f = bogen(m, [(0, 82.4), (0.3, 98), (1, 65.4)])
        hm = tief(sum(ton(f * k) / k ** 1.4 for k in range(1, 9)), 460) * bogen(m, [(0, 0), (0.2, 1), (0.7, 0.7), (1, 0)])
        return raum(mische((0, zieh, 1.0), (1.0, hm, 0.55)), 2.0, 0.34, 1500, 9)

    @klang("rieseln", 1, -33, 0, True)
    def _(i):
        s = 6.0; y = kreis_rausch(s, lambda f: glocke(f, 5200, 0.7)) * 0.12 * (0.7 + 0.3 * kreis_welle(s, 2))
        for k in range(26):
            f = [1046.5, 1318.5, 1568, 2093, 2637][k % 5]
            kreis_dazu(y, zufall(0, s), moden(0.6, [(f, 1, 0.12), (f * 2.76, 0.2, 0.04)]), zufall(0.1, 0.4))
        return y

    @klang("hatschi_nehmen", 1, -18, 0.0)
    def _(i):
        # Tropfen und Glasglocke in einem (C5, wird je Tropfen höher gespielt)
        n = int(0.2 * SR)
        return raum(mische((0, ton(bogen(n, [(0, 330), (0.3, 1046.5), (1, 900)])) * huelle(n, 0.001, 0.03), 0.7), (0.02, moden(1.4, [(523.25, 1, 0.3), (1046.5, 0.6, 0.25), (1568, 0.35, 0.18), (2093 * 1.01, 0.25, 0.1)]), 0.7)), 1.2, 0.26, 5200)

    @klang("rueckkauf", 4, -20, 0.0)
    def _(i):
        # eine Naht schnalzt fest, auf jedem Schritt ein Ton der Tonleiter
        return raum(mische((0, saite(261.63, 0.5, 0.6), 0.9), (0, band(rausch(0.05), 1500, 5000) * huelle(int(0.05 * SR), 0.0005, 0.008), 0.6), (0, filz(0, 1.0), 0.5)), 0.5, 0.12, 4200)

    @klang("motor_auf", 1, -14, 0.0)
    def _(i):
        # der Sauger dreht hoch: Wrrrrrumm bis zum stolzen Ton, dann ein sattes Einrasten
        s = 1.7; n = int(s * SR); f = bogen(n, [(0, 65.4), (0.55, 196), (0.72, 262), (1, 261.6)])
        motor = sum(ton(f * k * (1 + 0.002 * k)) / k ** 1.1 for k in range(1, 12)) * (0.8 + 0.2 * ton(f / 4))
        luft = wandernd(rausch(s), f * 6, 1.6) * 0.8
        kl = moden(1.0, [(523.25, 1, 0.25), (784, 0.7, 0.2), (1046.5, 0.5, 0.16)])
        return raum(mische((0, (tief(motor, 2200) * 0.5 + luft) * bogen(n, [(0, 0), (0.1, 0.5), (0.7, 1), (1, 0)]), 1.0), (1.2, kl, 0.8), (1.2, filz(0, 3), 1.0)), 1.0, 0.2, 3600)

    @klang("wurzel_waechst", 1, -18, 0.02)
    def _(i):
        # Stängel knarzt und streckt sich, die Blüte geht mit einem Tropfen auf
        s = 0.8; n = int(s * SR)
        knarz = band(rausch(s), 500, 2200) * np.clip(ton(bogen(n, [(0, 22), (1, 70)])), 0, 1) ** 3 * bogen(n, [(0, 0), (0.2, 1), (0.8, 0.8), (1, 0)])
        zug = ton(bogen(n, [(0, 196), (1, 392)]) * (1 + 0.01 * ton(np.full(n, 9.0)))) * bogen(n, [(0, 0), (0.5, 0.6), (1, 0)])
        return raum(mische((0, knarz, 0.8), (0, zug, 0.5), (0.72, moden(1.2, [(784, 1, 0.25), (1568, 0.4, 0.15), (2349, 0.2, 0.1)]), 0.7)), 0.9, 0.2, 4200)

    @klang("rakete_spannt", 1, -17, 0.0)
    def _(i):
        s = 1.0; n = int(s * SR); f = bogen(n, [(0, 98), (1, 294)])
        gummi = (tief(rausch(s), 900) * 1.2 + ton(f)) * (0.55 + 0.45 * ton(bogen(n, [(0, 12), (1, 34)])))
        return raum(gummi * bogen(n, [(0, 0), (0.1, 0.5), (1, 1)]), 0.4, 0.1, 2400)

    @klang("rakete_flitscht", 2, -13, 0.03)
    def _(i):
        s = 0.9; n = int(s * SR)
        return raum(mische((0, ton(bogen(n, [(0, 130), (0.1, 523), (1, 147)]) * (1 + 0.08 * ton(np.linspace(38, 14, n)))) * huelle(n, 0.001, 0.22), 1.0), (0, wandernd(rausch(s), bogen(n, [(0, 600), (0.15, 2400), (1, 400)]), 1.2) * huelle(n, 0.01, 0.25), 1.2), (0, tief(rausch(0.2), 700) * huelle(int(0.2 * SR), 0.001, 0.03), 1.6)), 1.0, 0.2, 3000)

    @klang("rakete_klebt", 2, -17, 0.05)
    def _(i):
        n = int(0.3 * SR)
        return raum(mische((0, tief(rausch(0.3), 900) * huelle(n, 0.001, 0.04) * 2, 1.0), (0, ton(bogen(n, [(0, 392), (0.3, 147), (1, 110)])) * huelle(n, 0.001, 0.06), 1.0), (0.05, wandernd(rausch(0.3), bogen(n, [(0, 500), (1, 1500)]), 4) * huelle(n, 0.02, 0.06), 0.8)), 0.5, 0.12, 2600)
