class_name Urnest
extends RefCounted
## Rechenregeln der Schicht 10: Akte, Größe des Urfussels, Krusten, Tauziehen. Zahlen stehen in balancing.json, Block "urfussel".

const SCHLAEFT := 0                   # die Akte
const EINGEROLLT := 1
const STEHT := 2
const KLEIN := 3

const AM_LEIB := 60                   # so viele der festen Stücke sitzen an ihm, der Rest steckt im Nestwall
const FELL := 53                      # davon Büschel, dahinter die sieben Krusten

## Name im Modell, Sprechname und die Werkzeuge, die wirken. Dieselben Namen wie Spieler.werkzeug.
const KRUSTEN := [
	["haar", "verfilztes Haar", ["rasierer"]],
	["garn", "Garnpanzer", ["harke"]],
	["keks", "Keksplatte", ["hammer"]],
	["schlamm", "getrockneter Schlamm", ["schaum"]],
	["kaugummi", "Kaugummi", ["frost"]],
	["schrott", "Schrott und Münzen", ["magnet"]],
	["salz", "Salz und Ruß", ["laserpointer", "gasballon"]],
]

## Wie die Werkzeuge in der Knopftafel heißen
const KNOPF := {"rasierer": "rasierer", "harke": "fusselharke", "hammer": "presslufthammer", "schaum": "schaumkanone", "frost": "frostsprueher", "magnet": "magnet", "laserpointer": "laserpointer", "gasballon": "gasballon"}

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["urfussel"]

## Wie viel der ganzen Schicht weg ist: 0 bis 0,55. Danach beginnt das Finale.
static func fortschritt(bal: Balancing, stand: Spielstand) -> float:
	return stand.anteil(bal) * float(bal.schicht(10)["durchbruch_anteil"])

static func akt(bal: Balancing, p: float) -> int:
	var ab: Array = zahlen(bal)["phasen_ab"]
	var a := 0
	for k in ab.size():
		if p >= float(ab[k]) - 0.000001:
			a = k
	return a

## Er schrumpft gleichmäßig, egal wo geräumt wird.
static func groesse(bal: Balancing, p: float) -> float:
	var z := zahlen(bal)
	return lerpf(float(z["groesse_start_m"]), float(z["groesse_ende_m"]), clampf(p / float((z["phasen_ab"] as Array)[KLEIN]), 0.0, 1.0))

## -1 = keine Kruste, sonst ihre Nummer in KRUSTEN
static func kruste(k: int) -> int:
	return k - FELL if k >= FELL and k < AM_LEIB else -1

## Taste 2 vor einer Kruste: Man greift von selbst zu dem Werkzeug, das zu ihr passt. "" = keines davon gibt es.
static func griff(nr: int) -> String:
	for w: String in KRUSTEN[nr][2]:
		if Kaeufe.stufe(Spiel.stand, KNOPF[w]) > 0:
			return w
	return ""

## Passt das Werkzeug zu dieser Kruste? Ein Umbau zählt, wenn eines seiner Eltern passt.
static func richtig(bal: Balancing, nr: int, werkzeug: String) -> bool:
	var gut: Array = KRUSTEN[nr][2]
	if werkzeug in gut:
		return true
	var u := Umbau.eintrag(bal, werkzeug)
	return not u.is_empty() and gut.any(func(w: String) -> bool: return KNOPF[w] in u["aus"])

## So viel zählt dieselbe Arbeit an der Kruste.
static func arbeit_mal(bal: Balancing, nr: int, werkzeug: String) -> float:
	var z: Dictionary = zahlen(bal)["krusten"]
	return (float(z["richtiges_werkzeug_mal"]) if richtig(bal, nr, werkzeug) else 1.0) / float(z["arbeit_mal"])

## Steht die nächste Runde Tauziehen an? geschafft = Zahl der Runden bisher
static func tauziehen_faellig(bal: Balancing, p: float, geschafft: int) -> bool:
	var bei: Array = zahlen(bal)["tauziehen"]["bei"]
	return geschafft < bei.size() and p >= float(bei[geschafft])

## Fortschritt einer Runde in dieser Zeit. Allein dauert es so lange wie zu viert, ein Ruck im Takt zählt extra.
static func zug(bal: Balancing, dt: float) -> float:
	return dt / float(zahlen(bal)["tauziehen"]["runde_s"])

static func ruck(bal: Balancing, zieher: int) -> float:
	var z: Dictionary = zahlen(bal)["tauziehen"]
	return float(z["takt_s"]) / float(z["runde_s"]) / maxi(1, zieher)

## Stimme: je kleiner er wird, desto höher klingt er.
static func tonhoehe(bal: Balancing, p: float) -> float:
	return lerpf(0.72, 1.9, pow(1.0 - groesse(bal, p) / float(zahlen(bal)["groesse_start_m"]), 1.4))
