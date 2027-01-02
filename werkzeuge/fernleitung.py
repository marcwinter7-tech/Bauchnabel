"""Nachgestellte Internetleitung für koop.sh fern=1: 127.0.0.1:24600 -> 24517, 30 ms je Weg mit Schwankung, 2 % der Pakete gehen verloren.
fernleitung.py 1300: Größere Pakete kommen nie an, wie bei manchen Tunneln und Mobilfunk"""
import heapq, random, select, socket, sys, time
grenze = int(sys.argv[1]) if len(sys.argv) > 1 and sys.argv[1] != "0" else 65535
vorn = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); vorn.bind(("127.0.0.1", 24600))
wege, warten, n = {}, [], 0          # je Gast ein eigener Anschluss zum Gastgeber, wie im Router
menge = {"hoch": [0, 0], "runter": [0, 0]}; sek, letzte = time.time(), {"hoch": 0, "runter": 0}
while True:
    jetzt = time.time()
    while warten and warten[0][0] <= jetzt:
        _, _, s, d, an = heapq.heappop(warten); s.sendto(d, an)
    if jetzt - sek >= 1:
        for k in menge: menge[k][1] = max(menge[k][1], menge[k][0] - letzte[k]); letzte[k] = menge[k][0]
        sek = jetzt; print("LEITUNG " + ", ".join(f"{'vom' if k == 'runter' else 'zum'} Gastgeber {v[0] / 1e6:.2f} MB, höchstens {v[1] * 8 / 1e6:.2f} Mbit/s" for k, v in menge.items()), flush=True)
    for s in select.select([vorn] + list(wege.values()), [], [], 0.002)[0]:
        try: d, wer = s.recvfrom(65535)
        except OSError: continue
        if s is vorn:
            if wer not in wege: wege[wer] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); wege[wer].bind(("127.0.0.1", 0))
            aus, an, k = wege[wer], ("127.0.0.1", 24517), "hoch"
        else: aus, an, k = vorn, next(w for w, x in wege.items() if x is s), "runter"
        menge[k][0] += len(d); n += 1
        if random.random() > 0.02 and len(d) <= grenze: heapq.heappush(warten, (jetzt + random.uniform(0.027, 0.036), n, aus, d, an))
