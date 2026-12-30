class_name Keksregen
extends Node3D
## Bruno isst im Schlaf: Fünf Sekunden glüht der Landeplatz, dann fällt ein riesiger Keks von oben und zerspringt.

const WARNUNG_S := 5.0
const FALL_S := 1.5
const HOCH := 42.0
const GROSS := 5.0

var welt: Welt
var _t := -1.0
var _ort := Vector2.ZERO
var _saat := 0
var _anzahl := 0
var _basis := 0
var _keks: MeshInstance3D
var _ring: MeshInstance3D
var _licht: OmniLight3D

func _ready() -> void:
	_keks = MeshInstance3D.new()
	_keks.mesh = Thema._netz("gestein_keks", "KeksNah2", 2.0)
	_keks.material_override = Look.material("keks")
	_keks.scale = Vector3(1, 0.8, 1) * GROSS
	_keks.visible = false
	add_child(_keks)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 2.3
	t.outer_radius = 2.6
	_ring.mesh = t
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.62, 0.2)
	_ring.material_override = m
	_ring.visible = false
	add_child(_ring)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffb04a")
	_licht.omni_range = 9.0
	_licht.light_energy = 0.0
	add_child(_licht)

func starten(saat: int, anzahl: int, basis: int) -> void:
	_saat = saat
	_anzahl = anzahl
	_basis = basis
	_t = 0.0
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var a := z.randf() * TAU
	_ort = Vector2(sin(a), cos(a)) * z.randf_range(3.0, 11.0)
	welt.hinweis.emit("Mmmh … Bruno isst im Schlaf. Achtung, Keks von oben!")
	Klang.spiele_flach("mampfen")

func _process(dt: float) -> void:
	if _t < 0.0:
		return
	var vorher := _t
	_t += dt
	var y := welt.gelaende.hoehe(_ort.x, _ort.y)
	var v := welt.gelaende.versatz(_ort.x, _ort.y)
	_ring.visible = _t < WARNUNG_S + FALL_S
	_ring.position = Vector3(_ort.x, y + v + 0.5, _ort.y)
	_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 9.0)) * lerpf(1.6, 1.0, minf(1.0, _t / WARNUNG_S))
	_licht.position = _ring.position + Vector3.UP * 1.5
	_licht.light_energy = (2.0 + 2.0 * sin(_t * 9.0)) if _ring.visible else 0.0
	if _t >= WARNUNG_S:
		var f := minf(1.0, (_t - WARNUNG_S) / FALL_S)
		_keks.visible = f < 1.0
		_keks.position = Vector3(_ort.x, y + v + HOCH * (1.0 - f * f), _ort.y)
		_keks.rotation = Vector3(_t * 1.7, _t * 0.8, _t * 1.1)
		if vorher < WARNUNG_S + FALL_S and _t >= WARNUNG_S + FALL_S:
			_zerspringen(Vector3(_ort.x, y, _ort.y))
			_t = -1.0

func _zerspringen(o: Vector3) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = _saat + 1
	var nr := welt.schichtwelt.thema.nr
	var flocke := Spiel.bal.flocke(nr)
	var wert := float(Spiel.bal.schicht(nr)["wert"])
	for k in _anzahl:
		var w := z.randf() * TAU
		var weg := Vector3(sin(w), 0, cos(w))
		var menge := flocke * z.randf_range(1.0, 7.0)
		welt.fusselfeld.anlegen(o + weg * z.randf_range(0.2, 1.8) + Vector3.UP * z.randf_range(0.6, 2.5), weg * z.randf_range(2.0, 8.0) + Vector3.UP * z.randf_range(3.0, 9.0), menge, menge * wert, welt.schichtwelt.thema.farbe(z), Tank.art_fuer(0, nr), _basis + k)
	Klang.spiele("keks_bricht", o, 0.45)
	Klang.spiele("geroell", o, 1.1)
	for k in 3:
		welt.effekte.zeigen("staub", o + Vector3(z.randf_range(-2, 2), 1, z.randf_range(-2, 2)))
		welt.effekte.zeigen("kruemel", o + Vector3.UP * 1.5)
	var d := welt.ich.ort.distance_to(o)
	welt.ich.wackeln(1.4 * clampf(1.0 - d / 25.0, 0.0, 1.0))
	if d < 5.0 and not welt.ich.gebunden:
		welt.ich.schleudern(((welt.ich.ort - o) * Vector3(1, 0, 1)).normalized() * 7.0 + Vector3.UP * 5.0)
