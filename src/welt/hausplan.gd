class_name Hausplan
extends RefCounted
## Wo in Brunos Haus welches Möbel steht. Reine Rechnung, bei allen Mitspielern gleich: erst das Schlafzimmer von Hand, wie im
## Rundbild aus Schicht 1, dann ringsum Küche, Bad, Flur und Dachboden, bis die Anzahl stimmt. Was keinen Platz hat, wird gestapelt.
## x nach rechts, z zum Lager hin. Das Bett steht mit dem Kopf an der hinteren Wand.

const HALB := Vector2(10.0, 8.0)        # halbe Größe des Schlafzimmers
const WAND := 0.45                      # halbe Dicke samt Luft
const AUSSEN := 15.7
const TUER := Vector2(-10.0, 5.0)       # Mitte der Tür in der linken Wand
const TUER_BREIT := 3.0
const DURCHGANG := Vector2(10.0, 4.6)   # und nach rechts ins Bad
const FLUR := 3.2                       # vorne bleibt so weit nach links und rechts frei, da kommt man herein
const TRICHTER := Vector2(1.2, 12.0)
const TRICHTER_FREI := 3.6

class Stueck:
	var form := ""
	var art := 0                        # Spielart: Farbe und Kleinigkeiten
	var x := 0.0
	var z := 0.0
	var gier := 0.0
	var mass := 1.0
	var unter := -1                     # steht auf diesem Stück

	func halb() -> Vector2:
		var m: Vector3 = Moebelform.MASS[form] * mass * 0.5
		return Vector2(m.x, m.z)

	func hoch() -> float:
		return Moebelform.MASS[form].y * mass

	## Halbe Ausdehnung entlang der Achsen des Hauses
	func breit() -> Vector2:
		var h := halb()
		var c := absf(cos(gier))
		var s := absf(sin(gier))
		return Vector2(h.x * c + h.y * s, h.x * s + h.y * c)

const ZIMMER := [ # Form, Spielart, x, z, Vierteldrehungen, steht auf
	["kopfteil", 0, -5.0, -7.35, 0, -1], ["bettteil", 0, -5.0, -5.45, 0, -1], ["bettteil", 1, -5.0, -2.42, 0, -1], ["bettteil", 2, -5.0, 0.61, 0, -1],
	["matratze", 0, -5.0, -5.45, 0, 1], ["matratze", 1, -5.0, -2.42, 0, 2], ["matratze", 2, -5.0, 0.61, 0, 3],
	["nachttisch", 0, -0.75, -6.8, 0, -1], ["schrank", 0, 8.5, -4.2, 3, -1], ["kommode", 0, 8.7, 0.6, 3, -1], ["regal", 0, 9.0, 7.0, 2, -1],
	["tisch", 0, 4.3, -6.3, 0, -1], ["stuhl", 1, 4.3, -4.3, 2, -1], ["stuhl", 3, -4.6, 4.2, 0, -1], ["kommode", 2, -4.0, 6.8, 2, -1],
]
const RAEUME := [ # Küche links, Bad rechts, Dachboden hinten, Flur vorne: was dort stehen mag
	["herd", "waschbecken", "tisch", "stuhl", "regal", "kommode", "stuhl"],
	["waschbecken", "wandstueck", "regal", "kommode", "stuhl", "waschbecken"],
	["schrank", "kommode", "kopfteil", "wandstueck", "stuhl", "regal", "matratze"],
	["schrank", "regal", "stuhl", "wandstueck", "kommode", "nachttisch"],
]
const TRAEGT := ["tisch", "kommode", "herd", "nachttisch", "matratze", "schrank"] # darauf lässt sich stapeln
const OBENAUF := ["stuhl", "kommode", "nachttisch", "matratze", "stuhl"]

static func plan(anzahl: int) -> Array[Stueck]:
	var l: Array[Stueck] = []
	for a: Array in ZIMMER:
		if l.size() < anzahl:
			var s := Stueck.new()
			s.form = a[0]
			s.art = a[1]
			s.x = a[2]
			s.z = a[3]
			s.gier = a[4] * PI * 0.5
			s.unter = a[5]
			l.append(s)
	var w := RandomNumberGenerator.new()
	w.seed = 1717
	while l.size() < anzahl:
		if not _stellen(l, w) and not _stapeln(l, w) and not _dazwischen(l, w):
			_irgendwo(l, w)
	return l

static func raum(x: float, z: float) -> int:
	if absf(x) < HALB.x and absf(z) < HALB.y:
		return -1
	if absf(z) > HALB.y and absf(z) - HALB.y >= absf(x) - HALB.x:
		return 2 if z < 0.0 else 3
	return 0 if x < 0.0 else 1

static func _stellen(l: Array[Stueck], w: RandomNumberGenerator) -> bool:
	for versuch in 60:
		var a := w.randf() * TAU
		var r := sqrt(w.randf_range(70.0, AUSSEN * AUSSEN))
		var s := Stueck.new()
		s.x = sin(a) * r
		s.z = cos(a) * r
		var wo := raum(s.x, s.z)
		if wo < 0:
			continue
		s.form = RAEUME[wo][w.randi() % RAEUME[wo].size()]
		s.art = 2 if s.form == "wandstueck" and wo == 1 else w.randi() % 3
		s.gier = (w.randi() % 4) * PI * 0.5 + w.randf_range(-0.08, 0.08)
		s.mass = w.randf_range(0.60, 0.78)
		if frei(l, s, 0.10):
			l.append(s)
			return true
	return false

## Passt ein Stück hierher, ohne in Wand, Tür, Flur, Trichter oder einem anderen Möbel zu stecken?
static func frei(l: Array[Stueck], s: Stueck, luft: float) -> bool:
	var b := s.breit()
	if Vector2(absf(s.x) + b.x, absf(s.z) + b.y).length() > AUSSEN + 0.7:
		return false
	if absf(s.x) - b.x < HALB.x + WAND and absf(s.z) - b.y < HALB.y + WAND:
		return false
	if s.z > 0.0 and absf(s.x) - b.x < FLUR and s.z + b.y > HALB.y: # der Weg vom Eingang
		return false
	if Vector2(maxf(0.0, absf(s.x - TRICHTER.x) - b.x), maxf(0.0, absf(s.z - TRICHTER.y) - b.y)).length() < TRICHTER_FREI:
		return false
	for q: Vector2 in [TUER, DURCHGANG]:
		if absf(s.z - q.y) < b.y + TUER_BREIT * 0.5 and absf(s.x - q.x) < b.x + 2.0:
			return false
	for t in l:
		var c := t.breit()
		if t.unter < 0 and absf(s.x - t.x) < b.x + c.x + luft and absf(s.z - t.z) < b.y + c.y + luft:
			return false
	return true

static func _stapeln(l: Array[Stueck], w: RandomNumberGenerator) -> bool:
	for versuch in 80:
		var k := ZIMMER.size() + w.randi() % maxi(1, l.size() - ZIMMER.size())
		if k >= l.size() or l[k].form not in TRAEGT or (l[k].form == "schrank" and l[k].mass > 0.7):
			continue
		var schon := false
		for t in l:
			schon = schon or t.unter == k
		if schon or _boden(l, k) > 4.2:
			continue
		var s := Stueck.new()
		s.form = OBENAUF[w.randi() % OBENAUF.size()]
		s.art = w.randi() % 3
		s.x = l[k].x
		s.z = l[k].z
		s.gier = l[k].gier + w.randf_range(-0.22, 0.22)
		s.mass = minf(l[k].mass, w.randf_range(0.52, 0.66))
		s.unter = k
		if s.breit().x <= l[k].breit().x + 0.35 and s.breit().y <= l[k].breit().y + 0.35:
			l.append(s)
			return true
	return false

static func _boden(l: Array[Stueck], k: int) -> float:
	return l[k].hoch() + (_boden(l, l[k].unter) if l[k].unter >= 0 else 0.0)

## In die letzten Lücken passen noch kleine Stühle und Nachttische. Überall nachsehen statt nur auf gut Glück.
static func _dazwischen(l: Array[Stueck], w: RandomNumberGenerator) -> bool:
	var s := Stueck.new()
	s.form = ["stuhl", "nachttisch"][w.randi() % 2]
	s.art = w.randi() % 3
	s.mass = 0.52
	var ab := w.randi() % 961
	for k in 961:
		var q := (ab + k * 7) % 961
		s.x = -15.0 + (q % 31)
		s.z = -15.0 + floorf(q / 31.0)
		if frei(l, s, 0.04):
			l.append(s)
			return true
	return false

## Ist wirklich alles voll (sehr viele Mitspieler), stehen Stühle dicht an der Außenwand.
static func _irgendwo(l: Array[Stueck], w: RandomNumberGenerator) -> void:
	var s := Stueck.new()
	s.form = "stuhl"
	s.mass = 0.5
	var a := w.randf_range(0.35, TAU - 0.35)
	s.x = sin(a) * (AUSSEN - 0.2)
	s.z = cos(a) * (AUSSEN - 0.2)
	s.gier = a
	l.append(s)
