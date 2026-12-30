class_name Gelaende
extends RefCounted
## Höhe des Bauchs an jeder Stelle, in Ruhelage. Mitte des Nabels = Ursprung, Gesicht Richtung -Z.
## Liegt eine Höhenkarte aus dem Blender-Modell vor, gilt sie. Sonst die Formel mit denselben Maßen.

const KARTE := "res://assets/modelle/hoehenkarte.res"
const NABEL_RADIUS := 20.0
const NABEL_TIEFE := 28.0
const INNEN := 20.0          # Spielfläche: Hautring von INNEN bis AUSSEN
const AUSSEN := 45.0
const HALBWINKEL := deg_to_rad(50.0) # links und rechts der +Z-Achse
const MUEHLE := Vector2(0.0, 27.0)
const LAGER := Vector2(4.0, 30.0)   # Mitte der haarfreien Lichtung, 7 m Radius
const START := Vector2(2.5, 35.5)

var nabel_offen := false     # vor dem Durchbruch schließt der Haarpfropf den Nabel
var atem_hub := 0.3
var atem_phase := 0.0
var knurr_hub := 0.0
var knurr_phase := 0.0

var _karte: PackedFloat32Array = []
var _n := 0
var _halb := 0.0

func _init() -> void:
	if ResourceLoader.exists(KARTE):
		var r: Resource = load(KARTE)
		_karte = r.get_meta("hoehen")
		_n = int(r.get_meta("n"))
		_halb = float(r.get_meta("halb"))

func hoehe(x: float, z: float) -> float:
	if _n == 0:
		return formel(x, z)
	var u := (x + _halb) / (2.0 * _halb) * (_n - 1)
	var v := (z + _halb) / (2.0 * _halb) * (_n - 1)
	var i := clampi(int(u), 0, _n - 2)
	var j := clampi(int(v), 0, _n - 2)
	var fu := clampf(u - i, 0.0, 1.0)
	var fv := clampf(v - j, 0.0, 1.0)
	var k := j * _n + i
	return lerpf(lerpf(_karte[k], _karte[k + 1], fu), lerpf(_karte[k + _n], _karte[k + _n + 1], fu), fv)

static func formel(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var bauch := -r * r * 0.0016
	var rand := 0.9 * exp(-pow((r - 23.0) / 5.0, 2.0)) # weicher Wulst um die Öffnung
	var loch := -NABEL_TIEFE * (1.0 - smoothstep(3.0, NABEL_RADIUS + 1.5, r))
	var dellen := 0.18 * sin(x * 0.31 + 1.7) * sin(z * 0.27) + 0.07 * sin(x * 0.9 + z * 0.7)
	return bauch + rand + loch + dellen

func normale(x: float, z: float) -> Vector3:
	var e := 0.35
	return Vector3(hoehe(x - e, z) - hoehe(x + e, z), 2.0 * e, hoehe(x, z - e) - hoehe(x, z + e)).normalized()

## Atmen und Magenknurren. Muss genau zu boden_welle.gdshaderinc passen.
func versatz(x: float, z: float) -> float:
	var atem := atem_hub * sin(atem_phase - sqrt(x * x + z * z) * 0.035)
	if knurr_hub == 0.0:
		return atem
	return atem + knurr_hub * sin(Vector2(x, z + 70.0).length() * 0.45 - knurr_phase)

func shaderwert() -> Vector4:
	return Vector4(atem_hub, atem_phase, knurr_hub, knurr_phase)

static func winkel(x: float, z: float) -> float:
	return atan2(x, z) # 0 = +Z

## Hält einen Punkt auf der Spielfläche. rand = Abstand zur Grenze.
func begrenzen(p: Vector3, rand := 0.0) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var w := winkel(p.x, p.z)
	if nabel_offen and r < INNEN + 4.0:
		return p # im offenen Nabel darf man überall hin
	var rr := clampf(r, (0.0 if nabel_offen else INNEN + rand), AUSSEN - rand)
	var grenze := HALBWINKEL - rand / maxf(rr, 1.0)
	var ww := clampf(w, -grenze, grenze)
	if nabel_offen and r < INNEN + 8.0: # weicher Übergang am Rand
		ww = lerpf(w, ww, (r - INNEN - 4.0) / 4.0)
	if rr == r and ww == w:
		return p
	return Vector3(sin(ww) * rr, p.y, cos(ww) * rr)

func auf_spielflaeche(x: float, z: float, rand := 0.0) -> bool:
	var r := sqrt(x * x + z * z)
	return r >= INNEN + rand and r <= AUSSEN - rand and absf(winkel(x, z)) <= HALBWINKEL - rand / r

static func bei(x: float, z: float) -> Vector2:
	return Vector2(x, z)
