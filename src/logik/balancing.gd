class_name Balancing
extends RefCounted
## Liest daten/balancing.json. Einzige Quelle aller Zahlen, hier wird nichts erfunden.

const PFAD := "res://daten/balancing.json"
const NOCH_NICHT: Array[String] = ["rasierhobel"] # steht schon in den Zahlen, ist aber noch nicht gebaut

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
		if u["id"] in NOCH_NICHT:
			continue
		upgrades.append(u)
		nach_id[u["id"]] = u
	Tank.flocke.clear()
	for l: Dictionary in daten.get("schichten", []):
		Tank.flocke[int(l["nr"])] = float(l.get("flocke_fussel", 1.0))

func grundwerte() -> Dictionary:
	var w: Dictionary = (roh["grundwerte"] as Dictionary).duplicate()
	for name: String in ["schwung_bonus_max", "schwung_haltezeit_s", "schwung_je_fussel"]:
		w[name] = roh["muehle"][name]
	return w

## Die Zahlen einer Schicht aus dem Block "schichten", nr ab 1.
func schicht(nr: int) -> Dictionary:
	return roh["schichten"][clampi(nr, 1, roh["schichten"].size()) - 1]

## Wie viele Fusseln eine sichtbare Flocke in dieser Schicht zählt.
func flocke(nr: int) -> float:
	return float(schicht(nr).get("flocke_fussel", 1.0))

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
