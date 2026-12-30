class_name StadtMasse
extends Masse
## Staub der Milbenstadt: dünne Wehen auf Straßen und Stufen. Der Grund darunter ist die Stadt selbst, mit vier Meter hohen
## Kanten. Darum liest sie den Grund aus einer feineren Karte als den Staub.

const FEIN := 0.2
const NF := 201

const FREI := [Vector3(0, 0, 2.7), Vector3(0, -5.4, 2.0), Vector3(5.3, -1.0, 2.7), Vector3(0.0, 4.7, 1.9)] # Brunnen, Balkon, Bühne, Trichter

static var _karte := PackedFloat32Array()  # einmal gerechnet, bleibt für jede Runde gleich

var anfang := PackedFloat32Array()        # so dick lag der Staub zu Beginn

static func grund(x: float, z: float) -> float:
	if _karte.is_empty():
		_karte.resize(NF * NF)
		for j in NF:
			for i in NF:
				_karte[j * NF + i] = Look.stadt_hoehe(i * FEIN - HALB, j * FEIN - HALB)
	var u := clampf((x + HALB) / FEIN, 0.0, NF - 1.001)
	var v := clampf((z + HALB) / FEIN, 0.0, NF - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * NF + i
	return lerpf(lerpf(_karte[k], _karte[k + 1], u - i), lerpf(_karte[k + NF], _karte[k + NF + 1], u - i), v - j)

func stadt_anlegen(flocken_: float, plan: Array) -> void:
	anlegen(grund, _oberflaeche.bind(plan), flocken_)
	anfang.resize(hoch.size())
	for k in hoch.size():
		anfang[k] = hoch[k] - boden[k]

static func _oberflaeche(x: float, z: float, plan: Array) -> float:
	return grund(x, z) + wehe(x, z, plan)

## So hoch liegt der Staub hier am Anfang. An Kanten, Treppen und Hauswänden bleibt keiner liegen.
static func wehe(x: float, z: float, plan: Array) -> float:
	var r := sqrt(x * x + z * z)
	var h := 0.75 + 0.45 * sin(x * 0.71 + 1.3) * cos(z * 0.63 - 0.4) + 0.3 * sin(x * 1.31 - z * 0.9)
	for k: float in Look.STADTKANTEN:
		h *= smoothstep(0.55, 1.5, absf(r - k))
	for q: Array in Look.RAMPEN:
		var w: float = q[1]
		var quer := absf(x * cos(w) - z * sin(w))
		if x * sin(w) + z * cos(w) > 0.0 and absf(r - float(q[0])) < 2.6:
			h *= smoothstep(1.2, 1.9, quer)
	for f: Vector3 in FREI:
		h *= smoothstep(f.z - 0.5, f.z + 0.4, Vector2(x - f.x, z - f.y).length())
	for p: Array in plan:
		var o: Vector3 = (p[0] as Transform3D).origin
		if not p[3]:
			h *= smoothstep(1.0, 1.7, Vector2(x - o.x, z - o.z).length())
	return maxf(0.0, h) * smoothstep(19.0, 18.2, r)

func hoehe(x: float, z: float) -> float:
	return grund(x, z) + maxf(0.0, dicke(x, z))

## 0 = so staubig wie am Anfang, 1 = blank. Wo nie eine Wehe lag, zählt die Umgebung.
func sauber(k: int) -> float:
	if anfang[k] > 0.12:
		return 1.0 - clampf((hoch[k] - boden[k]) / anfang[k], 0.0, 1.0)
	return -1.0
