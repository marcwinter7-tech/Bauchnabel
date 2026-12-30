class_name Feilschen
extends RefCounted
## Zunft der Händler: Solange ein Fund auf dem Tisch liegt, pendelt ein Zeiger. Wer im grünen Feld einschlägt, bekommt mehr,
## wer daneben klatscht, weniger. Wer nichts tut, bekommt den normalen Preis.

const BREIT := 0.2                    # so breit ist das grüne Feld, 1 = der ganze Bogen

static func zahlen(bal: Balancing) -> Dictionary:
	return Milben.stadt(bal)["haendler"]

## Zeiger von 0 bis 1 nach t Sekunden, sanft hin und her
static func zeiger(bal: Balancing, t: float) -> float:
	return 0.5 - 0.5 * cos(t * TAU / float(zahlen(bal)["feilschen_s"]))

## Mitte des grünen Felds. Bei jedem Fund woanders, für alle Spieler gleich, nie ganz am Rand.
static func feld(id: String, betrag: float) -> float:
	return 0.24 + 0.52 * fmod(absf(hash("%s%d" % [id, int(fmod(betrag, 99991.0))])) * 0.6180339887, 1.0)

static func trifft(bal: Balancing, id: String, betrag: float, t: float) -> bool:
	return absf(zeiger(bal, t) - feld(id, betrag)) <= BREIT * 0.5

static func mal(bal: Balancing, getroffen: bool) -> float:
	return float(zahlen(bal)["treffer_mal" if getroffen else "daneben_mal"])
