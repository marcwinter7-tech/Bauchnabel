class_name Festival
extends RefCounted
## Rechenregeln des Milben-Festivals (Schicht 15): Licht auf Nestern, Schwarm, Essensstände, Abend, Große Motte.
## Zahlen stehen in balancing.json, Block "festival". Grundsatz: Die Lampe verteilt nur, und nichts geht je verloren.

const SCHUEBE := 4                    # in so vielen Schüben kommen die Motten aus einem Nest
const MOTTEN_MAX := 240               # so viele fliegen höchstens, alle Schwärme zusammen
const LADUNG_ENDET_S := 12.0          # so lange nichts geschossen: Am Stand steht wieder eine neue Schlange
const GLUT_STUFE := 4                 # Fusionsstufe des Glutkerns, siehe fusion.namen
const VIELE_LICHTER := 4.0            # so viele hochgehaltene Lampen braucht die Große Motte, die Milben helfen mit

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["festival"]

# ---------- Mottenlampe ----------

## Mehrere Nester im Licht teilen sich die Arbeit. Zusammen ist es immer gleich viel.
static func licht_teilen(arbeit: float, nester: PackedInt32Array) -> Dictionary:
	var aus := {}
	for k in nester:
		aus[k] = arbeit / nester.size()
	return aus

static func kraft_mal(bal: Balancing, umbau: bool) -> float:
	return float(zahlen(bal)["umbau"]["kraft_mal"]) if umbau else 1.0

## Anteil eines Nests, der bei dieser Arbeit schon herausgeflogen ist. Jeder Schub ist etwas größer als der vorige.
static func geloest(arbeit: float) -> float:
	var s := floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001)
	return s * (s + 3.0) / (SCHUEBE * (SCHUEBE + 3.0))

## Wie sehr es gerade darin raschelt: Vor jedem Schub wird es lauter.
static func raschelt(arbeit: float) -> float:
	return 0.0 if arbeit <= 0.0 or arbeit >= 1.0 else 0.25 + 0.75 * fposmod(arbeit * SCHUEBE, 1.0)

# ---------- Schwarm ----------

## Der Schwarm fliegt dem Lichtfleck nach. Vor der Mühle hat er Angst: Näher als erlaubt kommt er nicht heran.
static func folgen(bal: Balancing, p: Vector3, ziel: Vector3, trichter: Array[Vector3], dt: float, tempo_mal := 1.0) -> Vector3:
	var z: Dictionary = zahlen(bal)["lampe"]
	var neu := p.move_toward(ziel, float(z["folgen_m_s"]) * tempo_mal * dt)
	var weit := float(z["muehle_abstand_m"])
	for t in trichter:
		var ab := Vector2(neu.x - t.x, neu.z - t.z)
		if absf(neu.y - t.y) < 9.0 and ab.length() < weit:
			ab = ab.normalized() * weit if ab.length() > 0.01 else Vector2(weit, 0)
			neu.x = t.x + ab.x
			neu.z = t.z + ab.y
	return neu

## Wo das Stück nr von anzahl hinfällt, wenn das Licht ausgeht: ein lockerer, runder Haufen. Bei allen gleich.
static func haufen(nr: int, anzahl: int) -> Vector2:
	return Vector2.from_angle(nr * 2.39996) * (0.35 + 0.42 * sqrt(float(nr))) * (1.0 if anzahl < 60 else 0.8)

## So viele Motten passen noch in einen Schwarm
static func platz(fliegen: int) -> int:
	return maxi(0, MOTTEN_MAX - fliegen)

# ---------- Essensstände ----------

## Eine Ladung: Für die ersten 30 % der Tankgröße zahlen die Milben das Doppelte. verkauft wächst mit jedem Schuss.
class Ladung:
	var verkauft := 0.0
	var still := 0.0

	## Um wie viel mehr dieses Stück wert ist
	func mal(bal: Balancing, menge: float, tank: float) -> float:
		still = 0.0
		var offen := maxf(0.0, tank * float(Festival.zahlen(bal)["staende"]["anteil_doppelt"]) - verkauft)
		verkauft += menge
		return 1.0 + minf(offen, menge) / maxf(menge, 0.000001)

	## Neue Runde: Der Tank ist wieder über die Hälfte voll, oder es kam lange nichts mehr.
	func schritt(dt: float, fuellung: float, schiesst: bool) -> void:
		still = 0.0 if schiesst else still + dt
		if verkauft > 0.0 and (still >= Festival.LADUNG_ENDET_S or fuellung > 0.5 and not schiesst and still > 0.5):
			verkauft = 0.0

## Helfer schießen keine Ladungen, für sie gilt der Schnitt.
static func stand_schnitt(bal: Balancing) -> float:
	return 1.0 + float(zahlen(bal)["staende"]["anteil_doppelt"])

# ---------- Abend ----------

## 0 = spätes Gold, 1 = tiefe Nacht mit tausend kleinen Lichtern. anteil = Fortschritt, 1 = bereit für den Durchbruch
static func abend(anteil: float) -> float:
	return smoothstep(0.0, 1.0, clampf(anteil, 0.0, 1.0))

## Die Ereignisse rechnen mit dem Anteil an allem, was in der Schicht liegt. Durchgebrochen wird schon bei 55 %.
static func geraeumt(bal: Balancing, anteil: float) -> float:
	return anteil * float(bal.schicht(15)["durchbruch_anteil"])

# ---------- Welle ----------

## Wie hoch die Hände an dieser Stelle gerade sind. laengs = Meter vor dem Reiter, quer = daneben
static func welle(bal: Balancing, laengs: float, quer: float) -> float:
	var breit := float(zahlen(bal)["welle"]["breite_m"]) * 0.5
	if absf(quer) > breit:
		return 0.0
	return smoothstep(-5.0, -0.5, laengs) * smoothstep(3.0, 0.5, laengs) * (1.0 - 0.5 * absf(quer) / breit)

# ---------- Glutkern ----------

## 1 = frisch gepresst und orange, 0 = ruhiges Glimmen
static func hitze(bal: Balancing, seit_s: float) -> float:
	return clampf(1.0 - seit_s / float(zahlen(bal)["glutkern"]["abkuehlen_s"]), 0.0, 1.0)

# ---------- Große Motte ----------

## Wie viele Lichter die Motte sieht: Jede hochgehaltene Lampe steckt mit der Zeit immer mehr Milben an.
static func lichter(halten: int, spieler: int, seit_s: float) -> float:
	return VIELE_LICHTER * (float(halten) / maxi(1, spieler)) * smoothstep(0.0, 5.0, seit_s)

## Sie folgt dem Licht im Kreis. Gezählt wird nur vorwärts, egal welche Richtung man zuerst nimmt.
static func runde(bisher: float, winkel_alt: float, winkel_neu: float) -> float:
	return bisher + angle_difference(winkel_alt, winkel_neu)
