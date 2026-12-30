class_name Sololicht
extends Node3D
## Solo: Alle vierzig Sekunden steht einer für fünf Sekunden im Scheinwerfer, seine Arbeit zählt fünffach (Regeln in ohrwurm.gd).
## Hier leuchtet nur das Licht dazu, Applaus und ein kurzer Satz.

const HOCH := 9.0
const ERKLAERT := 2                   # so oft steht der ganze Satz da

var welt: Welt
var hoehle: Wurmhoehle
var _wer := 0                         # wer gerade glänzt
var _hell := 0.0
var _gesagt := 0
var _licht := SpotLight3D.new()
var _kegel := MeshInstance3D.new()

func aufbauen(w: Welt, h: Wurmhoehle) -> void:
	welt = w
	hoehle = h
	name = "Sololicht"
	_licht.light_color = Color("ffe9b0")
	_licht.spot_range = 16.0
	_licht.spot_angle = 12.0
	_licht.rotation.x = -PI * 0.5
	add_child(_licht)
	var m := RockoPlatzhalter.rolle(1.5, 0.35, HOCH, 28)
	m.cap_top = false
	m.cap_bottom = false
	_kegel.mesh = m
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.albedo_color = Color(1.0, 0.88, 0.58, 0.09)
	_kegel.material_override = s
	_kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kegel.position.y = -HOCH * 0.5
	add_child(_kegel)
	visible = false

func _dran() -> int:
	if not hoehle.kurbelbar():
		return 0
	for wer: int in welt.spieler:
		if (welt.spieler[wer] as Spieler).im_nabel() and hoehle.hat_solo(wer):
			return wer
	return 0

func _process(dt: float) -> void:
	var wer := _dran()
	if wer != 0 and wer != _wer:
		Klang.spiele("solo_an", (welt.spieler[wer] as Spieler).ort, 1.0, 1.0 if wer == welt.ich.id else 0.6)
		if wer == welt.ich.id:
			Klang.musik.leiser(0.45, 5.0)
			if _gesagt < ERKLAERT:
				_gesagt += 1
				welt.hinweis.emit("Dein Solo! Fünf Sekunden lang zählt alles fünffach.")
	if wer != 0:
		_wer = wer
	_hell = move_toward(_hell, 1.0 if wer != 0 else 0.0, dt * 4.0)
	visible = _hell > 0.0 and welt.spieler.has(_wer)
	if not visible:
		_wer = 0
		return
	position = (welt.spieler[_wer] as Spieler).position + Vector3(0, HOCH + 0.1, 0)
	_licht.light_energy = 7.0 * _hell
	_kegel.scale = Vector3(_hell, 1.0, _hell)
