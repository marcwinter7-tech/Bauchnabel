class_name TafelLage
extends RefCounted
## Wo liegt welcher Knopf? Rechnet nur, zeichnet nichts.
## Die Tafel ist der Nabel von oben: jede Schicht ein Ring, innen die tiefste. Der Nabel wächst mit:
## Solange die inneren Ringe verdeckt sind, rücken die äußeren zusammen, damit alles auf einen Blick passt.
## Lage, Fäden und Schichten kommen aus daten/balancing.json, Feld "tafel".

const ABSTAND := 1.68        # so nah dürfen Knöpfe höchstens kommen (1 = eine Einheit der Tafel)
const INNEN_MIN := 5.6       # so viel Platz bleibt mindestens für den Fusselberg in der Mitte
const RAND := 1.12           # vom Knopfring bis zur Filzkante

var brett := 1
var knoepfe: Array[Dictionary] = []
var schichten: Array[int] = []
var achse: Dictionary = {}   # Zweig -> Winkel seines Fadens

var _r: Dictionary = {}      # id -> Abstand zur Mitte
var _w: Dictionary = {}      # id -> Winkel neben der Achse
var _ring: Dictionary = {}   # Schicht -> mittlerer Abstand
var _versatz: Dictionary = {}

func _init(bal: Balancing, nr: int) -> void:
	brett = nr
	var summe: Dictionary = {}
	var anzahl: Dictionary = {}
	for u in bal.upgrades:
		if not u.has("tafel") or int(u["tafel"]["brett"]) != nr:
			continue
		knoepfe.append(u)
		var p := Vector2(float(u["tafel"]["x"]), float(u["tafel"]["y"]))
		var z: String = u["zweig"]
		if not achse.has(z):
			achse[z] = p.angle()
		_r[u["id"]] = p.length()
		_w[u["id"]] = angle_difference(achse[z], p.angle())
		var s := int(u["schicht"])
		if not schichten.has(s):
			schichten.append(s)
		summe[s] = float(summe.get(s, 0.0)) + p.length()
		anzahl[s] = int(anzahl.get(s, 0)) + 1
	schichten.sort()
	for s in schichten:
		_ring[s] = summe[s] / anzahl[s]

## Tiefste Schicht dieses Bretts, die bei dieser Spielschicht offen ist, 0 = noch keine.
func offen(schicht: int) -> int:
	var aus := 0
	for s in schichten:
		if s <= schicht:
			aus = s
	return aus

func _versatz_bei(n: int) -> float:
	if _versatz.has(n):
		return _versatz[n]
	var innen: float = _ring[n]
	var r := minf(innen, INNEN_MIN)
	while r < innen:
		if _passt(n, innen - r):
			break
		r += 0.1
	_versatz[n] = maxf(0.0, innen - r)
	return _versatz[n]

func _passt(n: int, v: float) -> bool:
	var orte := PackedVector2Array()
	for u in knoepfe:
		if int(u["schicht"]) <= n:
			orte.append(_lege(u, v))
	for i in orte.size():
		for j in range(i + 1, orte.size()):
			if orte[i].distance_squared_to(orte[j]) < ABSTAND * ABSTAND:
				return false
	return true

func _lege(u: Dictionary, v: float) -> Vector2:
	var r: float = _r[u["id"]]
	var neu := maxf(0.6, r - v)
	# Seitlicher Abstand bleibt gleich, nur der Weg zur Mitte wird kürzer
	return Vector2.from_angle(float(achse[u["zweig"]]) + float(_w[u["id"]]) * r / neu) * neu

## auf = offene Schicht, beim Durchbruch gleitet der Wert von n nach n+1.
func versatz(auf: float) -> float:
	var a := offen(int(floorf(auf)))
	var b := offen(int(ceilf(auf)))
	if a == 0:
		a = b
	if b == 0:
		return 0.0
	return lerpf(_versatz_bei(a), _versatz_bei(b), smoothstep(0.0, 1.0, auf - floorf(auf)) if a != b else 0.0)

func ort(id: String, auf: float) -> Vector2:
	return _lege(Spiel.bal.nach_id[id], versatz(auf))

func ring(schicht: int, auf: float) -> float:
	return float(_ring[schicht]) - versatz(auf)

## Äußere Kante jedes offenen Rings, von außen nach innen, zuletzt der Rand des Fusselbergs.
func kanten(auf: float) -> PackedFloat32Array:
	var aus := PackedFloat32Array()
	var v := versatz(auf)
	var letzte := 0.0
	for s in schichten:
		if s > int(ceilf(auf)):
			break
		aus.append(float(_ring[s]) - v + RAND)
		letzte = float(_ring[s]) - v - RAND
	if aus.is_empty():
		aus.append(3.0)
		letzte = 0.5
	aus.append(maxf(letzte, 0.4))
	return aus

## Kante mit handgeschnittener Unregelmäßigkeit. Dieselbe Formel steht in tafel_grund.gdshader.
static func schnitt(r: float, winkel: float, nr: int) -> float:
	var n := float(nr)
	return r * (1.0 + 0.013 * sin(winkel * 3.0 + n * 1.7) + 0.008 * sin(winkel * 7.0 + n * 2.9)) + 0.035 * sin(winkel * 23.0 + n)
