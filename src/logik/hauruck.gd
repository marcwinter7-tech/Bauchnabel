class_name Hauruck
extends RefCounted
## Großfunde aus dem Haufen ziehen: Alle 1,2 s schlägt die Trommel. Wer genau dann zieht, zieht doppelt.

const GENAU_S := 0.24                 # so weit darf man neben dem Schlag liegen
const HAELT_S := 1.0                  # nach einem Ruck zieht man so lange weiter
const NAMEN := ["uhr", "ritter", "kreisel"]
const TITEL := {"grossfund_uhr": "Brunos Taschenuhr", "grossfund_ritter": "Der Blechritter", "grossfund_kreisel": "Der große Brummkreisel", "grossfund_schatz": "Die Riesen-Matroschka"}

static func zahlen(bal: Balancing) -> Dictionary:
	return Fundgrube.zahlen(bal)["grossfund"]

## Wie weit neben dem nächsten Trommelschlag, in Sekunden
static func daneben(uhr: float, takt: float) -> float:
	var r := fposmod(uhr, takt)
	return minf(r, takt - r)

static func im_takt(uhr: float, takt: float) -> bool:
	return daneben(uhr, takt) <= GENAU_S

## Fortschritt in dieser Zeit. Allein dauert es so lange wie zu viert: Freie Seile übernehmen die Roboter.
static func zug(bal: Balancing, dt: float) -> float:
	return dt / float(zahlen(bal)["bergen_s"])

## Zusätzlich für einen Ruck genau im Takt, geteilt durch alle, die mitziehen
static func ruck(bal: Balancing, zieher: int) -> float:
	return float(zahlen(bal)["takt_s"]) / float(zahlen(bal)["bergen_s"]) / maxi(1, zieher)

## Welcher Großfund ist als Nächstes dran? "" = noch keiner
static func faellig(bal: Balancing, geborgen: Array, anteil: float) -> String:
	for k in NAMEN.size():
		if not geborgen.has(NAMEN[k]):
			return NAMEN[k] if anteil >= float(zahlen(bal)["ab"][k]) else ""
	return ""
