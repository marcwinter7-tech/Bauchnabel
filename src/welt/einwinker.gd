class_name Einwinker
extends Node3D
## Zwei Milben mit Kellen stehen hinter dem Wurm und winken ihn rückwärts ein. Sie sind sich nicht einig. Nur fürs Auge und Ohr.

const HINTER_M := 3.6
const RUFT_S := Vector2(2.2, 5.0)
const TEMPO := 5.0

var welt: Welt
var hoehle: Wurmhoehle
var einig := false                    # zum ersten Mal: bei der Schleife
var _bilder: Array[Node3D] = []
var _ap: Array[AnimationPlayer] = []
var _orte: Array[Vector2] = []
var _ruft := 1.0
var _seite := 1.0
var _war_einig := false
var _streit := 0.0

func aufbauen(w: Welt, h: Wurmhoehle) -> void:
	welt = w
	hoehle = h
	for k in 2:
		var b := Modelle.laden("milbe_mittel")
		for weg: String in ["Koffer", "Klammer", "Zunge"]:
			(b.find_child(weg, true, false) as Node3D).visible = false
		for hut: Node3D in b.find_children("Hut_*", "Node3D", true, false):
			hut.visible = hut.name == "Hut_schirm"
		var teile := WurmPlatzhalter.holen("winkerkellen")
		_muetze(b.find_child("Hut_schirm", true, false), teile.find_child("Muetze", true, false))
		for t: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[2 + k * 3])
		b.scale = Vector3.ONE * 1.7
		add_child(b)
		_bilder.append(b)
		var ap: AnimationPlayer = b.find_child("AnimationPlayer", true, false)
		for a: String in ["laufen", "ruhe", "einwinken", "streiten"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_ap.append(ap)
		_orte.append(Vector2(6.0 + k * 1.5, -9.0))
		for s: String in ["L", "R"]:
			var kelle := teile.find_child("Kelle" + s, true, false) as Node3D
			var links := -1.0 if s == "L" else 1.0
			kelle.owner = null
			kelle.get_parent().remove_child(kelle)
			kelle.scale = Vector3.ONE * 0.62
			kelle.position = Vector3(0.034 * links, -0.10, 0.085)
			kelle.rotation = Vector3(0.2, 0, -2.04 * links)
			b.find_child("Arm_" + s, true, false).add_child(kelle)
		teile.free()

## Die Schirmmütze der Einwinker sitzt, wo sonst der Schirm steckt
func _muetze(hut: MeshInstance3D, neu: MeshInstance3D) -> void:
	hut.mesh = neu.mesh
	for k in neu.mesh.get_surface_count():
		hut.set_surface_override_material(k, neu.get_surface_override_material(k))

func _process(dt: float) -> void:
	var g := hoehle.gang
	var arbeitet := hoehle.gekurbelt() and not Spiel.stand.unten_offen()
	var s := g.ende()
	var ruft_jetzt := false
	_streit = maxf(0.0, _streit - dt)
	if arbeitet:
		_ruft -= dt
		if _ruft <= 0.0:
			_ruft = randf_range(RUFT_S.x, RUFT_S.y)
			ruft_jetzt = true
			_seite = -_seite
	for k in 2:
		var hin := Wurmgang.richtung(s)
		var quer := Wurmgang.aussen(s)
		var ziel := Wurmgang.punkt(s) - hin * HINTER_M + quer * (1.5 if k == 0 else -1.5)
		ziel = ziel.normalized() * clampf(ziel.length(), 4.6, 15.4)
		var weg := ziel - _orte[k]
		var laeuft := weg.length() > 0.35
		_orte[k] += weg.limit_length(minf(weg.length() * 3.0, TEMPO + absf(g.tempo)) * dt)
		var b := _bilder[k]
		var o := _orte[k]
		var schau := Vector2(hoehle.hinterteil().x, hoehle.hinterteil().z) - o
		if _streit > 0.0:
			schau = _orte[1 - k] - o
		if laeuft and weg.length() > 1.2:
			schau = weg
		b.rotation.y = lerp_angle(b.rotation.y, atan2(schau.x, schau.y), 1.0 - exp(-dt * 9.0))
		b.position = Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + welt.gelaende.versatz(o.x, o.y), o.y)
		_spielen(k, "laufen" if laeuft and weg.length() > 1.2 else "streiten" if _streit > 0.0 else "einwinken" if arbeitet else "ruhe")
		if ruft_jetzt and k == (0 if _seite > 0.0 else 1):
			var was := "kelle_links" if (_seite > 0.0) != einig else "kelle_rechts"
			if hoehle.uneins() or randf() < 0.18:
				was = "kelle_stopp"
				_streit = 1.2
			Klang.spiele(was, b.position, 1.0 + 0.12 * k, 0.55)

func _spielen(k: int, was: String) -> void:
	var neu := k == 1 and einig != _war_einig
	if _ap[k].current_animation != was or neu and was == "einwinken":
		_ap[k].play(was, 0.15)
		if was == "einwinken": # jeder in seine Richtung, bis sie sich einig sind
			_ap[k].seek(0.5 * k if not einig else fmod(_ap[0].current_animation_position, 1.0) if _ap[0].current_animation == was else 0.0)
	if k == 1:
		_war_einig = einig
