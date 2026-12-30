class_name Fundgrube
extends RefCounted
## Rechenregeln der Fundgrube (Schicht 6): was in den Haufen steckt, Schwarm, Hau-ruck. Zahlen stehen in balancing.json, Block "fundgrube".

const FOLGE := ["krempel", "metallkern", "fund", "springfeder"]
const GOLDEN := 0.6180339887

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["fundgrube"]

## Inhalt des Haufens Nummer k. Gleichmäßig gestreut statt gewürfelt: So stimmen die Anteile auch bei wenigen Haufen.
static func inhalt(bal: Balancing, k: int) -> String:
	var q := fmod((k + 0.5) * GOLDEN, 1.0)
	for name: String in FOLGE:
		q -= float(zahlen(bal)["inhalt"][name]["anteil"])
		if q < 0.0:
			return name
	return FOLGE[0]

static func arbeit_mal(bal: Balancing, was: String) -> float:
	return float(zahlen(bal)["inhalt"][was]["arbeit_mal"])

## Wie weit ein Wurf fliegt: waagrechtes und senkrechtes Tempo für 45 Grad.
static func wurf_tempo(weite: float, schwerkraft: float) -> float:
	return sqrt(weite * schwerkraft)
