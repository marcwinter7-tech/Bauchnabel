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
var blaest := false                   # hält die Rückspülung
var blase := false
var stuermt := false                  # Magnetsturm: der Schwarm kreist um ihn
var segelt := false                   # Kristallsegel ist offen
var fliegt := false                   # Schicht 19
var raketet := false                  # Deo-Rakete schiebt
var _dose: Node3D
var _dose_ap: AnimationPlayer
var _duft := 0.0
var _modell: Node3D
var _ap: AnimationPlayer
var _tempo := 0.0
var _frisur := -1
var _haare: BoneAttachment3D
var _flocken := 0.0
var werkzeug: Handwerkzeug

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
	werkzeug = Handwerkzeug.new()
	werkzeug.figur = self
	_modell.find_children("*", "Skeleton3D", true, false)[0].add_child(werkzeug)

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
	basis = spieler.oben * Basis(Vector3.UP, spieler.gier)
	_liegen(dt)
	var weg := spieler.ort - vorher
	_tempo = lerpf(_tempo, Vector2(weg.x, weg.z).length() / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	var a := "ruhe"
	if fliegt:
		pass
	elif weg.y / maxf(dt, 0.001) > SPRUNG_AB or (_ap.current_animation == "springen" and _ap.is_playing()):
		a = "springen"
	elif _tempo > 0.6:
		a = "laufen"
	elif arbeitet and spieler.werkzeug == "sauger":
		a = "saugen"
	elif _ap.current_animation == "winken":
		a = "winken"
	if _ap.current_animation != a:
		_ap.play(a, 0.18)
	if arbeitet and spieler.werkzeug == "sauger":
		_flocken = minf(_flocken + dt * Saugen.FLOCKEN_JE_S, 4.0)
		_flocken -= spieler.welt.beifussel.im_sog(spieler.auge(), spieler.blick(), 4.0, 0.7, spieler.id, int(_flocken))
	_dose_zeigen(dt)
	_frisur_zeigen()
	_ap.speed_scale = clampf(_tempo / 6.0, 0.6, 1.8) if a == "laufen" else 1.0

## Beim Fliegen legt sich die Figur in die Fahrt, im Stehen schwebt sie aufrecht.
var _legt := 0.0

func _liegen(dt: float) -> void:
	_legt = lerpf(_legt, clampf(_tempo / 20.0, 0.0, 1.0) * 1.15 if fliegt else 0.0, 1.0 - exp(-dt * 5.0))
	if _legt > 0.002 or _modell.rotation.x != 0.0:
		_modell.rotation.x = -_legt
		_modell.position = Vector3(0, 0.9 - 0.9 * cos(_legt) + (0.12 * sin(Time.get_ticks_msec() * 0.002) if fliegt else 0.0), 0.9 * sin(_legt))

## Die Deodose hängt auf dem Rücken, sobald sie gekauft ist.
func _dose_zeigen(dt: float) -> void:
	if _dose == null:
		if not Spiel.frei("deorakete"):
			return
		_dose = Modelle.laden("deo_rakete")
		_am_knochen("Brust", _dose, Transform3D(Basis(), Vector3(0, 0.92, 0.345)))
		_dose_ap = _dose.find_child("AnimationPlayer", true, false)
		_dose_ap.get_animation("schub").loop_mode = Animation.LOOP_LINEAR
	if raketet:
		if _dose_ap.current_animation != "schub":
			_dose_ap.play("schub", 0.05)
		_duft -= dt
		if _duft <= 0.0:
			_duft = 0.09
			spieler.welt.effekte.zeigen("bluete", spieler.ort + Vector3.UP * 0.8)
	elif _dose_ap.current_animation == "schub":
		_dose_ap.play("leer")

## Aus dem Friseursalon, sitzt mitten auf dem Helm
func _frisur_zeigen() -> void:
	var nr := Friseursalon.frisur_von(Spiel.profil_von(spieler.id))
	if nr == _frisur:
		return
	_frisur = nr
	if _haare:
		_haare.queue_free()
		_haare = null
	if nr >= 0:
		_haare = _am_knochen("Kopf", Friseursalon.frisur(nr), Transform3D(Basis(), Friseursalon.HELMMITTE))

## Hängt etwas an einen Knochen der Figur. lage gilt im Modell, wenn sie gerade steht.
func _am_knochen(knochen: String, was: Node3D, lage: Transform3D) -> BoneAttachment3D:
	var sk := _modell.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var h := BoneAttachment3D.new()
	sk.add_child(h)
	h.bone_name = knochen
	h.add_child(was)
	was.transform = sk.get_bone_global_rest(sk.find_bone(knochen)).affine_inverse() * lage
	return h

## In Ruhehöhe: Atmen und Knurren des Bodens stecken in der Figur, nicht in der Rechnung.
func muendung_ruhe() -> Vector3:
	var o := werkzeug.muendung()
	if o.is_finite():
		return o - Vector3.UP * spieler.welt.gelaende.versatz(spieler.ort.x, spieler.ort.z)
	return spieler.auge() + spieler.blick() * 0.9 - Vector3.UP * 0.35
