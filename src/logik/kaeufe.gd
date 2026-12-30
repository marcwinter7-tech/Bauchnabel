class_name Kaeufe
extends RefCounted
## Preise, Voraussetzungen und Wirkungen der Upgrades. Alles kommt aus balancing.json.

enum Status { VERSTECKT, RAETSEL, GESPERRT, ZU_TEUER, KAUFBAR, FERTIG }

static func stufe(stand: Spielstand, id: String) -> int:
	return int(stand.stufen.get(id, 0))

static func preis(bal: Balancing, stand: Spielstand, id: String) -> float:
	var u: Dictionary = bal.nach_id[id]
	return roundf(float(u["preis"]) * pow(float(u["preis_faktor"]), stufe(stand, id)) * bal.koop_preis(stand.spielerzahl_preis))

static func voraussetzung_ok(stand: Spielstand, u: Dictionary) -> bool:
	for b: String in u.get("braucht", []):
		if stufe(stand, b) <= 0:
			return false
	return true

## Eine Wahlgruppe (z. B. die Düse) wird nur einmal bezahlt, danach ist der Umtausch kostenlos.
static func gruppe_gekauft(bal: Balancing, stand: Spielstand, gruppe: String) -> bool:
	for u in bal.upgrades:
		if u.get("wahlgruppe", "") == gruppe and stufe(stand, u["id"]) > 0:
			return true
	return false

static func status(bal: Balancing, stand: Spielstand, id: String) -> Status:
	var u: Dictionary = bal.nach_id[id]
	if int(u.get("schicht", 1)) > stand.schicht_nr:
		return Status.VERSTECKT
	if stufe(stand, id) >= int(u["stufen"]):
		return Status.FERTIG
	var gruppe: String = u.get("wahlgruppe", "")
	if gruppe != "" and gruppe_gekauft(bal, stand, gruppe):
		return Status.FERTIG
	if not voraussetzung_ok(stand, u):
		for b: String in u.get("braucht", []):
			if stufe(stand, b) <= 0 and not voraussetzung_ok(stand, bal.nach_id[b]):
				return Status.VERSTECKT
		return Status.RAETSEL
	return Status.KAUFBAR if stand.geld >= preis(bal, stand, id) else Status.ZU_TEUER

## Bucht den Kauf. Gibt false zurück, wenn er nicht möglich ist.
static func kaufen(bal: Balancing, stand: Spielstand, id: String) -> bool:
	if not bal.nach_id.has(id) or status(bal, stand, id) != Status.KAUFBAR:
		return false
	stand.geld -= preis(bal, stand, id)
	stand.stufen[id] = stufe(stand, id) + 1
	return true

## Welche Variante einer Wahlgruppe benutzt dieser Spieler?
static func gewaehlt(bal: Balancing, stand: Spielstand, profil: String, gruppe: String) -> String:
	if not gruppe_gekauft(bal, stand, gruppe):
		return ""
	var eigene: String = stand.spieler_daten(profil)["wahl"].get(gruppe, "")
	if eigene != "":
		return eigene
	for u in bal.upgrades:
		if u.get("wahlgruppe", "") == gruppe and stufe(stand, u["id"]) > 0:
			return u["id"]
	return ""

## Rechnet alle Werte eines Spielers aus: erst alle "plus", dann alle "mal".
static func werte(bal: Balancing, stand: Spielstand, profil: String) -> Dictionary:
	var w := bal.grundwerte()
	var mal: Dictionary = {}
	for u in bal.upgrades:
		var id: String = u["id"]
		var s := stufe(stand, id)
		var gruppe: String = u.get("wahlgruppe", "")
		if gruppe != "":
			s = 1 if gewaehlt(bal, stand, profil, gruppe) == id else 0
		if s <= 0:
			continue
		for e: Dictionary in u["wirkung"]:
			var name: String = e["wert"]
			var x := float(e["je_stufe"])
			match e["op"]:
				"plus": w[name] = float(w.get(name, 0.0)) + x * s
				"mal": mal[name] = float(mal.get(name, 1.0)) * pow(x, s)
				"frei": w[name] = float(w.get(name, 0.0)) + s
	for name: String in mal:
		w[name] = float(w.get(name, 1.0)) * float(mal[name])
	if stand.knopf_rot:
		w["preis"] *= 1.0 + float(bal.start()["knopf_rot"]["bonus_preis"])
	return w

## Der günstigste sichtbare Kauf, für "Noch 34 € bis zum Rasierer".
static func naechstes_ziel(bal: Balancing, stand: Spielstand) -> String:
	var bester := ""
	var bester_preis := INF
	for u in bal.upgrades:
		var st := status(bal, stand, u["id"])
		if st != Status.KAUFBAR and st != Status.ZU_TEUER:
			continue
		# Neues Können zieht mehr als ein Prozentwert, darum darf es etwas teurer sein
		var p := preis(bal, stand, u["id"]) * (0.6 if u["art"] != "zahl" else 1.0)
		if p < bester_preis:
			bester_preis = p
			bester = u["id"]
	return bester
