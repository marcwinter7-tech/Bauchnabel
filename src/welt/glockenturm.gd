class_name Glockenturm
extends Node3D
## Glockenturm im Lager, ab Schicht 13: Er läutet bei jedem neuen Knopf einmal, beim Durchbruch dreimal, bei einer neuen Bestzeit
## siebenmal, und jedes Mal, wenn jemand am Seil zieht. Dann kommen Milben gucken, was los ist. Nach dem dritten Mal nicht mehr.

const NAH := 2.6
const ABSTAND_S := 0.85               # zwischen zwei Schlägen
const VERGESSEN_S := 120.0            # danach fallen die Milben wieder darauf herein
const GEDULD := 3
const HER := Vector3(1.6, 0.0, 6.5)   # von hier kommen sie angelaufen, im Turm gemessen
const LAUF_S := 2.2
const GUCKT_S := 3.4

var welt: Welt
var _ring: Node3D
var _kloeppel: Node3D
var _seil: Node3D
var _seil_hoch := 0.0
var _offen := 0
var _uhr := 0.0
var _schwung := Feder.new(26.0, 1.6)
var _zug := Feder.new(90.0, 9.0)
var _gezogen := 0
var _ruhe := 0.0
var _milben: Array[Node3D] = []
var _guckt := -1.0

func aufbauen() -> void:
	name = "Glockenturm"
	var turm := Modelle.laden("glockenturm")
	add_child(turm)
	_ring = turm.find_child("Glocke", true, false)
	_kloeppel = turm.find_child("Kloeppel", true, false)
	_seil = turm.find_child("Seilzug", true, false)
	_seil_hoch = _seil.position.y
	Spiel.gekauft.connect(_neuer_knopf)
	Spiel.durchbruch_geschafft.connect(func(_b: float, _nr: int) -> void: laeuten(3))
	Spiel.schneller_geschafft.connect(func(_nr: int, _z: float, _v: float) -> void: laeuten(7))

func _neuer_knopf(id: String, stufe: int) -> void:
	if stufe == 1 and Kaeufe.ist_einmalig(Spiel.bal.nach_id.get(id, {"stufen": 0})):
		laeuten(1)

func nah(ort: Vector3) -> bool:
	return _seil != null and Vector2(ort.x - _seil.global_position.x, ort.z - _seil.global_position.z).length() < NAH and ort.y > -4.0

func aufforderung() -> String:
	return "E: am Glockenseil ziehen"

func benutzen() -> void:
	_ziehen.rpc()

func laeuten(mal: int) -> void:
	_offen = maxi(_offen, mal)

@rpc("any_peer", "call_local", "reliable")
func _ziehen() -> void:
	if _offen > 0 or _schwung.v.length() > 6.0:
		return
	_zug.stoss(Vector3(0, -5.0, 0))
	laeuten(1)
	_gezogen += 1
	_ruhe = VERGESSEN_S
	if _gezogen <= GEDULD and _guckt < 0.0:
		_guckt = 0.0

func _process(dt: float) -> void:
	_uhr -= dt
	if _offen > 0 and _uhr <= 0.0:
		_uhr = ABSTAND_S
		_offen -= 1
		_schwung.stoss(Vector3(0, 0, 3.4 if _offen % 2 else -3.4))
		Klang.spiele("glocke_klein", _ring.global_position, 1.0, 1.0)
	_ruhe -= dt
	if _ruhe <= 0.0:
		_gezogen = 0
	_ring.rotation.z = _schwung.schritt(dt).z
	_kloeppel.rotation.z = -0.4 * _ring.rotation.z
	_seil.position.y = _seil_hoch + _zug.schritt(dt).y
	_gucken(dt)

## Drei Milben laufen herbei, schauen hinauf und gehen enttäuscht wieder.
func _gucken(dt: float) -> void:
	if _guckt < 0.0:
		return
	if _milben.is_empty():
		for k in 3:
			var m := Modelle.laden("milbe")
			for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"]:
				for h: Node3D in m.find_children(n, "Node3D", true, false):
					h.visible = false
			add_child(m)
			_milben.append(m)
	_guckt += dt
	var t := _guckt
	var ende := LAUF_S * 2.0 + GUCKT_S + 0.6
	for k in _milben.size():
		var m := _milben[k]
		var q := t - k * 0.3
		var platz := Vector3(-1.1 + k * 1.1, 0, 2.3 + 0.3 * (k % 2))
		var her := HER + Vector3(k * 0.8, 0, 0)
		var weg := smoothstep(0.0, LAUF_S, q) - smoothstep(LAUF_S + GUCKT_S, LAUF_S * 2.0 + GUCKT_S, q)
		var laeuft := q < LAUF_S or q > LAUF_S + GUCKT_S
		m.visible = t < ende and q > 0.0
		m.position = her.lerp(platz, weg) + Vector3.UP * (absf(sin(q * 14.0)) * 0.16 if laeuft else 0.0)
		var hin := (platz - her) if q < LAUF_S + GUCKT_S else (her - platz)
		m.rotation = Vector3(0.0 if laeuft else 0.35 * smoothstep(LAUF_S, LAUF_S + 0.4, q), atan2(hin.x, hin.z) if laeuft else PI, 0)
	if t >= ende:
		_guckt = -1.0
