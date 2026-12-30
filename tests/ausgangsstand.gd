class_name Ausgangsstand
extends RefCounted
## Der übliche Besitz zu Beginn einer Schicht, wie ihn der automatische Spieler beim Durchbruch davor hat.

const MIT_1 := ["handsauger", "motor", "tank", "mahlwerk", "schuhe", "rasierer", "klinge", "schwung", "grosses_maul", "duese_breit", "schwungmasse"]

const MIT_2 := {"motor": 5, "tank": 5, "mahlwerk": 6, "klinge": 6, "schwungmasse": 2, "fusselharke": 1, "rucksacksauger": 1, "saugerklasse": 7, "druckkessel": 4, "handpresse": 1, "wollsocken": 1,
	"goldene_fusseln": 1, "zweiter_fangtrichter": 1, "haarliane": 1, "gegenstrom": 1, "spuernase": 1, "zweite_stimme": 1, "sogschweif": 1, "hungriger_bauch": 1, "lawinenspalter": 1}

## nach dem ersten Großen Nieser und der zweiten, schnellen Runde durch Schicht 1 bis 3
const MIT_3 := {"mahlwerk": 9, "motor": 7, "schuhe": 2, "tank": 7, "klinge": 11, "saugerklasse": 14, "druckkessel": 7, "presslufthammer": 1, "breitmeissel": 1, "sprengbrause": 1, "doppelsprung": 1, "zuckeradern": 1,
	"feuerring": 1, "glueckskeks": 1, "fundalbum": 1, "hamsterbacken": 1, "kruemelsieb": 1, "chips_schlitten": 1, "pfefferkanone": 1, "rotzrakete": 1, "schwerer_schwung": 1}

## nach dem Schlammsee, wie der automatische Spieler unten ankommt
const MIT_4 := {"dicker_schaum": 1, "druckkessel": 10, "fusselangel": 1, "kicherpunkte": 1, "kitzelfeder": 1, "klinge": 14, "kronkorken_boot": 1, "mahlwerk": 12, "motor": 8, "robotertakt": 2, "saugerklasse": 21, "saugmobil": 1, "schaumkanone": 1, "schrubbi": 1, "seifenblasen": 1, "tank": 8, "tauchpumpe": 1, "troepfchenlupe": 1}

## nach dem zweiten Großen Nieser und noch einmal hinunter, wie der automatische Spieler in der Fundgrube ankommt
const MIT_5 := {"antihaft_duese": 1, "blasenflug": 1, "druckkessel": 13, "eiskratzer_fuer_schrubbi": 1, "eisnebel": 1, "frostsprueher": 1, "kaugummi_trampolin": 1, "klinge": 19, "laengeres_lachen": 1, "magnet": 1, "mahlwerk": 15, "motor": 9, "robotertakt": 3, "rueckspuelung": 1, "saugerklasse": 32, "schlammkugeln": 1, "schrubbine": 1, "selbstpresser": 1, "splitterkette": 1, "superpresse": 1, "tank": 9, "ueberraschungskugel": 1, "umbaubank": 1, "zweiter_anlauf": 1}

## nach der Fundgrube, wie der automatische Spieler in die Milbenstadt fällt
const MIT_6 := {"angelhaken": 1, "bauchtrommel": 1, "deo_rakete": 1, "doppelter_boden": 1, "druckkessel": 15, "greifstrahl": 1, "klinge": 22, "mahlwerk": 17, "motor": 11, "muenzkanone": 1, "robotertakt": 4, "roentgenbrille": 1, "saugerklasse": 35, "schatzkarte": 1, "schleimrutsche": 1, "schrubbis_spuernase": 1, "schwungspeicher": 1, "tank": 11, "versteigerung": 1, "walfischmaul": 1}

## nach dem dritten Großen Nieser und noch einmal hinunter bis durch die Milbenstadt (Stufen aus tests/simulation.py)
const MIT_7 := {"auftraege": 1, "basar": 1, "druckkessel": 15, "flugpost": 1, "kitzelchor": 1, "klinge": 23, "laufrad_motor": 1, "mahlwerk": 19, "milbenarche": 1, "milbenbahn": 1, "milbenhaeuser": 2, "milbenkinder": 1, "milbenmuehle": 1, "milbenpfeife": 1, "motor": 11, "nachtschicht": 1, "reitmilbe": 1, "robotertakt": 4, "saugerklasse": 40, "tank": 11, "zunft_der_graeber": 1, "zunft_der_haendler": 1, "zunft_der_traeger": 1}

## nach den Schloten und der Salzkathedrale. Aus dem Rechenmodell (tests/simulation.py), bis der automatische Spieler dort war
const MIT_9 := {"laserpointer": 1, "taschenspiegel": 1, "kristallsegel": 1, "prisma": 1, "schlund": 1, "lichtmuehle": 1, "glaeserner_ton": 1, "regenbogenfussel": 1, "kristalltank": 1, "leuchtmilben": 1, "lachtraenen": 1, "kristallspieluhr": 1, "niesmuehle": 1, "nasenhaar_peitsche": 1, "saugerklasse": 55, "klinge": 31, "mahlwerk": 24, "druckkessel": 22, "motor": 14, "tank": 14, "robotertakt": 7, "milbenhaeuser": 6}
## nach den Pupsschloten, wie der automatische Spieler zwischen die Salzkristalle fällt (Stufen aus tests/simulation.py)
const MIT_8 := {"bohnenkanone": 1, "der_grosse_rums": 1, "druckkessel": 18, "gasballon": 1, "gasmasken": 1, "glutpresse": 1, "kettenreaktion": 1, "klinge": 28, "lachgas": 1, "laufsauger": 1, "mahlwerk": 21, "milbenhaeuser": 4, "motor": 13, "nachbrenner": 1, "robotertakt": 6, "russdiamanten": 1, "saugerklasse": 47, "schlotsurfen": 1, "tank": 13, "zuender": 1}

static func setzen(nr: int, geld := -1.0) -> void:
	var st := Spiel.stand
	if nr >= 18:
		wolken(nr)
		if geld >= 0.0:
			st.geld = geld
		return
	if nr >= 17:
		groesster()
		if geld >= 0.0:
			st.geld = geld
		return
	if nr == 15:
		festival(geld)
		return
	if nr >= 11:
		rocko()
		if nr >= 12:
			moor(geld if nr == 12 else -1.0)
		if nr >= 13:
			ring(geld if nr == 13 else -1.0)
		if nr >= 16:
			ohrwurm(geld)
		return
	for id: String in MIT_1:
		st.stufen[id] = int(Spiel.bal.nach_id[id]["stufen"])
	if nr >= 3:
		for id: String in MIT_2:
			st.stufen[id] = MIT_2[id]
	if nr >= 4:
		for id: String in MIT_3:
			st.stufen[id] = MIT_3[id]
		st.nieser = 1
	if nr >= 5:
		for id: String in MIT_4:
			st.stufen[id] = MIT_4[id]
	if nr >= 6:
		for id: String in MIT_5:
			st.stufen[id] = MIT_5[id]
		st.nieser = 2
	if nr >= 7:
		for id: String in MIT_6:
			st.stufen[id] = MIT_6[id]
	if nr >= 8:
		for id: String in MIT_7:
			st.stufen[id] = MIT_7[id]
		st.nieser = 3
		st.hatschi_gesamt = 51
		st.nieswurz.assign(["nachwirkung", "offene_falten", "taschentuch", "warm_angezogen"])
		st.milben = 765.0
		st.haus_licht.assign(range(60))
	for q in [[9, MIT_8], [10, MIT_9]]:
		if nr >= int(q[0]):
			for id: String in q[1]:
				st.stufen[id] = q[1][id]
	if nr >= 10:
		st.nieser = 4
		st.milben = 3873.0
		st.hatschi_gesamt = 135
		st.nieswurz.assign(["goldener_staub", "nachwirkung", "offene_falten", "taschentuch", "warm_angezogen", "zweite_tasche"])
	st.durchbruch = true
	st.schicht_nr = nr
	st.geschafft = nr - 1
	st.tiefste = nr
	st.geld = geld if geld >= 0.0 else {2: 5300.0, 3: 60000.0, 4: 6.6e6, 5: 4.84e8, 6: 3.73e10, 7: 1.57e11, 8: 4.65e13, 9: 5.56e15, 10: 9.0e17}.get(nr, 0.0)
	for k in range(2, nr + 1):
		st.lage_beginnen(Spiel.bal, k)
		st.lagen[k]["durchbruch"] = k < nr

## Stufenknöpfe vor dem fünften Nieser, wie sie tests/simulation.py nach Schicht 10 rechnet
const VOR_ROCKO := {"motor": 15, "tank": 15, "mahlwerk": 26, "schuhe": 2, "klinge": 35, "schwungmasse": 2, "saugerklasse": 60, "druckkessel": 23, "robotertakt": 8, "milbenhaeuser": 8}
const NICHT_GEKAUFT := ["duese_lang", "spitzmeissel", "flutschaum", "eislanze", "magnetsturm", "knallfroesche", "brennglas", "riesenruessel", "brunos_dank", "umzugskiste"]
const NIESWURZ := ["warm_angezogen", "taschentuch", "offene_falten", "muskelgedaechtnis", "nachwirkung", "zweite_tasche", "goldener_staub"]

## Schicht 10 ist geschafft, der fünfte Nieser bringt alle zu Rocko. geht über die echten Regeln der neuen Runde.
static func rocko(mit_nieswurz := true) -> void:
	var st := Spiel.stand
	st.stufen.clear()
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) <= 10 and Kaeufe.ist_einmalig(u) and u["id"] not in NICHT_GEKAUFT:
			st.stufen[u["id"]] = 1
	st.stufen.merge(VOR_ROCKO)
	st.nieser = 4
	st.geschafft = 10
	st.tiefste = 10
	st.schicht_nr = 10
	st.lage_beginnen(Spiel.bal, 10)
	st.hatschi_gesamt = 222
	st.milben = 34855.0
	for k in int(Spiel.bal.schicht(7)["brocken"][2]["anzahl"]):
		st.haus_licht.append(k)
	if mit_nieswurz:
		st.nieswurz.assign(NIESWURZ)
	for nr: int in Fundstuecke.ARTEN: # nach sechseinhalb Stunden ist das Album fast voll
		if nr <= 10:
			for a: Array in Fundstuecke.ARTEN[nr]:
				st.funde[a[0]] = 1
	st.umbauten.assign(["eislawine", "splitterschlag", "milben_mineure"])
	st.spielzeit = 6.53 * 3600.0
	Nieser.neue_runde(Spiel.bal, st)
	st.rocko["angekommen"] = true
	st.nachwirkung_wahl.clear() # die Wäscheleine wartet sonst auf eine Wahl

const VOR_MOOR := {"motor": 16, "tank": 16, "klinge": 38, "mahlwerk": 29, "schwungmasse": 2, "schuhe": 2, "saugerklasse": 67, "druckkessel": 25, "robotertakt": 9, "milbenhaeuser": 11}

## Was der automatische Spieler in Schicht 11 kauft, dann der Durchbruch ins Glitzermoor
static func moor(geld := -1.0) -> void:
	var st := Spiel.stand
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) == 11 and Kaeufe.ist_einmalig(u) and not u.has("nach_nieser"):
			st.stufen[u["id"]] = 1
	for id: String in ["brunos_dank", "umzugskiste"]: # die beiden Knöpfe nach dem fünften Nieser
		st.stufen[id] = 1
	st.stufen.merge(VOR_MOOR, true)
	st.lagen[11]["durchbruch"] = true
	st.schicht_nr = 12
	st.geschafft = 11
	st.tiefste = 12
	st.lage_beginnen(Spiel.bal, 12)
	st.geld = geld if geld >= 0.0 else 2.3e20
	st.milben = 118000.0
	st.spielzeit = 7.03 * 3600.0
	st.letzter_knopf = st.spielzeit
	st.umschlag = 0.0

const VOR_OHRWURM := {"motor": 21, "tank": 21, "klinge": 52, "mahlwerk": 38, "schwungmasse": 2, "schuhe": 2, "saugerklasse": 94, "druckkessel": 34, "robotertakt": 13, "milbenhaeuser": 19}

## Nach den Schichten 12 bis 15 und dem siebten Großen Nieser: Man fällt durch die letzte Falte zum Ohrwurm (Stufen aus tests/simulation.py)
static func ohrwurm(geld := -1.0) -> void:
	var st := Spiel.stand
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) in [12, 13, 14, 15] and Kaeufe.ist_einmalig(u) and not u.has("nach_nieser"):
			st.stufen[u["id"]] = 1
	st.stufen.merge(VOR_OHRWURM, true)
	for nr in range(12, 16):
		if not st.lagen.has(nr):
			st.lage_beginnen(Spiel.bal, nr)
		st.lagen[nr]["durchbruch"] = true
	st.schicht_nr = 16
	st.geschafft = 15
	st.tiefste = 16
	st.lage_beginnen(Spiel.bal, 16)
	st.nieser = 7
	st.hatschi_gesamt = maxi(st.hatschi_gesamt, 1001)
	st.nieswurz.assign(["goldener_staub", "kitzelgedaechtnis", "muskelgedaechtnis", "nachwirkung", "offene_falten", "taschentuch", "treue_milben", "warm_angezogen", "zweite_tasche", "zwillingsbrocken"])
	st.geld = geld if geld >= 0.0 else 5.8e26
	st.milben = 2.4e7
	st.spielzeit = 9.72 * 3600.0
	st.letzter_knopf = st.spielzeit

## Schicht 12, der sechste Nieser und der schnelle Weg zurück, wie ihn tests/simulation.py rechnet
const VOR_RING := {"motor": 18, "tank": 18, "klinge": 43, "mahlwerk": 32, "schwungmasse": 2, "schuhe": 2, "saugerklasse": 75, "druckkessel": 29, "robotertakt": 10, "milbenhaeuser": 13}

static func ring(geld := -1.0) -> void:
	var st := Spiel.stand
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) == 12 and Kaeufe.ist_einmalig(u): # auch die beiden Knöpfe nach dem sechsten Nieser
			st.stufen[u["id"]] = 1
	st.stufen.merge(VOR_RING, true)
	st.umbauten.append("discolaser")
	st.nieser = 6
	st.hatschi_gesamt = 466
	st.nieswurz.append_array(["kitzelgedaechtnis", "zwillingsbrocken"])
	st.rocko["buehnenkugel"] = true
	st.lagen[12]["durchbruch"] = true
	st.schicht_nr = 13
	st.geschafft = 12
	st.tiefste = 13
	st.lage_beginnen(Spiel.bal, 13)
	st.geld = geld if geld >= 0.0 else 2.9e22
	st.milben = 265000.0
	st.spielzeit = 7.76 * 3600.0
	st.letzter_knopf = st.spielzeit

## Stufenknöpfe vor dem achten Nieser, wie sie tests/simulation.py nach Schicht 16 rechnet
const VOR_GROESSTEM := {"motor": 23, "tank": 23, "mahlwerk": 41, "schuhe": 2, "klinge": 57, "schwungmasse": 2, "saugerklasse": 101, "druckkessel": 38, "robotertakt": 15, "milbenhaeuser": 22}
const NICHT_GEKAUFT_2 := ["duese_lang", "spitzmeissel", "flutschaum", "eislanze", "magnetsturm", "knallfroesche", "brennglas", "riesenruessel", "hoher_ton", "duett", "abschiedstour", "autogramm"]
const NIESWURZ_2 := ["warm_angezogen", "taschentuch", "offene_falten", "muskelgedaechtnis", "nachwirkung", "zweite_tasche", "goldener_staub", "fruehstart", "kitzelgedaechtnis", "ewiger_schwung", "treue_milben", "doppelte_nachwirkung", "zwillingsbrocken"]

## Schicht 16 ist geschafft, der achte Nieser bringt alle zum dritten Riesen. Der Umschlag liegt noch zu, die Klingel hat schon geläutet.
static func groesster(mit_nieswurz := true) -> void:
	var st := Spiel.stand
	rocko(false)
	st.stufen.clear()
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) <= 16 and Kaeufe.ist_einmalig(u) and u["id"] not in NICHT_GEKAUFT_2:
			st.stufen[u["id"]] = 1
	st.stufen.merge(VOR_GROESSTEM, true)
	st.nieser = 7
	st.geschafft = 16
	st.tiefste = 16
	st.schicht_nr = 16
	st.lage_beginnen(Spiel.bal, 16)
	st.hatschi_gesamt = 1938
	st.milben = 2.7e7
	st.nieswurz.clear()
	if mit_nieswurz:
		st.nieswurz.assign(NIESWURZ_2)
	st.perlmutt = 14
	st.daneben = 1234.0
	st.spielzeit = 10.53 * 3600.0
	Nieser.neue_runde(Spiel.bal, st)
	st.groesster["angekommen"] = true
	st.nachwirkung_wahl.clear()

## Je Schicht: Geld, Milben, Stufenknöpfe. Aus messungen/ausgangsstand-16-bis-21.md im Projektordner (30.12., 22:05)
const VOR_WOLKEN := {
	18: [1.6e30, 1.8e8, {"motor": 23, "tank": 23, "mahlwerk": 43, "schuhe": 2, "klinge": 59, "schwungmasse": 2, "saugerklasse": 107, "druckkessel": 39, "robotertakt": 16, "milbenhaeuser": 24}],
	19: [8.1e31, 3.3e9, {"motor": 25, "tank": 25, "mahlwerk": 46, "schuhe": 2, "klinge": 63, "schwungmasse": 2, "saugerklasse": 115, "druckkessel": 43, "robotertakt": 17, "milbenhaeuser": 26}],
	20: [2.7e34, 1.1e10, {"motor": 27, "tank": 27, "mahlwerk": 49, "schuhe": 2, "klinge": 67, "schwungmasse": 2, "saugerklasse": 122, "druckkessel": 46, "robotertakt": 19, "milbenhaeuser": 29}]}

static func wolken(nr := 19) -> void:
	groesster()
	var st := Spiel.stand
	var vor: Array = VOR_WOLKEN[clampi(nr, 18, 20)]
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) < nr and Kaeufe.ist_einmalig(u) and u["id"] not in NICHT_GEKAUFT_2 and u["id"] != "kratzen":
			st.stufen[u["id"]] = 1
	st.stufen.merge(vor[2], true)
	st.nieser = 8 if nr < 19 else 9
	st.hatschi_gesamt = 1938 if nr < 19 else 4505
	if nr >= 19 and "dritter_slot" not in st.nieswurz:
		st.nieswurz.append("dritter_slot")
	st.milben = vor[1]
	st.geld = vor[0]
	st.umschlag = 0.0 # das Umzugsgeld ist längst ausgegeben
	st.spielzeit = 12.01 * 3600.0
	st.durchbruch = true
	st.geschafft = nr - 1
	st.tiefste = nr
	st.schicht_nr = nr
	for k in range(17, nr + 1):
		st.lage_beginnen(Spiel.bal, k)
		st.lagen[k]["durchbruch"] = k < nr

## Danach: Umschlag genommen, Loch und alle bekannten Stufen gekauft, wie nach den ersten zwei Minuten
static func eingerichtet() -> void:
	var b := Spiel.bal
	var st := Spiel.stand
	Spiel._umschlag_anfragen()
	st.tiefste = 17
	st.stufen["schwarzes_loch_im_beutel"] = 1
	for r: Array in Nieser.bezahlbar(b, st):
		st.geld -= float(r[1])
		st.stufen[r[0]] = Kaeufe.stufe(st, r[0]) + 1
	Spiel._werte_puffer.clear()

const VOR_FESTIVAL := {"motor": 20, "tank": 20, "klinge": 50, "mahlwerk": 37, "saugerklasse": 89, "druckkessel": 33, "robotertakt": 13, "milbenhaeuser": 18, "schwungmasse": 2, "schuhe": 2}
const NIESWURZ_7 := ["kitzelgedaechtnis", "zwillingsbrocken", "treue_milben"]

## Schicht 13 und 14 sind geschafft, der siebte Nieser ist vorbei und der Weg zurück auch. Zahlen aus tests/simulation.py.
static func festival(geld := -1.0) -> void:
	rocko()
	moor()
	var st := Spiel.stand
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) in [12, 13, 14] and Kaeufe.ist_einmalig(u) and u["id"] not in ["hoher_ton", "backgroundchor"]:
			st.stufen[u["id"]] = 1
	for id: String in ["schalldaempfer", "buehnennebel", "tourkoffer"]: # die Knöpfe nach dem sechsten und siebten Nieser
		st.stufen[id] = 1
	st.stufen.merge(VOR_FESTIVAL, true)
	for id: String in NIESWURZ_7:
		if id not in st.nieswurz:
			st.nieswurz.append(id)
	if "discolaser" not in st.umbauten:
		st.umbauten.append("discolaser")
	st.nieser = 7
	st.hatschi_gesamt = 1001
	st.hatschi_frei = 0
	st.milben = 2.0e6
	for k in range(12, 16):
		st.lage_beginnen(Spiel.bal, k)
		st.lagen[k]["durchbruch"] = k < 15
	st.schicht_nr = 15
	st.geschafft = 14
	st.tiefste = 15
	st.geld = geld if geld >= 0.0 else 3.0e25
	st.spielzeit = 8.98 * 3600.0
	st.letzter_knopf = st.spielzeit
	st.umschlag = 0.0
	st.rocko["buehnenkugel"] = true
