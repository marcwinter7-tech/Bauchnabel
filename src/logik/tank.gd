class_name Tank
extends RefCounted
## Inhalt von Hand oder Sauger. Ein Eintrag: {"menge", "wert", "farbe", "art"}. Zuerst rein, zuerst raus.

var inhalt: Array[Dictionary] = []
var menge := 0.0

func platz_frei(groesse: float) -> bool:
	return menge < groesse - 0.001

## Große Teile passen hinein, solange noch mindestens ein Platz frei ist.
func fuellen(teil: Dictionary) -> void:
	# Haare und Nester werden im Tank zu einzelnen Knäueln, damit sie sich gut verschießen lassen
	var n := maxi(1, int(roundf(teil["menge"])))
	for i in n:
		inhalt.append({"menge": teil["menge"] / n, "wert": teil["wert"] / n, "farbe": teil["farbe"], "art": teil["art"]})
	menge += teil["menge"]

func entnehmen() -> Dictionary:
	if inhalt.is_empty():
		return {}
	var t: Dictionary = inhalt.pop_front()
	menge = maxf(0.0, menge - t["menge"])
	if inhalt.is_empty():
		menge = 0.0
	return t

func anteil(groesse: float) -> float:
	return clampf(menge / maxf(groesse, 1.0), 0.0, 1.0)

func als_liste() -> Array:
	var aus := []
	for t in inhalt:
		aus.append([t["menge"], t["wert"], (t["farbe"] as Color).to_html(false), t["art"]])
	return aus

func aus_liste(liste: Array) -> void:
	inhalt.clear()
	menge = 0.0
	for t: Array in liste:
		inhalt.append({"menge": float(t[0]), "wert": float(t[1]), "farbe": Color.html(str(t[2])), "art": int(t[3])})
		menge += float(t[0])
