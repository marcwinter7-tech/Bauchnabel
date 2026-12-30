import math
def umriss(art, a):
    """Grundriss je Art: neu = rund, verhalten = Blüte, zahl = gerändelte Münze, wahl = Kissen"""
    if art == 'verhalten': return 1 - .055 * (1 - abs(math.cos(a * 4))) ** 1.2
    if art == 'zahl': return 1 - .035 * (.5 + .5 * math.cos(a * 28))
    if art == 'wahl': c, s = abs(math.cos(a)), abs(math.sin(a)); return .93 / (c ** 5 + s ** 5) ** .2
    return 1.
