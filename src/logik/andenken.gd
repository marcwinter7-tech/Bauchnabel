class_name Andenken
extends RefCounted
## Was man von einem Riesen mitnimmt: ein Andenken für alle und je Spieler ein goldenes Meisterwerkzeug. Beides bleibt für immer.

static func zur_wahl(bal: Balancing, riese: String) -> Array:
	return (bal.roh["andenken"] as Array).filter(func(a: Dictionary) -> bool: return a["riese"] == riese)

static func hat(stand: Spielstand, id: String) -> bool:
	return id in stand.andenken

## Die Mehrheit entscheidet, bei Gleichstand das Los. stimmen: Spieler -> Kennung
static func gewinner(stimmen: Dictionary, los: int) -> String:
	var zahl := {}
	for id: String in stimmen.values():
		zahl[id] = int(zahl.get(id, 0)) + 1
	var beste: Array = []
	for id: String in zahl:
		if zahl[id] == zahl.values().max():
			beste.append(id)
	beste.sort()
	return beste[absi(los) % beste.size()] if not beste.is_empty() else ""

static func mitnehmen(stand: Spielstand, id: String) -> void:
	if id != "" and not id in stand.andenken:
		stand.andenken.append(id)

# ---------- Meisterwerkzeug ----------

## Diese Werkzeuge kann man vergolden lassen: alles, womit man löst oder saugt.
## Diese Werkzeuge gibt es golden, dazu ihr Name in der Anzeige
const VERGOLDBAR := {"sauger": "Sauger", "harke": "Fusselharke", "hammer": "Presslufthammer", "schaum": "Schaumkanone", "frost": "Frostsprüher", "magnet": "Magnet", "schere": "Schere", "rasierer": "Rasierer", "ballon": "Gasballon", "eislawine": "Eislawine", "splitterschlag": "Splitterschlag", "blubberbombe": "Blubberbombe", "schatztornado": "Schatztornado", "haarhurrikan": "Haarhurrikan", "wirbelglas": "Wirbelglas"}

static func meister(stand: Spielstand, profil: String) -> Array:
	return stand.meister.get(profil, [])

static func vergolden(bal: Balancing, stand: Spielstand, profil: String, werkzeug: String) -> bool:
	var l := meister(stand, profil).duplicate()
	if werkzeug not in VERGOLDBAR or werkzeug in l or l.size() >= stand.andenken.size() * int(bal.roh["meisterwerkzeug"]["je_riese"]) + 1:
		return false
	l.append(werkzeug)
	stand.meister[profil] = l
	return true

static func mal(bal: Balancing, stand: Spielstand, profil: String, werkzeug: String) -> float:
	return float(bal.roh["meisterwerkzeug"]["wirkung_mal"]) if werkzeug in meister(stand, profil) else 1.0

## Beim Nieser behält ein Meisterwerkzeug seine Stufen: beim Sauger alle seine Stufenknöpfe, bei allem anderen die Lösekraft.
static func behaelt(stand: Spielstand, id: String) -> bool:
	for l: Array in stand.meister.values():
		for w: String in l:
			if id in STUFEN.get(w, LOESER):
				return true
	return false

const STUFEN := {"sauger": ["motor", "tank", "saugerklasse", "druckkessel", "ereignishorizont"]}
const LOESER := ["klinge"]
