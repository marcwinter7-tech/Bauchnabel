class_name Helfer
extends RefCounted
## Was die Helfer (Schrubbi und Schrubbine) leisten. Dieselbe Rechnung wie in tests/simulation.py.

## Fusseln je Sekunde aller Roboter zusammen. Wächst mit jedem Kauf am Sauger mit.
static func rate(werte: Dictionary, spieler: int) -> float:
	return float(werte.get("helfer_anteil", 0.0)) * float(werte.get("helfer_tempo", 1.0)) * float(werte["saugkraft"]) * pow(maxf(1.0, spieler), 0.9)

## So viel mehr ist eine Fussel wert, weil auch die Helfer pressen, sobald ihr es könnt.
static func wertfaktor(bal: Balancing, werte: Dictionary) -> float:
	var stufe := mini(int(werte.get("fusionsstufe", 0.0)), maxi(0, int(log(maxf(1.0, float(werte["tank"]))) / log(10.0) / 2.0)))
	return pow(float(bal.roh["fusion"]["wert_faktor"]), stufe) * (Festival.stand_schnitt(bal) if float(werte.get("essensstaende", 0.0)) > 0.0 else 1.0)
