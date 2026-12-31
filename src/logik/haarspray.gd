class_name Haarspray
extends RefCounted
## Rechenregeln des Haarspraywalds (Schicht 11): wo die Stachelhaare stehen, welche Reihe zusammengehört, wie sich ein Schlag verteilt.
## Zahlen stehen in balancing.json, Blöcke "haarspraywald" und "takt".

const HAARE := 155                    # so viele passen in den Nabel. Zu mehreren sind sie dicker, nicht enger
const RINGE := [[5.7, 3], [8.3, 5], [10.9, 6], [13.4, 8], [15.7, 9]] # Abstand von der Mitte, Reihen darauf
const SCHEITEL := 4.4                 # so breit bleibt der gerade Weg vom Lager zur Tolle
const IN_REIHE := 1.72                # Abstand zweier Nachbarn in einer Reihe
const HOECHSTENS := 30.0              # mehr Sekunden Arbeit steckt in keinem Schlag, auch wenn eine Meldung das behauptet

const AUTOGRAMME := [
	["Blockflöte", "Erstes Instrument. Tut mir leid, Nachbarn."],
	["Kassette", "Seite A: ich. Seite B: Mutti sagt, das Essen ist fertig."],
	["Bandfoto", "Die Eisernen Igel. Zu dritt. Einer war nur zum Halten da."],
	["Plakat", "Heute Abend! Eintritt frei! Bitte!"],
	["Eintrittskarte Nr. 1", "Verkauft an: Mutti."],
	["Zerbrochenes Plektrum", "Bei der ersten Note."],
	["Haarspraydose, leer", "Hat alles verändert."],
	["Sonnenbrille", "Erst wegen der Scheinwerfer. Dann wegen der Tränen."],
	["Goldene Schallplatte", "Mutti hat sie in der Küche aufgehängt."],
	["Setliste", "Zugabe: das Lied von Mutti."],
	["Hotelschlüssel", "Aus Versehen mitgenommen. Und das Bett."],
	["Postkarte", "Komme Sonntag zum Essen. Roland."],
]
## Welches Modell zu welchem Autogramm gehört. Drei davon gibt es auch als gewöhnlichen Fund.
const AUTOGRAMM_BILD := ["Fund_blockfloete", "Fund_kassette", "Auto_bandfoto", "Auto_plakat", "Auto_eintrittskarte", "Fund_plektrum", "Auto_dose",
	"Auto_sonnenbrille", "Auto_schallplatte", "Auto_setliste", "Auto_hotelschluessel", "Auto_postkarte"]
const FRISUREN := ["Igel", "Tolle", "Irokese", "Locken", "Zopf", "Graues Haar"]
const GRAU := 5                       # diese Frisur gibt es nur, wenn das graue Haar weg ist

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["haarspraywald"]

## Alle Plätze: [Vector2 Ort, Nummer der Reihe]. Die Reihen liegen wie gekämmt im Kreis um die Tolle, dazwischen Scheitel als Wege.
static func plaetze() -> Array:
	var alle := []
	var reihe := 0
	for ring: Array in RINGE:
		var r: float = ring[0]
		var n: int = ring[1]
		var frei := SCHEITEL * 0.5 / r
		var je := (TAU - 2.0 * frei) / n
		var schritt := minf(IN_REIHE / r, je / 5.0)
		for q in n:
			var mitte := frei + (q + 0.5) * je
			for i in 5:
				var a := mitte + (i - 2) * schritt
				var rr := r + 0.22 * sin(reihe * 2.1 + i * 1.3)
				alle.append([Vector2(sin(a) * rr, cos(a) * rr), reihe])
			reihe += 1
	return alle

## Wie hoch ein Haar von Haus aus ist: innen niedriger, außen die Krone, die man vom Lager aus sieht.
static func hoehe(bal: Balancing, k: int, ort: Vector2) -> float:
	var h: Array = zahlen(bal)["haar_hoch_m"]
	var aussen := smoothstep(5.0, 16.0, ort.length())
	return lerpf(h[0], h[1], clampf(aussen * 0.72 + 0.28 * fmod(k * 0.618034, 1.0), 0.0, 1.0))

## Stylisten-Milben: Die Haare, die noch stehen, werden der Reihe nach zu Achtern zusammengefasst. Ihre Arbeit behalten sie.
## reihen: Haar -> bisherige Reihe. Gibt Haar -> neue Reihe zurück.
static func gruppieren(reihen: PackedInt32Array, steht: Callable, je: int) -> PackedInt32Array:
	var neu := PackedInt32Array()
	neu.resize(reihen.size())
	neu.fill(-1)
	var i := 0
	for k in reihen.size():
		if steht.call(k):
			neu[k] = i / je
			i += 1
	return neu

## Verteilt Arbeit (in Haaren) gleichmäßig. offen: wie viel jedem Haar noch fehlt, 0 bis 1.
## Was einem zu viel wird, bekommen die anderen, erst wenn alle voll sind, verfällt etwas.
static func verteilen(offen: PackedFloat32Array, menge: float) -> PackedFloat32Array:
	var bekommt := PackedFloat32Array()
	bekommt.resize(offen.size())
	for runde in offen.size():
		var hungrig := 0
		for k in offen.size():
			if offen[k] - bekommt[k] > 0.000001:
				hungrig += 1
		if hungrig == 0 or menge <= 0.0000001:
			break
		var je := menge / hungrig
		for k in offen.size():
			var nimmt := clampf(offen[k] - bekommt[k], 0.0, je)
			bekommt[k] += nimmt
			menge -= nimmt
	return bekommt

## So viel mal zählt ein Treffer. wie: 0 daneben, 1 im Takt, 2 genau. Daneben ist nie schlechter als gar kein Takt.
static func treffer_mal(bal: Balancing, schicht: int, wie: int) -> float:
	if wie <= 0:
		return 1.0
	var t: Dictionary = bal.roh["takt"]
	return float(t["treffer_mal_schicht"].get(str(schicht), t["treffer_mal"]))

## Stelle des Glanzstreifens an den Haaren, 0 Wurzel bis 1 Spitze. Oben ist er genau auf der Vier, dann leuchtet die Reihe nach.
static func glanz(schlag: float, je_schlag := false) -> float:
	if je_schlag:
		return clampf(fposmod(schlag, 1.0) * 1.0, 0.0, 1.0)
	return clampf(fposmod(schlag + 1.0, 4.0) / 4.0, 0.0, 1.0)

## Wie hell sie gerade aufleuchten, 0 bis 1.
static func leuchten(schlag: float, je_schlag := false) -> float:
	var seit := fposmod(schlag - 3.0, 1.0 if je_schlag else 4.0)
	return exp(-seit * 3.2)
