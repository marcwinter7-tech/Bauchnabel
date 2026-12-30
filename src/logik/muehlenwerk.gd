class_name Muehlenwerk
extends RefCounted
## Mühlenschwung und Gutschrift. Die zurückgegebene Zahl ist genau die, die aufs Konto geht.

var schwung := 0.0
var seit_treffer := 99.0
var licht_s := 0.0                    # so lange dreht ein Lichtstrahl die Mühle noch (Lichtmühle)
var kreisel := 0.0                    # so viele Sekunden hält ein Lockenwickler den Schwung noch

## Bis Schicht 1 füllt jede Fussel gleich viel. Danach ist der Schwung nach 60 % eines Tanks voll, bei jeder Saugergröße.
static func fuellung(bal: Balancing, werte: Dictionary, menge: float, schicht: int) -> float:
	var je := float(werte["schwung_je_fussel"])
	if schicht >= 2:
		je = je / bal.muehle("schwung_je_fussel") / (float(bal.roh["rechenmodell"]["schwung_tank_anteil"]) * float(werte["tank"]))
	return menge * je

func treffer(bal: Balancing, werte: Dictionary, menge: float, wert: float, schicht := 1) -> float:
	var bonus := float(werte["schwung_bonus_max"])
	var gutschrift := wert * float(werte["preis"]) * (1.0 + schwung * bonus)
	schwung = minf(1.0, schwung + fuellung(bal, werte, menge, schicht))
	seit_treffer = 0.0
	return gutschrift

func vergehen(bal: Balancing, werte: Dictionary, dt: float) -> void:
	seit_treffer += dt
	licht_s = maxf(0.0, licht_s - dt)
	if licht_s > 0.0:
		return
	if kreisel > 0.0:
		kreisel -= dt
		return
	if seit_treffer > float(werte["schwung_haltezeit_s"]):
		schwung = maxf(0.0, schwung - bal.muehle("schwung_verfall_je_s") * (0.5 if werte.get("schlammkugeln", 0.0) else 1.0) * dt)
