class_name Handliste
extends RefCounted
## Die Aufträge der Riesenhand: höchstens acht Streifen, nacheinander. Läuft beim Gastgeber, die Mitspieler sehen dasselbe Bild.
## Bewegt nur die Hand. Wie viel gelöst wird, hängt nie davon ab, wo sie gerade ist.

enum P {FORT, KOMMT, KRATZT, WARTET, UEBERLEGT}

const HOECHSTENS := 8
const WEIT_M := 12.0                  # streuen zwei zugleich so weit auseinander, zögert sie
const UEBERLEGT_S := 1.5
const WARTET_S := 6.0                 # danach legt sie sich wieder schlafen
const VERGISST_S := 12.0              # so alte Stellen jucken längst nicht mehr
const FLIEGT_M_S := 22.0

var phase := P.FORT
var uhr := 0.0
var ort := Vector3(0, 40, 0)
var liste: Array = []                 # [wer, von, bis, Zeitpunkt]
var kommt_s := 0.8
var kratzt_s := 4.0
var _zeit := 0.0
var _von := Vector3.ZERO              # hier begann der Weg zur nächsten Stelle

func einrichten(bal: Balancing) -> void:
	var z: Dictionary = Kleinstadt.zahlen(bal)["juckpulver"]
	kommt_s = float(z["hand_wartet_s"])
	kratzt_s = float(z["hand_arbeitet_s"])

func dazu(wer: int, von: Vector3, bis: Vector3) -> void:
	# Wer weiter an seinem Streifen zieht, verlängert ihn nur
	if not liste.is_empty() and liste[-1][0] == wer and (liste[-1][1] as Vector3).is_equal_approx(von):
		liste[-1][2] = bis
		return
	if liste.size() >= HOECHSTENS:
		liste.remove_at(1)            # der älteste, der noch wartet
	liste.append([wer, von, bis, _zeit])
	if phase in [P.FORT, P.WARTET] and liste.size() == 1:
		_los()
	elif phase == P.KOMMT and liste.size() == 2 and liste[0][0] != wer and _zeit - float(liste[0][3]) < kommt_s and _weit(liste[0], liste[1]):
		_wechsel(P.UEBERLEGT)

func _weit(a: Array, b: Array) -> bool:
	return Vector2(a[1].x - b[1].x, a[1].z - b[1].z).length() > WEIT_M

func _wechsel(p: P) -> void:
	phase = p
	uhr = 0.0
	_von = ort

func _los() -> void:
	_wechsel(P.KOMMT)

## Wie lange sie bis zur nächsten Stelle braucht: das erste Mal 0,8 s, von Stelle zu Stelle nach Weg, nie länger.
func anflug_s() -> float:
	return kommt_s if liste.is_empty() else clampf(_von.distance_to(liste[0][1]) / FLIEGT_M_S, 0.25, kommt_s)

func schritt(dt: float) -> void:
	_zeit += dt
	uhr += dt
	match phase:
		P.KOMMT:
			var t := clampf(uhr / anflug_s(), 0.0, 1.0)
			ort = _von.lerp(liste[0][1], t * t * (3.0 - 2.0 * t))
			if t >= 1.0:
				_wechsel(P.KRATZT)
		P.UEBERLEGT:
			ort = _von.lerp(((liste[0][1] as Vector3) + (liste[1][1] as Vector3)) * 0.5 + Vector3.UP * 6.0, 0.5 - 0.5 * cos(minf(uhr * 3.0, PI)) * 0.5)
			if uhr >= UEBERLEGT_S:
				_los()
		P.KRATZT:
			var a: Vector3 = liste[0][1]
			ort = a.lerp(liste[0][2], 0.5 - 0.5 * cos(uhr / kratzt_s * TAU * 1.5))
			if uhr >= kratzt_s:
				liste.pop_front()
				while not liste.is_empty() and _zeit - float(liste[0][3]) > VERGISST_S:
					liste.pop_front()
				if liste.is_empty():
					_wechsel(P.WARTET)
				else:
					_los()
		P.WARTET:
			if uhr >= WARTET_S:
				_wechsel(P.FORT)
		P.FORT:
			ort = ort.move_toward(Vector3(ort.x, 40.0, ort.z), dt * 14.0)
