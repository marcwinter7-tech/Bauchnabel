class_name Milben
extends RefCounted
## Rechenregeln des Milbenvolks (ab Schicht 7): wie viele es sind, wie viel Platz sie haben, was sie schaffen.
## Dieselbe Rechnung wie in tests/simulation.py. Zahlen stehen in balancing.json, Blöcke "milben" und "milbenstadt".

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["milben"]

static func stadt(bal: Balancing) -> Dictionary:
	return bal.roh["milbenstadt"]

## Plätze fürs Volk: Grundplatz mal befreite Häuser, für immer.
static func plaetze(bal: Balancing, werte: Dictionary, haeuser: int) -> float:
	var z := zahlen(bal)
	return float(werte.get("milben_platz", 0.0)) * (1.0 + float(z["platz_je_haus"]) * mini(haeuser, int(z["haeuser_hoechstens"])))

## So viele sind es nach dt Sekunden. Ohne Milbenpfeife (nach einem Nieser) bleibt die Zahl stehen.
static func wachsen(bal: Balancing, werte: Dictionary, anzahl: float, haeuser: int, dt: float) -> float:
	var platz := plaetze(bal, werte, haeuser)
	if platz <= 0.0:
		return anzahl
	var z := zahlen(bal)
	return minf(platz, maxf(float(z["start"]), anzahl) * (1.0 + dt / float(z["verdopplung_s"]) * float(werte.get("milben_wachstum", 1.0)) * 0.69))

## Wie viel die Roboter zu allem dazugeben. Der Rest ist Arbeit des Volks.
static func roboter(werte: Dictionary) -> float:
	return float(werte.get("helfer_anteil", 0.0)) * float(werte.get("helfer_tempo", 1.0))

## Fusseln je Sekunde des Volks allein, für alle Spieler zusammen. Nie mehr als das Dreifache von dem, was ihr selbst schafft.
static func rate(bal: Balancing, werte: Dictionary, anzahl: float, spieler: int) -> float:
	if anzahl <= 0.0:
		return 0.0
	var z := zahlen(bal)
	var r := float(z["anteil"]) * pow(float(werte["tank"]), float(z["tank_hoch"])) * pow(anzahl, float(z["hoch"])) * pow(float(werte.get("milben_leistung", 1.0)), float(z["leistung_hoch"]))
	return minf(r, float(werte["saugkraft"])) * pow(maxf(1.0, spieler), 0.9)

## Fusseln je Sekunde der Roboter. Sobald es ein Volk gibt, hängen sie an ihm, vorher am Sauger.
static func roboteranteil(bal: Balancing, werte: Dictionary, anzahl: float, spieler: int) -> float:
	return roboter(werte) * rate(bal, werte, anzahl, spieler) if anzahl > 0.0 else Helfer.rate(werte, spieler)

## Laufrad-Motor: je voller das Volk, desto größer der Sauger.
static func laufrad(bal: Balancing, werte: Dictionary, anzahl: float, haeuser: int) -> float:
	if float(werte.get("laufrad", 0.0)) <= 0.0:
		return 1.0
	return 1.0 + float(stadt(bal)["laufrad"]["groesse_bonus"]) * clampf(anzahl / maxf(1.0, plaetze(bal, werte, haeuser)), 0.0, 1.0)

## Nach dem Großen Nieser ist genau die Hälfte noch da, die anderen kommen nach und nach zurück.
static func nach_nieser(anzahl: float) -> float:
	return anzahl * 0.5

## Haus befreit: jede Glocke einen Ton höher, nach acht wieder von vorn.
static func tonhoehe(haeuser: int) -> float:
	return pow(2.0, [0, 2, 4, 7, 9, 12, 14, 16][posmod(haeuser - 1, 8)] / 12.0)
