class_name Sternlager
extends Node3D
## Was aus dem Sternstaub oben im Lager steht: die Startrampe aus einer Garnrolle, das Mobile mit zwölf Planeten und der Klappstuhl.

const RAMPE := Vector2(9.4, 27.0)
const MOBILE := Vector2(-0.6, 25.6)
const STUHL := Vector2(2.2, 30.9)
const COUNT_S := 4.2
const FAHRT_S := 7.5

var welt: Welt
var rampe: Node3D
var _rakete: Node3D
var _mobile: Node3D
var _stuhl: Node3D
var _gast: Node3D
var _uhr := 0.0
var _pruefen := 0.0
var _flug := -1.0
var _von := Vector3.ZERO
var _dreht := 0.12
var _ton := 0
var _ton_uhr := 0.0
var _spielt := 0.0
var _gast_da := false
var _gast_uhr := 40.0

func aufbauen() -> void:
	name = "Sternlager"

func _ort(p: Vector2) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y)

func _process(dt: float) -> void:
	_uhr += dt
	_pruefen -= dt
	if _pruefen <= 0.0:
		_pruefen = 0.7
		_hinstellen()
	if rampe:
		rampe.position = _ort(RAMPE) + Vector3.UP * (welt.gelaende.versatz(RAMPE.x, RAMPE.y) - 0.12)
		if _flug < 0.0:
			_rakete.position = rampe.position + Vector3.UP * 1.15
			_rakete.basis = Basis(Vector3.UP, 0.4)
			(_rakete.find_child("Flamme", true, false) as Node3D).visible = false
	if _mobile:
		_mobile_dreht(dt)
	if _stuhl:
		_stuhl.position = _ort(STUHL) + Vector3.UP * (welt.gelaende.versatz(STUHL.x, STUHL.y) - 0.04)
		_gast_sitzt(dt)
	if _flug >= 0.0:
		_fliegen(dt)

func _hinstellen() -> void:
	var da := Spiel.stand.geschafft >= 20
	if rampe == null and da:
		rampe = SternPlatzhalter.startrampe()
		add_child(rampe)
		_rakete = SternPlatzhalter.rakete()
		add_child(_rakete)
		welt.hindernis_dazu(Vector3(RAMPE.x, 1.35, RAMPE.y))
		_mobile = SternPlatzhalter.mobile()
		add_child(_mobile)
	if _stuhl == null and bool(Spiel.stand.sterne.get("mondfahne", false)):
		_stuhl = SternPlatzhalter.klappstuhl()
		_stuhl.rotation.y = atan2(-STUHL.x, Gelaende.LAGER.y - STUHL.y)
		add_child(_stuhl)
		_gast = Moorereignisse.tanzmilbe(false)
		_gast.position = Vector3(0, 0.66, 0.02)
		_gast.scale = Vector3.ONE * 0.8
		(_gast.find_child("AnimationPlayer", true, false) as AnimationPlayer).stop()
		_stuhl.add_child(_gast)
		_gast.visible = false

## Manchmal sitzt jemand darin. Schaut man hin, ist er leer.
func _gast_sitzt(dt: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k == null:
		return
	var zu := _stuhl.global_position + Vector3.UP * 0.8 - k.global_position
	var w := (-k.global_basis.z).angle_to(zu.normalized())
	_gast_uhr -= dt
	if _gast_da:
		if w < 0.38 and zu.length() < 30.0 or _gast_uhr < -40.0:
			_gast_da = false
			_gast_uhr = randf_range(50.0, 140.0)
	elif _gast_uhr <= 0.0 and w > 1.1:
		_gast_da = true
	_gast.visible = _gast_da

func _mobile_dreht(dt: float) -> void:
	_mobile.position = _ort(MOBILE) + Vector3.UP * (4.9 + welt.gelaende.versatz(MOBILE.x, MOBILE.y))
	_dreht = move_toward(_dreht, 0.12, dt * 0.22)
	_mobile.rotation.y += _dreht * dt
	for k in 12:
		var p := _mobile.get_node_or_null("P%d" % k) as Node3D
		if p:
			p.rotation = Vector3(0.05 * sin(_uhr * 0.9 + k), 0, 0.05 * cos(_uhr * 0.8 + k * 2.0) - 0.10 * _dreht)
	_spielt = maxf(0.0, _spielt - dt)
	_ton_uhr -= dt
	if _spielt > 0.0 and _ton_uhr <= 0.0:
		_ton_uhr = 0.42 + 0.03 * (12.0 - _spielt)
		_ton = (_ton + 1) % 12
		Klang.spiele("planet_klingt_%d" % [0, 4, 7, 9, 7, 4, 2, 5, 9, 11, 9, 5][_ton], _mobile.position, 1.0, 0.8)

func _am_mobile() -> bool:
	return _mobile != null and not welt.ich.sitzt and Vector2(welt.ich.ort.x, welt.ich.ort.z).distance_to(MOBILE) < 2.2 and not welt.ich.im_nabel()

func _an_rampe() -> bool:
	return rampe != null and _flug < 0.0 and not welt.ich.sitzt and welt.schichtwelt != null and welt.ich.ort.distance_to(_ort(RAMPE)) < 3.8

func aufforderung() -> String:
	if _flug >= 0.0:
		return "Leertaste: Countdown überspringen" if _flug < COUNT_S else "Leertaste: Aussteigen"
	if _an_rampe():
		return "E: Mit der Hustensaftrakete in die tiefste Schicht fliegen"
	if _am_mobile() and _spielt <= 0.0:
		return "E: Das Mobile anstupsen"
	return ""

func benutzen() -> bool:
	if _an_rampe():
		_flug = 0.0
		_von = rampe.position + Vector3.UP * 2.6
		welt.ich.sitzt = true
		Klang.spiele_flach("countdown_%d" % (randi() % 3))
		return true
	if _am_mobile():
		_anstupsen.rpc()
		return true
	return false

@rpc("any_peer", "call_local", "reliable")
func _anstupsen() -> void:
	if _mobile:
		_dreht = 2.4
		_spielt = 12.0
		_ton = -1

func _fliegen(dt: float) -> void:
	var vor := _flug
	_flug += dt
	var ich := welt.ich
	if ich.steuerung.springen and vor > 0.3:
		if _flug < COUNT_S:
			_flug = COUNT_S
		elif _flug > COUNT_S + 1.0:
			_aus()
			return
	var flamme := _rakete.find_child("Flamme", true, false) as Node3D
	flamme.visible = _flug > COUNT_S - 0.4
	flamme.scale.y = 0.85 + 0.25 * sin(_uhr * 37.0)
	if vor < COUNT_S and _flug >= COUNT_S:
		Klang.spiele_flach("rakete_brause")
		welt.effekte.zeigen("staub", rampe.position)
		ich.wackeln(0.8)
	var t := clampf((_flug - COUNT_S) / FAHRT_S, 0.0, 1.0)
	var hoch := _von + Vector3.UP * 17.0
	var schlund := Vector3(0, 7.0, 6.0)
	var o: Vector3
	if t < 0.55:
		var q := t / 0.55
		q = q * q * (3.0 - 2.0 * q)
		o = _von.lerp(hoch, q).lerp(hoch.lerp(schlund, q), q)
	else:
		var q := (t - 0.55) / 0.45
		var unten := (Gelaende.PFUETZE - 3.0) if welt.schichtwelt.sterne else welt.gelaende.hoehe(0, 6.0) + 2.0
		o = Vector3(0, lerpf(schlund.y, unten, 1.0 - pow(1.0 - q, 1.6)), 6.0)
	var weg := o - ich.ort
	ich.ort = o
	ich.tempo = Vector3.ZERO
	ich.tritt._alt = INF
	_rakete.position = o + Vector3(0, -1.9, 0) - ich.blick() * Vector3(1, 0, 1) * 0.9 + Vector3(sin(_uhr * 43.0), 0, cos(_uhr * 39.0)) * 0.02
	if weg.length() > 0.02 and t > 0.05:
		var neig := clampf(weg.x / maxf(dt, 0.001) * 0.02, -0.5, 0.5)
		_rakete.basis = _rakete.basis.orthonormalized().slerp(Basis.from_euler(Vector3(clampf(weg.z / maxf(dt, 0.001) * 0.02, -0.5, 0.5), 0.4, -neig)), 1.0 - exp(-dt * 3.0))
	if t >= 1.0 or welt.gelaende.im_all(ich.ort):
		_aus()

func _aus() -> void:
	_flug = -1.0
	welt.ich.sitzt = false
	welt.ich.tempo = Vector3.ZERO
