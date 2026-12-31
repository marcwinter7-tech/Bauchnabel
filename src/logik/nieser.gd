class_name Nieser
extends RefCounted
## Der Große Nieser: Wann Bruno niesen kann, was er bringt und was danach neu beginnt.
## "Angenäht ist angenäht. Nur die Stufen fallen ab."

const BRUNO_ENDE := 10                # nach dieser Schicht ziehen alle um

static func _zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["nieswurz"]

## Diese Schicht muss durchbrochen sein, damit die Nase kitzelt.
static func noetige_schicht(bal: Balancing, stand: Spielstand) -> int:
	var l: Array = _zahlen(bal)["niesreiz_voll_nach_schicht"]
	return int(l[mini(stand.nieser, l.size() - 1)])

## Niesreiz, 0 bis 1. Er füllt sich nur mit Schichten, die noch nie jemand geräumt hat.
static func reiz(bal: Balancing, stand: Spielstand) -> float:
	if nur_im_finale(bal, stand):
		return clampf((stand.schicht_nr - 1 + stand.anteil(bal) * 0.98) / BRUNO_ENDE, 0.0, 1.0)
	var ab := 0
	if stand.nieser > 0:
		ab = int((_zahlen(bal)["niesreiz_voll_nach_schicht"] as Array)[stand.nieser - 1])
	var bis := noetige_schicht(bal, stand)
	var weit := float(stand.geschafft)
	if stand.schicht_nr == stand.geschafft + 1:
		weit += stand.anteil(bal) * 0.98
	return clampf((weit - ab) / maxf(1.0, bis - ab), 0.0, 1.0)

static func bereit(bal: Balancing, stand: Spielstand) -> bool:
	return stand.geschafft >= noetige_schicht(bal, stand) and not nur_im_finale(bal, stand)

## Runden nach Brunos Finale, solange der nächste Riese zu ist: Schicht 10 ist zwar schon einmal geschafft, aber geniest wird erst wieder
## am Ende des Finales. Sonst könnte man oben sofort niesen, immer wieder.
static func nur_im_finale(bal: Balancing, stand: Spielstand) -> bool:
	return stand.bruno_fertig and not Riese.offen(Riese.nach_nieser(bal, stand.nieser + 1))

## So viele Hatschis ist das Geld dieser Runde wert, zusammen mit allen, die man schon hat.
static func hatschis_fuer(bal: Balancing, rundengeld: float, koop: float) -> int:
	var n := _zahlen(bal)
	return int(floorf(float(n["basis"]) * pow(maxf(0.0, rundengeld) / maxf(1.0, koop) / float(n["geld_basis"]), float(n["hoch"])) + 0.0001))

## Was dieser Nieser gutschreibt: nur der Unterschied zu dem, was schon da ist, mindestens 1.
static func ertrag(bal: Balancing, stand: Spielstand) -> int:
	return maxi(1, hatschis_fuer(bal, stand.verdient - stand.runde_ab, bal.koop_preis(stand.spielerzahl_preis)) - stand.hatschi_gesamt)

static func geldbonus(bal: Balancing, stand: Spielstand) -> float:
	return 1.0 + float(_zahlen(bal)["bonus_je_hatschi"]) * stand.hatschi_gesamt

## Schon einmal geräumte Schichten sind nach einem Nieser nur dünn eingestaubt.
static func ist_alt(stand: Spielstand, nr: int) -> bool:
	return stand.nieser > 0 and nr <= stand.geschafft

static func menge(bal: Balancing, stand: Spielstand, nr: int) -> float:
	return float(_zahlen(bal)["alt_menge"]) if ist_alt(stand, nr) else 1.0

static func festes(bal: Balancing, stand: Spielstand, nr: int) -> float:
	return float(_zahlen(bal)["alt_fest"]) if ist_alt(stand, nr) else 1.0

## Anteil, ab dem Schicht 1 aufgeht.
static func oeffnet_bei(bal: Balancing, stand: Spielstand) -> float:
	var normal := float(bal.start()["durchbruch_anteil"])
	return minf(normal, 0.4) if ist_alt(stand, 1) and hat(stand, "offene_falten") else normal

# ---------- Nieswurz ----------

## Diese Knoten blühen schon, mehr kann man bei Bruno nicht bezahlen. Die übrigen sieht man nicht, sie kommen mit den nächsten Riesen.
const BLUEHT := ["warm_angezogen", "taschentuch", "nachwirkung", "offene_falten", "zweite_tasche", "goldener_staub", "muskelgedaechtnis", "kitzelgedaechtnis"]
const KITZEL_MAL := 1.3               # Kitzelgedächtnis: so viel stärker wirkt der Rausch
const GOLD_MAL := 3.0                 # Goldener Staub: so viel mehr ist in der vergoldeten Schicht alles wert

static func hat(stand: Spielstand, id: String) -> bool:
	return stand.nieswurz.has(id)

static func knoten(bal: Balancing, id: String) -> Dictionary:
	for k: Dictionary in _zahlen(bal)["knoten"]:
		if k["id"] == id:
			return k
	return {}

## Der Knoten davor im selben Ast muss schon blühen.
static func davor(bal: Balancing, id: String) -> String:
	var letzter := ""
	var ast: String = knoten(bal, id)["ast"]
	for k: Dictionary in _zahlen(bal)["knoten"]:
		if k["id"] == id:
			return letzter
		if k["ast"] == ast:
			letzter = k["id"]
	return ""

static func kaufbar(bal: Balancing, stand: Spielstand, id: String) -> bool:
	var k := knoten(bal, id)
	if k.is_empty() or hat(stand, id) or id not in BLUEHT or stand.hatschi_frei < int(k["preis"]):
		return false
	var v := davor(bal, id)
	return v == "" or hat(stand, v)

static func kaufen(bal: Balancing, stand: Spielstand, id: String) -> bool:
	if not kaufbar(bal, stand, id):
		return false
	stand.hatschi_frei -= int(knoten(bal, id)["preis"])
	stand.nieswurz.append(id)
	return true

## Gratis-Stufen am Rundenstart
static func startstufen(bal: Balancing, stand: Spielstand) -> int:
	var n := 0
	for id: String in stand.nieswurz:
		for m: Dictionary in knoten(bal, id).get("modell", []):
			if m["wert"] == "startstufen":
				n += int(m["je_stufe"])
	return n

# ---------- Neue Runde ----------

## Macht aus dem Stand den Anfang der nächsten Runde. Können, Funde, Knöpfe und Lager bleiben.
static func neue_runde(bal: Balancing, stand: Spielstand) -> int:
	Glattrasur.gutschreiben(stand)
	Glattrasur.neue_runde(bal, stand)
	var plus := ertrag(bal, stand)
	stand.hatschi_gesamt += plus
	stand.hatschi_frei += plus
	if Riese.offen(Riese.nach_nieser(bal, stand.nieser + 1)):
		stand.nieser += 1
	else: # der nächste Riese ist noch zu: Es geht beim selben von vorn los, das Finale kann man wieder erreichen
		stand.bruno_fertig = true
	stand.milben = Milben.nach_nieser(stand.milben)
	stand.runde_ab = stand.verdient
	stand.geld = 0.0
	stand.hoechste_merken(bal)
	for id: String in stand.stufen.keys():
		if not Kaeufe.ist_einmalig(bal.nach_id[id]) and not Andenken.behaelt(stand, id):
			stand.stufen.erase(id)
	var gratis := startstufen(bal, stand)
	if gratis > 0:
		stufen_schenken(bal, stand, gratis)
	if not hat(stand, "zweite_tasche"):
		for p: String in stand.spieler:
			stand.spieler[p]["tank"] = []
	stand.goldschicht = randi_range(1, mini(stand.geschafft, BRUNO_ENDE)) if hat(stand, "goldener_staub") and stand.geschafft > 0 else 0
	if hat(stand, "kitzelgedaechtnis"):
		stand.kitzel = {"anzeige": float(bal.roh["kitzelrausch"]["voll"])}
	var riese := Riese.nummer(bal, stand)
	stand.schicht_nr = Riese.erste_schicht(bal, riese)
	stand.lagen.clear()
	stand.feder = 0.0
	stand.feder_zeit = 0.0
	stand.angebote.clear()
	stand.salz.erase("kristalle") # der Kristalltank beginnt von vorn, das Lied der Spieluhr bleibt
	stand.post.clear()
	stand.auktionen.clear()
	if stand.schicht_nr == 1:
		stand.schicht_beginnen(bal, stand.spielerzahl_preis)
	else:
		stand.oben_leer()
		stand.lage_beginnen(bal, stand.schicht_nr)
	stand.flaum = ""
	stand.letzter_knopf = stand.spielzeit
	stand.umschlag = Riese.umzugsgeld(bal, riese) * bal.koop_preis(stand.spielerzahl_preis)
	stand.geld = startgeld(bal, stand) if stand.umschlag <= 0.0 else 0.0
	if hat(stand, "nachwirkung"):
		var z := RandomNumberGenerator.new()
		z.randomize()
		Nachwirkung.ziehen(stand, z)
	else:
		stand.nachwirkung.clear()
		stand.nachwirkung_wahl.clear()
	return plus

## Damit man sofort spürt, dass man stärker ist: Die Hatschis bezahlen gleich einen Teil des Rückkaufs.
static func startgeld(bal: Balancing, stand: Spielstand) -> float:
	var alle := rueckkaeufe(bal, stand)
	var summe := 0.0
	for k in roundi(alle.size() * float(_zahlen(bal)["startgeld_anteil"])):
		summe += float(alle[k][1])
	return ceilf(summe)

static func stufen_schenken(bal: Balancing, stand: Spielstand, n: int) -> void:
	for u in bal.upgrades:
		var id: String = u["id"]
		if not Kaeufe.ist_einmalig(u) and int(u["schicht"]) <= stand.tiefste and Kaeufe.voraussetzung_ok(stand, u):
			stand.stufen[id] = maxi(Kaeufe.stufe(stand, id), mini(n, Kaeufe.hoechststufe(bal, stand, id)))

## So viele davon sind gerade bezahlbar. Fehlt noch der Knopf aus "reserve_fuer", bleibt sein Preis liegen:
## Ohne das Loch im Beutel passt beim dritten Riesen kein einziges Teil in den Tank.
static func bezahlbar(bal: Balancing, stand: Spielstand) -> Array:
	var geld := stand.geld - reserve(bal, stand)
	var aus := []
	for r: Array in rueckkaeufe(bal, stand):
		if geld < float(r[1]):
			break
		geld -= float(r[1])
		aus.append(r)
	return aus

static func reserve(bal: Balancing, stand: Spielstand) -> float:
	var id: String = bal.roh["schlafzimmer"]["reserve_fuer"]
	if Riese.nummer(bal, stand) != Riese.GROESSTER or Kaeufe.stufe(stand, id) > 0 or not Kaeufe.voraussetzung_ok(stand, bal.nach_id[id]):
		return 0.0
	return Kaeufe.preis(bal, stand, id)

## Stufen, die man schon einmal hatte und jetzt für wenig Geld wiederbekommt: [Kennung, Preis], günstigste zuerst.
static func rueckkaeufe(bal: Balancing, stand: Spielstand) -> Array:
	var probe := Spielstand.new()
	probe.uebernehmen_fuer_preise(stand)
	var aus := []
	for sicher in 400:
		var bester := ""
		var preis := INF
		for id: String in stand.hoechst:
			if Kaeufe.stufe(probe, id) < int(stand.hoechst[id]) and Kaeufe.voraussetzung_ok(probe, bal.nach_id[id]):
				var p := Kaeufe.preis(bal, probe, id)
				if p < preis:
					preis = p
					bester = id
		if bester == "":
			break
		probe.stufen[bester] = Kaeufe.stufe(probe, bester) + 1
		aus.append([bester, preis])
	return aus
