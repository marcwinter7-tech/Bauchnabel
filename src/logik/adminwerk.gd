class_name Adminwerk
extends RefCounted
## Was der Admin-Modus mit einem Spielstand anstellt. Reine Regeln, keine Anzeige. Er bekommt immer nur die Kopie, siehe admin.gd.

const UEBERRASCHUNG := 21             # diese Schicht und das Ende verrät niemand, ohne dass Marc es ausdrücklich will

## So weit kann man springen. Kommen Riesen mit eigenen Schichten dazu, hier mitzählen.
static func gebaute() -> Array[int]:
	var l: Array[int] = []
	for nr in range(1, (Spiel.bal.roh["schichten"] as Array).size() + 1):
		if Riese.gebaut(Spiel.bal, nr):
			l.append(nr)
	return l

static func gesperrt(stand: Spielstand, nr: int, aufgedeckt: bool) -> bool:
	return nr >= UEBERRASCHUNG and not aufgedeckt and stand.tiefste < UEBERRASCHUNG

## Bis zu dieser Schicht darf die Knopftafel aufgehen.
static func grenze(stand: Spielstand, letzte: int, aufgedeckt: bool) -> int:
	return UEBERRASCHUNG - 1 if letzte >= UEBERRASCHUNG and gesperrt(stand, UEBERRASCHUNG, aufgedeckt) else letzte

## So viele Große Nieser hat jemand hinter sich, der gerade zum ersten Mal in dieser Schicht ankommt, und so viele höchstens, solange derselbe Riese schläft.
static func nieser_bei(bal: Balancing, nr: int) -> Vector2i:
	var l: Array = bal.roh["nieswurz"]["niesreiz_voll_nach_schicht"]
	var min_n := 0
	var max_n := 0
	for k in l.size():
		if int(l[k]) < nr:
			min_n = k + 1
		if int(l[k]) < bal.roh["schichten"].size() and int(bal.schicht(int(l[k]) + 1)["riese"]) <= int(bal.schicht(nr)["riese"]):
			max_n = k + 1
	return Vector2i(min_n, maxi(min_n, max_n))

## Alles, was man bis zu dieser Schicht üblicherweise hat. Was schon weiter ist, bleibt.
static func ausstatten(bal: Balancing, stand: Spielstand, bis: int, auch_spaetere := false) -> void:
	for u in bal.upgrades:
		var id: String = u["id"]
		if int(u["schicht"]) > bis or int(u.get("nach_nieser", 0)) > stand.nieser and not auch_spaetere:
			continue
		if u.has("wahlgruppe") and Kaeufe.gruppe_gekauft(bal, stand, u["wahlgruppe"]):
			continue # von einer Wahl hat man immer nur eine, umtauschen geht kostenlos
		var soll := 1 if Kaeufe.ist_einmalig(u) else Kaeufe.hoechststufe(bal, stand, id)
		stand.stufen[id] = maxi(Kaeufe.stufe(stand, id), soll)
	stand.letzter_knopf = stand.spielzeit

## Setzt den Stand an den frischen Anfang einer Schicht, mit allem, was man bis dahin hätte.
static func springen(bal: Balancing, stand: Spielstand, nr: int) -> void:
	var n := nieser_bei(bal, nr)
	stand.nieser = clampi(stand.nieser, n.x, n.y)
	stand.geschafft = nr - 1 # sonst wäre es eine alte Schicht: nur dünn eingestaubt, und sie ginge von selbst auf
	stand.lagen.clear()
	stand.feder = 0.0
	stand.feder_zeit = 0.0
	stand.angebote.clear()
	stand.auktionen.clear()
	stand.post.clear()
	stand.nachwirkung_wahl.clear()
	for p: String in stand.spieler:
		stand.spieler[p]["tank"] = []
	if nr == 1:
		stand.schicht_nr = 1
		stand.schicht_beginnen(bal, stand.spielerzahl_preis)
		stand.flaum = ""
		stand.glattrasur = {"beste": stand.glattrasur["beste"]} if stand.glattrasur.has("beste") else {}
		return
	stand.tiefste = maxi(stand.tiefste, nr)
	ausstatten(bal, stand, nr - 1)
	stand.durchbruch = true
	for k in range(2, nr + 1):
		stand.schicht_nr = k
		stand.lage_beginnen(bal, k)
		if k < nr:
			stand.lagen[k]["durchbruch"] = true
			stand.lagen[k]["geraeumt"] = stand.lagen[k]["noetig"]
	stand.geld = maxf(stand.geld, taschengeld(bal, nr))

## Die Hälfte aller neuen Knöpfe einer Schicht kann man gleich bezahlen.
static func taschengeld(bal: Balancing, nr: int) -> float:
	var summe := 0.0
	for u in bal.upgrades:
		if int(u["schicht"]) == nr and Kaeufe.ist_einmalig(u):
			summe += float(u["preis"])
	return roundf(summe * 0.5)

## Die ganze Knopftafel, so weit das Spiel gebaut ist
static func skilltree_voll(bal: Balancing, stand: Spielstand, bis: int) -> void:
	stand.tiefste = maxi(stand.tiefste, bis)
	var hoechstens := nieser_bei(bal, stand.schicht_nr).y # sonst läge auf einmal ein anderer Riese da
	for u in bal.upgrades:
		if int(u["schicht"]) <= bis:
			stand.nieser = maxi(stand.nieser, mini(hoechstens, int(u.get("nach_nieser", 0))))
	ausstatten(bal, stand, bis, true)

static func skilltree_leer(stand: Spielstand) -> void:
	stand.stufen.clear()
	stand.hoechst.clear()
	stand.umbauten.clear()
	stand.nieswurz.clear()
	for p: String in stand.spieler:
		stand.spieler[p]["wahl"] = {}
		stand.spieler[p]["tank"] = []

## Umbaubank und Nieswurz: alles, was es davon im Spiel schon gibt
static func extras_voll(bal: Balancing, stand: Spielstand, bis: int) -> void:
	for u: Dictionary in Umbau.liste(bal):
		if u["id"] in Umbau.GEBAUT and int(u["schicht"]) <= bis and not stand.umbauten.has(u["id"]):
			stand.umbauten.append(u["id"])
	for id: String in Nieser.BLUEHT:
		if not stand.nieswurz.has(id):
			stand.nieswurz.append(id)
	stand.stufen["umbaubank"] = maxi(1, Kaeufe.stufe(stand, "umbaubank"))
