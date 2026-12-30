class_name Gelaende
extends RefCounted
## Höhe des Bauchs an jeder Stelle, in Ruhelage. Mitte des Nabels = Ursprung, Gesicht Richtung -Z.
## Die Höhen der Haut sind aus dem Blender-Netz gebacken. Im offenen Nabel liegt die Masse der Schicht darüber.

const KARTE := "res://assets/modelle/hoehenkarte.bin" # gebacken von werkzeuge/hoehenkarte.py
const NABEL_RADIUS := 20.0
const NABEL_TIEFE := 28.0
const INNEN := 20.0          # Spielfläche: Hautring von INNEN bis AUSSEN
const AUSSEN := 45.0
const WAND := 16.9            # so weit springen die Hautfalten im Schacht vor
const WAND_STADT := 18.7      # in der Milbenstadt reicht der oberste Ring bis unter die Falten
const DECKE := -32.0          # Schicht 19: hier hört der Schacht auf, darunter ist Himmel
const HIMMEL_WEIT := 58.0     # so weit darf man dort hinaus
const INSEL_AB := -78.0       # tiefer fliegt nichts Loses mehr an der Insel vorbei
const ABGRUND := -400.0
const ALL_MITTE := Vector3(0, -200, 0) # Schicht 20: Hier schwebt der Rasen mit dem Trichter, ringsum ein Kugelraum
const ALL_R := 60.0
const ALL_AB := -120.0        # darunter gilt der Kugelraum, darüber noch der Schacht
const PFUETZE := -20.0        # im Schacht liegt eine Pfütze voller Sterne: Wer hineinfällt, ist im All
const LIPPE := -9.0           # darüber ist noch die Haut des Nabelrands
const HALBWINKEL := deg_to_rad(50.0) # links und rechts der +Z-Achse
const MUEHLE := Vector2(0.0, 27.0)
const LAGER := Vector2(4.0, 30.0)   # Mitte der haarfreien Lichtung, 7 m Radius
const START := Vector2(-4.0, 36.0)

var masse: Masse              # Füllung der Schicht, sobald der Nabel offen ist
var tief := false             # ab Schicht 3: statt der Hautschüssel ein Schacht mit senkrechten Wänden
var himmel := false          # Schicht 19: unter dem Schacht liegt eine Wolkeninsel im Freien
var sterne := false          # Schicht 20: unter dem Schacht liegt das All
var stadt := false            # ab Schicht 7 wird der Schacht unten weiter
var nabel_offen := false     # vor dem Durchbruch schließt der Haarpfropf den Nabel
var atem_hub := 0.3
var atem_phase := 0.0
var knurr_hub := 0.0
var knurr_phase := 0.0
var luft := 0.0                # so hoch hebt sich der ganze Bauch, wenn Bruno zum Niesen Luft holt

var _haut: PackedFloat32Array
var _n := 0
var _halb := 0.0

func _init() -> void:
	var b := FileAccess.get_file_as_bytes(KARTE)
	_n = b.decode_s32(0)
	_halb = b.decode_float(4)
	var l := _n * _n * 4
	_haut = b.slice(8, 8 + l).to_float32_array()

## Oberkante, auf der man steht: Haut oder, im offenen Nabel, die Masse der Schicht.
func hoehe(x: float, z: float) -> float:
	if sterne and nabel_offen and masse and x * x + z * z < NABEL_RADIUS * NABEL_RADIUS:
		return masse.hoehe(x, z) if Masse.liegt_drin(x, z) else ABGRUND
	if himmel and nabel_offen and masse and x * x + z * z < NABEL_RADIUS * NABEL_RADIUS and not Masse.liegt_drin(x, z):
		var r := sqrt(x * x + z * z)
		return masse.hoehe(x / r * (Masse.rand - 0.3), z / r * (Masse.rand - 0.3)) if r < Masse.rand + 1.2 else ABGRUND
	if nabel_offen and masse and Masse.liegt_drin(x, z):
		return masse.hoehe(x, z) if tief else maxf(haut(x, z), masse.hoehe(x, z))
	return haut(x, z)

func haut(x: float, z: float) -> float:
	var u := (x + _halb) / (2.0 * _halb) * (_n - 1)
	var v := (z + _halb) / (2.0 * _halb) * (_n - 1)
	var i := clampi(int(u), 0, _n - 2)
	var j := clampi(int(v), 0, _n - 2)
	var fu := clampf(u - i, 0.0, 1.0)
	var fv := clampf(v - j, 0.0, 1.0)
	var k := j * _n + i
	var karte := _haut
	return lerpf(lerpf(karte[k], karte[k + 1], fu), lerpf(karte[k + _n], karte[k + _n + 1], fu), fv)

func normale(x: float, z: float) -> Vector3:
	var e := 0.35
	return Vector3(hoehe(x - e, z) - hoehe(x + e, z), 2.0 * e, hoehe(x, z - e) - hoehe(x, z + e)).normalized()

## Worauf lose Teile liegen. Über der Lippe ist auch im Schacht noch die Haut des Nabelrands: Dort gleiten sie hinunter.
func ablage(p: Vector3) -> float:
	if sterne and p.y < ALL_AB:
		return masse.hoehe(p.x, p.z) if masse and Masse.liegt_drin(p.x, p.z) and p.y > ALL_MITTE.y - 1.0 else ABGRUND
	if himmel and p.y < DECKE and p.x * p.x + p.z * p.z >= NABEL_RADIUS * NABEL_RADIUS:
		return ABGRUND
	return maxf(hoehe(p.x, p.z), haut(p.x, p.z)) if auf_der_lippe(p) else hoehe(p.x, p.z)

func ablage_normale(p: Vector3) -> Vector3:
	if not auf_der_lippe(p):
		return normale(p.x, p.z)
	const E := 0.35
	return Vector3(haut(p.x - E, p.z) - haut(p.x + E, p.z), 2.0 * E, haut(p.x, p.z - E) - haut(p.x, p.z + E)).normalized()

func auf_der_lippe(p: Vector3) -> bool:
	return tief and p.y > LIPPE - 1.0 and p.x * p.x + p.z * p.z > WAND * WAND

## Atmen und Magenknurren. Muss genau zu boden_welle.gdshaderinc passen.
func versatz(x: float, z: float) -> float:
	var atem := atem_hub * sin(atem_phase - sqrt(x * x + z * z) * 0.035) + luft
	if knurr_hub == 0.0:
		return atem
	return atem + knurr_hub * sin(Vector2(x, z + 70.0).length() * 0.45 - knurr_phase)

func shaderwert() -> Vector4:
	return Vector4(atem_hub, atem_phase, knurr_hub, knurr_phase)

static func winkel(x: float, z: float) -> float:
	return atan2(x, z) # 0 = +Z

func wand(y: float) -> float:
	return lerpf(WAND_STADT, WAND, smoothstep(-79.0, -76.0, y)) if stadt else WAND

## Im Schacht unter der Hautlippe hält einen die Wand auf.
func wand_weg(p: Vector3, abstand := 0.0) -> Vector3:
	if not tief or p.y > LIPPE:
		return p
	if im_all(p):
		return im_kugelraum(p, abstand)
	var r := Vector2(p.x, p.z).length()
	var innen := (HIMMEL_WEIT if himmel and p.y < DECKE - 1.0 and p.y > INSEL_AB else wand(p.y)) - abstand
	return p if r <= innen else Vector3(p.x / r * innen, p.y, p.z / r * innen)

## Hält einen Punkt auf der Spielfläche. rand = Abstand zur Grenze.
func begrenzen(p: Vector3, rand := 0.0) -> Vector3:
	if himmel and p.y < LIPPE:
		return _im_himmel(p, rand)
	if im_all(p):
		return im_kugelraum(p, rand)
	p = wand_weg(p, rand)
	var r := Vector2(p.x, p.z).length()
	var w := winkel(p.x, p.z)
	if nabel_offen and r < INNEN + 4.0:
		return p # im offenen Nabel darf man überall hin
	var rr := clampf(r, (0.0 if nabel_offen else INNEN + 2.0 + rand), AUSSEN - rand)
	var grenze := HALBWINKEL - rand / maxf(rr, 1.0)
	var ww := clampf(w, -grenze, grenze)
	if nabel_offen and r < INNEN + 8.0: # weicher Übergang am Rand
		ww = lerpf(w, ww, (r - INNEN - 4.0) / 4.0)
	if rr == r and ww == w:
		return p
	return Vector3(sin(ww) * rr, p.y, cos(ww) * rr)

## Schicht 19: Im Schacht gilt die Wand, darunter der weite Kreis. Unter die Wolkendecke stößt man weich an, statt zu springen.
func _im_himmel(p: Vector3, rand: float) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	if p.y > DECKE - 2.0:
		if r <= WAND - rand:
			return p
		if r > WAND + 0.5:
			return Vector3(p.x, DECKE - 2.0, p.z)
		return Vector3(p.x / r * (WAND - rand), p.y, p.z / r * (WAND - rand))
	return p if r <= HIMMEL_WEIT - rand else Vector3(p.x / r * (HIMMEL_WEIT - rand), p.y, p.z / r * (HIMMEL_WEIT - rand))

## Gilt hier schon der Kugelraum von Schicht 20?
func im_all(p: Vector3) -> bool:
	return sterne and p.y < ALL_AB

func im_kugelraum(p: Vector3, rand := 0.0) -> Vector3:
	return ALL_MITTE + (p - ALL_MITTE).limit_length(ALL_R - rand)

func auf_spielflaeche(x: float, z: float, rand := 0.0) -> bool:
	var r := sqrt(x * x + z * z)
	return r >= INNEN + rand and r <= AUSSEN - rand and absf(winkel(x, z)) <= HALBWINKEL - rand / r

static func bei(x: float, z: float) -> Vector2:
	return Vector2(x, z)
