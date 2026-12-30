class_name RockosGesicht
extends Node3D
## Rocko schläft auf dem Sofa: Platzhalter aus runden Formen, bis der Look-Thread sein Gesicht liefert.
## Bedient wird er wie BrunosGesicht (pose, zucken), damit Pfefferkanone und Nieser bei beiden gleich funktionieren.

const WEIT := 128.0                   # die Maße unten gelten für einen 100 m breiten Kopf
const GROSS := 1.7
const MUND := {"ha": 0.35, "haa": 0.65, "haaa": 1.0, "tschi": 0.9, "singt": 0.8, "ruhe": 0.28, "kitzel": 0.18, "danach": 0.3}
const NICKEN := {"ha": 3.0, "haa": 6.0, "haaa": 9.0, "tschi": -5.0}

var _kopf := Node3D.new()
var _mund: MeshInstance3D
var _nase: Node3D
var _brille := Node3D.new()           # fliegt beim Großen Nieser davon
var _brille_v := Vector3.ZERO
var _brille_fliegt := false
var _offen := Feder.new(60.0, 9.0)
var _neigt := Feder.new(40.0, 7.0)
var _stoss := Feder.new(260.0, 10.0)
var _soll := 0.28
var _soll_neigung := 0.0
var _zittern := 0.0
var _uhr := 0.0

func _ready() -> void:
	name = "RockosGesicht"
	scale = Vector3.ONE * GROSS
	var mitte := BrunosGesicht.richtung() * WEIT
	# Sofa und Oberkörper
	_form(self, RockoPlatzhalter.kasten(520, 150, 60), "#5b3222", mitte + Vector3(0, -60, -95))
	for s: float in [-1.0, 1.0]:
		_form(self, RockoPlatzhalter.kugel(1.0), "#6b3b28", mitte + Vector3(250 * s, -90, -50), Vector3(46, 70, 90))
		_form(self, RockoPlatzhalter.kugel(1.0), "#241a1c", mitte + Vector3(92 * s, -112, -30), Vector3(100, 62, 70)) # Schulter in Leder
	_form(self, RockoPlatzhalter.kugel(1.0), "#b1714f", mitte + Vector3(0, -104, 0), Vector3(72, 52, 60))
	_kopf.position = mitte + Vector3(0, -6, -46)
	add_child(_kopf)
	var haut := "#c08059"
	_form(_kopf, RockoPlatzhalter.kugel(1.0), haut, Vector3.ZERO, Vector3(50, 56, 48))
	_form(_kopf, RockoPlatzhalter.kugel(1.0), "#7c5342", Vector3(0, -26, 9), Vector3(42, 31, 41)) # Dreitagebart
	_nase = Node3D.new()
	_nase.position = Vector3(0, 4, 48)
	_kopf.add_child(_nase)
	_form(_nase, RockoPlatzhalter.kugel(1.0), "#cf8a62", Vector3.ZERO, Vector3(11, 12, 12))
	_kopf.add_child(_brille)
	for s: float in [-1.0, 1.0]:
		_form(_kopf, RockoPlatzhalter.kugel(1.0), "#3a1d18", Vector3(19 * s, 17, 42), Vector3(13, 1.6, 5)) # geschlossene Lider unter der Brille
		_form(_nase, RockoPlatzhalter.kugel(1.0), "#5a2f26", Vector3(4.6 * s, -5.6, 7.6), Vector3(2.8, 2.6, 3))
		_form(_kopf, RockoPlatzhalter.kugel(1.0), haut, Vector3(50 * s, 0, -4), Vector3(9, 14, 8))
		_form(_brille, RockoPlatzhalter.kugel(1.0), "#141018", Vector3(19 * s, 18, 39), Vector3(18, 12, 9)).material_override = _glanz("#141018") # Sonnenbrille
	_form(_brille, RockoPlatzhalter.kasten(12, 3, 4), "#141018", Vector3(0, 21, 47))
	_form(_kopf, RockoPlatzhalter.reif(6.0, 1.1), "#d9a441", Vector3(53, -15, 0)).material_override = Look.stoff("Gold")
	_mund = _form(_kopf, RockoPlatzhalter.kugel(1.0), "#4a1a20", Vector3(0, -22, 44), Vector3(13, 5, 8))
	# Stachelfrisur in zwei Kränzen mit bunten Spitzen
	var bunt := ["#ff4fa0", "#1fb5bd", "#ffc93c"]
	for k in 23:
		var reihe := k % 2
		var a := lerpf(-1.5, 1.5, k / 22.0)
		var hoch := deg_to_rad(66.0 if reihe == 0 else 44.0)
		var r := Vector3(sin(a) * cos(hoch * 0.6), sin(hoch), cos(a) * 0.35 - 0.35).normalized()
		var s := Node3D.new()
		s.position = r * 46.0
		s.quaternion = Quaternion(Vector3.UP, r)
		_kopf.add_child(s)
		_form(s, RockoPlatzhalter.rolle(9.0, 2.2, 34.0, 10), "#1b1524", Vector3(0, 14, 0))
		_form(s, RockoPlatzhalter.rolle(2.6, 0.3, 10.0, 10), bunt[k % 3], Vector3(0, 35, 0))

func _form(eltern: Node3D, netz: Mesh, farbe: String, ort: Vector3, mass := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz
	m.position = ort
	m.scale = mass
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(farbe)
	s.roughness = 0.62
	s.emission_enabled = true # die Sonne steht hinter ihm, die Lampe am Spiegel vor ihm
	s.emission = Color(farbe) * 0.55
	m.material_override = s
	eltern.add_child(m)
	return m

func _glanz(farbe: String) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(farbe)
	s.roughness = 0.12
	return s

func pose(was: String, haerte := 60.0, zittern := 0.0) -> void:
	_soll = float(MUND.get(was, MUND["ruhe"]))
	_soll_neigung = float(NICKEN.get(was, 0.0))
	_offen.haerte = clampf(haerte, 9.0, 300.0)
	_zittern = zittern
	if was == "tschi":
		_brille_fliegt = true
		_brille_v = Vector3(34, 62, 70)
	elif _brille_fliegt and was in ["ruhe", "ha"]:
		_brille_fliegt = false
		_brille.transform = Transform3D()
		_brille.visible = true

func zucken(staerke: float) -> void:
	_stoss.stoss(Vector3(staerke * 14.0, 0, 0))

func _process(dt: float) -> void:
	_uhr += dt
	var atem := sin(_uhr * 0.9)
	_offen.ziel.y = _soll + atem * 0.05
	_neigt.ziel.x = _soll_neigung
	var o := maxf(0.0, _offen.schritt(dt).y)
	_mund.scale = Vector3(13.0 - 2.0 * o, 3.0 + 15.0 * o, 8.0)
	_kopf.rotation.x = deg_to_rad(1.2 * atem - _neigt.schritt(dt).x)
	if _brille_fliegt and _brille.visible:
		_brille_v.y -= 45.0 * dt
		_brille.position += _brille_v * dt
		_brille.rotate_x(dt * 5.0)
		_brille.visible = _brille.position.y > -160.0
	_nase.position.x = _stoss.schritt(dt).x + sin(_uhr * 47.0) * _zittern * 0.5
