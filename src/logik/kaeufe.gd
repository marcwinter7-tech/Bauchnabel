class_name Kaeufe
extends RefCounted
## Preise, Voraussetzungen und Wirkungen der Upgrades. Alles kommt aus balancing.json.

enum Status { VERSTECKT, RAETSEL, GESPERRT, ZU_TEUER, KAUFBAR, FERTIG }

static func stufe(stand: Spielstand, id: String) -> int:
	return int(stand.stufen.get(id, 0))

## Knöpfe, die man nur einmal annäht (neues Können, andere Spielweise). Alles andere hat Stufen.
static func ist_einmalig(u: Dictionary) -> bool:
	return int(u["stufen"]) == 1 and not u.has("stufen_je_schicht")

## Bis hierher gilt der normale Preis. Mit jeder Schicht und jedem Nieser wächst die Grenze.
static func hoechststufe(bal: Balancing, stand: Spielstand, id: String) -> int:
	var u: Dictionary = bal.nach_id[id]
	return int(u["stufen"]) + int(u.get("stufen_je_schicht", 0)) * maxi(0, stand.tiefste - int(u["schicht"])) + int(u.get("stufen_je_nieser", 0)) * stand.nieser

static func preis(bal: Balancing, stand: Spielstand, id: String) -> float:
	var u: Dictionary = bal.nach_id[id]
	var n := stufe(stand, id)
	var p := float(u["preis"]) * bal.koop_preis(stand.spielerzahl_preis)
	if u.has("preis_faktor_spaet"):
		var grenze := int(u["stufen"]) - 1
		p *= pow(float(u["preis_faktor"]), mini(n, grenze)) * pow(float(u["preis_faktor_spaet"]), maxi(0, n - grenze))
	else:
		p *= pow(float(u["preis_faktor"]), n)
	if int(u.get("stufen_je_schicht", 0)) > 0:
		p *= pow(float(bal.roh["ueberstufen"]["preis_faktor"]), maxi(0, n + 1 - hoechststufe(bal, stand, id)))
	if ist_einmalig(u):
		p *= angebot(bal, stand)
	elif n < int(stand.hoechst.get(id, 0)): # hatte man vor dem Nieser schon einmal
		p *= float(bal.roh["nieswurz"]["rueckkauf"])
	return maxf(1.0, roundf(p))

## Sonderangebot: Dauert der nächste neue Knopf zu lange, wird er immer billiger. 1 = normaler Preis.
static func angebot(bal: Balancing, stand: Spielstand) -> float:
	if stand.stufen.is_empty():
		return 1.0
	var a: Dictionary = bal.roh["angebot"]
	return pow(0.5, maxf(0.0, (stand.spielzeit - stand.letzter_knopf - float(a["wartezeit_s"])) / float(a["halbierung_s"])))

## Mürbe Schicht: Gibt es nichts Neues mehr zu kaufen, zählt das Geräumte immer mehr. 1 = normal.
static func muerbe(bal: Balancing, stand: Spielstand) -> float:
	var m: Dictionary = bal.roh["muerbe"]
	var x := (stand.spielzeit - stand.letzter_knopf - float(m["wartezeit_s"])) / float(m["verdopplung_s"])
	if x <= 0.0 or stand.schicht_nr < 2 or stand.schicht_nr <= stand.geschafft:
		return 1.0
	for u in bal.upgrades:
		if ist_einmalig(u) and status(bal, stand, u["id"]) in [Status.KAUFBAR, Status.ZU_TEUER]:
			return 1.0
	return pow(2.0, minf(12.0, x))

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
	if int(u.get("schicht", 1)) > stand.tiefste:
		return Status.VERSTECKT
	if int(u.get("nach_nieser", 0)) > stand.nieser:
		return Status.VERSTECKT
	if stufe(stand, id) >= int(u["stufen"]) and int(u.get("stufen_je_schicht", 0)) == 0:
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
	if ist_einmalig(bal.nach_id[id]):
		stand.letzter_knopf = stand.spielzeit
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
	var meilen: Dictionary = bal.roh["meilensteine"]
	for u in bal.upgrades:
		var id: String = u["id"]
		var s := stufe(stand, id)
		var gruppe: String = u.get("wahlgruppe", "")
		if gruppe != "":
			s = 1 if gewaehlt(bal, stand, profil, gruppe) == id else 0
		if s <= 0:
			continue
		var erste := true
		for e: Dictionary in u["wirkung"]:
			var name: String = e["wert"]
			var x := float(e["je_stufe"])
			match e["op"]:
				"plus": w[name] = float(w.get(name, 0.0)) + x * s
				"mal":
					var f := pow(x, s)
					if erste and u.has("je_stufe_spaet"):
						f = pow(x, mini(s, int(u["stufen"]))) * pow(float(u["je_stufe_spaet"]), maxi(0, s - int(u["stufen"])))
					if erste and id in meilen["fuer"]:
						f *= pow(float(meilen["mal"]), s / int(meilen["alle"]))
					mal[name] = float(mal.get(name, 1.0)) * f
				"frei": w[name] = float(w.get(name, 0.0)) + s
			erste = false
	for name: String in mal:
		w[name] = float(w.get(name, 1.0)) * float(mal[name])
	# "groesse" ist die Bauart des Saugers: Kraft, Tank und Schusstempo wachsen zusammen
	for name: String in ["saugkraft", "tank", "schussrate"]:
		w[name] *= float(w["groesse"])
	if "sauger" in Andenken.meister(stand, profil):
		for name: String in ["saugkraft", "tank", "schussrate"]:
			w[name] *= Andenken.mal(bal, stand, profil, "sauger")
	w["schussweite"] = minf(float(w["schussweite_max"]), float(w["schussweite"]) + float(w.get("schussweite_je_druckkessel", 0.0)) * stufe(stand, "druckkessel"))
	w["mahd_breite"] = bahn(float(w["mahd_breite"]), float(w["mahd_breite_voll_bis"]), float(w["mahd_breite_danach"]))
	if float(w.get("fundalbum", 0.0)) > 0.0: # jede gefundene Art zählt einmal
		w["preis"] *= 1.0 + float(bal.roh["funde"].get("album_je_art", 0.02)) * stand.funde.size()
	if float(w.get("gravur", 0.0)) > 0.0: # jeder freie Buchstabe auf dem Piercingring zählt für immer
		w["preis"] *= Piercing.gravur_mal(bal, Piercing.freie(int(stand.rocko.get("gravur", 0))).size())
	if float(w.get("sternschnuppe", 0.0)) > 0.0: # jede gefangene bringt ihren Teil, alle acht zusammen den ganzen Knopf
		w["gold_bonus"] = maxf(0.0, float(w["gold_bonus"]) - Wolken.gold_fehlt(bal, int(stand.himmel.get("schnuppen", 0))))
	w["preis"] *= Nieser.geldbonus(bal, stand) * (3.0 if Andenken.hat(stand, "ehering_abdruck") else 1.0)
	if stand.knopf_rot:
		w["preis"] *= 1.0 + float(bal.start()["knopf_rot"]["bonus_preis"])
	return w

## Breite der gemähten Bahn: Bis voll_bis wächst sie, wie die Klinge es sagt, danach nur noch ein festes Stück je Stufe.
## Sonst wäre sie in Schicht 10 über 1000 m breit und ein einziger Strich rasierte den ganzen Bauch.
static func bahn(breite: float, voll_bis: float, danach: float) -> float:
	return breite if breite <= voll_bis else voll_bis + danach * log(breite / voll_bis)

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
