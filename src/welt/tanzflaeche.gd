class_name Tanzflaeche
extends Node3D
## Wo das Moor trocken ist, liegen runde Platten. Wer darauf tritt, lässt sie leuchten, jede mit eigener Farbe und eigenem Ton.

const ABSTAND := 2.05
const RADIUS := 0.95
const JE_BILD := 40                   # so viele Platten rücken je Bild auf die Höhe des Moors
const AN_S := 0.15
const AUS_S := 0.6
const FARBEN := [Color("ff4fa0"), Color("ffb02e"), Color("36d6ff"), Color("8f6bff"), Color("5cff9d"), Color("ff6b3d"), Color("f4ff5c"), Color("4f7bff")]

var welt: Welt
var karte: Trockenkarte
var plaetze: Array[Vector2] = []
var vorgabe := PackedInt32Array()     # Tanzwettbewerb: diese Platten leuchten der Reihe nach vor
var _an := PackedFloat32Array()
var _soll := PackedFloat32Array()     # so lange leuchtet sie noch voll
var _dick := PackedFloat32Array()     # 0 = noch Moor, 1 = Platte
var _hoch := PackedFloat32Array()
var _mm := MultiMesh.new()
var _reihe := 0
var _unter: Dictionary = {}           # Spieler -> Platte

func aufbauen(w: Welt, t: Trockenkarte) -> void:
	welt = w
	karte = t
	name = "Tanzflaeche"
	for j in range(-9, 10):
		for i in range(-9, 10):
			var p := Vector2(i + 0.5 * (j & 1), j * 0.866) * ABSTAND
			if p.length() < welt.schichtwelt.thema.rand - 0.8:
				plaetze.append(p)
	_an.resize(plaetze.size()); _soll.resize(plaetze.size()); _dick.resize(plaetze.size()); _hoch.resize(plaetze.size())
	var netz := CylinderMesh.new()
	netz.top_radius = RADIUS
	netz.bottom_radius = RADIUS * 1.04
	netz.height = 0.1
	netz.radial_segments = 28
	netz.rings = 1
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = netz
	_mm.instance_count = plaetze.size()
	for k in plaetze.size():
		_mm.set_instance_color(k, FARBEN[ton(k)])
		_mm.set_instance_custom_data(k, Color(0, 0, 0, 0))
		_mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(plaetze[k].x, -80, plaetze[k].y)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = stoff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -60, -20), Vector3(40, 40, 40))
	add_child(mi)

static var _stoff: ShaderMaterial

## Platzhalter, bis der Stoff "tanzplatte" da ist
static func stoff() -> ShaderMaterial:
	if _stoff == null:
		_stoff = ShaderMaterial.new()
		_stoff.shader = load("res://src/welt/tanzplatte.gdshader")
	return _stoff

## Welcher der acht Töne, zugleich die Farbe. Nachbarn klingen verschieden.
func ton(k: int) -> int:
	return (k * 3 + int(plaetze[k].y * 2.0) + 64) % Glitzermoor.PLATTEN

func platte_bei(p: Vector3) -> int:
	var j := roundi(p.z / (ABSTAND * 0.866))
	var best := RADIUS + 0.15
	var aus := -1
	for k in plaetze.size():
		if absf(plaetze[k].y - j * ABSTAND * 0.866) < ABSTAND and plaetze[k].distance_to(Vector2(p.x, p.z)) < best:
			best = plaetze[k].distance_to(Vector2(p.x, p.z))
			aus = k
	return aus

func ist_platte(k: int) -> bool:
	return k >= 0 and _dick[k] > 0.5

func leuchten(k: int, dauer := 0.25) -> void:
	if ist_platte(k):
		_soll[k] = maxf(_soll[k], dauer)

func _process(dt: float) -> void:
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		var k := platte_bei(s.ort) if s.im_nabel() and s.ort.y < welt.gelaende.hoehe(s.ort.x, s.ort.z) + 0.5 else -1
		if ist_platte(k):
			_soll[k] = maxf(_soll[k], 0.1)
			if int(_unter.get(id, -1)) != k:
				Klang.spiele("platte_%d" % ton(k), Vector3(plaetze[k].x, _hoch[k], plaetze[k].y), 1.0, 0.8 if s.lokal else 0.5)
		_unter[id] = k
	for q in mini(JE_BILD, plaetze.size()):
		_reihe = (_reihe + 1) % plaetze.size()
		_ruecken(_reihe, dt * plaetze.size() / JE_BILD)
	for k in plaetze.size():
		if _soll[k] > 0.0 or _an[k] > 0.0:
			_soll[k] = maxf(0.0, _soll[k] - dt)
			_an[k] = move_toward(_an[k], 1.0 if _soll[k] > 0.0 else 0.0, dt / (AN_S if _soll[k] > 0.0 else AUS_S))
			_mm.set_instance_custom_data(k, Color(_an[k], 0, 0, 0))

func _ruecken(k: int, dt: float) -> void:
	var p := plaetze[k]
	var soll := smoothstep(0.35, 0.7, karte.trocken(p.x, p.y))
	var h := welt.schichtwelt.masse.hoehe(p.x, p.y)
	if soll == _dick[k] and absf(h - _hoch[k]) < 0.01:
		return
	_dick[k] = move_toward(_dick[k], soll, dt * 1.5)
	_hoch[k] = h
	var m := welt.schichtwelt.masse
	var n := Vector3(m.hoehe(p.x - 0.7, p.y) - m.hoehe(p.x + 0.7, p.y), 1.4, m.hoehe(p.x, p.y - 0.7) - m.hoehe(p.x, p.y + 0.7)).normalized()
	var b := Basis(Quaternion(Vector3.UP, n)).scaled_local(Vector3(maxf(0.001, _dick[k]), 1.0, maxf(0.001, _dick[k])))
	_mm.set_instance_transform(k, Transform3D(b, Vector3(p.x, h - 0.02 - 0.3 * (1.0 - _dick[k]), p.y)))
