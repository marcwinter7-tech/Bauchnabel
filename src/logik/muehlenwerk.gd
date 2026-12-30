class_name Muehlenwerk
extends RefCounted
## Mühlenschwung und Gutschrift. Die zurückgegebene Zahl ist genau die, die aufs Konto geht.

var schwung := 0.0
var seit_treffer := 99.0

func treffer(bal: Balancing, werte: Dictionary, menge: float, wert: float) -> float:
	var bonus := float(werte["schwung_bonus_max"])
	var gutschrift := wert * float(werte["preis"]) * (1.0 + schwung * bonus)
	schwung = minf(1.0, schwung + menge * bal.muehle("schwung_je_fussel"))
	seit_treffer = 0.0
	return gutschrift

func vergehen(bal: Balancing, dt: float) -> void:
	seit_treffer += dt
	if seit_treffer > bal.muehle("schwung_haltezeit_s"):
		schwung = maxf(0.0, schwung - bal.muehle("schwung_verfall_je_s") * dt)
