class_name Mitspieler
extends Node3D
## Sichtbare Figur eines anderen Spielers. Ort und Blick kommen übers Netz und werden geglättet.

const HELME := ["Creme", "Gelb", "Petrol", "Koralle"]   # je Spieler eine Farbe
const SPRUNG_AB := 3.5                                  # m/s nach oben

var spieler: Spieler
var ziel_ort := Vector3.ZERO
var ziel_gier := 0.0
var ziel_nick := 0.0
var arbeitet := false
var _modell: Node3D
var _ap: AnimationPlayer
var _tempo := 0.0
var _flocken := 0.0

func _ready() -> void:
	_modell = Modelle.laden("mitspieler")
	add_child(_modell)
	(_modell.find_child("Helm", true, false) as MeshInstance3D).material_override = Look.stoff(HELME[maxi(0, Netz.mitspieler.find(spieler.id)) % HELME.size()])
	_ap = _modell.find_child("AnimationPlayer", true, false)
	for a: String in _ap.get_animation_list():
		_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in ["ruhe", "laufen", "saugen"] else Animation.LOOP_NONE
	_ap.play("winken")
	_ap.queue("ruhe")
	ziel_ort = spieler.ort

func empfangen(ort: Vector3, gier: float, nick: float, an: bool) -> void:
	ziel_ort = ort
	ziel_gier = gier
	ziel_nick = nick
	arbeitet = an

func _process(dt: float) -> void:
	var f := 1.0 - exp(-dt * 14.0)
	var vorher := spieler.ort
	spieler.ort = spieler.ort.lerp(ziel_ort, f) if spieler.ort.distance_to(ziel_ort) < 12.0 else ziel_ort
	spieler.gier = lerp_angle(spieler.gier, ziel_gier, f)
	spieler.nick = lerpf(spieler.nick, ziel_nick, f)
	rotation.y = spieler.gier
	var weg := spieler.ort - vorher
	_tempo = lerpf(_tempo, Vector2(weg.x, weg.z).length() / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	var a := "ruhe"
	if weg.y / maxf(dt, 0.001) > SPRUNG_AB or (_ap.current_animation == "springen" and _ap.is_playing()):
		a = "springen"
	elif _tempo > 0.6:
		a = "laufen"
	elif arbeitet:
		a = "saugen"
	elif _ap.current_animation == "winken":
		a = "winken"
	if _ap.current_animation != a:
		_ap.play(a, 0.18)
	if arbeitet and spieler.werkzeug == "sauger":
		_flocken = minf(_flocken + dt * Saugen.FLOCKEN_JE_S, 4.0)
		_flocken -= spieler.welt.beifussel.im_sog(spieler.auge(), spieler.blick(), 4.0, 0.7, spieler.id, int(_flocken))
	_ap.speed_scale = clampf(_tempo / 6.0, 0.6, 1.8) if a == "laufen" else 1.0

func muendung_ruhe() -> Vector3:
	return spieler.auge() + spieler.blick() * 0.9 - Vector3.UP * 0.35
