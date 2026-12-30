"""Klänge fürs Glattrasieren (docs/GLATTE-HAUT.md): Rasierhobel, Schaumröllchen, der Ping, wenn alles spiegelglatt ist. Wird von klaenge.py geladen.
Das Gefühl: eine einzige lange, cremige Bewegung. Nichts kratzt, außer man vergisst den Schaum."""
from bausteine import *
from nieser import stimme, norm, A_LAUT

def zf(a, b): return rng.uniform(a, b)

def anmelden(klang):
    @klang("hobel", 1, -21, 0, True, bus="Hand")
    def _(i):
        # Langes weiches Schhhhk: Schaum gleitet cremig zur Seite, darin knipsen feine Stoppeln wie Prickeln, die Klinge singt ganz leise ein C.
        # Fünf Züge je Schleife, passend zu den 0,8 s der Bewegung. Heller wird es, wenn das Spiel die Tonhöhe mit der Glätte anhebt
        s = 4.0
        def ohr(p):
            zug = 0.80 + 0.20 * kreis_welle(s, 5, p * 0.4)
            creme = kreis_rausch(s, lambda f: glocke(f, 1500, 0.75) + 0.42 * glocke(f, 3900, 0.6)) * zug
            unten = kreis_rausch(s, lambda f: glocke(f, 330, 0.6)) * (0.8 + 0.2 * kreis_welle(s, 5, 1.2)) * 0.30
            y = creme * 0.55 + unten + kreis_rausch(s, lambda f: glocke(f, 1046.5, 0.012) + 0.6 * glocke(f, 1568, 0.010)) * 0.085 * zug
            for _ in range(230):
                f = zf(2300, 5600); kreis_dazu(y, zf(0, s), moden(0.012, [(f, 1, zf(0.001, 0.0028))], 0.0002), zf(0.1, 1) ** 1.8 * 1.5)
            for _ in range(34): # Schaumbläschen platzen
                f = zf(500, 1300); m = int(0.03 * SR); kreis_dazu(y, zf(0, s), ton(np.linspace(f, f * 1.7, m)) * huelle(m, 0.001, 0.007), zf(0.15, 0.55))
            return y
        return zwei(ohr(0.0), ohr(1.0))

    @klang("hobel_trocken", 1, -23, 0, True, bus="Hand")
    def _(i):
        # Ohne Schaum: die Klinge stottert über Stoppeln. Soll sagen "so nicht", ohne in den Ohren wehzutun
        s = 2.0; n = int(s * SR); t = np.arange(n) / n
        ph = (t * 74 + 1.6 * np.sin(2 * np.pi * 3 * t)) % 1.0; ruck = np.exp(-ph / 0.16)
        def ohr(): return kreis_rausch(s, lambda f: glocke(f, 1250, 0.5) + 0.35 * glocke(f, 2900, 0.5)) * (0.15 + 0.85 * ruck)
        holz = kreis_filter(ruck - ruck.mean(), lambda f: glocke(f, 240, 0.7) + 0.4 * glocke(f, 720, 0.4)); holz = holz / np.std(holz)
        return zwei(ohr() + 0.22 * holz, ohr() + 0.22 * holz)

    @klang("roellchen", 3, -17, 0.0, bus="Hand", leiter=[0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24])
    def _(i):
        # Feuchtes "Fft" und ein kleiner Sahneplopp. Rollt eins nach dem anderen davon, klettern sie eine Tonleiter hoch
        s = 0.17; n = int(s * SR)
        fft = weit(lambda: wandernd(rausch(s), bogen(n, [(0, 1300 + 200 * i), (0.35, 4200), (1, 1900)]), 1.7) * bogen(n, [(0, 0), (0.16, 1), (0.5, 0.5), (1, 0)]))
        sahne = blase(523.25, 0.18, 0.016, 0.45, 0.12, 0.075, 0.35, 0.55, 0.4)
        perlen = koernig(0.14, 90, lambda u: ton(np.linspace(1900, 3100, 500)) * huelle(500, 0.0005, 0.003) * zf(0.1, 0.5), lambda u: 1 - u, 0.8)
        return schlauch(mische((0, fft, 0.75), (0.055, sahne, 0.85), (0.055, kalimba(523.25, 0.45, 0.6), 0.35), (0.05, perlen, 0.4)), 0.2, 1.2)

    @klang("glatt_ping", 1, -11, 0.0, duckt=0.35)
    def _(i):
        # Der Lichtstreifen wandert über den Bauch: ein nasser Finger auf dem Glasrand zieht von links nach rechts hoch, dann PING, ganz rein, und ein Akkord geht auf wie Sonne
        s = 1.25; n = int(s * SR); u = np.linspace(0, 1, n)
        f = bogen(n, [(0, 523.25), (0.55, 784), (1, 1568)])
        streif = (ton(f) + 0.35 * ton(f * 1.004) + 0.16 * ton(f * 2.0)) * bogen(n, [(0, 0), (0.7, 0.5), (0.97, 0.75), (1, 0)]) + wandernd(rausch(s), np.clip(f * 3.2, 0, 6500), 5) * bogen(n, [(0, 0), (0.8, 0.8), (1, 0)]) * 0.5
        glitzer = [(s * k / 15, seite(moden(0.45, [(h, 1, 0.09), (h * 2.76, 0.2, 0.025)]), -0.9 + 1.8 * k / 14), 0.08 + 0.012 * k) for k, h in enumerate([1046.5 * 2 ** (x / 12) for x in (0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 16, 19, 21, 24)])]
        ping = moden(3.4, [(1568, 1, 0.95), (1570.5, 0.55, 0.9), (3136, 0.34, 0.5), (4704, 0.12, 0.22), (8460, 0.07, 0.05), (784, 0.35, 0.7)], 0.0006)
        m = int(3.0 * SR); auf = bogen(m, [(0, 0), (0.18, 1), (0.5, 0.6), (1, 0)])
        chor = [(s + 0.02, seite(sum(ton(np.full(m, h * v) * (1 + 0.002 * ton(np.full(m, 4.6 + 0.3 * k)))) for v in (1, 1.004, 0.997)) * auf, p), 0.075) for k, (h, p) in enumerate([(261.63, 0), (392, -0.6), (523.25, 0.6), (659.25, -0.4), (783.99, 0.4), (1174.7, 0)])]
        warm = ton(np.linspace(140, 65.4, 16000)) * huelle(16000, 0.004, 0.16)
        return raum2(mische((0, seite(streif, np.linspace(-0.9, 0.9, n)), 0.32), *glitzer, (s, ping, 1.0), (s, warm, 0.5), *chor), 2.4, 0.22, 7000)

    @klang("bruno_seufzt", 1, -15, 0.0)
    def _(i):
        # Ganz zufrieden im Schlaf: tief durch die Nase ein, dann "Hmmm-haaah", die Stimme sinkt wie ein Kopf ins Kissen
        a = 1.0; na = int(a * SR); u = np.linspace(0, 1, na)
        ein = weit(lambda: wandernd(rausch(a), 520 + 700 * u, 2.2) + 0.35 * wandernd(rausch(a), 1900 + 900 * u, 2)) * bogen(na, [(0, 0), (0.7, 1), (1, 0)])[:, None]
        h = 0.75; nh = int(h * SR); hm = norm(stimme(bogen(nh, [(0, 98), (0.45, 131), (1, 123)]), [(270, 4, 1.0), (800, 7, 0.35), (1500, 8, 0.12)], 0.12)) * bogen(nh, [(0, 0), (0.25, 1), (0.85, 0.9), (1, 0)])
        s = 1.9; n = int(s * SR); f = bogen(n, [(0, 123), (0.3, 98), (1, 62)])
        aah = norm(stimme(f, A_LAUT, 0.35)) * bogen(n, [(0, 0), (0.08, 1), (0.45, 0.5), (0.85, 0.08), (1, 0)])
        hauch = weit(lambda: resonanz(rausch(s), 640, 2.4) + 0.6 * resonanz(rausch(s), 1150, 3) + 0.25 * resonanz(rausch(s), 2700, 2)) * bogen(n, [(0, 0), (0.15, 0.8), (0.5, 1), (1, 0)])[:, None]
        return raum2(mische((0, ein, 0.35), (1.1, hm, 0.75), (1.79, aah, 0.9), (1.79, hauch, 0.35)), 2.0, 0.2, 3800)
