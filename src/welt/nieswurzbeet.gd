class_name Nieswurzbeet
extends Node3D
## Der Nieswurz im Lager: steht nach dem ersten Nieser im Fingerhut und wächst mit jedem Hatschi-Knoten.

const ORT := Vector2(1.5, 34.4)
const STUFEN := [0, 1, 2, 4, 8, 15]    # ab so vielen Knoten ist die Stufe da
const NAH := 2.9

var welt: Welt
var _modell: Node3D
var _spieler: AnimationPlayer
var _wuchs: Array[Node3D] = []
var _stufe := 0
var _niest_in := 9.0
var _licht: OmniLight3D

func aufbauen() -> void:
	name = "Nieswurzbeet"
	_modell = Modelle.laden("nieswurz")
	_modell.scale = Vector3.ONE * 1.15
	_modell.rotation.y = 0.5
	add_child(_modell)
	_spieler = _modell.find_child("AnimationPlayer", true, false)
	for k in 6:
		_wuchs.append(_modell.find_child("Wuchs_%d" % (k + 1), true, false))
	_licht = OmniLight3D.new()
	_licht.light_color = Color("9fe8dc")
	_licht.omni_range = 4.0
	_licht.position = Vector3(0, 1.6, 0)
	add_child(_licht)
	visible = Spiel.stand.nieser > 0
	_stufe = _soll_stufe()
	_zeigen()
	Spiel.nieswurz_gewachsen.connect(func(_id: String) -> void: _wachsen())

func hindernis() -> Vector3:
	return Vector3(ORT.x, 0.55, ORT.y)

func _soll_stufe() -> int:
	var n := Spiel.stand.nieswurz.size()
	var s := 0
	for k in STUFEN.size():
		if n >= int(STUFEN[k]):
			s = k + 1
	return s if Spiel.stand.nieser > 0 else 0

func _zeigen() -> void:
	for k in 6:
		_wuchs[k].visible = k < _stufe
		if k < _stufe:
			_wuchs[k].scale = Vector3.ONE
	if _spieler.has_animation("ruhe"):
		_spieler.play("ruhe")

func _wachsen() -> void:
	Klang.spiele("wurzel_waechst", global_position)
	welt.effekte.zeigen("funken", Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) + 1.4, ORT.y))
	var neu := _soll_stufe()
	while _stufe < neu:
		_stufe += 1
		_wuchs[_stufe - 1].visible = true
		_spieler.play("wachsen_%d" % _stufe)
		await _spieler.animation_finished
		if not is_inside_tree():
			return
	_zeigen()

func nah(ort: Vector3) -> bool:
	return visible and Vector2(ort.x, ort.z).distance_to(ORT) < NAH and ort.y > -4.0

func _process(dt: float) -> void:
	if not visible:
		return
	position = Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) - 0.05 + welt.gelaende.versatz(ORT.x, ORT.y), ORT.y)
	var frei := Spiel.stand.hatschi_frei > 0
	_licht.light_energy = lerpf(_licht.light_energy, (0.7 + 0.35 * sin(Time.get_ticks_msec() * 0.002)) if frei else 0.12, 1.0 - exp(-dt * 2.0))
	# Alle paar Sekunden niest auch die Pflanze einmal ganz klein
	_niest_in -= dt
	if _niest_in <= 0.0 and _stufe >= 2 and not _spieler.current_animation.begins_with("wachsen"):
		_niest_in = randf_range(14.0, 30.0)
		Nachlauf.spiele(_spieler, "niesen", 0.15)
		_spieler.queue("ruhe")
		Klang.spiele("nase_schnieft", global_position, 3.2, 0.25)
