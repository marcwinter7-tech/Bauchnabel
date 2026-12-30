class_name Basar
extends RefCounted
## Der Basar der Milben: doppelte Funde gegen Perlmuttknöpfe, dazu ein Angebot, das alle paar Minuten wechselt.
## Das Album verliert dabei nie etwas, von jedem Fund bleibt einer da. Zahlen in balancing.json, "milbenstadt" / "basar".

const HUETE := {"erbse": "Erbsenhelm", "nuss": "Nussschale", "zylinder": "Knopfzylinder", "party": "Partyhut"}
const FARBEN := {"PappeRot": "Rot", "PappeBlau": "Blau", "Senf": "Senfgelb", "Rosa": "Rosa", "Gruen": "Grün"}
const FOLGE := ["fund", "hut", "farbe"]

static func zahlen(bal: Balancing) -> Dictionary:
	return Milben.stadt(bal)["basar"]

## Wie viele Funde man übrig hat
static func doppelte(stand: Spielstand) -> int:
	var n := 0
	for id: String in stand.funde:
		n += maxi(0, int(stand.funde[id]) - 1)
	return n

## Nimmt n doppelte Funde weg, immer zuerst von dem, den man am öftesten hat.
static func nehmen(stand: Spielstand, n: int) -> bool:
	if doppelte(stand) < n:
		return false
	for k in n:
		var meist := ""
		for id: String in stand.funde:
			if meist == "" or int(stand.funde[id]) > int(stand.funde[meist]):
				meist = id
		stand.funde[meist] = int(stand.funde[meist]) - 1
	return true

## Funde aus erreichten Schichten, die im Album noch fehlen
static func fehlende(stand: Spielstand) -> Array[String]:
	var l: Array[String] = []
	for nr: int in Fundstuecke.ARTEN:
		if nr <= stand.tiefste:
			for a: Array in Fundstuecke.ARTEN[nr]:
				if not stand.funde.has(a[0]):
					l.append(a[0])
	return l

## Das nächste Angebot. Reihum Fund, Hut, Farbe; was es nicht mehr gibt, fällt aus. Leer = ausverkauft.
static func ziehen(stand: Spielstand, nr: int, wurf: float) -> Dictionary:
	for k in FOLGE.size():
		var art: String = FOLGE[(nr + k) % FOLGE.size()]
		var l: Array = []
		match art:
			"fund": l = fehlende(stand)
			"hut": l = HUETE.keys().filter(func(h: String) -> bool: return h not in stand.basar.get("huete", []))
			"farbe": l = FARBEN.keys().filter(func(f: String) -> bool: return f not in stand.basar.get("farben", []))
		if not l.is_empty():
			return {"art": art, "id": l[mini(int(wurf * l.size()), l.size() - 1)]}
	return {}

static func preis(bal: Balancing, angebot: Dictionary) -> int:
	return int(zahlen(bal)["preis_doppelte"][angebot["art"]])

static func name_von(angebot: Dictionary) -> String:
	match str(angebot.get("art", "")):
		"fund": return Fundstuecke.name_von(str(angebot["id"]))
		"hut": return "%s für Schrubbi" % HUETE[angebot["id"]]
		"farbe": return "Dachfarbe %s für die Hütte" % FARBEN[angebot["id"]]
	return ""

## Neues Angebot aufhängen
static func wechseln(bal: Balancing, stand: Spielstand, wurf: float) -> void:
	var nr := int(stand.basar.get("nr", -1)) + 1
	stand.basar["nr"] = nr
	stand.basar["rest"] = float(zahlen(bal)["angebot_wechselt_s"])
	stand.basar["angebot"] = ziehen(stand, nr, wurf)

static func tauschen(bal: Balancing, stand: Spielstand) -> bool:
	if not nehmen(stand, int(zahlen(bal)["doppelte_je_knopf"])):
		return false
	stand.perlmutt += 1
	return true

## Kauft das Angebot. Hut und Farbe sitzen sofort, ein Fund wandert ins Album.
static func kaufen(bal: Balancing, stand: Spielstand) -> Dictionary:
	var a: Dictionary = stand.basar.get("angebot", {})
	if a.is_empty() or not nehmen(stand, preis(bal, a)):
		return {}
	match str(a["art"]):
		"fund":
			stand.funde[a["id"]] = int(stand.funde.get(a["id"], 0)) + 1
		"hut":
			stand.basar["huete"] = (stand.basar.get("huete", []) as Array) + [a["id"]]
			stand.basar["hut"] = a["id"]
		"farbe":
			stand.basar["farben"] = (stand.basar.get("farben", []) as Array) + [a["id"]]
			stand.basar["farbe"] = a["id"]
	stand.basar["angebot"] = {}
	return a

## Umziehen und umstreichen, was man schon hat. "" = wie am Anfang
static func waehlen(stand: Spielstand, was: String, id: String) -> bool:
	if was not in ["hut", "farbe"] or id != "" and id not in stand.basar.get("huete" if was == "hut" else "farben", []):
		return false
	stand.basar[was] = id
	return true
