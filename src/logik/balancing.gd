class_name Balancing
extends RefCounted
## Liest daten/balancing.json. Einzige Quelle aller Zahlen, hier wird nichts erfunden.

const PFAD := "res://daten/balancing.json"

var roh: Dictionary = {}
var upgrades: Array[Dictionary] = []
var nach_id: Dictionary = {}

static func laden(pfad := PFAD) -> Balancing:
	var b := Balancing.new()
	var text := FileAccess.get_file_as_string(pfad)
	var daten: Variant = JSON.parse_string(text)
	assert(daten is Dictionary, "balancing.json ist kaputt")
	b.uebernehmen(daten)
	return b

func uebernehmen(daten: Dictionary) -> void:
	roh = daten
	upgrades.clear()
	nach_id.clear()
	for u: Dictionary in daten.get("upgrades", []):
		upgrades.append(u)
		nach_id[u["id"]] = u

func grundwerte() -> Dictionary:
	var w: Dictionary = (roh["grundwerte"] as Dictionary).duplicate()
	w["schwung_bonus_max"] = roh["muehle"]["schwung_bonus_max"]
	return w

func muehle(name: String) -> float:
	return float(roh["muehle"][name])

func start() -> Dictionary:
	return roh["start"]

func objekt(name: String) -> Dictionary:
	return roh["start"]["objekte"][name]

func koop_menge(spieler: int) -> float:
	return 1.0 + float(roh["koop"]["menge_je_zusatzspieler"]) * (spieler - 1)

func koop_preis(spieler: int) -> float:
	return 1.0 + float(roh["koop"]["preis_je_zusatzspieler"]) * (spieler - 1)
