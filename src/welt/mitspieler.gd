class_name Mitspieler
extends Node3D
## Sichtbare Figur eines anderen Spielers. Ort und Blick kommen übers Netz und werden geglättet.

var spieler: Spieler
var ziel_ort := Vector3.ZERO
var ziel_gier := 0.0
var ziel_nick := 0.0
var _modell: Node3D
var _ap: AnimationPlayer
var _uhr := 0.0

func _ready() -> void:
	var pfad := "res://assets/modelle/mitspieler.glb"
	if ResourceLoader.exists(pfad):
		_modell = (load(pfad) as PackedScene).instantiate()
		_ap = _modell.find_child("AnimationPlayer", true, false) as AnimationPlayer
	else:
		_modell = Node3D.new()
		var anzug := Platzhalter.mat(Color("e2502f"), 0.0, 0.7)
		Platzhalter.teil(_modell, Platzhalter.zylinder(0.3, 0.36, 0.9), anzug, Vector3(0, 0.75, 0))
		Platzhalter.teil(_modell, Platzhalter.kugel(0.36), Platzhalter.mat(Color("efe3cc")), Vector3(0, 1.45, 0))
	add_child(_modell)
	ziel_ort = spieler.ort

func empfangen(ort: Vector3, gier: float, nick: float) -> void:
	ziel_ort = ort
	ziel_gier = gier
	ziel_nick = nick

func _process(dt: float) -> void:
	var f := 1.0 - exp(-dt * 14.0)
	var vorher := spieler.ort
	spieler.ort = spieler.ort.lerp(ziel_ort, f) if spieler.ort.distance_to(ziel_ort) < 12.0 else ziel_ort
	spieler.gier = lerp_angle(spieler.gier, ziel_gier, f)
	spieler.nick = lerpf(spieler.nick, ziel_nick, f)
	rotation.y = spieler.gier
	var v := spieler.ort.distance_to(vorher) / maxf(dt, 0.001)
	_uhr += dt * clampf(v / 6.0, 0.0, 1.5) * 9.0
	if _ap:
		var a := "laufen" if v > 0.6 else "ruhe"
		if _ap.has_animation(a) and _ap.current_animation != a:
			_ap.play(a, 0.2)
	else:
		_modell.position.y = absf(sin(_uhr)) * 0.12
		_modell.rotation.z = sin(_uhr) * 0.06

func muendung_ruhe() -> Vector3:
	return spieler.auge() + spieler.blick() * 0.9 - Vector3.UP * 0.35
