class_name Auftraege
extends RefCounted
## Die Wünsche der Milben am Schwarzen Brett: welche es gibt, wie sie heißen, welcher als nächstes hängt.
## Was man dafür tut, steht in src/welt/brett.gd. Zahlen: balancing.json, Block "milbenstadt.auftraege".

## art: [Überschrift, was zu tun ist, so viel gehört dazu]
const ZETTEL := {
	"brunnen": ["Brunnen verstopft", "Stellt euch an den Brunnen und haltet C: durchpusten", 3.5],
	"oma": ["Oma Krümels Dach", "Befreit das Haus mit dem Wimpel, aber bitte nur mit: %s (Taste 2)", 1.0],
	"ausreisser": ["Berta ist weg", "Die Assel tarnt sich als Fluse. Anschleichen und E drücken", 1.0],
	"hochzeit": ["Hochzeit!", "Schießt Flusen über das Brautpaar, sie platzen als Konfetti", 40.0],
	"schule": ["Die Schule braucht Licht", "Bringt den Goldfussel zur Schule", 1.0],
	"wettsaugen": ["Wettsaugen", "45 Sekunden gegen die Feuerwehr. E: Startpfiff", 1.0],
	"laterne": ["Laternen anzünden", "Zwölf Laternen in einem Zug ablaufen", 12.0],
	"umzug": ["Wir ziehen um!", "Geht voraus, dann tragen sie das Klavier hinterher", 1.0],
	"foto": ["Fotograf", "Alle vor die Kamera stellen und stillhalten", 3.0],
	"schlafende": ["Pssst", "Nebenan schläft das Baby. Befreit das Haus ohne Hammer (2 noch einmal: Harke)", 1.0],
	"bruecke": ["Brücke gesucht", "Spannt eine Schleimrutsche vom Wimpel aus (Umschalt und T)", 1.0],
	"konzert": ["Konzert", "Acht Schüsse im Takt der Band in einen Trichter", 8.0],
}
const WERKZEUG := {"harke": "Fusselharke", "hammer": "Presslufthammer"}

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["milbenstadt"]["auftraege"]

static func ueberschrift(art: String) -> String:
	return ZETTEL[art][0]

static func text(z: Dictionary) -> String:
	var t: String = ZETTEL[z["art"]][1]
	return t % WERKZEUG.get(z.get("werkzeug", "harke"), "") if t.contains("%s") else t

static func ziel(art: String) -> float:
	return ZETTEL[art][2]

## Eine Art, die gerade geht und nicht schon hängt. Zuletzt Erledigtes kommt erst wieder, wenn alles andere dran war.
static func ziehen(moeglich: Array, haengt: Array, zuletzt: Array, zufall: RandomNumberGenerator) -> String:
	var frei := moeglich.filter(func(a: String) -> bool: return a not in haengt)
	if frei.is_empty():
		return ""
	frei.sort_custom(func(a: String, b: String) -> bool: return zuletzt.rfind(a) < zuletzt.rfind(b))
	var alter: int = zuletzt.rfind(frei[0])
	var vorn := frei.filter(func(a: String) -> bool: return zuletzt.rfind(a) == alter)
	return vorn[zufall.randi() % vorn.size()]

## Nur eines der beiden Werkzeuge zählt. "sauber" ist der Anteil der Arbeit, der richtig war.
static func erlaubt(z: Dictionary, werkzeug: String) -> bool:
	if z["art"] == "schlafende":
		return werkzeug != "hammer"
	return werkzeug == z.get("werkzeug", "")

## Trifft dieser Augenblick den Schlag? stelle = Sekunden im Stück, schlag = Länge eines Schlags
static func im_takt(stelle: float, schlag: float, spiel := 0.15) -> bool:
	var f := fposmod(stelle, schlag)
	return minf(f, schlag - f) <= spiel
