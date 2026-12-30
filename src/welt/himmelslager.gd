class_name Himmelslager
extends Node3D
## Was aus der Wolkenwolle oben im Lager steht: Regenmühle mit eigener Wolke, Barometer, das schwarze Schaf über der Blume und
## der Wolkenanleger, von dem ein Wolkenboot gemütlich in die tiefste Schicht hinunterfährt. Dazu die Wünsche an den Figuren.

const RAD := Vector2(3.6, 26.7)
const BAROMETER := Vector2(-3.4, 28.6)
const NAH := 2.4
const ZEIGER := {"gewitter": 1.05, "watteschnee": 0.0, "goldregen": -1.05}
const NAMEN := {"gewitter": "Gewitter", "watteschnee": "Schnee aus Watte", "goldregen": "Goldregen"}
const FAHRT_S := 11.0

var welt: Welt
var _rad: Node3D
var _schauer: MeshInstance3D
var _regenstoff: ShaderMaterial
var _baro: Node3D
var _baro_ort := Vector3.INF
var _zeiger: Node3D
var _zeigt := 0.0
var _schaf: Node3D
var _uhr := 0.0
var _pruefen := 0.0
var _regnet := false
var _boot: Node3D
var _fahrt := -1.0
var _von := Vector3.ZERO
var _wuensche: Dictionary = {}        # Spieler -> Wunschbild
var boote: Node3D                     # der Anleger, gestellt von lagerausbau.gd

func aufbauen() -> void:
	name = "Himmelslager"

func _boden(p: Vector2) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y)

func _process(dt: float) -> void:
	_uhr += dt
	_pruefen -= dt
	if _pruefen <= 0.0:
		_pruefen = 0.5
		_hinstellen()
	if _rad:
		_drehen(dt)
	if _baro:
		_baro.position = _baro_ort + Vector3.UP * welt.gelaende.versatz(_baro_ort.x, _baro_ort.z)
		var soll: float = ZEIGER.get(str(Spiel.stand.himmel.get("wetter", "watteschnee")), 0.0)
		_zeigt = lerpf(_zeigt, soll, 1.0 - exp(-dt * 6.0))
		_zeiger.rotation.z = _zeigt + 0.02 * sin(_uhr * 3.0)
	if _schaf:
		var b := _boden(Vector2(-1.3, 30.6))
		_schaf.position = b + Vector3(0.1, 2.9 + 0.12 * sin(_uhr * 0.8) + welt.gelaende.versatz(b.x, b.z), 0)
		(_schaf.find_child("Kopf", true, false) as Node3D).rotation.x = 0.5 + 0.03 * sin(_uhr)
	if _fahrt >= 0.0:
		_fahren(dt)
	for s: Spieler in welt.spieler.values():
		_wuensche_zeigen(s, dt)

func _hinstellen() -> void:
	if _rad == null and Spiel.frei("regenmuehle"):
		_rad = WolkenPlatzhalter.regenmuehle()
		add_child(_rad)
		_rad.rotation.y = 0.6
		welt.hindernis_dazu(Vector3(RAD.x, 0.9, RAD.y))
		_schauer = MeshInstance3D.new()
		_schauer.mesh = Wolkenwolle.regennetz(46, 1.6, 3)
		_regenstoff = WolkenPlatzhalter.flugstoff(Color(0.72, 0.86, 1.0, 0.5), true)
		_schauer.material_override = _regenstoff
		_schauer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_schauer.scale = Vector3(2.4, 3.6, 2.4)
		_rad.add_child(_schauer)
	if _baro == null and Spiel.frei("wetter"):
		_baro = Node3D.new()
		add_child(_baro)
		RockoPlatzhalter.teil(_baro, RockoPlatzhalter.rolle(0.09, 0.07, 1.7, 14), "Holz", Vector3(0, 0.75, -0.08))
		var b := WolkenPlatzhalter.barometer()
		b.position.y = 1.7
		_baro.add_child(b)
		_zeiger = b.find_child("Zeiger", true, false)
		_baro_ort = _boden(BAROMETER)
		_baro.rotation.y = atan2(Gelaende.START.x - BAROMETER.x, Gelaende.START.y - BAROMETER.y)
	if _schaf == null and str(Spiel.stand.himmel.get("schaf", "")) == "gross" and Spiel.stand.geschafft >= 19:
		_schaf = WolkenPlatzhalter.schaf(true)
		add_child(_schaf)
		_schaf.scale = Vector3.ONE * 0.6
		WolkenPlatzhalter.laune_setzen(_schaf, 0.55)

func _drehen(dt: float) -> void:
	var b := _boden(RAD)
	_rad.position = b + Vector3.UP * (welt.gelaende.versatz(b.x, b.z) - 0.1)
	var an := Wolken.regnet(Spiel.bal, Spiel.stand.spielzeit)
	if an != _regnet:
		_regnet = an
	var rad := _rad.find_child("Rad", true, false) as Node3D
	rad.rotation.z -= dt * (2.6 if an else 0.25)
	_schauer.visible = an
	if an:
		_regenstoff.set_shader_parameter("glut", 1.0)
	var nah := 1.0 - smoothstep(4.0, 26.0, welt.ich.ort.distance_to(b))
	Klang.schleife("regenrad", 0.6 * nah if an else 0.0)

## Für die Anzeige: "" = keine Regenmühle
static func regenzeile() -> String:
	if not Spiel.frei("regenmuehle"):
		return ""
	var rest := ceili(Wolken.regen_rest(Spiel.bal, Spiel.stand.spielzeit))
	return "Regen über der Mühle: alles zählt doppelt, noch %d s" % rest if Wolken.regnet(Spiel.bal, Spiel.stand.spielzeit) else "Nächster Regen in %d s" % rest

func _am_barometer() -> bool:
	return _baro != null and not welt.ich.sitzt and welt.ich.ort.distance_to(_baro_ort) < NAH

func _am_anleger() -> bool:
	return boote != null and _fahrt < 0.0 and not welt.ich.sitzt and welt.schichtwelt != null and welt.ich.ort.distance_to(boote.position) < 3.6

func aufforderung() -> String:
	if _fahrt >= 0.0:
		return "Leertaste: Aussteigen"
	if _am_barometer():
		return "E: Anderes Wetter träumen (jetzt: %s)" % NAMEN.get(str(Spiel.stand.himmel.get("wetter", "")), "noch keins gewählt")
	if _am_anleger():
		return "E: Mit dem Wolkenboot hinunterfahren"
	return ""

func benutzen() -> bool:
	if _am_barometer():
		var nr := Wolken.WETTER.find(str(Spiel.stand.himmel.get("wetter", "")))
		Spiel.himmel_wunsch("wetter", Wolken.WETTER[(nr + 1) % Wolken.WETTER.size()])
		Klang.spiele_flach("barometer_klick")
		return true
	if _am_anleger():
		_fahrt = 0.0
		_von = welt.ich.ort
		welt.ich.sitzt = true
		if _boot == null:
			_boot = WolkenPlatzhalter.woelkchen("BankNah0")
			_boot.scale = Vector3(2.6, 1.6, 2.6)
			add_child(_boot)
		_boot.visible = true
		return true
	return false

## Vom Anleger über den Nabelrand, dann in einer weiten Schraube hinunter bis kurz über den Boden
func _fahren(dt: float) -> void:
	_fahrt += dt
	var ich := welt.ich
	var t := clampf(_fahrt / FAHRT_S, 0.0, 1.0)
	var oben := Vector3(-6.0, 4.0, 10.0)
	var p: Vector3
	if t < 0.3:
		var q := smoothstep(0.0, 1.0, t / 0.3)
		p = _von.lerp(oben, q) + Vector3.UP * 3.0 * sin(q * PI)
	else:
		var q := (t - 0.3) / 0.7
		var a := atan2(oben.x, oben.z) + q * TAU * 1.2
		var r := lerpf(Vector2(oben.x, oben.z).length(), 7.0, q)
		p = Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = lerpf(oben.y, welt.gelaende.hoehe(p.x, p.z) + 1.5, smoothstep(0.0, 1.0, q))
	ich.ort = p
	ich.tempo = Vector3.ZERO
	ich.tritt._alt = INF
	_boot.position = p - Vector3.UP * 0.55
	_boot.rotation.y += dt * 0.2
	Klang.schleife("wind_flug", 0.4)
	if t >= 1.0 or _fahrt > 0.5 and ich.steuerung.springen:
		_fahrt = -1.0
		ich.sitzt = false
		_boot.visible = false

# ---------- Wünsche der Sternschnuppen ----------

func _wuensche_zeigen(s: Spieler, dt: float) -> void:
	var l := Sternschnuppen.wuensche(Spiel.profil_von(s.id))
	var w: Wunschbild = _wuensche.get(s.id)
	if w == null:
		if l.is_empty():
			return
		w = Wunschbild.new()
		w.sp = s
		add_child(w)
		_wuensche[s.id] = w
	w.zeigen(l, dt)

func vergessen(id: int) -> void:
	if _wuensche.has(id):
		(_wuensche[id] as Node).queue_free()
		_wuensche.erase(id)

func _exit_tree() -> void:
	Klang.schleife("regenrad", 0.0)
