"""Backt aus den Blender-Netzen "Haut" und "Tal" die Höhenkarten, auf denen das Spiel läuft.
Nach jedem neuen bauch.glb/tal.glb einmal aufrufen: python3 werkzeuge/hoehenkarte.py
Format hoehenkarte.bin: n (int32), halb (float32), dann n*n Höhen der Haut, dann n*n Höhen des Tals (float32)."""
import json, struct, os
import numpy as np
O = os.path.join(os.path.dirname(__file__), "../assets/modelle/")
N, HALB = 641, 48.0

def lesen(datei, name):
    b = open(O + datei, "rb").read(); l = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + l]); roh = b[28 + l:]
    nd = next(x for x in j["nodes"] if x["name"] == name)
    p = j["meshes"][nd["mesh"]]["primitives"][0]
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]]; k = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        x = np.frombuffer(roh, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return x.reshape(-1, k) if k > 1 else x
    return acc(p["attributes"]["POSITION"]).astype(float), acc(p["indices"]).reshape(-1, 3)

def backen(v, ix):
    h = np.full((N, N), -999.0); e = 2 * HALB / (N - 1)
    g = (v[:, [0, 2]] + HALB) / e
    for a, b, c in ix:
        p, q, r = g[a], g[b], g[c]
        x0 = max(0, int(np.ceil(min(p[0], q[0], r[0]) - 1e-6))); x1 = min(N - 1, int(max(p[0], q[0], r[0]) + 1e-6))
        z0 = max(0, int(np.ceil(min(p[1], q[1], r[1]) - 1e-6))); z1 = min(N - 1, int(max(p[1], q[1], r[1]) + 1e-6))
        if x0 > x1 or z0 > z1: continue
        d = (q[0] - p[0]) * (r[1] - p[1]) - (r[0] - p[0]) * (q[1] - p[1])
        if abs(d) < 1e-12: continue
        x, z = np.meshgrid(np.arange(x0, x1 + 1), np.arange(z0, z1 + 1))
        u = ((x - p[0]) * (r[1] - p[1]) - (r[0] - p[0]) * (z - p[1])) / d
        w = ((q[0] - p[0]) * (z - p[1]) - (x - p[0]) * (q[1] - p[1])) / d
        m = (u >= -1e-6) & (w >= -1e-6) & (u + w <= 1 + 1e-6)
        y = v[a, 1] + u * (v[b, 1] - v[a, 1]) + w * (v[c, 1] - v[a, 1])
        t = h[z0:z1 + 1, x0:x1 + 1]; t[m] = np.maximum(t[m], y[m])
    return h

haut = backen(*lesen("bauch.glb", "Haut")); tal = backen(*lesen("tal.glb", "Tal"))
print("Löcher in der Haut:", (haut < -900).sum(), " Tal belegt:", (tal > -900).mean().round(3))
tal = np.maximum(tal, haut)
with open(O + "hoehenkarte.bin", "wb") as f:
    f.write(struct.pack("<if", N, HALB)); f.write(haut.astype("<f4").tobytes()); f.write(tal.astype("<f4").tobytes())
r = np.arange(0, 48, 2); i = lambda x: int(round((x + HALB) / (2 * HALB) * (N - 1)))
print("Profil +Z Haut:", [(int(k), round(float(haut[i(k), i(0)]), 1)) for k in r])
print("Profil +Z Tal:", [(int(k), round(float(tal[i(k), i(0)]), 1)) for k in r[:12]])
