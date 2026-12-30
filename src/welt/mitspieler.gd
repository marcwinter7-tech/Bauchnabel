class_name Mitspieler
extends Node3D
## Sichtbare Figur eines anderen Spielers. Ort und Blick kommen übers Netz und werden geglättet.

const HELME := ["Creme", "Gelb", "Petrol", "Koralle"]   # je Spieler eine Farbe
const TANZ_NACH_S := 1.5
const STIEFEL_HOCH := 0.078
const SPRUNG_AB := 3.5                                  # m/s nach oben

var spieler: Spieler
var ziel_ort := Vector3.ZERO
var ziel_gier := 0.0
var ziel_nick := 0.0
var arbeitet := false
var blaest := false                   # hält die Rückspülung
var blase := false
var stuermt := false                  # Magnetsturm: der Schwarm kreist um ihn
var rodelt := false                   # sitzt auf dem Ringschlitten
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
var _stiefel: Array[BoneAttachment3D] = []
var _rollen := false
var _steht_s := 0.0                   # so lange steht er schon untätig
var werkzeug: Handwerkzeug
var schubst := 0.0                    # so lange schiebt er noch die große Kugel an
var _schuhe: Array[BoneAttachment3D] = []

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
	_am_ring = false
	ziel_ort = ort
	ziel_gier = gier
	ziel_nick = nick
	arbeitet = an

## Am Piercingring: Ort in Ringkoordinaten, damit er auch während des Riesenrads genau sitzt. lage gilt für den Ring in Ruhe.
var _am_ring := false
var _ring := Vector3.ZERO              # w, v, Rost unter den Füßen
var _ringlage := Quaternion.IDENTITY

func empfangen_ring(wo: Vector3, lage: Quaternion, gier: float, nick: float, an: bool) -> void:
	_am_ring = true
	_ring = wo
	_ringlage = lage
	ziel_gier = gier
	ziel_nick = nick
	arbeitet = an

func _ringlage_folgen(f: float) -> void:
	var p := spieler.welt.schichtwelt.piercing if spieler.welt.schichtwelt else null
	if p == null or not _am_ring:
		var gerade := spieler.ring.lage.get_rotation_quaternion().slerp(Quaternion.IDENTITY, f)
		spieler.ring.setzen(gerade.get_angle() > 0.02, Basis(gerade))
		return
	ziel_ort = Piercing.punkt(Spiel.bal, _ring.x + p.rost.dreh, _ring.y, _ring.z)
	var soll := Quaternion(Vector3.FORWARD, p.rost.dreh) * _ringlage
	spieler.ring.setzen(true, Basis(spieler.ring.lage.get_rotation_quaternion().slerp(soll, f)))

func _process(dt: float) -> void:
	var f := 1.0 - exp(-dt * 14.0)
	var vorher := spieler.ort
	_ringlage_folgen(f)
	spieler.ort = spieler.ort.lerp(ziel_ort, f) if spieler.ort.distance_to(ziel_ort) < 12.0 else ziel_ort
	spieler.gier = lerp_angle(spieler.gier, ziel_gier, f)
	spieler.nick = lerpf(spieler.nick, ziel_nick, f)
	rotation.y = spieler.gier
	_liegen(dt)
	var weg := spieler.ort - vorher
	_tempo = lerpf(_tempo, (weg if _am_ring else Vector3(weg.x, 0, weg.z)).length() / maxf(dt, 0.001), 1.0 - exp(-dt * 12.0))
	var a := "ruhe"
	schubst = maxf(0.0, schubst - dt)
	if schubst > 0.0:
		a = "schubsen"
	elif fliegt:
		pass
	elif not _am_ring and weg.y / maxf(dt, 0.001) > SPRUNG_AB or (_ap.current_animation == "springen" and _ap.is_playing()):
		a = "springen"
	elif rodelt:
		a = "ruhe"
	elif _tempo > 0.6:
		a = "laufen"
	elif arbeitet and spieler.werkzeug == "sauger":
		a = "saugen"
	elif _ap.current_animation == "winken":
		a = "winken"
	a = _tanz(a, dt)
	if _ap.current_animation != a:
		_ap.play(a, 0.18)
	if arbeitet and spieler.werkzeug == "sauger":
		_flocken = minf(_flocken + dt * Saugen.FLOCKEN_JE_S, 4.0)
		_flocken -= spieler.welt.beifussel.im_sog(spieler.auge(), spieler.blick(), 4.0, 0.7, spieler.id, int(_flocken))
	_dose_zeigen(dt)
	spieler.schlitten.fremd(rodelt, weg / maxf(dt, 0.001), dt)
	_frisur_zeigen()
	_schuhe_zeigen()
	_stiefel_zeigen()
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

func _schuhe_zeigen() -> void:
	if not _schuhe.is_empty() or not Spiel.frei("magnetschuhe"):
		return
	var paar := Modelle.laden("magnetschuhe")
	for seite: String in ["L", "R"]:
		var fuss := paar.find_child("Fuss" + seite, true, false) as Node3D
		var schuh := fuss.get_child(0) as Node3D
		fuss.remove_child(schuh)
		schuh.owner = null
		_schuhe.append(_am_knochen("Fuss" + seite, schuh, fuss.transform))
	paar.free()

## Auf der Tanzfläche im Glitzermoor: Sprünge werden Drehsprünge, und wer kurz nichts tut, tanzt im Takt.
func _tanz(a: String, dt: float) -> String:
	_steht_s = _steht_s + dt if a == "ruhe" else 0.0
	var moor: Moor = spieler.welt.schichtwelt.moor if spieler.welt.schichtwelt else null
	if moor == null or not spieler.im_nabel() or not moor.karte.traegt(spieler.ort.x, spieler.ort.z):
		return a
	if spieler.gleitet and a == "laufen":
		return "ruhe"
	if a == "springen":
		return "drehsprung"
	if _steht_s > TANZ_NACH_S and Klang.takt.laeuft():
		return "tanzen_a" if spieler.id % 2 else "tanzen_b"
	return a

## Spiegelstiefel sind Rollschuhe: Die Figur steht auf ihren Rollen etwas höher.
func _stiefel_zeigen() -> void:
	if not Spiel.frei("spiegelstiefel"):
		return
	var an := _schuhe.is_empty() or spieler.welt.schichtwelt != null and spieler.welt.schichtwelt.moor != null # sonst trägt er schon Magnetschuhe
	if an != _rollen:
		_rollen = an
		_modell.position.y = STIEFEL_HOCH if an else 0.0
		for s in _stiefel + _schuhe:
			s.visible = (s in _stiefel) == an
	if not _stiefel.is_empty():
		return
	var paar := Modelle.laden("spiegelstiefel")
	for n: String in ["FussL", "FussR"]:
		var f := paar.find_child(n, true, false) as Node3D
		f.owner = null
		for k in f.find_children("*", "", true, false):
			k.owner = null
		var lage := Transform3D(Basis(), f.position)
		f.get_parent().remove_child(f)
		_stiefel.append(_am_knochen(n, f, lage))
		_stiefel[-1].visible = an
	paar.free()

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
	if o.is_finite() and spieler.ring.an: # auf dem Metall atmet nichts
		return o
	if o.is_finite():
		return o - Vector3.UP * spieler.welt.gelaende.versatz(spieler.ort.x, spieler.ort.z)
	return spieler.auge() + spieler.blick() * 0.9 - spieler.ring.oben() * 0.35
