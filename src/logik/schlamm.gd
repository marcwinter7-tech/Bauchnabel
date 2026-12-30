class_name Schlamm
extends RefCounted
## Rechenregeln des Schlammsees (Schicht 4). Alle Zahlen stehen in balancing.json, Block "schlammsee".

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["schlammsee"]

## Höhe des Spiegels. Folgt nur aus dem, was schon zur Mühle gebracht ist: steigt nie, ist bei allen gleich.
## anteil = 0 bis 1 vom Ziel der Schicht
static func spiegel(bal: Balancing, anteil: float) -> float:
	var s := zahlen(bal)
	var oben := float(s["spiegel_start_m"])
	return oben - (oben - float(s["spiegel_ende_m"])) * pow(clampf(anteil, 0.0, 1.0), float(s["spiegel_hoch"]))

## Teilt gelösten Schlamm auf: was die Rinne gleich in den Trichter trägt, und was in den See läuft.
static func aufteilen(bal: Balancing, flocken: float, nah_am_trichter: bool) -> Vector2:
	var direkt := flocken * float(zahlen(bal)["rinne"]["direkt_anteil"]) if nah_am_trichter else 0.0
	return Vector2(direkt, flocken - direkt)

## Dicker Schaum: ein Teil wirkt gleich, der Rest frisst sich langsam weiter. Zusammen immer alles.
static func dicker_schaum(bal: Balancing, arbeit: float) -> Vector2:
	var nach := arbeit * float(zahlen(bal)["schaum"]["dick_nachfressen_anteil"])
	return Vector2(arbeit - nach, nach)
