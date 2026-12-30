"""Klänge für die Welt im Nabel (Schicht 2 und 3): Lawinen, Harke, Trichter, Knoten, Finger, Hammer, Kekse.
Wird von klaenge.py geladen. Alles Stimmhafte liegt in C-Dur, tiefe Wucht kommt aus gestimmten 65/98 Hz."""
import numpy as np
import bausteine as B
from bausteine import *

def zufall(a, b): return B.rng.uniform(a, b)

def koerner(s, dichte, korn, kurve):
    """Viele kleine Stücke hintereinander: dichte je Sekunde, korn(k) = Klang, kurve = Stärke über die Zeit 0..1."""
    teile = []; t = 0.0
    while t < s:
        u = t / s
        teile.append((t, korn(u), kurve(u) * zufall(0.3, 1.0)))
        t += B.rng.exponential(1.0 / max(1.0, dichte * (0.25 + kurve(u))))
    return mische(*teile)

def filz(u=0.0, gross=1.0):
    n = int(0.1 * gross * SR)
    return tief(B.rng.standard_normal(n), zufall(260, 720) / gross) * huelle(n, 0.004, 0.03 * gross) + ton(np.linspace(190, 90, n) / gross) * huelle(n, 0.003, 0.03 * gross) * 0.5

def keks(u=0.0, gross=1.0):
    f = zufall(700, 2300) / gross; s = 0.07 * gross
    return moden(s, [(f, 1, 0.012 * gross), (f * 1.7, 0.6, 0.008 * gross), (f * 2.9, 0.4, 0.005 * gross)]) + band(rausch(s), 1200 / gross, 6000 / gross) * huelle(int(s * SR), 0.0004, 0.009 * gross) * 0.8

def rollen(s, schnell):
    """Schwere Kugel: tiefes Grollen, das im Takt der Umdrehung lauter wird. schnell = Umdrehungen je Sekunde über die Zeit."""
    n = int(s * SR); dreh = 0.5 + 0.5 * ton(schnell)
    return (tief(rausch(s), 120, 3) * 7 + ton(58 + 14 * dreh) * 0.7) * (0.35 + 0.65 * dreh ** 2)

def anmelden(klang):
    @klang("lawine_klein", 4, -21, 0.06)
    def _(i):
        s = 0.9; n = int(s * SR)
        huf = tief(rausch(s), 240) * bogen(n, [(0, 0), (0.08, 1), (1, 0)]) * 2
        return raum(mische((0, huf, 1), (0.02, koerner(0.7, 26, lambda u: filz(u, 1.3), lambda u: 1 - u), 0.8), (0, ton(np.linspace(120, 60, 4000)) * huelle(4000, 0.003, 0.06), 0.8)), 0.6, 0.15, 1600)

    @klang("lawine", 2, -14, 0.02)
    def _(i):
        # erst reißt es, dann ein tiefer Atemzug, dann kommt der ganze Hang: Wuuuusch mit hundert Filzbällen
        s = 3.4; n = int(s * SR)
        riss = band(rausch(0.3), 500, 3200) * huelle(int(0.3 * SR), 0.001, 0.05)
        wusch = wandernd(rausch(s), bogen(n, [(0, 160), (0.3, 850), (0.6, 520), (1, 150)]), 1.2) * bogen(n, [(0, 0), (0.12, 0.35), (0.34, 1), (0.6, 0.55), (1, 0)])
        bass = saettigen(ton(bogen(n, [(0, 98), (0.3, 65.4), (1, 49)])) * bogen(n, [(0, 0), (0.1, 0.8), (0.4, 1), (1, 0)]), 1.6)
        baelle = koerner(3.0, 60, lambda u: filz(u, zufall(1, 2.2)), lambda u: np.sin(np.pi * min(1, u * 1.3 + 0.05)) if u < 0.75 else (1 - u))
        return raum(mische((0, riss, 0.8), (0.08, wusch, 1.7), (0.05, bass, 0.8), (0.2, baelle, 0.7)), 1.8, 0.3, 1500, 9)

    @klang("geroell_klein", 4, -20, 0.06)
    def _(i):
        return raum(mische((0, keks(0, 3.2), 1.0), (0.01, ton(np.linspace(180, 70, 5000)) * huelle(5000, 0.001, 0.05), 0.9), (0.03, koerner(0.7, 34, lambda u: keks(u, zufall(0.8, 1.9)), lambda u: (1 - u) ** 1.5), 0.8)), 0.6, 0.14, 3000)

    @klang("geroell", 2, -13, 0.02)
    def _(i):
        s = 3.0; n = int(s * SR)
        knack = mische(*[(0.05 * k ** 1.3 * 0.5, keks(0, 4.5), 1) for k in range(4)])
        bass = saettigen(ton(bogen(n, [(0, 110), (0.25, 65.4), (1, 46)])) * bogen(n, [(0, 0), (0.08, 1), (0.4, 0.8), (1, 0)]), 2.0)
        grollen = band(rausch(s), 90, 700) * bogen(n, [(0, 0), (0.2, 1), (0.5, 0.6), (1, 0)])
        return raum(mische((0, knack, 1.1), (0.1, bass, 0.9), (0.12, grollen, 1.0), (0.18, koerner(2.6, 75, lambda u: keks(u, zufall(0.9, 3.0)), lambda u: (1 - u) ** 1.2), 0.75)), 1.6, 0.26, 2200, 9)

    @klang("harke_haken", 4, -23, 0.05)
    def _(i):
        # sieben Zinken fassen nacheinander in Filz, dann spannt der Stiel
        teile = []
        for k in range(7):
            f = 523.25 * [1, 1.125, 1.25, 1.5, 1.68, 2, 2.25][k] * 1.5
            teile.append((0.012 * k + zufall(0, 0.004), moden(0.12, [(f, 0.5, 0.02), (f * 2.7, 0.3, 0.012)]), 0.5))
        teile.append((0.02, wandernd(rausch(0.22), np.linspace(2600, 700, int(0.22 * SR)), 3) * huelle(int(0.22 * SR), 0.01, 0.07), 1.0))
        teile.append((0.06, ton(np.linspace(140, 95, 7000)) * huelle(7000, 0.004, 0.07), 0.7))
        return mische(*teile)

    @klang("harke_zug", 1, -25, 0, True)
    def _(i):
        # Fasern reißen einzeln, während der Holzstiel ächzt
        s = 2.4; t = np.arange(int(s * SR)) / SR
        ph = (t * 50 + 0.1 * kreis_welle(s, 5)) % 1.0
        y = kreis_filter(ph * 2 - 1, lambda f: glocke(f, 330, 0.4) + 0.6 * glocke(f, 760, 0.3))
        y = y / np.std(y) * (0.55 + 0.45 * kreis_welle(s, 2))
        for k in range(70):
            n = int(0.05 * SR); kreis_dazu(y, zufall(0, s), band(rausch(0.05), 900, 4200) * huelle(n, 0.0006, 0.008), zufall(0.6, 3.2))
        return y

    @klang("presse_fertig", 2, -19, 0.02)
    def _(i):
        # knirsch, knirsch, PFUMP und ein kleines Glöckchen
        teile = [(0.07 * k, band(rausch(0.09), 500, 2200) * huelle(int(0.09 * SR), 0.01, 0.03), 0.6 + 0.1 * k) for k in range(4)]
        n = 9000
        teile += [(0.3, saettigen(ton(np.linspace(210, 65.4, n)) * huelle(n, 0.002, 0.09), 1.8), 1.1), (0.3, tief(rausch(0.2), 700) * huelle(int(0.2 * SR), 0.002, 0.04), 1.2)]
        for k, f in enumerate([1046.5, 1318.5, 1568]): teile.append((0.36 + 0.05 * k, moden(0.6, [(f, 0.5, 0.16), (f * 2.76, 0.14, 0.06)]), 0.35))
        return raum(mische(*teile), 0.5, 0.14)

    @klang("knaeuel_trifft", 4, -20, 0.05)
    def _(i):
        n = 12000
        return raum(mische((0, saettigen(ton(np.linspace(170, 52, n)) * huelle(n, 0.0015, 0.11), 1.7), 1.2), (0, filz(0, 3.0), 1.2), (0.02, koerner(0.25, 40, filz, lambda u: 1 - u), 0.5)), 0.6, 0.18, 1500)

    @klang("halmfahrt", 1, -15, 0.0)
    def _(i):
        # durch den Strohhalm hochgeschlürft: der Hohlraum über dem Kopf wird kürzer, der Ton steigt, am Ende Plopp
        s = 3.0; n = int(s * SR); u = np.linspace(0, 1, n)
        f = 98 * 2 ** (3.0 * u ** 1.7)
        flatter = 0.6 + 0.4 * ton(11 + 26 * u)
        luft = wandernd(rausch(s), f * 4, 6) * 1.3 + wandernd(rausch(s), f * 7, 5) * 0.6
        pfeife = ton(f) * 0.35 + ton(f * 3) * 0.1
        ringe = np.zeros(n); k = 0
        for w in np.cumsum(np.linspace(0.16, 0.03, 34)):
            if w > s - 0.1: break
            j = int(w * SR); x = moden(0.05, [(600 + 1500 * w / s, 1, 0.008)]); ringe[j:j + len(x)] += x * 0.6
        y = (luft + pfeife) * flatter * bogen(n, [(0, 0), (0.08, 0.5), (0.9, 1), (1, 0)]) + ringe
        m = 7000; korken = saettigen(ton(80 + 500 * np.exp(-np.arange(m) / SR / 0.02)) * huelle(m, 0.001, 0.09), 1.6)
        return raum(mische((0, y, 1), (s - 0.03, korken, 1.3)), 0.5, 0.14, 3000)

    @klang("trichter_stellen", 2, -18, 0.02)
    def _(i):
        blech = moden(1.0, [(392, 1, 0.25), (784 * 1.01, 0.5, 0.16), (1175, 0.5, 0.12), (2093, 0.25, 0.07)])
        n = int(0.5 * SR)
        return raum(mische((0, filz(0, 2.4), 1.2), (0.01, blech, 0.7), (0.13, blech, 0.3), (0.2, wandernd(rausch(0.5), bogen(n, [(0, 300), (1, 1900)]), 5) * bogen(n, [(0, 0), (0.8, 1), (1, 0)]), 0.9)), 0.6, 0.16)

    @klang("faden_los", 3, -16, 0.0)
    def _(i):
        # ein armdicker Faden springt aus dem Knoten: riesige Saite, jedes Ende einen Ton höher
        f = [130.8, 164.8, 196.0][i]
        n = int(0.4 * SR)
        peitsche = wandernd(rausch(0.4), bogen(n, [(0, 400), (0.4, 3400), (1, 500)]), 2) * bogen(n, [(0, 0), (0.4, 1), (1, 0)])
        return raum(mische((0, saite(f, 1.8, 0.35, 0.997), 1.0), (0, saite(f * 1.5, 1.4, 0.3, 0.996), 0.5), (0, peitsche, 0.8), (0, filz(0, 2.5), 1.0)), 1.2, 0.25, 2600)

    @klang("knoten_rollt", 1, -13, 0.0)
    def _(i):
        s = 4.3; n = int(s * SR); u = np.linspace(0, 1, n)
        y = rollen(s, 0.6 + 4.6 * u ** 1.8) * bogen(n, [(0, 0), (0.1, 0.35), (1, 1)])
        return raum(mische((0, saettigen(y, 0.8), 1), (0.2, koerner(4.0, 45, lambda q: filz(q, zufall(1, 2.4)), lambda q: q ** 1.4), 0.5)), 1.2, 0.2, 1200, 9)

    @klang("knoten_wand", 1, -11, 0.0)
    def _(i):
        n = int(1.4 * SR); t = np.arange(n) / SR
        wumm = saettigen(ton(49 + 130 * np.exp(-t / 0.05)) * huelle(n, 0.002, 0.45), 2.2)
        wabbel = tief(rausch(1.4), 260) * (0.5 + 0.5 * ton(9 - 3 * t)) * huelle(n, 0.01, 0.4) * 2.5
        return raum(mische((0, wumm, 1.4), (0, filz(0, 4.5), 1.2), (0.06, wabbel, 0.7)), 1.6, 0.3, 900, 9)

    @klang("knoten_bricht", 1, -11, 0.0)
    def _(i):
        # Haut reißt wie Trommelfell, dann fällt etwas Schweres sehr tief, unten macht es Ping: der Ring ist nicht weit
        n = int(1.2 * SR); t = np.arange(n) / SR
        riss = band(rausch(0.7), 300, 2600) * (0.4 + 0.6 * (ton(np.linspace(30, 90, int(0.7 * SR))) > 0)) * huelle(int(0.7 * SR), 0.002, 0.22)
        wumm = saettigen(ton(42 + 210 * np.exp(-t / 0.045)) * huelle(n, 0.0015, 0.5), 2)
        m = int(1.5 * SR); fall = ton(bogen(m, [(0, 900), (1, 180)])) * bogen(m, [(0, 0), (0.1, 0.5), (1, 0)])
        ping = moden(2.0, [(1568, 1, 0.7), (1568 * 2.756, 0.4, 0.3), (1568 * 5.4, 0.15, 0.1)])
        return raum(mische((0, riss, 1.2), (0.03, wumm, 1.5), (0.5, fall, 0.16), (2.05, ping, 0.22), (2.3, ping, 0.09), (0.3, koerner(1.6, 40, lambda u: filz(u, 2), lambda u: 1 - u), 0.5)), 2.8, 0.42, 1700, 9)

    @klang("finger_kommt", 1, -13, 0.0)
    def _(i):
        # etwas Riesiges verschiebt die Luft; Bruno brummt schlaftrunken in C
        s = 5.6; n = int(s * SR); u = np.linspace(0, 1, n)
        luft = tief(rausch(s), 170, 3) * 6 * u ** 2.2
        hm = np.zeros(n)
        for w, d, f in [(0.5, 0.9, 65.4), (1.6, 1.3, 73.4)]:
            a = int(w * SR); m = int(d * SR); g = f * (1 + 0.05 * np.sin(np.linspace(0, np.pi, m)))
            q = sum(ton(g * h) / h ** 1.1 for h in range(1, 12)); q = resonanz(q, 300, 3) + 0.6 * resonanz(q, 720, 4)
            hm[a:a + m] += q / np.max(np.abs(q)) * np.sin(np.linspace(0, np.pi, m)) ** 0.6
        return raum(mische((0, luft, 1), (0, hm, 0.9)), 1.8, 0.3, 900, 9)

    @klang("finger_kratzt", 1, -12, 0.0)
    def _(i):
        # Krrrrrratsch: Fingernagel über Haut und Fusseln, riesig und langsam
        s = 3.5; n = int(s * SR); u = np.linspace(0, 1, n)
        rillen = 0.35 + 0.65 * np.clip(ton(20 + 12 * np.sin(np.pi * u)), 0, 1) ** 0.5
        y = (wandernd(rausch(s), 300 + 700 * np.sin(np.pi * u), 1.6) * 1.4 + band(rausch(s), 900, 2800) * 0.35) * rillen
        return raum(mische((0, y * bogen(n, [(0, 0), (0.06, 1), (0.85, 0.9), (1, 0)]), 1), (0, tief(rausch(s), 110) * 5 * np.sin(np.pi * u), 1), (0.1, koerner(3.2, 40, lambda q: filz(q, zufall(1, 2)), lambda q: np.sin(np.pi * q)), 0.6)), 1.5, 0.25, 1500, 9)

    @klang("rutschen", 1, -28, 0, True)
    def _(i):
        s = 2.0
        return kreis_rausch(s, lambda f: glocke(f, 420, 0.7) + 0.3 * glocke(f, 1500, 0.6)) * (0.75 + 0.25 * kreis_welle(s, 5))

    @klang("knistern_gold", 3, -23, 0.0)
    def _(i):
        return raum(mische(*[(0.045 * k, moden(0.5, [(f, 0.6, 0.14), (f * 2.76, 0.2, 0.05)]), 0.5) for k, f in enumerate([1568, 2093, 2637][: 3])], (0, filz(0, 1.0), 0.5)), 0.7, 0.2, 6000)

    @klang("hammer_schlag", 5, -20, 0.04)
    def _(i):
        n = 6000
        return mische((0, saettigen(ton(np.linspace(260, 80, n)) * huelle(n, 0.0008, 0.035), 2), 1.1), (0, moden(0.12, [(1245, 0.6, 0.02), (2890, 0.4, 0.012), (4100, 0.2, 0.008)]), 0.6), (0.002, keks(0, 1.8), 0.9))

    @klang("keks_bricht", 4, -17, 0.04)
    def _(i):
        return raum(mische((0, keks(0, 4.0), 1.3), (0.015, keks(0, 2.6), 1.0), (0, ton(np.linspace(150, 60, 7000)) * huelle(7000, 0.001, 0.07), 1.0), (0.04, koerner(0.5, 60, lambda u: keks(u, zufall(0.7, 1.8)), lambda u: (1 - u) ** 2), 0.8)), 0.5, 0.14, 3500)
