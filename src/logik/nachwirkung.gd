class_name Nachwirkung
extends RefCounted
## Nach jedem Großen Nieser sucht man sich eine von drei Regeln für die neue Runde aus.
## Hier steht, welche es gibt, wie gezogen und abgestimmt wird und was sie bewirkt.

## Diese wirken schon. Kopfüber und Riesenbabys kommen mit den Milben (Schicht 7).
const GEBAUT := ["goldstaub", "zuckerguss", "federleicht", "kribbeln", "echo", "knopfregen", "stille_nacht"]
const HAAR_MAL := 3.0
const SCHWERE := 0.42                  # Federleicht: so viel Schwerkraft bleibt
const KLUMPT := 0.82                   # Zuckerguss: Anteil der Riesenbrocken
const KLUMPT_MAL := 2.0
const ECHO_S := 2.0
const ECHO_ANTEIL := 0.5

static func eintrag(bal: Balancing, id: String) -> Dictionary:
	for n: Dictionary in bal.roh["nachwirkungen"]:
		if n["id"] == id:
			return n
	return {}

static func hat(stand: Spielstand, id: String) -> bool:
	return stand.nachwirkung.has(id)

## Sind alle Haare aus Gold? Durch die Nachwirkung oder weil der Goldene Staub gerade auf Schicht 1 liegt
static func haare_gold(stand: Spielstand) -> bool:
	return hat(stand, "goldstaub") or stand.goldschicht == 1

## Zieht drei verschiedene. Was letzte Runde galt, ist diesmal nicht dabei.
static func ziehen(stand: Spielstand, zufall: RandomNumberGenerator) -> void:
	var topf: Array = GEBAUT.filter(func(id: String) -> bool: return not stand.nachwirkung.has(id))
	stand.nachwirkung.clear()
	stand.nachwirkung_wahl.clear()
	for k in 3:
		stand.nachwirkung_wahl.append(topf.pop_at(zufall.randi_range(0, topf.size() - 1)))

## Mehrheit gewinnt, bei Gleichstand das Los.
static func gewinner(stimmen: Dictionary, zufall: RandomNumberGenerator) -> String:
	var zahl := {}
	for wer: Variant in stimmen:
		zahl[stimmen[wer]] = int(zahl.get(stimmen[wer], 0)) + 1
	var meiste := 0
	for id: String in zahl:
		meiste = maxi(meiste, zahl[id])
	var vorn := zahl.keys().filter(func(id: String) -> bool: return zahl[id] == meiste)
	return vorn[zufall.randi_range(0, vorn.size() - 1)] if not vorn.is_empty() else ""
