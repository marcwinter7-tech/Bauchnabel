class_name Angel
extends RefCounted
## Fusselangel: auswerfen, auf den Biss warten, anschlagen. Große Fänge wehren sich: ziehen, solange die Schnur grün ist.

signal gefangen(id: String, klein: bool)

enum Z { BEREIT, WIRFT, WARTET, BEISST, DRILL, HOLT }

const WEIT := 15.0
const WURF_S := 0.7
const LOS_S := 0.35
const HOL_S := 0.6
const GROSS := 0.55                   # Anteil der Fänge, die sich wehren

var sp: Spieler
var zustand := Z.BEREIT
var spannung := 0.0                   # 0 bis 1, bei 1 reißt die Schnur
var geholt := 0.0                     # 0 bis 1
var rot := false                      # der Fang reißt gerade weg
var _uhr := 0.0
var _biss_in := 0.0
var _pause := 0.0
var _ruck := 0.0
var _drill_s := 5.0
var _von := Vector3.ZERO
var _ziel := Vector3.ZERO
var _ort := Vector3.ZERO
var _klick := false
var _war := false
var _schnur: Schlauch
var _boje: Node3D
var _fang: Node3D
var _id := ""

func _init(s: Spieler) -> void:
	sp = s

func _zahlen() -> Dictionary:
	return Schlamm.zahlen(Spiel.bal)["angel"]

func schritt(dt: float) -> void:
	_pause = maxf(0.0, _pause - dt)
	_klick = sp.steuerung.saugen and not _war
	_war = sp.steuerung.saugen
	if sp.werkzeug != "angel" or sp.welt.schichtwelt == null:
		if zustand != Z.BEREIT:
			_ende()
		return
	_uhr += dt
	match zustand:
		Z.BEREIT:
			if _klick:
				_auswerfen()
		Z.WIRFT:
			_wurf(dt)
		Z.WARTET:
			_schwimmen(dt)
			if _klick and _uhr > 0.6: # einholen, ohne dass etwas dran ist
				_holen("")
			elif _uhr > _biss_in:
				_wechsel(Z.BEISST)
				Klang.spiele_flach("angel_biss")
				sp.welt.effekte.zeigen(_spritzer(), _ort)
				sp.ansicht._spiele("biss")
				sp.wackeln(0.2)
		Z.BEISST:
			_schwimmen(dt)
			_ort.y -= 0.35 * minf(1.0, _uhr * 6.0)
			if _klick:
				_anschlagen()
			elif _uhr > float(_zahlen()["anschlag_s"]):
				sp.welt.hinweis.emit("Weg war er. Der nächste kommt bestimmt.")
				_wechsel(Z.WARTET)
				_biss_in = _wartezeit()
		Z.DRILL:
			_drill(dt)
		Z.HOLT:
			var t := minf(1.0, _uhr / HOL_S)
			var hand := _spitze()
			_ort = _von.lerp(hand, t * t) + Vector3.UP * sin(t * PI) * 2.6
			if _fang:
				_fang.position = _ort + Vector3.UP * sp.welt.gelaende.versatz(_ort.x, _ort.z)
				_fang.rotate_y(dt * 9.0)
			if t >= 1.0:
				if _id != "":
					gefangen.emit(_id, geholt < 1.0)
				_ende()
	_zeichnen(dt)

func _wechsel(z: Z) -> void:
	zustand = z
	_uhr = 0.0

func _spritzer() -> String:
	return "schlammspritzer" if sp.welt.schichtwelt.see else "kruemel" if sp.welt.schichtwelt.thema.stein else "flusen"

## Nie öfter als einmal je Minute ein Fund, sonst angelt jemand nur noch
func _wartezeit() -> float:
	var b: Array = _zahlen()["biss_nach_s"]
	return maxf(randf_range(b[0], b[1]), _pause)

func _spitze() -> Vector3:
	return sp.ansicht.muendung_welt() - Vector3.UP * sp.welt.gelaende.versatz(sp.ort.x, sp.ort.z)

func _auswerfen() -> void:
	var p := sp.auge()
	for k in 60:
		p += sp.blick() * 0.25
		if p.y <= sp.welt.gelaende.hoehe(p.x, p.z):
			break
	if not Masse.liegt_drin(p.x, p.z) or not sp.im_nabel():
		sp.welt.hinweis.emit("Hier beißt nichts. In die Masse im Nabel auswerfen.")
		Klang.spiele_flach("ui_nein")
		return
	_ziel = Vector3(p.x, sp.welt.gelaende.hoehe(p.x, p.z), p.z)
	_wechsel(Z.WIRFT)
	sp.ansicht._spiele("auswerfen")
	Klang.spiele_flach("angel_wurf")
	if _schnur == null:
		_schnur = Schlauch.new(0.026, Color("f6e8cf"))
		_schnur.material_override.set_shader_parameter("leuchtet", 0.55)
		sp.welt.add_child(_schnur)
		_boje = _schwimmer()
		sp.welt.add_child(_boje)
	_schnur.visible = false
	_boje.visible = false

## Kork mit rotem Hut, wie an der Rute
func _schwimmer() -> Node3D:
	var n := Node3D.new()
	n.scale = Vector3.ONE * 1.7
	var kork := SphereMesh.new()
	kork.radius = 0.16
	kork.height = 0.4
	Formen.teil(n, kork, Look.stoff("Kork"), Vector3.ZERO)
	var hut := SphereMesh.new()
	hut.radius = 0.165
	hut.height = 0.2
	hut.is_hemisphere = true
	Formen.teil(n, hut, Look.stoff("Koralle"), Vector3(0, 0.06, 0))
	return n

func _wurf(_dt: float) -> void:
	if _uhr < LOS_S:
		return
	if not _boje.visible:
		_boje.visible = true
		_schnur.visible = true
		_von = _spitze()
		_schnur.legen(_von, _von)
	var t := minf(1.0, (_uhr - LOS_S) / 0.55)
	_ort = _von.lerp(_ziel, t) + Vector3.UP * sin(t * PI) * 1.8
	if t >= 1.0:
		_wechsel(Z.WARTET)
		_biss_in = _wartezeit()
		sp.ansicht._spiele("warten")
		sp.welt.effekte.zeigen(_spritzer(), _ort)
		Klang.spiele("schlamm_blase", _ort)

func _schwimmen(_dt: float) -> void:
	var g := sp.welt.gelaende
	_ort = Vector3(_ziel.x, g.hoehe(_ziel.x, _ziel.z) + 0.06 * sin(_uhr * 2.4), _ziel.z)

func _anschlagen() -> void:
	var nr := sp.welt.schichtwelt.thema.nr
	var arten: Array = Fundstuecke.ARTEN[nr if Fundstuecke.ARTEN.has(nr) else 2]
	_id = arten[randi() % arten.size()][0]
	sp.ansicht.rueckstoss(Vector3(0, 0.4, 1.6), Vector3(1.6, 0, 0))
	if randf() > GROSS:
		geholt = 1.0
		_holen(_id)
		return
	var d: Array = _zahlen()["drill_s"]
	_drill_s = randf_range(d[0], d[1])
	_wechsel(Z.DRILL)
	spannung = 0.3
	geholt = 0.0
	_ruck = 1.2
	rot = false
	sp.ansicht._spiele("drill")
	sp.welt.hinweis.emit("Ein großer! Ziehen, solange die Schnur grün ist. Bei Rot loslassen!")

func _drill(dt: float) -> void:
	_ruck -= dt
	if _ruck <= 0.0: # mal zieht er, mal ruht er
		rot = not rot
		_ruck = randf_range(0.6, 1.1) if rot else randf_range(1.1, 2.0)
		if rot:
			sp.welt.effekte.zeigen(_spritzer(), _ort)
			sp.wackeln(0.25)
	var zieht := sp.steuerung.saugen
	spannung = clampf(spannung + dt * ((0.95 if rot else 0.16) if zieht else (-0.7 if not rot else -0.45)), 0.0, 1.0)
	geholt = clampf(geholt + dt * ((1.0 / _drill_s) * 1.5 if zieht and not rot else (-0.05 if not zieht else 0.02)), 0.0, 1.0)
	Klang.schleife("angel_schnur", 0.25 + spannung, 0.7 + spannung * 1.3)
	# Er zieht Kreise und kommt dabei näher
	var hin := Vector3(sp.ort.x - _ziel.x, 0, sp.ort.z - _ziel.z)
	var quer := hin.normalized().cross(Vector3.UP)
	var p := _ziel + hin * geholt * 0.7 + quer * sin(_uhr * (3.0 if rot else 1.6)) * (1.5 if rot else 0.7) * (1.0 - geholt)
	_ort = Vector3(p.x, sp.welt.gelaende.hoehe(p.x, p.z) - 0.1, p.z)
	if randf() < dt * 5.0:
		sp.welt.effekte.zeigen(_spritzer(), _ort)
	if spannung >= 1.0:
		Klang.spiele_flach("angel_reisst")
		sp.welt.hinweis.emit("Die Schnur ist gerissen. Etwas Kleineres hängt noch dran.")
		sp.ansicht.rueckstoss(Vector3(0, 0.3, -1.8), Vector3(-1.8, 0, 0))
		_holen(_id)
	elif geholt >= 1.0:
		_holen(_id)

func _holen(id: String) -> void:
	_id = id
	_von = _ort
	_wechsel(Z.HOLT)
	Klang.schleife("angel_schnur", 0.0)
	sp.ansicht._spiele("einholen")
	sp.welt.effekte.zeigen(_spritzer(), _ort)
	if id != "":
		_pause = float(_zahlen()["fund_pause_s"])
		Klang.spiele_flach("angel_fang")
		_fang = Fundstuecke.modell(id)
		sp.welt.add_child(_fang)
		_boje.visible = false

func _ende() -> void:
	zustand = Z.BEREIT
	_uhr = 0.0
	Klang.schleife("angel_schnur", 0.0)
	if _schnur:
		_schnur.visible = false
		_boje.visible = false
	if _fang:
		_fang.queue_free()
		_fang = null

func _zeichnen(dt: float) -> void:
	if _schnur == null or not _schnur.visible:
		return
	var v := Vector3.UP * sp.welt.gelaende.versatz(_ort.x, _ort.z)
	_boje.position = _ort + v
	_schnur.straff = 1.0 if zustand in [Z.DRILL, Z.HOLT] else 1.12
	_schnur.faerben(Color("ff4a2c") if rot and zustand == Z.DRILL else (Color("6be07c") if zustand == Z.DRILL else Color("f6e8cf")))
	_schnur.schritt(sp.ansicht.muendung_welt(), _ort + v + Vector3.UP * 0.15, sp.welt.gelaende, 0.0, dt)

func aufforderung() -> String:
	match zustand:
		Z.BEREIT: return "Linke Maustaste: auswerfen"
		Z.WARTET: return "Warten, bis der Schwimmer abtaucht …"
		Z.BEISST: return "Jetzt! Linke Maustaste!"
		Z.DRILL: return "Loslassen!" if rot else "Ziehen!  %d %%" % int(geholt * 100.0)
	return ""
