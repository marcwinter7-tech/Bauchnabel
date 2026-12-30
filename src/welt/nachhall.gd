class_name Nachhall
extends Node3D
## Dauerschleife: Was vor zehn Sekunden in die Mühle fiel, fällt noch einmal hinein, durchsichtig und leiser. Nur fürs Auge und Ohr,
## das Geld bucht Spiel (schleife_zahlt).

const FALL_S := 0.55
const HOCH := 2.6
const PAUSE_S := 0.22

var welt: Welt
var _pause := 0.0
var _summe := 0.0
var _teile: Array = []                # [Bild, Uhr, Ziel]
var _stoff := StandardMaterial3D.new()
var _netz: Mesh
var _ton := 0

func aufbauen() -> void:
	name = "Nachhall"
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stoff.albedo_color = Color(0.86, 0.95, 1.0, 0.34)
	_stoff.emission_enabled = true
	_stoff.emission = Color("9fd8ff")
	_stoff.emission_energy_multiplier = 0.35
	_stoff.rim_enabled = true
	_netz = RockoPlatzhalter.kugel(0.34)
	Spiel.schleife_zahlt.connect(func(betrag: float) -> void: _summe += betrag)

func _process(dt: float) -> void:
	_pause -= dt
	if _summe > 0.0 and _pause <= 0.0:
		_pause = PAUSE_S
		_fallen(_summe)
		_summe = 0.0
	for k in range(_teile.size() - 1, -1, -1):
		var t: Array = _teile[k]
		t[1] += dt
		var u := float(t[1]) / FALL_S
		(t[0] as Node3D).position = (t[2] as Vector3) + Vector3.UP * HOCH * (1.0 - u * u)
		(t[0] as Node3D).scale = Vector3.ONE * (1.0 - 0.5 * u)
		if u >= 1.0:
			Klang.spiele("spieluhr", t[2], pow(2.0, (Muehle.MELODIE[_ton % Muehle.MELODIE.size()] + 12) / 12.0), 0.32)
			_ton += 1
			(t[0] as Node3D).queue_free()
			_teile.remove_at(k)

## Am Trichter, der einem am nächsten ist: im Nabel der Fangtrichter, oben die Mühle
func _fallen(betrag: float) -> void:
	var ich := welt.ich.ort
	var ziel := welt.fusselfeld.trichter[0]
	for o in welt.fusselfeld.trichter:
		if o.distance_to(ich) < ziel.distance_to(ich):
			ziel = o
	if ziel.distance_to(ich) > 40.0:
		return
	var m := MeshInstance3D.new()
	m.mesh = _netz
	m.material_override = _stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_teile.append([m, 0.0, ziel])
	var l := Label3D.new()
	l.text = "+" + Zahlen.geld(betrag)
	l.font = Stil.text()
	l.font_size = 48
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.80, 0.93, 1.0, 0.75)
	l.outline_modulate = Color(0.10, 0.20, 0.30, 0.5)
	add_child(l)
	l.position = ziel + Vector3(randf_range(-0.5, 0.5), 0.8, 0)
	var w := l.create_tween()
	w.tween_property(l, "position:y", l.position.y + 1.4, 1.1)
	w.parallel().tween_property(l, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_IN)
	w.tween_callback(l.queue_free)
