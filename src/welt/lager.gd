class_name Lager
extends Node3D
## Das Basislager am Nabelrand: Hütte, Werkstatt-Tafel, Lagerfeuer und Zelt. Käufe erscheinen hier sichtbar.

const HUETTE := Vector2(11.0, 29.0)
const TAFEL := Vector2(6.5, 30.0)
const FEUER := Vector2(7.0, 34.0)
const ZELT := Vector2(12.2, 34.6)
const SENKEN := 0.12

var welt: Welt
var _dinge: Array = []          # [Node3D, Ruheort]
var _uhr := 0.0
var _klingel := Feder.new(200.0, 6.0)
var _klingel_ab := 0
var _tafel: Node3D
var _theke := Vector3.INF
var ausbau := Ausbau.new()
var zuwachs := Lagerausbau.new()
var umschlag: Umschlag             # bei Rocko und beim dritten Riesen
var nachttisch: Nachttisch         # nur beim dritten Riesen: Lampe und Hochzeitsfoto

func aufbauen() -> void:
	add_child(ausbau)
	zuwachs.welt = welt
	zuwachs.name = "Zuwachs"
	add_child(zuwachs)
	zuwachs.aufbauen()
	var huette := _stellen("huette", HUETTE)
	_tafel = _stellen("tafel", TAFEL)
	_stellen("feuer", FEUER)
	_stellen("zelt", ZELT)
	# Lichterkette, Wäscheleine und Knopfpfad haben schon ihre Weltlage
	var kram := Look.M + "lager.glb"
	var deko: Node3D = load(kram).instantiate()
	Look.einkleiden(deko)
	Look.lampen(deko, 0.6)
	add_child(deko)
	ausbau.aufnehmen(deko)
	_dinge.append([deko, Vector3.ZERO, Vector2(8.0, 32.0)])
	var t := huette.find_child("Theke", true, false) as Node3D
	if t:
		_theke = huette.transform * (t.transform.origin if t.get_parent() == huette else huette.global_transform.affine_inverse() * t.global_position)
	ausbau.aufnehmen(welt.muehle)
	if Riese.bei_groesstem():
		nachttisch = Nachttisch.new()
		nachttisch.welt = welt
		add_child(nachttisch)
		nachttisch.aufbauen()
	if Riese.bei_rocko() or Riese.bei_groesstem():
		umschlag = Umschlag.new()
		umschlag.welt = welt
		add_child(umschlag)
		umschlag.aufbauen()
	var schild := Angebotsschild.new()
	var so := Vector2(4.4, 35.4)
	add_child(schild)
	schild.rotation.y = -0.35
	_dinge.append([schild, Vector3(so.x, welt.gelaende.hoehe(so.x, so.y) - 0.1, so.y), so])
	Spiel.kaufbar_geworden.connect(func(_id: String) -> void:
		if not is_inside_tree() or Time.get_ticks_msec() < _klingel_ab: # die alte Welt wird gerade abgebaut. Oder es wird mehreres zugleich bezahlbar, klingelt es einmal
			return
		_klingel_ab = Time.get_ticks_msec() + 1500
		_klingel.stoss(Vector3(0, 0, 1.6))
		Klang.spiele("klingel", _tafel.global_position))

func _stellen(name: String, wo: Vector2) -> Node3D:
	var n: Node3D = load(Look.M + name + ".glb").instantiate()
	Look.einkleiden(n)
	Look.lampen(n)
	var ort := Vector3(wo.x, welt.gelaende.hoehe(wo.x, wo.y) - SENKEN, wo.y)
	n.rotation.y = atan2(Gelaende.START.x - wo.x, Gelaende.START.y - wo.y)
	add_child(n)
	ausbau.aufnehmen(n)
	_dinge.append([n, ort, wo])
	n.position = ort
	return n

func hindernisse() -> Array[Vector3]:
	var l: Array[Vector3] = [Vector3(HUETTE.x, 3.0, HUETTE.y), Vector3(TAFEL.x, 0.9, TAFEL.y), Vector3(FEUER.x, 1.0, FEUER.y), Vector3(ZELT.x, 1.9, ZELT.y)]
	l.append_array(zuwachs.hindernisse())
	if nachttisch:
		l.append_array(nachttisch.hindernisse())
	if umschlag:
		l.append(Vector3(Umschlag.ORT.x, 0.95, Umschlag.ORT.y))
	return l

## Steht jemand vor der Tafel oder an der Theke der Hütte und schaut hin?
func an_tafel(ort: Vector3, blick: Vector3) -> bool:
	for z: Vector3 in [Vector3(TAFEL.x, ort.y, TAFEL.y), _theke]:
		if z == Vector3.INF:
			continue
		var d := (z - ort) * Vector3(1, 0, 1)
		if d.length() < 4.2 and d.normalized().dot(Vector3(blick.x, 0, blick.z).normalized()) > 0.55:
			return true
	return false

func _process(dt: float) -> void:
	_uhr += dt
	for d: Array in _dinge:
		(d[0] as Node3D).position = (d[1] as Vector3) + Vector3.UP * welt.gelaende.versatz((d[2] as Vector2).x, (d[2] as Vector2).y)
	_tafel.rotation.z = _klingel.schritt(dt).z * 0.09
	Klang.schleife("feuer", clampf(1.0 - Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(FEUER) / 14.0, 0.0, 1.0) * 0.8)
