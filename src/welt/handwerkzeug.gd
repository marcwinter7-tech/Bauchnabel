class_name Handwerkzeug
extends SkeletonModifier3D
## Was ein Mitspieler in der Hand hält, so wie die anderen es sehen. Das Werkzeug hängt vor seiner Brust und folgt seinem Blick,
## beide Arme greifen genau dorthin, wo im Modell die Handschuhe sitzen. Dadurch bewegen dessen Animationen auch die Arme.

const KLEINER := 0.74                 # die Modelle sind für den eigenen Blick gebaut, die Figur hat kürzere Arme
const WEG_S := 0.16
const HER_S := 0.30
const BEUGT := 0.28                   # so viel vom Blick nach oben und unten macht der Rumpf mit, den Rest das Werkzeug
const HOBEL := "hobel"
const REICHT := 0.425                 # so weit kommt eine Hand von der Schulter weg

## Fassungen für die Ferne haben keine Handschuhe. Hier säßen sie: Knoten und Ort rechts, dann links.
const GRIFFE := {
	"milbenpfeife": ["Koerper", Vector3(0, -0.063, -0.056)], "magnet": ["Halter", Vector3(0.063, -0.049, 0.244), "Koerper", Vector3(-0.171, -0.063, -0.131)],
	"rasierhobel": ["Halter", Vector3(0.017, 0.061, 0.206), "Halter", Vector3(-0.026, -0.094, -0.315)],
	"laserpointer": ["Koerper", Vector3(0, 0, 0.241), "Koerper", Vector3(0, -0.003, -0.026)], "taschenspiegel": ["Fuss", Vector3(0, -0.053, 0)],
	"lichtsense": ["Halter", Vector3(0.065, -0.044, 0.262), "Halter", Vector3(-0.179, -0.003, 0.101)],
	"splitterschlag": ["Halter", Vector3(0.216, -0.018, 0.17), "Halter", Vector3(-0.177, -0.044, 0.207)],
	"gasballon": ["Koerper", Vector3(0, -0.095, 0.078), "Rollenhalter", Vector3(0, -0.106, 0)], "zuender": ["Koerper", Vector3(0, -0.065, 0)],
	"blubberbombe": ["Halter", Vector3(0.077, -0.051, 0.256), "Pumpe", Vector3.ZERO], "nasenhaarpeitsche": ["Halter", Vector3(0.021, -0.043, 0.069)],
	"milben_mineure": ["Halter", Vector3(0.002, -0.036, -0.002)],
	"loch_im_beutel": ["Halter", Vector3(0.054, -0.014, 0.159), "Halter", Vector3(-0.013, 0.005, -0.037)],
	"zuckerwattenmaschine": ["Halter", Vector3(0.054, -0.014, 0.159), "Halter", Vector3(-0.013, 0.005, -0.037)],
	"stielkamm": ["Halter", Vector3(-0.008, 0.050, -0.056), "Halter", Vector3(0.012, -0.079, 0.089)],
	"haarsprayfackel": ["Halter", Vector3(0.074, -0.050, 0.248), "Koerper", Vector3(-0.170, -0.062, -0.095)],
	"stimmgabel": ["Griff", Vector3(0, 0, 0.175), "Griff", Vector3(0, 0, -0.085)], "klangprisma": ["Griff", Vector3(0, 0, 0.175), "Griff", Vector3(0, 0, -0.085)]}
## Was gewählt ist, steckt sichtbar daran: Wahlgruppe, dann je Wahl die Teile. "" gilt ohne Wahl.
const AUFSATZ := {
	"hammer": ["hammer", {"": ["Zahnstocher"], "breitmeissel": ["kauf_breitmeissel"], "spitzmeissel": ["kauf_spitzmeissel"]}],
	"schaum": ["schaum", {"": ["Schaum"], "dicker_schaum": ["Schaum_dick", "kauf_dicker_schaum"], "flutschaum": ["Schaum_flut", "kauf_flutschaum"]}],
	"frost": ["frost", {"": ["Duese"], "eisnebel": ["kauf_eisnebel"], "eislanze": ["kauf_eislanze"]}],
	"magnet": ["magnet", {"greifstrahl": ["kauf_greifstrahl"], "magnetsturm": ["kauf_magnetsturm"]}],
	"zuender": ["gas", {"der_grosse_rums": ["kauf_der_grosse_rums"], "knallfroesche": ["kauf_knallfroesche"]}],
	"laserpointer": ["laser", {"prisma": ["kauf_prisma"], "brennglas": ["kauf_brennglas"]}],
	"stimmgabel": ["ton", {"tiefer_ton": ["kauf_tief"], "hoher_ton": ["kauf_hoch"]}], "klangprisma": ["ton", {"tiefer_ton": ["kauf_tief"], "hoher_ton": ["kauf_hoch"]}]}
## Fängt an, geht weiter, hört auf. Ohne Eintrag gilt start, benutzen, stopp.
const ABLAUF := {
	"kamm": ["ausholen", "halten", "schlag"],
	"schere": ["benutzen", "benutzen", ""], HOBEL: ["ansetzen", "schieben", "abheben"], "pfeife": ["start", "lang", "stopp"], "angel": ["auswerfen", "warten", "einholen"],
	"splitterschlag": ["aufladen", "", "schlag"], "blubberbombe": ["aufladen", "", "los"], "lichtsense": ["aufladen", "", "schwung"], "peitsche": ["ausholen", "", "schlag"],
	"gasballon": ["start", "benutzen", "loslassen"], "zuender": ["benutzen", "", ""], "taschenspiegel": ["setzen", "", ""], "milben_mineure": ["losschicken", "", ""]}

var figur: Mitspieler
var _sk: Skeleton3D
var _k: Dictionary = {}               # Knochenname -> Nummer
var _aktuell := ""
var _bild: Node3D
var _ap: AnimationPlayer
var _griff: Array[Node3D] = []        # rechts, links
var _mitte := Vector3.ZERO            # Mitte zwischen den Händen, im Modell
var _kante := Vector3.ZERO            # Klinge des Hobels, von dort aus
var _duese: Node3D
var _zug := 0.0                       # 0 weggesteckt, 1 vor der Brust
var _tat := false
var _wahl := "-"
var _sog := 0.0
var _oben := 0.0                      # der linke Arm hält das Kristallsegel
var _maul: Node3D
var _maul_name := ""
var _schwelle := 0.0
var _rohr := Vector3(0.38, 0.21, -0.10) # Düse des Saugers, gemessen, solange die Armhaltung gilt
var daneben := 0.0                    # so weit ist die schlechtere Hand vom Griff weg, für die Prüfung

func _ready() -> void:
	_sk = get_parent() as Skeleton3D
	for n: String in ["Brust", "Kopf", "OberarmL", "UnterarmL", "HandL", "OberarmR", "UnterarmR", "HandR"]:
		_k[n] = _sk.find_bone(n)

## Wo der Sog hinzieht und der Strahl herauskommt, in der Welt
func muendung() -> Vector3:
	if _aktuell == "sauger":
		return _sk.global_transform * _rohr
	return _duese.global_position if is_instance_valid(_duese) else Vector3.INF

const DUESE := Vector3(0, -0.415, -0.087)

func _process(dt: float) -> void:
	var sp := figur.spieler
	var will := "" if _lenkt() else sp.werkzeug
	if will != _aktuell:
		if _zug > 0.0 and _ap and _ap.current_animation != "wegstecken" and _ap.has_animation("wegstecken"):
			_ap.play("wegstecken", 0.05)
		_zug = move_toward(_zug, 0.0, dt / WEG_S)
		if _zug <= 0.0:
			_nehmen(will)
	else:
		_zug = move_toward(_zug, 1.0, dt / HER_S)
	_sog = move_toward(_sog, 1.0 if figur.arbeitet and _aktuell == "sauger" else 0.0, dt / 0.22)
	_oben = move_toward(_oben, 1.0 if figur.segelt else 0.0, dt / 0.25)
	if _aktuell == "sauger":
		_maul_zeigen()
	if _bild:
		_aufsatz_zeigen()
		_arbeiten()
		if _aktuell in Lochbeutel.NAMEN: # hängt er draußen, bleibt nur die Angel in der Hand
			(_bild.find_child("Beutel", true, false) as Node3D).visible = not sp.beutel.aussen

## Am Steuer braucht man die Hände
func _lenkt() -> bool:
	var sw := figur.spieler.welt.schichtwelt
	return sw != null and [sw.boot, sw.mobil].any(func(f: Fahrzeug) -> bool: return f != null and f.da and f.sitze[0] == figur.spieler.id)

func _nehmen(name: String) -> void:
	_aktuell = name
	_tat = false
	_wahl = "-"
	if _bild:
		_bild.queue_free()
	_bild = null
	_ap = null
	_duese = null
	_griff.clear()
	(figur.find_child("Sauger", true, false) as Node3D).visible = name == "sauger"
	if name in ["", "hand", "sauger", "discolaser"]:
		return
	var datei: String = Ansicht.DATEI.get(name, name)
	var fern := Modelle.da(datei + "_fern")
	_bild = Modelle.laden(datei + "_fern" if fern else datei)
	if _bild == null:
		return
	_sk.add_child(_bild)
	if fern:
		var g: Array = GRIFFE[datei]
		for i in range(0, g.size(), 2):
			var m := Marker3D.new()
			_bild.find_child(g[i], true, false).add_child(m)
			m.position = g[i + 1]
			_griff.append(m)
	else:
		for h: String in ["HandR", "HandL"]:
			var n := _bild.find_child(h, true, false) as Node3D
			if n:
				_griff.append(n)
		for n: Node3D in _bild.find_children("*Hand*", "Node3D", true, false) + _bild.find_children("Gurt*", "Node3D", true, false):
			n.visible = false
	if name == "angel":
		(_bild.find_child("Schwimmer", true, false) as Node3D).visible = false # fliegt als eigenes Teil an der Schnur
	if name in Lochbeutel.NAMEN:
		(_bild.find_child("Loch", true, false) as MeshInstance3D).material_override = Beutelwerk.lochstoff(false)
	if name == "rasierer":
		for k in 3:
			(_bild.find_child("kauf_klinge_%d" % (k + 1), true, false) as Node3D).visible = int(Spiel.stand.stufen.get("klinge", 0)) > k
	_ap = _bild.find_child("AnimationPlayer", true, false)
	for a in _ap.get_animation_list():
		_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in Look.SCHLEIFEN + ["schieben"] or (fern and a == "lang") else Animation.LOOP_NONE
	_ap.play("ruhe")
	_ap.advance(0.0)
	_mitte = Vector3.ZERO
	for g in _griff:
		_mitte += _im_bild(g) / _griff.size()
	if name == HOBEL:
		_kante = (_im_bild(_bild.find_child("Klinge_L", true, false)) + _im_bild(_bild.find_child("Klinge_R", true, false))) * 0.5 - _mitte
	_duese = _bild.find_child("Spitze" if name == "angel" else "Muendung*", true, false)
	_ap.play("ziehen")
	_ap.queue("ruhe")

func _im_bild(n: Node3D) -> Vector3:
	var t := Transform3D.IDENTITY
	while n != _bild:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t.origin

func _arbeiten() -> void:
	if figur.arbeitet == _tat or _zug < 1.0:
		return
	_tat = figur.arbeitet
	var a: Array = ABLAUF.get(_aktuell, ["start", "benutzen", "stopp"])
	var jetzt: String = a[0] if _tat else a[2]
	if jetzt != "" and _ap.has_animation(jetzt):
		_ap.play(jetzt, 0.08)
	if _tat and a[1] != "":
		_ap.queue(a[1])
	elif not _tat or a[0] in ["benutzen", "setzen", "losschicken"]:
		_ap.queue("ruhe")

func _aufsatz_zeigen() -> void:
	if not AUFSATZ.has(_aktuell):
		return
	var a: Array = AUFSATZ[_aktuell]
	var w := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil_von(figur.spieler.id), a[0])
	if w == _wahl:
		return
	_wahl = w
	for id: String in a[1]:
		for teil: String in a[1][id]:
			var n := _bild.find_child(teil, true, false) as Node3D
			if n:
				n.visible = id == w or (id == "" and not a[1].has(w))

## Walfischmaul und Schlund sitzen auch bei ihm vorn am Rohr
func _maul_zeigen() -> void:
	var name := "schlund_fern" if Spiel.frei("schlund") else "walfischmaul_fern" if Spiel.frei("walfischmaul") else ""
	if name != _maul_name:
		_maul_name = name
		if _maul:
			_maul.get_parent().queue_free()
		_maul = null
		if name != "":
			_maul = Modelle.laden(name)
			var h := BoneAttachment3D.new()
			_sk.add_child(h)
			h.bone_name = "HandR"
			h.add_child(_maul)
			_maul.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.2) * Basis.from_scale(Vector3.ONE * KLEINER), DUESE * 0.8)
	if _maul == null:
		return
	(_maul.get_parent() as Node3D).visible = true
	var ap := _maul.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var soll := "auf" if figur.arbeitet else "ruhe"
	if ap.assigned_animation != soll:
		ap.play(soll, 0.15)

func _process_modification_with_delta(_dt: float) -> void:
	var nick := clampf(figur.spieler.nick, -1.1, 1.0)
	var auf := smoothstep(0.0, 1.0, _zug)
	if _maul and _aktuell != "sauger":
		(_maul.get_parent() as Node3D).visible = false
	# Rumpf und Kopf schauen mit
	var beugt := nick * BEUGT * auf - 0.10 * _sog
	_drehen("Brust", beugt)
	_drehen("Kopf", nick * 0.75 - beugt)
	var brust := _sk.get_bone_global_pose(_k["Brust"])
	var ruhe := _sk.get_bone_global_rest(_k["Brust"])
	var vor := brust * ruhe.affine_inverse() # so viel hat sich die Brust bewegt, Schritte und Atem eingeschlossen
	if _bild:
		_halten(vor, nick - beugt, auf)
	elif _aktuell == "sauger" and _sog > 0.0:
		_saugen(vor, nick - beugt, smoothstep(0.0, 1.0, _sog))
	_rohr = _sk.get_bone_global_pose(_k["HandR"]) * DUESE
	if _oben > 0.0:
		_arm("L", vor * Vector3(-0.30, 1.46, -0.10), Basis(Vector3.RIGHT, PI), smoothstep(0.0, 1.0, _oben))

func _drehen(knochen: String, um: float) -> void:
	_sk.set_bone_pose_rotation(_k[knochen], _sk.get_bone_pose_rotation(_k[knochen]) * Quaternion(Vector3.RIGHT, um))

func _halten(vor: Transform3D, nick: float, auf: float) -> void:
	var zwei := _griff.size() > 1
	var gross := 0.85 if _aktuell == HOBEL else KLEINER
	var anker := Vector3(0.05, 0.93, -0.31) if zwei else Vector3(0.21, 0.98, -0.33)
	if _aktuell == HOBEL: # die Klinge liegt auf dem Boden, egal wohin er schaut
		anker = Vector3(0.08, 0.90, -0.26)
		nick = -asin(clampf((anker.y - 0.03) / (_kante.length() * gross), 0.0, 1.0)) - atan2(_kante.y, -_kante.z)
	elif _aktuell == "pfeife":
		anker = anker.lerp(Vector3(0.09, 1.28, -0.36), smoothstep(0.0, 1.0, _schwelle_zu(figur.arbeitet)))
	# weggesteckt hängt es klein an der Hüfte
	var lage := Transform3D(Basis(Vector3.RIGHT, nick), anker)
	var huefte := Transform3D(Basis(Vector3.RIGHT, -1.35), Vector3(0.30, 0.70, 0.10))
	lage = huefte.interpolate_with(lage, auf)
	lage.basis = lage.basis.orthonormalized().scaled(Vector3.ONE * gross * lerpf(0.35, 1.0, auf))
	_bild.transform = vor * lage * Transform3D(Basis(), -_mitte)
	# so nah heran, dass beide Hände wirklich hinkommen
	for runde in 4:
		for i in _griff.size():
			var weg := _bild.transform * _im_bild(_griff[i]) - _sk.get_bone_global_pose(_k["OberarmR" if i == 0 else "OberarmL"]).origin
			if weg.length() > REICHT:
				_bild.position -= weg.normalized() * (weg.length() - REICHT) * (0.6 if zwei else 1.0)
	_bild.visible = auf > 0.02
	daneben = 0.0
	for i in _griff.size():
		_arm("R" if i == 0 else "L", _bild.transform * _im_bild(_griff[i]), vor.basis * Basis(Vector3.RIGHT, nick + PI * 0.42), auf)
		daneben = maxf(daneben, (_bild.transform * _im_bild(_griff[i])).distance_to(_sk.get_bone_global_pose(_k["HandR" if i == 0 else "HandL"]).origin))

func _schwelle_zu(an: bool) -> float:
	_schwelle = move_toward(_schwelle, float(an), get_process_delta_time() / 0.25)
	return _schwelle

## Beide Hände am Rohr, die Düse zeigt dorthin, wo er hinschaut
func _saugen(vor: Transform3D, nick: float, wie: float) -> void:
	var hin := Basis(Vector3.RIGHT, nick) * Vector3.FORWARD
	var dreh := Basis(Quaternion(DUESE.normalized(), hin))
	var r := Vector3(0.17, 0.90, -0.20) + hin * 0.08
	_arm("R", vor * r, vor.basis * dreh, wie)
	_arm("L", vor * (r + hin * 0.13 + Vector3(-0.07, 0.02, 0)), vor.basis * dreh, wie)

## Schulter, Ellbogen, Hand: Der Ellbogen weicht nach unten und außen aus.
func _arm(seite: String, ziel: Vector3, hand: Basis, wie: float) -> void:
	var o: int = _k["Oberarm" + seite]
	var u: int = _k["Unterarm" + seite]
	var h: int = _k["Hand" + seite]
	var vo := _sk.get_bone_rest(u).origin
	var vu := _sk.get_bone_rest(h).origin
	var s := _sk.get_bone_global_pose(o).origin
	var a := vo.length()
	var b := vu.length()
	var weg := ziel - s
	var d := clampf(weg.length(), absf(a - b) + 0.02, a + b - 0.004)
	var r := weg.normalized()
	var aussen := Vector3(1.0 if seite == "R" else -1.0, 0, 0)
	var pol := (Vector3.DOWN + aussen * 0.7 + Vector3.BACK * 0.25)
	pol = (pol - r * pol.dot(r)).normalized()
	var x := (a * a - b * b + d * d) / (2.0 * d)
	var ellbogen := s + r * x + pol * sqrt(maxf(0.0, a * a - x * x))
	var ende := s + r * d
	var alt: Array[Quaternion] = [_sk.get_bone_pose_rotation(o), _sk.get_bone_pose_rotation(u), _sk.get_bone_pose_rotation(h)]
	_sk.set_bone_global_pose(o, Transform3D(Basis(Quaternion(vo.normalized(), (ellbogen - s).normalized())), s))
	_sk.set_bone_global_pose(u, Transform3D(Basis(Quaternion(vu.normalized(), (ende - ellbogen).normalized())), ellbogen))
	_sk.set_bone_global_pose(h, Transform3D(hand.orthonormalized(), ende))
	if wie < 1.0:
		for i in 3:
			var n: int = [o, u, h][i]
			_sk.set_bone_pose_rotation(n, alt[i].slerp(_sk.get_bone_pose_rotation(n), wie))
