class_name Ansicht
extends Node3D
## Hände und Werkzeug vor der Kamera. Lädt die Blender-Modelle samt Animationen
## und legt darüber: Trägheit, Laufwippen, Rückstoß, Zittern, Landen.

const DATEI := {"hand": "haende", "harke": "fusselharke"} # wenn das Modell anders heißt als das Werkzeug
const EINBLICK := 55.0 # Blickwinkel, mit dem die Werkzeuge gezeichnet werden

var spieler: Spieler
var aktuell := ""

var _modelle: Dictionary = {}      # Name -> Node3D
var _animationen: Dictionary = {}  # Name -> AnimationPlayer
var _muendung: Dictionary = {}     # Name -> Node3D
var _traeg := Feder.new(90.0, 11.0)
var _rueck := Feder.new(260.0, 17.0)
var _dreh := Feder.new(220.0, 15.0)
var _hoch := 1.0                   # 1 = weggesteckt, 0 = oben
var _naechstes := ""
var _uhr := 0.0
var _griff := 0.0
var _schere := -1.0
var _harke := 0.0
var _sauger: SaugerTeile
var _halter: Node3D
var _getragen: Node3D              # Fussel in der leeren Hand

func _ready() -> void:
	_halter = Node3D.new()
	add_child(_halter)
	spieler.gelandet.connect(func(w: float) -> void: _rueck.stoss(Vector3(0, -minf(w * 0.09, 0.9), 0)))

func _modell(name: String) -> Node3D:
	if _modelle.has(name):
		return _modelle[name]
	var datei: String = DATEI.get(name, name)
	var m: Node3D
	if Modelle.da(datei):
		m = Look.werkzeug_laden(datei)
		m.set_meta("eigener_blick", true)
		if name == "sauger":
			_sauger = SaugerTeile.new(spieler, m)
	else:
		m = Platzhalter.werkzeug(name)
	_halter.add_child(m)
	m.visible = false
	_modelle[name] = m
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		_animationen[name] = ap
	var mp := m.find_child("Muendung*", true, false) as Node3D
	if mp:
		_muendung[name] = mp
	return m

func wechseln(name: String) -> void:
	_naechstes = name
	if aktuell == "":
		_zeigen(name)
	elif _animationen.has(aktuell):
		_spiele("wegstecken")

func _zeigen(name: String) -> void:
	if _modelle.has(aktuell):
		_modelle[aktuell].visible = false
	aktuell = name
	_naechstes = ""
	_modell(name).visible = true
	_hoch = 1.0
	_spiele("ziehen")
	Klang.spiele_flach("werkzeug_ziehen")

func _spiele(anim: String, ueber := 0.08) -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation(anim) and ap.current_animation != anim:
		ap.play(anim, ueber)

func greifen() -> void:
	_griff = 0.45
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("aufheben"):
		ap.stop()
		ap.play("aufheben", 0.05)

func schnippen() -> void:
	_schere = 0.0
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap and ap.has_animation("benutzen"):
		ap.stop()
		ap.play("benutzen", 0.03)

## Ein Schuss: der Sauger ruckt, die Hand wirft.
func schuss() -> void:
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap == null:
		return
	for a: String in ["stoss", "werfen"]:
		if ap.has_animation(a):
			ap.stop()
			ap.play(a, 0.04)
			ap.queue("ruhe")

func rueckstoss(v: Vector3, dreh := Vector3.ZERO) -> void:
	_rueck.stoss(v)
	_dreh.stoss(dreh)

func _process(dt: float) -> void:
	_uhr += dt
	var st := spieler.steuerung
	# Wechsel: altes Werkzeug sinkt, neues kommt hoch
	if _naechstes != "" and _naechstes != aktuell:
		_hoch = move_toward(_hoch, 1.0, dt / 0.14)
		if _hoch >= 1.0:
			_zeigen(_naechstes)
	else:
		_naechstes = ""
		_hoch = move_toward(_hoch, 0.0, dt / 0.26)
	_traeg.ziel = Vector3(st.dreh.x / maxf(dt, 0.001) * 0.011, -st.dreh.y / maxf(dt, 0.001) * 0.009, 0).limit_length(0.09)
	_traeg.schritt(dt)
	_rueck.schritt(dt)
	_dreh.schritt(dt)
	var l := spieler.laufanteil()
	var ph := spieler.schrittphase() * PI
	var wippen := Vector3(cos(ph) * 0.012, -absf(sin(ph)) * 0.018, 0) * l
	var atem := Vector3(0, sin(_uhr * 1.7) * 0.0035, 0)
	var auf := 1.0 - pow(1.0 - _hoch, 3.0) # schnell weg, weich an
	var zittern := Vector3.ZERO
	if spieler.saugen.anlauf > 0.0:
		var voll := 0.4 + 0.8 * spieler.saugen.fuellung()
		zittern = Vector3(sin(_uhr * 83.0), sin(_uhr * 97.0 + 1.0), 0) * 0.0022 * spieler.saugen.anlauf * voll
	if spieler.schneiden.anlauf > 0.0:
		zittern += Vector3(sin(_uhr * 120.0), cos(_uhr * 133.0), 0) * (0.0016 + 0.004 * spieler.schneiden.last) * spieler.schneiden.anlauf
	if _griff > 0.0:
		_griff -= dt
	position = _traeg.x + _rueck.x * 0.1 + wippen + atem + zittern + Vector3(0.05, -0.55, 0.12) * auf
	rotation = Vector3(_dreh.x.x * 0.1 - auf * 0.7 - _traeg.x.y * 0.9, _dreh.x.y * 0.1 + _traeg.x.x * 1.1, _dreh.x.z * 0.1 - _traeg.x.x * 0.8)
	_animieren(dt)

func _animieren(dt: float) -> void:
	if aktuell == "sauger" and _sauger:
		_sauger.schritt(dt)
	elif aktuell == "hand":
		_hand_fuellen(_animationen.get("hand"))
	var ap: AnimationPlayer = _animationen.get(aktuell)
	if ap == null:
		_platzhalter_bewegen(dt)
		return
	var laeuft: bool = spieler.saugen.an if aktuell == "sauger" else spieler.schneiden.laeuft
	var jetzt := ap.current_animation
	if aktuell in ["sauger", "rasierer"]:
		if laeuft and jetzt not in ["start", "benutzen"]:
			_spiele("start")
			if ap.has_animation("benutzen"):
				ap.queue("benutzen")
		elif not laeuft and jetzt in ["start", "benutzen"]:
			_spiele("stopp")
			if ap.has_animation("ruhe"):
				ap.queue("ruhe")
	if _naechstes == "" and (not ap.is_playing() or jetzt in ["ruhe", "halten"]):
		_spiele("halten" if aktuell == "hand" and spieler.tank.menge > 0.0 and ap.has_animation("halten") else "ruhe", 0.2)

## Wer etwas trägt, hält auch sichtbar eine Fussel in den Händen.
func _hand_fuellen(ap: AnimationPlayer) -> void:
	if ap == null:
		return
	var voll := not spieler.tank.inhalt.is_empty()
	if voll and _getragen == null and not (ap.current_animation == "aufheben" and ap.current_animation_position < 0.24):
		_getragen = Look.fussel_in_hand(_modelle["hand"], randi() % 5, spieler.tank.inhalt[-1]["farbe"])
	elif not voll and _getragen:
		_getragen.queue_free()
		_getragen = null

func _platzhalter_bewegen(dt: float) -> void:
	var m: Node3D = _modelle.get(aktuell)
	if m == null:
		return
	if aktuell == "hand":
		var g := sin(clampf(_griff / 0.45, 0.0, 1.0) * PI)
		m.position = Vector3(0, -0.05 * g, -0.28 * g)
	elif aktuell == "harke":
		# einhaken, dann in Zügen nach hinten, mit Zittern unter der Last
		var zug := 1.0 if spieler.harke.an else 0.0
		_harke = lerpf(_harke, zug, 1.0 - exp(-dt * 9.0))
		var takt := fmod(_uhr * 0.9, 1.0)
		var hub := (smoothstep(0.0, 0.7, takt) - smoothstep(0.75, 1.0, takt)) * _harke
		m.position = Vector3(-0.1 * _harke, 0.05 * _harke, -0.32 * _harke + 0.26 * hub) + Vector3(sin(_uhr * 90.0), cos(_uhr * 77.0), 0) * 0.002 * hub
		m.rotation = Vector3(-0.28 * _harke + 0.2 * hub, 0.06 * _harke, 0)
	elif aktuell == "schere" and _schere >= 0.0:
		_schere += dt
		var t := _schere / Spiel.wert("schnitt_dauer_s")
		# ausholen, zuschnappen, nachfedern
		var auf := 0.42 * smoothstep(0.0, 0.25, t) if t < 0.3 else 0.42 * (1.0 - smoothstep(0.3, 0.38, t))
		m.get_node("A").rotation.z = 0.16 + auf
		m.get_node("B").rotation.z = -0.16 - auf
		if t > 1.2:
			_schere = -1.0

## Ort der Düse in der Welt. Die Werkzeuge haben einen eigenen Blickwinkel, das wird hier ausgeglichen.
func muendung_welt() -> Vector3:
	var kam := spieler.kamera
	if not _muendung.has(aktuell):
		return kam.global_position - kam.global_basis.z * 0.9 + kam.global_basis.x * 0.22 - kam.global_basis.y * 0.22
	var p := kam.global_transform.affine_inverse() * (_muendung[aktuell] as Node3D).global_position
	if _modelle[aktuell].has_meta("eigener_blick"):
		var f := tan(deg_to_rad(kam.fov) * 0.5) / tan(deg_to_rad(EINBLICK) * 0.5)
		p.x *= f
		p.y *= f
	return kam.global_transform * p
