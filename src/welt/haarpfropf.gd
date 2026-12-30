class_name Haarpfropf
extends Node3D
## Das verfilzte Knäuel, das den Nabel verschließt. Am Ende der Schicht zieht man es am Wurzelhaar heraus.

signal geploppt

const HAAR_ORT := Vector2(5.2, 22.2)

var welt: Welt
var offen := false
var zug := 0.0                 # 0 bis 1
var zieher: Dictionary = {}    # Spieler -> Restzeit der Meldung
var _modell: Node3D
var _flug := -1.0
var _haar: Haarfeld.Haar
var _licht: SpotLight3D
var _feder := Feder.new(140.0, 9.0)
var _uhr := 0.0
var _hand := Vector3.ZERO

func aufbauen() -> void:
	var pfad := "res://assets/modelle/haarpfropf.glb"
	if ResourceLoader.exists(pfad):
		_modell = (load(pfad) as PackedScene).instantiate()
	else:
		_modell = Node3D.new()
		var k := SphereMesh.new()
		k.radius = 20.5
		k.height = 11.0
		k.radial_segments = 48
		k.rings = 16
		Platzhalter.teil(_modell, k, Platzhalter.mat(Color("5a2412"), 0.0, 1.0), Vector3(0, -3.0, 0))
	add_child(_modell)
	_haar = welt.haarfeld.sonderhaar(haar_ort(), 0.26)
	_haar_ruhe()
	_licht = SpotLight3D.new()
	_licht.light_color = Color("ffe2a6")
	_licht.spot_range = 40.0
	_licht.spot_angle = 14.0
	_licht.position = Vector3(HAAR_ORT.x - 4.0, 22, HAAR_ORT.y + 6.0)
	add_child(_licht)
	_licht.look_at_from_position(_licht.position, haar_ort(), Vector3.FORWARD)
	_licht.light_energy = 0.0
	if Spiel.stand.durchbruch:
		offen = true
		visible = false

func haar_ort() -> Vector3:
	return Vector3(HAAR_ORT.x, welt.gelaende.hoehe(HAAR_ORT.x, HAAR_ORT.y), HAAR_ORT.y)

func _haar_punkte(ziel: Vector3, straff: float) -> void:
	var a := haar_ort() + Vector3(-1.2, -0.4, -2.2)
	for i in Haarfeld.PUNKTE:
		var t := i / (Haarfeld.PUNKTE - 1.0)
		var bogen := Vector3(0.6, 3.4 * sin(t * PI * 0.75), 1.4) * t * (1.0 - straff)
		var p := a.lerp(ziel, t) + bogen
		if straff > 0.0:
			p += Vector3(sin(_uhr * 90.0 + i), cos(_uhr * 80.0 + i * 2.0), 0) * 0.03 * straff * sin(t * PI)
		_haar.p[i] = p

	welt.haarfeld.formen(_haar)

func _haar_ruhe() -> void:
	_haar_punkte(haar_ort() + Vector3(1.6, 1.4, 2.6), 0.0)

func kann_ziehen(ort: Vector3) -> bool:
	return Spiel.ist_bereit() and not offen and ort.distance_to(haar_ort()) < 5.0

func plopp() -> void:
	if offen:
		return
	offen = true
	_flug = 0.0
	welt.gelaende.nabel_offen = true
	Klang.spiele_flach("plopp")
	geploppt.emit()

func _process(dt: float) -> void:
	_uhr += dt
	if _flug >= 0.0:
		_fliegen(dt)
		return
	if offen:
		return
	var v := welt.gelaende.versatz(0.0, 20.0)
	var bereit := Spiel.ist_bereit()
	_licht.light_energy = lerpf(_licht.light_energy, 14.0 if bereit else 0.0, 1.0 - exp(-dt * 2.0))
	_haar.markiert = (0.5 + 0.5 * sin(_uhr * 4.0)) if bereit and zieher.is_empty() else 0.0
	for s: int in zieher.keys():
		zieher[s] -= dt
		if zieher[s] <= 0.0:
			zieher.erase(s)
	var b: Dictionary = Spiel.bal.start()["haarpfropf"]
	if zieher.is_empty() or not bereit:
		zug = maxf(0.0, zug - dt * 0.35)
	else:
		var dauer := maxf(float(b["zieh_dauer_min_s"]), float(b["zieh_dauer_s"]) / zieher.size())
		zug += dt / dauer
		var s: int = zieher.keys()[0]
		var sp: Spieler = welt.spieler.get(s)
		if sp:
			_hand = sp.muendung()["ort"]
	if zug > 0.01:
		_haar_punkte(_hand, minf(1.0, zug * 3.0 + 0.4))
		_feder.ziel = Vector3(0, zug * zug * 2.6, 0)
		welt.ich.wackeln(0.15 + zug * 0.55)
	elif bereit or _uhr < 1.0:
		_haar_ruhe()
	if zug <= 0.01:
		_feder.ziel = Vector3.ZERO
	var h := _feder.schritt(dt)
	_modell.position = Vector3(sin(_uhr * 60.0) * 0.06 * zug, v + h.y, 0)
	_modell.rotation.x = -zug * 0.05
	Klang.schleife("ziehen", zug * 0.9, 0.7 + zug * 0.9)
	if zug >= 1.0 and Spiel.bin_gastgeber():
		welt.durchbruch()

func _fliegen(dt: float) -> void:
	_flug += dt
	if _haar.zustand != Haarfeld.Z.WEG:
		welt.haarfeld.ausblenden(_haar)
	_licht.light_energy = 0.0
	var h := 62.0 * _flug - 9.0 * _flug * _flug
	_modell.position = Vector3(-6.0 * _flug, 3.0 + h, -26.0 * _flug)
	_modell.rotation += Vector3(-1.1, 0.5, 0.8) * dt
	# zieht sich zusammen wie ein echter Haarball
	_modell.scale = Vector3.ONE * lerpf(1.0, 0.45, smoothstep(0.0, 1.2, _flug))
	if _flug > 6.0:
		_flug = -1.0
		visible = false
