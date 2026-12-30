class_name Spielstand
extends RefCounted
## Alles, was gespeichert wird. Keine Anzeige, keine 3D-Objekte.

const VERSION := 4

var geld := 0.0
var verdient := 0.0
var spielzeit := 0.0
var stufen: Dictionary = {}
var spieler: Dictionary = {}        # Profil -> {"wahl": {gruppe: id}, "tank": []}
var spielerzahl_preis := 1          # Koop-Faktor für Preise
var schicht_nr := 1                 # tiefste erreichte Schicht dieser Runde
var tiefste := 1                    # tiefste je betretene Schicht, davon hängt ab, was die Tafel verkauft
var geschafft := 0                  # tiefste je durchbrochene Schicht
var nieser := 0                     # Zahl der Großen Nieser
var runde_ab := 0.0                 # "verdient" beim Beginn dieser Runde
var umschlag := 0.0                 # Umzugsgeld, das noch im Kuvert auf dem Lagertisch steckt. 0 = genommen, zählt nie als verdient
var rocko: Dictionary = {}         # was bei Rocko für immer bleibt: takt_erklaert, grau_weg, autogramme (Anzahl), frisuren (Profil -> Nummer), angekommen
var groesster: Dictionary = {}     # was beim dritten Riesen für immer bleibt: angekommen, postkarte, telefon, blume, erinnerungen, tag (Lampe am Lager)
var himmel: Dictionary = {}         # Schicht 19: schnuppen (Anzahl), wuensche (Profil -> Liste), wetter, schaf ("", "klein", "gross"), flieger, regenbogen. Bleibt für immer
var hatschi_gesamt := 0             # alle je gefangenen Hatschis, davon hängt der Geldbonus ab
var hatschi_frei := 0               # noch nicht in den Nieswurz gesteckt
var nieswurz: Array[String] = []    # blühende Knoten
var hoechst: Dictionary = {}        # Stufenknopf -> höchste je erreichte Stufe
var letzter_knopf := 0.0            # Spielzeit, als zuletzt etwas Neues angenäht wurde
var perlmutt := 0                   # Perlmuttknöpfe, Währung für Umbauten
var umbauten: Array[String] = []    # gebaute Umbauten, bleiben für immer
var zeit_oben := 0.0                # so lange läuft Schicht 1 in dieser Runde schon
var bestzeit: Dictionary = {}       # Schicht -> schnellste Zeit in Sekunden (Zweiter Anlauf)
var nachwirkung: Array[String] = [] # Regeln dieser Runde
var nachwirkung_wahl: Array[String] = [] # drei gezogene, aus denen noch gewählt wird
var nacht_in := 600.0               # Sekunden bis zur nächsten T-Shirt-Nacht
var funde: Dictionary = {}          # Fundstück -> Anzahl
var feder := 0.0                    # Geld in der Uhrfeder (Schwungspeicher)
var feder_zeit := 0.0               # so lange spannt sie sich schon
var angebote: Array = []             # frische Funde, die noch auf ein H warten: [Kennung, Betrag, Restzeit]
var auktionen: Array = []            # laufende Versteigerungen: [Kennung, Betrag, Restzeit, Ausgang]
var basar: Dictionary = {}           # Angebot, Restzeit, Hüte für Schrubbi, Farben der Hütte, siehe basar.gd
var post: Array = []                # Flugpost: Funde auf dem Bauch, [Kennung, x, z]
var klammer := false                 # an Brunos Finger klebt eine Büroklammer, für immer
var milben := 0.0                    # so viele sind im Volk, wächst bis zur Zahl der Plätze (siehe milben.gd)
var goldschicht := 0                # diese alte Schicht hat der Goldene Staub für diese Runde vergoldet
var bruno_fertig := false           # Brunos Finale ist gesehen, aber Rocko war da noch zu
var andenken: Array[String] = []    # von jedem Riesen eines, siehe andenken.gd
var meister: Dictionary = {}         # Profil -> goldene Werkzeuge
var haus_licht: Array[int] = []      # Häuser der Milbenstadt, die je befreit wurden. Jedes gibt für immer Platz
var kitzel: Dictionary = {}         # Anzeige und Pause des Kitzelrauschs, siehe kitzel.gd
var salz: Dictionary = {}           # Schicht 9: Lied der Spieluhr, eingesaugte Kristalle dieser Runde
var glattrasur: Dictionary = {}     # glatte Felder, beste Einnahmen je Sekunde, Geld dieser Runde, siehe glattrasur.gd
var lagen: Dictionary = {}          # Schicht ab 2 -> Zustand, siehe lage_beginnen()
var fussel_gesamt := 0.0            # Zähler für die Statistik. Kommazahl: Ab Schicht 16 sind Mengen größer als jede ganze Zahl
var daneben := 0.0                  # so viel ging in Schicht 1 bis 3 neben die Mühle, -1 = der Stand ist älter als die Zählung

# --- Schicht 1 (Haardschungel) ---
var spielerzahl_menge := 1          # steht seit Beginn der Schicht fest
var geraeumt := 0.0
var gesamt := 0.0
var lose := 0                       # lose Fusseln beim Speichern
var haare_duenn: PackedFloat32Array = []   # Rest-Schnittpunkte, 0 = gefällt und liegt, -1 = weg
var haare_dick: PackedFloat32Array = []
var nester: PackedFloat32Array = []        # Rest-Fusseln, 0 = weg
var knopf_rot := false
var ereignisse: Dictionary = {}     # id -> true
var gelernt: Dictionary = {}        # welche Lehrzeilen schon erledigt sind, damit sie nach dem Laden nicht wiederkommen
var zeit_seit_sauger := -1.0
var durchbruch := false
var seit_nachrieseln := 0.0
var flaum := ""                     # gemähte Stellen, klein gepackt
var pflanzplan: Dictionary = {}     # wo beim Pflanzen etwas im Weg stand. Bleibt für die Runde gleich, sonst stünden die Haare nach dem Laden woanders

func schicht_beginnen(bal: Balancing, anzahl_spieler: int) -> void:
	spielerzahl_menge = anzahl_spieler
	spielerzahl_preis = anzahl_spieler
	var f := bal.koop_menge(anzahl_spieler) * Nieser.menge(bal, self, 1)
	var fest := bal.koop_menge(anzahl_spieler) * Nieser.festes(bal, self, 1)
	pflanzplan = {}
	geraeumt = 0.0
	gesamt = 0.0
	for name: String in bal.start()["objekte"]:
		var o := bal.objekt(name)
		gesamt += roundf(float(o["anzahl"]) * (fest if name == "haar_dick" else f)) * (float(o["fussel"]) + float(o.get("laesst_fallen_fussel", 0)))
	lose = int(roundf(float(bal.objekt("fussel_lose")["anzahl"]) * f))
	haare_duenn = _voll(bal, "haar_duenn", "schnittpunkte", f)
	haare_dick = _voll(bal, "haar_dick", "schnittpunkte", fest)
	nester = _voll(bal, "fusselnest", "fussel", f)
	ereignisse = {}
	zeit_seit_sauger = -1.0
	zeit_oben = 0.0
	durchbruch = false

## Bei den Riesen nach Bruno wächst oben nichts, der Nabel steht gleich offen.
func oben_leer() -> void:
	pflanzplan = {}
	geraeumt = 0.0
	gesamt = 0.0
	lose = 0
	haare_duenn = PackedFloat32Array()
	haare_dick = PackedFloat32Array()
	nester = PackedFloat32Array()
	ereignisse = {}
	zeit_seit_sauger = -1.0
	zeit_oben = 0.0
	durchbruch = true

func _voll(bal: Balancing, name: String, feld: String, f: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(roundf(float(bal.objekt(name)["anzahl"]) * f)))
	a.fill(maxf(1.0, float(bal.objekt(name)[feld])))
	return a

## Tausende Haare als kurzer Text: s steht, l liegt, w weg.
static func _packen(a: PackedFloat32Array) -> String:
	var b := PackedByteArray()
	b.resize(a.size())
	for i in a.size():
		b[i] = 115 if a[i] > 0.0 else (108 if a[i] == 0.0 else 119)
	return b.get_string_from_ascii()

static func _auspacken(t: String) -> PackedFloat32Array:
	var b := t.to_ascii_buffer()
	var a := PackedFloat32Array()
	a.resize(b.size())
	for i in b.size():
		a[i] = 1.0 if b[i] == 115 else (0.0 if b[i] == 108 else -1.0)
	return a

## Legt eine Schicht ab Nummer 2 frisch an. Die Welt füllt Masse und Brocken selbst ein und meldet sie beim Speichern.
func lage_beginnen(bal: Balancing, nr: int) -> void:
	lagen[nr] = {"geraeumt": 0.0, "noetig": float(bal.schicht(nr)["masse"]) * bal.koop_menge(spielerzahl_preis) * Nieser.menge(bal, self, nr), "spieler": spielerzahl_preis,
		"verdient": 0.0, "zeit": 0.0, "durchbruch": false, "welt": {}, "menge": Nieser.menge(bal, self, nr), "fest": Nieser.festes(bal, self, nr)}

## Vor dem Nieser und beim Laden: Wie weit war jeder Stufenknopf schon?
func hoechste_merken(bal: Balancing) -> void:
	for id: String in stufen:
		if bal.nach_id.has(id) and not Kaeufe.ist_einmalig(bal.nach_id[id]):
			hoechst[id] = maxi(int(hoechst.get(id, 0)), int(stufen[id]))

## Nur was Preise bestimmt, für Proberechnungen.
func uebernehmen_fuer_preise(s: Spielstand) -> void:
	stufen = s.stufen.duplicate()
	hoechst = s.hoechst
	spielerzahl_preis = s.spielerzahl_preis
	schicht_nr = s.schicht_nr
	tiefste = s.tiefste
	nieser = s.nieser
	spielzeit = s.spielzeit
	letzter_knopf = s.letzter_knopf

func schichtzeit() -> float:
	return zeit_oben if schicht_nr == 1 else float(lage()["zeit"])

func lage() -> Dictionary:
	return lagen.get(schicht_nr, {})

## Fortschritt der tiefsten Schicht, 0 bis 1. 1 = bereit für den Durchbruch
func anteil(bal: Balancing) -> float:
	if schicht_nr >= 2:
		return clampf(float(lage()["geraeumt"]) / maxf(1.0, float(lage()["noetig"])), 0.0, 1.0)
	return clampf(geraeumt / maxf(1.0, gesamt * Nieser.oeffnet_bei(bal, self)), 0.0, 1.0)

func geraeumt_buchen(nr: int, menge: float) -> void:
	if nr <= 1:
		geraeumt += menge
	elif lagen.has(nr):
		lagen[nr]["geraeumt"] += menge

## Ist die tiefste Schicht schon durchbrochen? Nur so bei der letzten, die es im Spiel bisher gibt.
func unten_offen() -> bool:
	return durchbruch if schicht_nr <= 1 else bool(lage()["durchbruch"])

func spieler_daten(profil: String) -> Dictionary:
	if not spieler.has(profil):
		spieler[profil] = {"wahl": {}, "tank": []}
	return spieler[profil]

func als_daten() -> Dictionary:
	return {
		"version": VERSION, "geld": geld, "verdient": verdient, "spielzeit": spielzeit,
		"stufen": stufen.duplicate(), "spieler": spieler.duplicate(true),
		"spielerzahl_preis": spielerzahl_preis, "schicht_nr": schicht_nr, "fussel_gesamt": fussel_gesamt,
		"tiefste": tiefste, "geschafft": geschafft, "runde_ab": runde_ab, "umschlag": umschlag, "rocko": rocko.duplicate(true), "groesster": groesster.duplicate(true), "daneben": daneben, "hatschi_gesamt": hatschi_gesamt, "hatschi_frei": hatschi_frei, "himmel": himmel.duplicate(true),
		"nieswurz": Array(nieswurz), "hoechst": hoechst.duplicate(),
		"gelernt": gelernt.duplicate(), "nieser": nieser, "letzter_knopf": letzter_knopf, "perlmutt": perlmutt, "umbauten": Array(umbauten), "bestzeit": _bestzeit_text(), "zeit_oben": snappedf(zeit_oben, 0.1), "nachwirkung": Array(nachwirkung), "nachwirkung_wahl": Array(nachwirkung_wahl), "nacht_in": snappedf(nacht_in, 0.1), "kitzel": kitzel.duplicate(), "glattrasur": glattrasur.duplicate(true), "salz": salz.duplicate(true), "funde": funde.duplicate(), "feder": feder, "feder_zeit": snappedf(feder_zeit, 0.1), "angebote": angebote.duplicate(true), "auktionen": auktionen.duplicate(true), "basar": basar.duplicate(true), "post": post.duplicate(true), "klammer": klammer, "milben": snappedf(milben, 0.01), "haus_licht": Array(haus_licht), "goldschicht": goldschicht, "bruno_fertig": bruno_fertig, "andenken": Array(andenken), "meister": meister.duplicate(true), "lagen": _lagen_text(),
		"schicht1": {
			"spielerzahl_menge": spielerzahl_menge, "geraeumt": geraeumt, "gesamt": gesamt, "lose": lose,
			"haare_duenn": _packen(haare_duenn), "haare_dick": Array(haare_dick), "nester": Array(nester),
			"knopf_rot": knopf_rot, "ereignisse": ereignisse.duplicate(), "zeit_seit_sauger": zeit_seit_sauger,
			"durchbruch": durchbruch, "seit_nachrieseln": seit_nachrieseln,
			"flaum": flaum, "pflanzplan": pflanzplan.duplicate(true),
		},
	}

func _bestzeit_text() -> Dictionary:
	var aus := {}
	for nr: int in bestzeit:
		aus[str(nr)] = snappedf(bestzeit[nr], 0.1)
	return aus

func _lagen_text() -> Dictionary:
	var aus := {}
	for nr: int in lagen:
		aus[str(nr)] = (lagen[nr] as Dictionary).duplicate(true)
	return aus

static func aus_daten(d: Dictionary) -> Spielstand:
	var s := Spielstand.new()
	s.geld = float(d.get("geld", 0.0))
	s.verdient = float(d.get("verdient", 0.0))
	s.spielzeit = float(d.get("spielzeit", 0.0))
	for id: String in d.get("stufen", {}):
		s.stufen[id] = int(d["stufen"][id])
	s.spieler = (d.get("spieler", {}) as Dictionary).duplicate(true)
	s.spielerzahl_preis = int(d.get("spielerzahl_preis", 1))
	s.schicht_nr = int(d.get("schicht_nr", 1))
	s.tiefste = int(d.get("tiefste", s.schicht_nr))
	s.geschafft = int(d.get("geschafft", s.schicht_nr - 1))
	s.runde_ab = float(d.get("runde_ab", 0.0))
	s.umschlag = float(d.get("umschlag", 0.0))
	s.rocko = (d.get("rocko", {}) as Dictionary).duplicate(true)
	s.groesster = (d.get("groesster", {}) as Dictionary).duplicate(true)
	s.daneben = float(d.get("daneben", -1.0))
	s.himmel = (d.get("himmel", {}) as Dictionary).duplicate(true)
	s.hatschi_gesamt = int(d.get("hatschi_gesamt", 0))
	s.hatschi_frei = int(d.get("hatschi_frei", 0))
	s.nieswurz.assign(d.get("nieswurz", []))
	for id: String in d.get("hoechst", {}):
		s.hoechst[id] = int(d["hoechst"][id])
	s.fussel_gesamt = float(d.get("fussel_gesamt", 0.0))
	s.nieser = int(d.get("nieser", 0))
	s.letzter_knopf = float(d.get("letzter_knopf", 0.0))
	s.perlmutt = int(d.get("perlmutt", 0))
	s.umbauten.assign(d.get("umbauten", []))
	s.nachwirkung.assign(d.get("nachwirkung", []))
	s.nachwirkung_wahl.assign(d.get("nachwirkung_wahl", []))
	for nr: String in d.get("bestzeit", {}):
		s.bestzeit[int(nr)] = float(d["bestzeit"][nr])
	s.zeit_oben = float(d.get("zeit_oben", d.get("spielzeit", 0.0)))
	s.nacht_in = float(d.get("nacht_in", 600.0))
	s.feder = float(d.get("feder", 0.0))
	s.feder_zeit = float(d.get("feder_zeit", 0.0))
	s.angebote = (d.get("angebote", []) as Array).duplicate(true)
	s.auktionen = (d.get("auktionen", []) as Array).duplicate(true)
	s.basar = (d.get("basar", {}) as Dictionary).duplicate(true)
	s.post = (d.get("post", []) as Array).duplicate(true)
	s.klammer = bool(d.get("klammer", false))
	s.milben = float(d.get("milben", 0.0))
	s.goldschicht = int(d.get("goldschicht", 0))
	s.bruno_fertig = bool(d.get("bruno_fertig", false))
	s.andenken.assign(d.get("andenken", []))
	s.meister = (d.get("meister", {}) as Dictionary).duplicate(true)
	for nr: Variant in d.get("haus_licht", []):
		s.haus_licht.append(int(nr))
	s.kitzel = (d.get("kitzel", {}) as Dictionary).duplicate()
	s.glattrasur = (d.get("glattrasur", {}) as Dictionary).duplicate(true)
	s.salz = (d.get("salz", {}) as Dictionary).duplicate(true)
	for id: String in d.get("funde", {}):
		s.funde[id] = int(d["funde"][id])
	for nr: String in d.get("lagen", {}):
		s.lagen[int(nr)] = (d["lagen"][nr] as Dictionary).duplicate(true)
	var a: Dictionary = d.get("schicht1", {})
	s.spielerzahl_menge = int(a.get("spielerzahl_menge", 1))
	s.geraeumt = float(a.get("geraeumt", 0.0))
	s.gesamt = float(a.get("gesamt", 0.0))
	s.lose = int(a.get("lose", 0))
	s.haare_duenn = _auspacken(str(a.get("haare_duenn", "")))
	s.haare_dick = PackedFloat32Array(a.get("haare_dick", []))
	s.nester = PackedFloat32Array(a.get("nester", []))
	s.knopf_rot = bool(a.get("knopf_rot", false))
	s.ereignisse = (a.get("ereignisse", {}) as Dictionary).duplicate()
	s.zeit_seit_sauger = float(a.get("zeit_seit_sauger", -1.0))
	s.durchbruch = bool(a.get("durchbruch", false))
	s.seit_nachrieseln = float(a.get("seit_nachrieseln", 0.0))
	s.flaum = str(a.get("flaum", ""))
	s.pflanzplan = (a.get("pflanzplan", {}) as Dictionary).duplicate(true)
	s.gelernt = (d.get("gelernt", {}) as Dictionary).duplicate()
	return s
