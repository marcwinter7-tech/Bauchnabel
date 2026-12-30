class_name Zahlen
extends RefCounted
## Große Zahlen gut lesbar machen. Alle Anzeigen benutzen nur diese Funktionen.

const NAMEN: PackedStringArray = ["", "Tsd.", "Mio.", "Mrd.", "Bio.", "Brd.", "Trio.", "Trd.", "Quad.", "Qrd.", "Quint.", "Qid.", "Sext.", "Sxd.", "Sept.", "Spd.", "Okt.", "Okd."]

static func kurz(x: float) -> String:
	if x < 0.0:
		return "-" + kurz(-x)
	if x < 1e6:   # bis 999.999 ausgeschrieben
		return mit_punkten(floorf(x + 1e-6))
	var stufe := 0
	var y := x
	while y >= 1000.0 and stufe < NAMEN.size() - 1:
		y /= 1000.0
		stufe += 1
	if y >= 1000.0:
		var hoch := int(floorf(log(x) / log(10.0) + 1e-9))
		return "%se%d" % [("%.2f" % (x / pow(10.0, hoch))).replace(".", ","), hoch]
	# abrunden, damit nie mehr angezeigt wird als da ist
	var stellen := 2 if y < 10.0 else (1 if y < 100.0 else 0)
	var f := pow(10.0, stellen)
	y = floorf(y * f + 1e-6) / f
	return ("%.*f" % [stellen, y]).replace(".", ",") + " " + NAMEN[stufe]

## Für enge Stellen: schon ab 10.000 gekürzt, höchstens drei Ziffern
static func knapp(x: float) -> String:
	return mit_punkten(floorf(x / 1000.0 + 1e-9)) + " Tsd." if x >= 10000.0 and x < 1e6 else kurz(x)

static func geld(x: float) -> String:
	return kurz(x) + " €"

static func mit_punkten(x: float) -> String:
	var s := "%d" % int(x)
	var aus := ""
	while s.length() > 3:
		aus = "." + s.right(3) + aus
		s = s.left(s.length() - 3)
	return s + aus

static func zeit(sek: float) -> String:
	var s := int(sek)
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]
