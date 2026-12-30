class_name Tortenwurf
extends Node3D
## Brunos Dank: Alle paar Minuten wirft Bruno vom Nachbarbett ein Stück Hochzeitstorte herüber. Es klatscht mitten in die Schicht,
## und der neue Riese träumt davon: ein Kitzelrausch ohne Kitzeln. Der Gastgeber entscheidet, wann und wohin.

const FLUG_S := 2.6
const VON := Vector3(-46.0, 58.0, 70.0) # über den Bauchrand, von dort, wo Bruno liegt
const BOGEN := 14.0
const SINKT_S := 1.6
const NAH := 8.0                      # so weit vor dem Gastgeber, damit es jemand sieht
const WEIT_WEG := 9.0                 # aber nie weiter von der Nabelmitte als das

var welt: Welt
var _uhr := 0.0
var _stueck: Node3D
var _ziel := Vector3.ZERO
var _t := -1.0
var _liegt := false
var _druck := Feder.new(90.0, 5.0)    # wie weit das Stück gerade gestaucht ist

func aufbauen() -> void:
	name = "Tortenwurf"
	_uhr = zahlen()["alle_s"] - zahlen()["erste_s"]

static func zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["brunos_dank"]

func fliegt() -> bool:
	return _t >= 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if Spiel.bin_gastgeber() and not fliegt() and Riese.bei_rocko() and Spiel.frei("brunos_dank"):
		_uhr += dt
		if _uhr >= float(zahlen()["alle_s"]) and not welt.kitzel.lacht() and not welt.kitzel.verhindert():
			_uhr = 0.0
			_werfen.rpc(_platz())
	if fliegt():
		_schritt(dt)

func _platz() -> Vector3:
	var ich := welt.ich
	var o := Vector2(ich.ort.x, ich.ort.z) + Vector2(-sin(ich.gier), -cos(ich.gier)) * NAH
	if welt.schichtwelt:
		o = o.limit_length(WEIT_WEG)
	return Vector3(o.x, 0.0, o.y)

@rpc("authority", "call_local", "reliable")
func _werfen(ziel: Vector3) -> void:
	_weg()
	_ziel = Vector3(ziel.x, welt.gelaende.hoehe(ziel.x, ziel.z), ziel.z)
	_t = 0.0
	_liegt = false
	_stueck = Modelle.laden("hochzeitstorte_stueck") if RockoPlatzhalter.gibt_es("hochzeitstorte_stueck") else RockoPlatzhalter.tortenstueck()
	add_child(_stueck)
	_stueck.position = VON
	Klang.spiele("kugel_wurf", welt.ich.ort + Vector3.UP * 12.0, 0.7, 1.0)
	welt.hinweis.emit("Euer Bruno wirft euch etwas herüber!")

func _schritt(dt: float) -> void:
	_t += dt
	if not _liegt:
		var u := minf(1.0, _t / FLUG_S)
		_stueck.position = VON.lerp(_ziel, u) + Vector3.UP * BOGEN * 4.0 * u * (1.0 - u)
		# dreht sich im Flug und kommt richtig herum an
		_stueck.rotation = Vector3(TAU * 2.0 * (1.0 - u), TAU * 0.6 * u, 0.0)
		if u >= 1.0:
			_aufschlag()
		return
	var d := _druck.schritt(dt).y
	var hoch := clampf(1.0 + d, 0.45, 1.4)
	var breit := 1.0 / sqrt(hoch)
	var bis := FLUG_S + float(zahlen()["lacht_s"])
	var klein := 1.0 - smoothstep(bis, bis + SINKT_S, _t)
	_stueck.scale = Vector3(breit, hoch, breit) * maxf(klein, 0.01)
	_stueck.position.y = welt.gelaende.hoehe(_ziel.x, _ziel.z)
	if _t > bis + SINKT_S:
		welt.effekte.zeigen("kruemel", _stueck.position + Vector3.UP * 0.3)
		_weg()

func _aufschlag() -> void:
	_liegt = true
	_stueck.rotation = Vector3(0.0, TAU * 0.6, 0.0)
	_druck.v.y = -11.0
	var o := _ziel + Vector3.UP * 0.5
	Klang.spiele("platsch", o, 0.8, 1.0)
	Klang.spiele("rums", o, 1.1, 0.8)
	welt.effekte.zeigen("schaumwolke", o)
	welt.effekte.zeigen("kruemel", o)
	welt.effekte.zeigen("konfetti", o)
	if welt.ich.ort.distance_to(_ziel) < 14.0:
		welt.ich.wackeln(0.7)
	if Spiel.bin_gastgeber():
		welt.kitzel.traeumen.rpc(float(zahlen()["lacht_s"]))

func _weg() -> void:
	_t = -1.0
	if _stueck:
		_stueck.queue_free()
		_stueck = null
