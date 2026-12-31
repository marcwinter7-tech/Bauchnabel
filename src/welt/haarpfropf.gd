class_name Haarpfropf
extends Node3D
## Das verfilzte Knäuel, das den Nabel verschließt. Am Ende der Schicht zieht man es am Wurzelhaar heraus.
## Es ist ein zäher Deckel: Der Rand am Haar löst sich zuerst, es gibt in Rucken nach, reißt los wie ein Korken und wabbelt davon.

signal geploppt

const HAAR_ORT := Vector2(5.2, 22.2)
const RUCKE := [0.22, 0.45, 0.66, 0.84, 0.95]   # hier reißt wieder ein Stück vom Rand los
const HEBT_AB := 0.16             # so lange dehnt er sich noch, bevor er fliegt

var welt: Welt
var offen := false
var zug := 0.0                 # 0 bis 1
var zieher: Dictionary = {}    # Spieler -> Restzeit der Meldung
var _modell: Node3D
var _flug := -1.0
var _haar: Haarfeld.Haar
var _licht: SpotLight3D
var _stoff: ShaderMaterial
var _hub := Feder.new(120.0, 7.5)      # x: Höhe am Haar, y: Beule, z: Kante der Ablösung
var _wabbel := Feder.new(190.0, 5.0)   # x: Streckung, y: Schüssel, z: Verdrehen
var _ruck := 0
var _netz: MeshInstance3D
var _uhr := 0.0
var _hand := Vector3.ZERO

func aufbauen() -> void:
	_modell = Modelle.laden("haarpfropf")
	add_child(_modell)
	_stoff = ShaderMaterial.new()
	_stoff.shader = load("res://src/welt/pfropf.gdshader")
	for n: MeshInstance3D in Look.netze(_modell):
		_netz = n
		n.extra_cull_margin = 14.0
	_hub.x.z = 1.0
	_hub.ziel.z = 1.0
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
		_haar.zustand = Haarfeld.Z.WEG # sonst hängt nach dem Laden ein loses Wurzelhaar über dem offenen Nabel
		_haar.glatt = true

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
	Klang.schleife("ziehen", 0.0)
	welt.gelaende.nabel_offen = true
	welt.schicht_oeffnen(2)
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
		while _ruck < RUCKE.size() and zug >= RUCKE[_ruck]:
			_reisst(_ruck)
			_ruck += 1
		var nach := 1.0 - 0.28 * exp(-fposmod(_uhr * 1.7, 1.0) * 2.0) # zwischen den Rucken sackt er etwas zurück
		var stufe := (zug * 0.45 + 0.55 * _ruck / RUCKE.size())
		_hub.ziel = Vector3(0.5 + 5.2 * stufe * nach, 2.4 * zug * zug, lerpf(0.75, -0.75, stufe))
		welt.ich.wackeln(0.15 + zug * 0.55)
	elif bereit or _uhr < 1.0:
		_haar_ruhe()
	if zug <= 0.01:
		_hub.ziel = Vector3(0, 0, 1)
		_ruck = 0
	var h := _hub.schritt(dt)
	_modell.position = Vector3(sin(_uhr * 47.0) * 0.05 * zug, v, 0)
	_formen(h, _wabbel.schritt(dt), 0.05 * zug)
	Klang.schleife("ziehen", zug * 0.9, 0.7 + zug * 0.9)
	if zug >= 1.0 and Spiel.bin_gastgeber():
		welt.durchbruch()

## Ein Stück vom Rand springt aus der Haut
func _reisst(nr: int) -> void:
	_hub.stoss(Vector3(26.0 + nr * 4.0, 7.0, 0))
	_wabbel.stoss(Vector3(1.4, -2.2, 0.35 if nr % 2 == 0 else -0.35))
	welt.ich.wackeln(0.7 + 0.08 * nr)
	Klang.spiele("stoepsel_ruck", haar_ort(), 0.75 + 0.07 * nr)
	var zum := HAAR_ORT.angle()
	for s: float in [-1.0, 1.0]: # die Stelle wandert von hier zu beiden Seiten um den Rand
		var o := Vector2.from_angle(zum + s * (0.25 + nr * 0.5)) * 19.5
		welt.effekte.zeigen("staub", Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 0.6, o.y))

func _formen(h: Vector3, w: Vector3, flattern: float) -> void:
	var ruht := absf(h.x) + absf(h.y) + absf(w.x) + absf(w.y) + flattern < 0.002
	if ruht: # solange nichts zieht, genügt der einfache Filz
		_netz.set_surface_override_material(0, Look.material("fussel"))
		return
	if _netz.get_surface_override_material(0) != _stoff:
		var vorbild := Look.material("fussel") as ShaderMaterial
		for p in vorbild.shader.get_shader_uniform_list():
			var wert: Variant = vorbild.get_shader_parameter(p["name"])
			if wert != null:
				_stoff.set_shader_parameter(p["name"], wert)
		_netz.set_surface_override_material(0, _stoff)
	_stoff.set_shader_parameter("heben", Vector4(h.x, h.z, h.y, w.z))
	_stoff.set_shader_parameter("form", Vector3(clampf(1.0 + w.x, 0.5, 1.9), w.y, flattern))
	_stoff.set_shader_parameter("schlag", _uhr * 13.0)

func _fliegen(dt: float) -> void:
	if _flug == 0.0: # der Korken
		_wabbel.stoss(Vector3(7.5, 5.0, 1.5))
	_flug += dt
	if _haar.zustand != Haarfeld.Z.WEG:
		welt.haarfeld.ausblenden(_haar)
	_licht.light_energy = 0.0
	var t := maxf(0.0, _flug - HEBT_AB)
	var h := 62.0 * t - 9.0 * t * t
	# erst dehnt er sich mit klebendem Rand, dann schnellt er hoch, hängt durch, schwingt nach und rollt sich ein
	_hub.ziel = Vector3(0.0, 9.0 * (1.0 - smoothstep(0.0, HEBT_AB, _flug)), -2.0)
	_hub.schritt(dt)
	_wabbel.ziel = Vector3(0.0, 0.55 * smoothstep(0.0, 0.3, t) + 0.9 * smoothstep(0.7, 2.2, t), 0.0)
	var w := _wabbel.schritt(dt)
	_formen(_hub.x, w, 0.55 * smoothstep(0.0, 0.25, t) * exp(-t * 0.9))
	_modell.position = Vector3(-6.0 * t, 3.0 * smoothstep(0.0, HEBT_AB, _flug) + h, -26.0 * t)
	var dreht := smoothstep(0.0, 0.8, t)
	_modell.rotation += Vector3(-1.1, 0.5, 0.8) * dt * (0.25 + 0.95 * dreht)
	# zieht sich zusammen wie ein echter Haarball
	_modell.scale = Vector3.ONE * lerpf(1.0, 0.45, smoothstep(0.35, 1.8, t))
	if _flug > 6.0:
		_flug = -1.0
		visible = false
