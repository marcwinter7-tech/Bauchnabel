class_name Schlafzimmer
extends RefCounted
## Rechenregeln von Schicht 17 und der Träume beim dritten Riesen. Zahlen stehen in balancing.json, Blöcke "schlafzimmer" und
## "traeume". Grundsatz: Der Beutel verschiebt nur den Ort, an dem Sauger und Kraft wirken, er leistet genau so viel wie die Hand.

const SCHUEBE := 4                      # Türen, Seiten, Rückwand, Boden
const WATTE_MAL := 1.4                  # Umbau Zuckerwattenmaschine
const SCHNUR_AB := 3.0
const ERINNERUNGEN := 12
const TANK_LEER := 2.0                  # weniger Teile im Tank: Dann stimmt etwas nicht
const SCHENKT_NACH_S := 60.0

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["schlafzimmer"]

static func traeume(bal: Balancing) -> Dictionary:
	return bal.roh["traeume"]

# ---------- Falten ----------

## Welcher Anteil nach so viel Arbeit herausgefallen ist: Jeder Schub bringt mehr als der vorige.
static func geloest(arbeit: float) -> float:
	var s := floorf(clampf(arbeit, 0.0, 1.0) * SCHUEBE + 0.0001)
	return s * (s + 3.0) / (SCHUEBE * (SCHUEBE + 3.0))

## So weit ist es zusammengeklappt, 0 bis 1. Zwischen den Schüben gehen nur die Knicke auf.
static func gefaltet(arbeit: float) -> float:
	var a := clampf(arbeit, 0.0, 1.0) * SCHUEBE
	return (floorf(a) + 0.22 * smoothstep(0.35, 1.0, fposmod(a, 1.0))) / SCHUEBE

# ---------- Beutel ----------

static func watte(stand: Spielstand) -> bool:
	return Umbau.hat(stand, "zuckerwattenmaschine")

## Löseleistung je Sekunde, dieselbe Formel wie Harke und Hammer
static func beutel_kraft(bal: Balancing, loesekraft: float, mit_watte := false) -> float:
	return loesekraft * float(bal.roh["rechenmodell"]["loese_je_kraft"]) * (WATTE_MAL if mit_watte else 1.0)

static func schnur(bal: Balancing, laenge: float, rad: int) -> float:
	return clampf(laenge + 1.5 * rad, SCHNUR_AB, float(zahlen(bal)["beutel"]["schnur_m"]))

# ---------- Unter dem Bett ----------

## Was auf dem Schild steht. Vor der Zählung begonnene Spielstände kennen die Zahl nicht.
static func schild(daneben: float) -> String:
	if daneben < 0.0:
		return "Hier liegen ungefähr sehr viele Fusseln, die in Stunde 1 neben die Mühle gefallen sind."
	if daneben < 1.0:
		return "Hier liegt keine einzige Fussel aus Stunde 1. Ihr habt nie danebengeschossen. Respekt."
	return "Hier liegen %s Fusseln, die in Stunde 1 neben die Mühle gefallen sind." % Zahlen.kurz(daneben)

# ---------- Träume ----------

## Gastgeber: der nächste Traum, nie zweimal derselbe hintereinander
static func traum_ziehen(bal: Balancing, letzter: String, zufall: float) -> String:
	var l: Array = (traeume(bal)["liste"] as Array).map(func(t: Dictionary) -> String: return t["id"]).filter(func(id: String) -> bool: return id != letzter)
	return l[mini(l.size() - 1, int(zufall * l.size()))]

static func traum(bal: Balancing, id: String) -> Dictionary:
	for t: Dictionary in traeume(bal)["liste"]:
		if t["id"] == id:
			return t
	return {}

# ---------- Umdrehen ----------

## Neigung in Grad zu einem Zeitpunkt: langsam hinüber, dort liegen bleiben, langsam zurück
static func neigung(bal: Balancing, t: float, ruhig: bool) -> float:
	var z: Dictionary = zahlen(bal)["umdrehen"]
	var d := float(z["dauer_s"])
	return (2.0 if ruhig else float(z["grad"])) * smoothstep(0.0, d * 0.25, t) * (1.0 - smoothstep(d * 0.72, d, t))

# ---------- Rettung ----------

## Passt ohne das Loch fast nichts in den Tank und das Geld reicht nicht, schenkt eine Milbe das fehlende.
static func fehlt_fuers_loch(bal: Balancing, stand: Spielstand, teile_im_tank: float) -> float:
	if teile_im_tank >= TANK_LEER:
		return 0.0
	return maxf(0.0, Nieser.reserve(bal, stand) - stand.geld)
