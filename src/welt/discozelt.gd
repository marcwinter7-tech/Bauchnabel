class_name Discozelt
extends Node3D
## Discozelt im Lager, ab Schicht 12: Kommt jemand herein, dreht sich die kleine Kugel und wirft Lichtpunkte. Der Boden merkt sich
## die letzten acht Tanzschritte und leuchtet sie nach. Jeder Rechner macht das selbst, aus den Orten der Spieler.

const INNEN := 2.35                   # bis hier steht man drin
const PLATTEN := Vector2(0.55, 2.3)   # die acht Tortenstücke liegen in diesem Ring
const PLATTE_HOCH := 0.12
const PUNKTE := 14
const SCHRITTE := 8
const PAUSE_S := 2.2                  # so lange tanzt niemand, dann tanzt der Boden vor
const LANG_S := 0.42                  # je Schritt, wenn keine Musik läuft
const TOENE := [Color("#ff4fae"), Color("#34c8dc"), Color("#ffc64a"), Color("#9a5cff"), Color("#ff7a5c"), Color("#34c8dc"), Color("#ff4fae"), Color("#ffc64a")]

## Es steht jenseits des Rings, auf dem man sonst läuft: ein Weg am Fundregal vorbei und der Platz rund ums Zelt
const VORPLATZ: Array[Vector3] = [Vector3(-6.0, 6.2, 50.0), Vector3(-9.0, 3.8, 45.4)]

var welt: Welt
var _kugel: Node3D
var _platten: Array[GeometryInstance3D] = []
var _hell := PackedFloat32Array()
var _punkte: Array[Decal] = []
var _schritte := PackedInt32Array()
var _steht: Dictionary = {}           # Spieler -> Platte
var _dreh := 0.0
var _winkel := 0.0
var _ruhe := 0.0
var _vor := -1
var _uhr := 0.0

func aufbauen() -> void:
	name = "Discozelt"
	welt.gelaende.vorplatz = VORPLATZ
	var zelt := Modelle.laden("discozelt")
	add_child(zelt)
	_kugel = Modelle.laden("discokugel_welt")
	_kugel.scale = Vector3.ONE * 0.42
	zelt.find_child("Kugel", true, false).add_child(_kugel)
	for k in 8:
		var p := zelt.find_child("Platte_%d" % k, true, false) as GeometryInstance3D
		p.set_instance_shader_parameter("ton", TOENE[k])
		p.position.y += PLATTE_HOCH
		_platten.append(p)
	(zelt.find_child("Stern", true, false) as Node3D).position.y += PLATTE_HOCH
	# Unter dem Zelt wölbt sich die Haut. Die groben Flicken darüber hätten Zacken und leuchteten nicht mit, deshalb liegen die Platten höher.
	for f: MeshInstance3D in zelt.find_children("Bodenflicken*", "MeshInstance3D", true, false):
		f.visible = f.get_aabb().size.x > 4.0 or f.get_aabb().position.z > 2.5
	_hell.resize(8)
	for k in PUNKTE:
		var f := Discokugeln.fleck(0.4)
		f.size.y = 0.8
		add_child(f)
		_punkte.append(f)

## Auf welcher Platte steht man hier? Ort im Zelt gemessen, Platte 0 liegt am Eingang. -1 = auf keiner
static func platte(p: Vector3) -> int:
	var r := Vector2(p.x, p.z).length()
	return posmod(roundi(atan2(p.x, p.z) / (TAU / 8.0)), 8) if r > PLATTEN.x and r < PLATTEN.y else -1

func schritt(k: int) -> void:
	_hell[k] = 1.0
	_ruhe = 0.0
	_vor = -1
	_schritte.append(k)
	while _schritte.size() > SCHRITTE:
		_schritte.remove_at(0)

func _process(dt: float) -> void:
	var drin := false
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		var p := to_local(s.ort) if s.ort.distance_to(global_position) < 5.0 else Vector3(9, 9, 9)
		if Vector2(p.x, p.z).length() > INNEN or absf(p.y) > 2.5:
			_steht.erase(id)
			continue
		drin = true
		var k := platte(p)
		if k >= 0 and s.am_boden and int(_steht.get(id, -1)) != k:
			_steht[id] = k
			schritt(k)
	_dreh = move_toward(_dreh, 1.0 if drin else 0.0, dt * 0.5)
	if _dreh <= 0.0 and not drin:
		if _punkte[0].visible or _hell[0] >= 0.0:
			_aus()
		return
	_hell[0] = maxf(0.0, _hell[0])
	_winkel += dt * 0.9 * _dreh
	_kugel.rotation.y = _winkel
	_nachleuchten(dt, drin)
	for k in 8:
		_hell[k] = maxf(0.0, _hell[k] - dt * 1.4)
		_platten[k].set_instance_shader_parameter("an", _hell[k])
	var von := to_local(_kugel.global_position)
	for i in PUNKTE:
		var d := Glitzermoor.strahl(i, PUNKTE, _winkel)
		d.y = minf(d.y, -0.12)
		d = d.normalized()
		var flach := maxf(0.001, Vector2(d.x, d.z).length())
		var zum_boden := (von.y - 0.1) / -d.y
		var zur_wand := 2.4 / flach
		var s := minf(zum_boden, zur_wand)
		Discokugeln.fleck_legen(_punkte[i], von + d * s, Vector3.UP if zum_boden < zur_wand else Vector3(-d.x, 0, -d.z).normalized(), d, 0.42, i, 1.6 * _dreh)

## Bleibt man kurz stehen, tanzt der Boden die Schritte im Takt noch einmal.
func _nachleuchten(dt: float, drin: bool) -> void:
	_ruhe += dt
	if not drin or _ruhe < PAUSE_S or _schritte.is_empty():
		return
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = Klang.takt.schlag_s() if Klang.takt.laeuft() else LANG_S
		_vor = (_vor + 1) % (_schritte.size() + 2) # zwei Schläge Pause am Ende
		if _vor < _schritte.size():
			_hell[_schritte[_vor]] = 1.0

func _aus() -> void:
	for k in 8:
		_hell[k] = 0.0
		_platten[k].set_instance_shader_parameter("an", 0.0)
	for f in _punkte:
		f.visible = false
	_hell[0] = -1.0
