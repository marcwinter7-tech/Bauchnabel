class_name Rasierhobel
extends RefCounted
## Rasierhobel: linke Taste halten und laufen. Er zieht oben auf dem Bauch eine spiegelglatte Bahn durch den Schaum.
## Ohne Schaum geht es auch, aber nur halb so schnell, und Bruno zuckt.

const ANSETZEN_S := 0.2
const SCHRITT_M := 0.3                # so weit wandert die Klinge, bevor ein Stück Bahn gemeldet wird
const DREH_S := 1.9                   # höchstens so schnell dreht man sich mit angesetzter Klinge, Bogenmaß je Sekunde

var sp: Spieler
var an := false                       # Klinge liegt auf der Haut
var schaum := 0.0                     # 0 bis 1: wie viel Schaum die Klinge gerade schiebt
var trocken := 0.0                    # 0 bis 1: wie sehr sie kratzt
var _uhr := 0.0
var _l := Vector2.INF
var _r := Vector2.INF
var _zuckt := 0.0
var _gezuckt := 0

func _init(s: Spieler) -> void:
	sp = s

## So weit vor den Füßen liegt die Klinge im Bild. Die Hände haben ihren eigenen Blickwinkel, darum hängt es am Sichtfeld.
static func abstand() -> float:
	return clampf(3.92 / Ansicht.weitung(float(Einstellungen.hole("sichtfeld"))), 2.0, 3.9)

func tempo() -> float:
	var z := Glattrasur.zahlen(Spiel.bal)
	return float(z["hobel_tempo_m_s"]) * lerpf(1.0, float(z["trocken_tempo_mal"]), trocken)

## Schiebt gerade wirklich, 0 bis 1
func schub() -> float:
	return clampf(Vector2(sp.tempo.x, sp.tempo.z).length() / 5.0, 0.0, 1.0) if an else 0.0

func schritt(dt: float) -> void:
	var soll := sp.werkzeug == "hobel" and sp.steuerung.saugen and sp.welt.glatthaut.geht() and not sp.im_nabel() and not sp.sitzt and sp.am_boden
	_uhr = _uhr + dt if soll else 0.0
	an = soll
	if not soll or _uhr < ANSETZEN_S:
		_l = Vector2.INF
		schaum = move_toward(schaum, 0.0, dt * 4.0)
		trocken = move_toward(trocken, 0.0, dt * 4.0)
		return
	var vorn := Vector2(-sin(sp.gier), -cos(sp.gier))
	var rechts := Vector2(-vorn.y, vorn.x)
	var m := Vector2(sp.ort.x, sp.ort.z) + vorn * abstand()
	var halb := float(Glattrasur.zahlen(Spiel.bal)["hobel_breite_m"]) * 0.5
	var l := m - rechts * halb
	var r := m + rechts * halb
	var haut := sp.welt.glatthaut
	var weg := Vector2(sp.tempo.x, sp.tempo.z).limit_length(1.0) * 0.4
	var vor := haut.vor_der_klinge(l + weg, r + weg)
	var laeuft := schub() > 0.1
	schaum = move_toward(schaum, vor.x if laeuft else 0.0, dt * 5.0)
	trocken = move_toward(trocken, clampf(vor.y * 2.0, 0.0, 1.0) if vor.y > vor.x else 0.0, dt * 5.0)
	_zucken(dt, laeuft)
	if _l == Vector2.INF:
		_l = l
		_r = r
	elif maxf(_l.distance_to(l), _r.distance_to(r)) >= SCHRITT_M:
		haut.hobeln(_l, _r, l, r)
		_l = l
		_r = r

## Trocken kratzt es: Bruno zuckt, und beim ersten Mal steht da, warum.
func _zucken(dt: float, laeuft: bool) -> void:
	if not laeuft or trocken < 0.6:
		return
	_zuckt -= dt
	if _zuckt > 0.0:
		return
	_zuckt = randf_range(1.6, 2.6)
	_gezuckt += 1
	sp.wackeln(0.45)
	sp.kopfstoss(Vector3(0, 0.7, 0))
	if _gezuckt in [1, 6]:
		sp.welt.hinweis.emit("Trocken kratzt es! Erst mit der Schaumkanone einschäumen, dann geht es doppelt so schnell.")
