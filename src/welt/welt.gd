class_name Welt
extends Node3D
## Setzt den Bauch zusammen und verbindet Regeln (Spiel) mit allem Sichtbaren.
## Alle Netzaufrufe rund um Fusseln, Haare und Nester stehen hier.

signal hinweis(text: String)
signal einblendung(titel: String, unter: String)
signal eingetaucht                 # das Bild versinkt kurz im Schlamm
signal geplatzt                    # die Riesenblase klebt am Visier
signal gelacht                     # der Kitzelrausch beginnt
signal knopf_da
signal ich_da(s: Spieler)          # der eigene Spieler steht
signal verrusst                    # zu nah an der Haarspray-Fackel gestanden

const SAAT := 20261230
const HAARE_FEST: Array[Vector2] = [Vector2(-9.0, 37.0), Vector2(-22.0, 29.0), Vector2(24.0, 30.0), Vector2(-13.0, 39.0), Vector2(14.5, 39.5)] # hier steht immer ein dickes Haar; alle anderen halten Abstand
const LUPE := deg_to_rad(9.0)      # so breit ist die Mitte, in der die Tröpfchenlupe wirkt

var gelaende := Gelaende.new()
var fusselfeld := Fusselfeld.new()
var beifussel := Beifussel.new()
var haarfeld := Haarfeld.new()
var flaum := Flaum.new()
var nester := Nester.new()
var muehle := Muehle.new()
var lager := Lager.new()
var pfropf := Haarpfropf.new()
var lianen := Haarliane.new()
var effekte := Effekte.new()
var sogklang := Sogklang.new(self)
var kulisse := Kulisse.new()
var kanone := Pfefferkanone.new()
var anfall := Niesanfall.new()
var nieswurz := Nieswurzbeet.new()
var bank := Umbaubank.new()
var stoppuhr := Stoppuhr.new()
var leine := Waescheleine.new()
var reitmilbe := Reitmilbe.new()
var blickwahl := Blickwahl.new(self)
var finale := Finale.new()
var seilbahn := Milbenbahn.new()
var rakete := Rotzrakete.new()
var haken := Angelhaken.new()
var schrubbi := Schrubbi.new()
var volk := Milbenvolk.new()
var kitzel := Kitzelrausch.new()
var torte := Tortenwurf.new()       # Brunos Dank, erst beim nächsten Riesen
var nacht := Shirtnacht.new()
var glatthaut := Glatthaut.new()
var takt := Taktgefuehl.new()      # Rockos Herzschlag, bei Bruno still
var surfen := Crowdsurfen.new()
var dive := Stagedive.new()
var glocke := Glocke.new()          # Glockenschlag, ab Schicht 13 überall
var foen := Foenwind.new()
var kreisel := Wicklerkreisel.new()
var box := Verstaerkerbox.new()
var traeume := Traeume.new()       # nur beim dritten Riesen, statt Takt und Finger
var schnuppen := Sternschnuppen.new()
var himmelslager := Himmelslager.new() # Regenmühle, Barometer und schwarzes Schaf aus Schicht 19
var hatschis: Hatschis             # nur kurz nach einem Nieser da
var schichtwelt: Schichtwelt       # ab Schicht 2: alles im offenen Nabel
var vorwarnung := 0.0              # Sekunden, in denen die Zielanzeige vor dem Knurren zittert
var spieler: Dictionary = {}       # Kennung -> Spieler
var ich: Spieler
var autospieler: Object = null     # gesetzt, wenn ein Test spielt

var _hindernisse: Array[Vector3] = [] # x, Radius, z
var _plan_hart: Array[Vector3] = []  # dasselbe, wie es beim ersten Pflanzen der Runde war
var _plan_frei: Array[Vector3] = []
var _dicke_gefaellt := 0
var _knopf: Node3D
var _knopf_ort := Vector3.ZERO
var _lage_uhr := 0.0
var _schnitt_puffer: Dictionary = {}
var _schnitt_uhr := 0.0
var _knurr := 0.0
var _knurr_soll := 0.0
var _schnarch := 0.0
var _knick_uhr := 0.0
var _schluerf_uhr := 0.0
var _fall_rest := 0.0
var haare_gefaellt := 0            # zählt nur diese Sitzung, für die Erklärtexte
var haare_gesaugt := 0

func _ready() -> void:
	_nachwirkung_anwenden()
	Spiel.nachwirkung_gewaehlt.connect(func(_id: String) -> void: _nachwirkung_anwenden())
	Spiel.echo_zahlt.connect(_echo_klingt)
	fusselfeld.gelaende = gelaende
	haarfeld.gelaende = gelaende
	flaum.gelaende = gelaende
	nester.gelaende = gelaende
	effekte.gelaende = gelaende
	for n: Node in [muehle, lager, pfropf, kulisse, kanone, anfall, nieswurz, rakete, haken, schrubbi, volk, kitzel, torte, nacht, bank, stoppuhr, leine, reitmilbe, seilbahn, glatthaut, takt, dive, glocke, surfen, foen, kreisel, box, traeume, schnuppen, himmelslager]:
		n.set("welt", self)
	muehle.ruhe = Vector3(Gelaende.MUEHLE.x, gelaende.hoehe(Gelaende.MUEHLE.x, Gelaende.MUEHLE.y), Gelaende.MUEHLE.y)
	fusselfeld.trichter = [muehle.ruhe + Vector3.UP * Muehle.HOEHE]
	fusselfeld.blickpunkt = Vector3(Gelaende.START.x, 0, Gelaende.START.y)
	fusselfeld.trichter_radius = Spiel.bal.muehle("trichter_radius")
	fusselfeld.zielhilfe = Spiel.bal.muehle("zielhilfe_m")
	haarfeld.muendungen = fusselfeld.muendungen
	beifussel.muendungen = fusselfeld.muendungen
	beifussel.gelaende = gelaende
	fusselfeld.angesaugt.connect(beifussel.mitreissen)
	fusselfeld.name = "Fusselfeld"; haarfeld.name = "Haarfeld"; schrubbi.name = "Schrubbi"; volk.name = "Milbenvolk"; reitmilbe.name = "Reitmilbe"; seilbahn.name = "Milbenbahn"; takt.name = "Takt"; dive.name = "Stagedive"; glocke.name = "Glocke"; traeume.name = "Traeume"; schnuppen.name = "Sternschnuppen"; himmelslager.name = "Himmelslager"; surfen.name = "Crowdsurfen" # Namen müssen bei allen gleich sein, sonst findet das Netz sie nicht
	for n: Node in [kulisse, fusselfeld, beifussel, haarfeld, flaum, nester, effekte, muehle, lager, pfropf, lianen, kanone, anfall, nieswurz, rakete, haken, schrubbi, volk, kitzel, torte, nacht, bank, stoppuhr, leine, reitmilbe, seilbahn, glatthaut, takt, dive, glocke, surfen, foen, kreisel, box, traeume, schnuppen, himmelslager]:
		add_child(n)
	gelaende.nabel_offen = Spiel.stand.durchbruch
	kulisse.aufbauen()
	lager.aufbauen()
	pfropf.aufbauen()
	kanone.aufbauen()
	anfall.aufbauen()
	nieswurz.aufbauen()
	kitzel.aufbauen()
	torte.aufbauen()
	nacht.aufbauen()
	bank.aufbauen()
	stoppuhr.aufbauen()
	leine.aufbauen()
	finale.aufbauen(self)
	add_child(finale)
	kanone.getroffen.connect(Spiel.nieser_starten)
	foen.aufbauen()
	kreisel.aufbauen()
	# Mühle samt Rädern und der Münzschale davor
	_hindernisse = [Vector3(muehle.ruhe.x, 2.7, muehle.ruhe.z), Vector3(muehle.ruhe.x - 1.95, 1.0, muehle.ruhe.z + 3.42)]
	_hindernisse.append_array(lager.hindernisse())
	box.aufbauen()
	traeume.aufbauen()
	schnuppen.aufbauen()
	himmelslager.aufbauen()
	fusselfeld.daneben.connect(func(menge: float, _wer: int) -> void: Spiel.daneben_zaehlen(menge))
	if kanone.visible:
		_hindernisse.append(kanone.hindernis())
	if nieswurz.visible:
		_hindernisse.append(nieswurz.hindernis())
	_bepflanzen()
	if Spiel.stand.schicht_nr >= 2:
		schicht_oeffnen(Spiel.stand.schicht_nr)
		finale.wieder.call_deferred(Spiel.stand.lage()["welt"].get("finale", {}))
	fusselfeld.getroffen.connect(_getroffen)
	fusselfeld.angekommen.connect(_angekommen)
	fusselfeld.aufgekommen.connect(func(o: Vector3, w: float) -> void:
		if randf() < 0.25: Klang.spiele("fussel_faellt", o, 1.0, minf(w * 0.08, 0.6)))
	haarfeld.gefaellt.connect(_haar_gefaellt)
	haarfeld.aufgeschlagen.connect(_haar_aufgeschlagen)
	haarfeld.gepackt.connect(func(nr: int, _s: int) -> void:
		var h := haarfeld.haare[nr]
		if h.dick or _schluerf_uhr <= 0.0:
			_schluerf_uhr = 0.07
			Klang.spiele("haar_schluerfen", h.p[0], 0.7 if h.dick else randf_range(1.0, 1.3), 1.0 if h.dick else 0.6))
	haarfeld.verschluckt.connect(_haar_verschluckt)
	Spiel.ereignis.connect(_ereignis)
	Spiel.nachrieseln.connect(func(n: int) -> void: _rieseln(n, "Bruno kratzt sich kurz. Es rieselt."))
	Spiel.bereit_fuer_durchbruch.connect(func() -> void:
		if Spiel.stand.schicht_nr == 1:
			hinweis.emit("Geschafft! Zieht am leuchtenden Wurzelhaar.")
		Klang.spiele_flach("bereit"))
	Spiel.gekauft.connect(_gekauft)
	Spiel.lose_zaehlen = func() -> int: return fusselfeld.lose if schichtwelt == null else fusselfeld.lose_von(1)
	Spiel.lage_abfragen = func() -> Dictionary: return schichtwelt.packen() if schichtwelt and schichtwelt.thema.nr == Spiel.stand.schicht_nr else {}
	Spiel.tank_abfragen = func() -> Array: return ich.tank.als_liste() if ich else []
	Spiel.flaum_abfragen = flaum.als_text
	Netz.mitspieler_da.connect(_mitspieler_da)
	Netz.mitspieler_weg.connect(_mitspieler_weg)
	takt.aufbauen()
	_spieler_anlegen(Netz.eigene_id(), true)
	ich.tank.aus_liste(Spiel.stand.spieler_daten(Spiel.profil)["tank"])
	ich.presse.fertig.connect(func(n: int, stufe: int) -> void:
		var her := Time.get_ticks_msec() - _presse_uhr
		if her > 350: # presst er mehrere Knäuel hintereinander, klingt das erste, die übrigen treten zurück
			_presse_uhr = Time.get_ticks_msec()
			Klang.spiele_flach(["presse_fertig", "presse_fertig", "presse_super", "presse_mega"][mini(stufe, 3)], 1.0, 1.0 if her > 5000 else 0.6)
		ich.ansicht.rueckstoss(Vector3(0, 0.6, 1.4), Vector3(0.8, 0, 0))
		hinweis.emit("%d %s gepresst" % [n, Spiel.bal.roh["fusion"]["namen"][stufe]]))
	ich.presse.zu_wenig.connect(func() -> void:
		Klang.spiele_flach("ui_nein")
		hinweis.emit("Zu wenig zum Pressen: Es braucht mindestens 100 Fusseln."))
	ich.hammer.schlag.connect(_hammer_schlag)
	ich.angel.gefangen.connect(func(id: String, klein: bool) -> void: _fang_melden.rpc_id(1, id, klein))
	ich.harke.eingehakt.connect(func(o: Vector3) -> void: Klang.spiele("harke_haken", o))

var _fang_uhr: Dictionary = {}         # Spieler -> Spielzeit des letzten Fangs

## Ein Fang zählt wie ein Fundstück, höchstens einmal je Minute und Spieler.
@rpc("any_peer", "call_local", "reliable")
func _fang_melden(id: String, klein: bool) -> void:
	var wer := _absender()
	var pause := float(Schlamm.zahlen(Spiel.bal)["angel"]["fund_pause_s"]) - 2.0
	if Spiel.bin_gastgeber() and Spiel.frei("angel") and Fundstuecke.name_von(id) != id and Spiel.stand.spielzeit - float(_fang_uhr.get(wer, -INF)) > pause:
		_fang_uhr[wer] = Spiel.stand.spielzeit
		Spiel.bonus_geben(Fundstuecke.wert() * (0.4 if klein else 1.0), id)

var _schlag_nr := 0

func _hammer_schlag(ort: Vector3, trifft: bool) -> void:
	_schlag_nr += 1
	Klang.spiele_flach("hammer_schlag", 0.85 + 0.25 * ich.hammer.lauf if trifft else 1.5, 1.0 if trifft else 0.35)
	if not trifft:
		return
	ich.wackeln(0.16)
	if schichtwelt and schichtwelt.licht:
		schichtwelt.licht.anklingen(ich.hammer.ziel, 0.6)
	if schichtwelt and schichtwelt.thema.schlote: # ohne Gas ist die Kruste zu zäh: "dong", und der Boden ist beleidigt
		if _schlag_nr % 6 == 0:
			Klang.spiele("kruste_klopf", ort)
		if _schlag_nr % 24 == 0:
			Klang.spiele("schlot_piep", Vector3(ort.x, gelaende.hoehe(ort.x, ort.z), ort.z), 0.55, 0.7)
			effekte.zeigen("gaswoelkchen", ort)
	# Nur ein paar Krümel und ein Hauch Staub, genau an der Spitze: Die Wucht kommt aus Bewegung und Ton, die Sicht bleibt frei
	var spitze := ich.muendung()["ort"] as Vector3
	if _schlag_nr % 4 == 0:
		effekte.zeigen("meisselkruemel", spitze, KRUEMELTON.get(_gehaemmert(), KRUEMELTON["keks"]))
	if _schlag_nr % 11 == 0:
		effekte.zeigen("meisselstaub", spitze)

const KRUEMELTON := {"keks": Color("e3b87c"), "zwieback": Color("dba862"), "chips": Color("f0c65a"), "kristall": Color("f7f4ee"), "kruste": Color("8d8496"), "salz": Color("eadff2"), "salzkorn": Color("eadff2")}

## Woraus das ist, was der Hammer gerade trifft
func _gehaemmert() -> String:
	var h := ich.hammer
	if schichtwelt.thema.schlote:
		return "kruste"
	return "chips" if h.riss >= 0 else schichtwelt.brocken.liste[h.ziel].sorte.art if h.ziel >= 0 else "keks"

# ---------- Bepflanzen ----------

func _zufallsort(z: RandomNumberGenerator, innen: float, aussen: float, breite := 0.96) -> Vector3:
	var w := z.randf_range(-1, 1) * Gelaende.HALBWINKEL * breite
	var r := sqrt(z.randf_range(innen * innen, aussen * aussen))
	return Vector3(sin(w) * r, 0, cos(w) * r)

func _frei(p: Vector3, abstand: float, andere: Array[Vector3], je: float) -> bool:
	for h in _plan_hart:
		if Vector2(p.x - h.x, p.z - h.z).length() < h.y + abstand:
			return false
	if Vector2(p.x - Haarpfropf.HAAR_ORT.x, p.z - Haarpfropf.HAAR_ORT.y).length() < 3.0:
		return false
	for k in HAARE_FEST:
		if Vector2(p.x - k.x, p.z - k.y).length() < 3.0:
			return false
	if _vor_der_kanone(p, abstand) or _im_lager(p, abstand * 0.5) or glatthaut.kahl(p):
		return false
	for a in andere:
		if Vector2(p.x - a.x, p.z - a.z).length() < je:
			return false
	return true

## Was jetzt neu dasteht. Nur rufen, wenn man es auch sieht. Wer gerade dort steht, wird von hindernisse_weg() sanft hinausgeschoben.
func hindernis_dazu(h: Vector3) -> void:
	_hindernisse.append(h)

func _im_hindernis(p: Vector3) -> bool:
	for h in _plan_hart:
		if Vector2(p.x - h.x, p.z - h.z).length() < h.y + 0.3:
			return true
	return false

## Das Lager ist eine haarfreie Lichtung mit freiem Blick über den Nabel.
func _im_lager(p: Vector3, plus: float) -> bool:
	var q := Vector2(p.x, p.z)
	var radius := float(Spiel.bal.start()["lager"]["radius_m"])
	if q.distance_to(Gelaende.LAGER) < radius + plus or q.distance_to(Gelaende.START) < 4.0 + plus:
		return true
	for f in _plan_frei:
		if q.distance_to(Vector2(f.x, f.z)) < f.y + plus:
			return true
	for ziel: Vector2 in [Gelaende.LAGER, Gelaende.MUEHLE, Pfefferkanone.ORT]: # freie Sicht vom Start auf Lager, Mühle und Kanone
		if Geometry2D.get_closest_point_to_segment(q, ziel, Gelaende.START).distance_to(q) < 2.8 + plus:
			return true
	return Geometry2D.get_closest_point_to_segment(q, Gelaende.LAGER, Vector2(0.0, 18.0)).distance_to(q) < 4.6 + plus

## Die Kanone braucht freie Sicht zur Nase.
func _vor_der_kanone(p: Vector3, plus: float) -> bool:
	var d := absf(p.x - Pfefferkanone.ORT.x)
	return d < 2.0 + plus and p.z < Pfefferkanone.ORT.y + 2.6 or absf(p.x - Niesanfall.KINO.x) < 1.6 + plus * 0.5 and p.z > 28.0 and p.z < Niesanfall.KINO.z + 1.0

## Gepflanzt wird immer um das Lager herum, wie es zu Beginn der Runde stand. Was seitdem dazukam, räumt sich danach frei.
func _plan_lesen() -> void:
	var plan := Spiel.stand.pflanzplan
	if plan.is_empty():
		var als_liste := func(l: Array[Vector3]) -> Array: return l.map(func(v: Vector3) -> Array: return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)])
		var hart := _hindernisse.duplicate()
		for h: Vector3 in [kanone.hindernis(), nieswurz.hindernis()]: # ihr Platz bleibt frei, auch wenn sie noch nicht stehen
			if not hart.has(h):
				hart.append(h)
		plan["hart"] = als_liste.call(hart)
		plan["frei"] = als_liste.call(Lagerausbau.freie_stellen(Spiel.stand.geschafft))
	var lesen := func(aus: Array[Vector3], l: Array) -> void:
		aus.clear()
		for e: Array in l:
			aus.append(Vector3(e[0], e[1], e[2]))
	lesen.call(_plan_hart, plan["hart"])
	lesen.call(_plan_frei, plan["frei"])

func _bepflanzen() -> void:
	_plan_lesen()
	glatthaut.kahl_lesen()
	var st := Spiel.stand
	var z := RandomNumberGenerator.new()
	z.seed = SAAT
	var belegt: Array[Vector3] = []
	var nest_orte: Array[Vector3] = []
	var eng := 1.0 / sqrt(float(st.spielerzahl_menge))
	for k in st.nester.size():
		var p := _suchen(z, 30.0, 42.5, 2.4, belegt, 6.0 * eng)
		p.y = gelaende.hoehe(p.x, p.z)
		nest_orte.append(p)
		belegt.append(p)
	nester.aufbauen(nest_orte, int(Spiel.bal.objekt("fusselnest")["fussel"]), st.nester)
	for k in st.haare_dick.size():
		var p := _suchen(z, 25.0, 44.0, 2.6, belegt, 3.9 * eng)
		belegt.append(p)
		if k < HAARE_FEST.size() and not glatthaut.kahl(Vector3(HAARE_FEST[k].x, 0, HAARE_FEST[k].y)):
			p = Vector3(HAARE_FEST[k].x, 0, HAARE_FEST[k].y)
		p.y = gelaende.hoehe(p.x, p.z)
		_haar_einsetzen(p, true, k, z, st.haare_dick[k])
	# Dünne Haare: gleichmäßig dicht wie echte Haare. Ein grobes Raster verhindert kahle Stellen und Klumpen.
	var je_zelle: Dictionary = {}
	for k in st.haare_duenn.size():
		var p := Vector3.ZERO
		for versuch in 60:
			p = _zufallsort(z, 21.5, 44.8, 1.0)
			if _vor_der_kanone(p, 0.8) or _im_lager(p, 0.3 * z.randf()) or _im_hindernis(p) or glatthaut.kahl(p):
				continue
			var c := Vector2i(floori(p.x * 0.8), floori(p.z * 0.8))
			if int(je_zelle.get(c, 0)) <= versuch / 12 + 1:
				je_zelle[c] = int(je_zelle.get(c, 0)) + 1
				break
		p.y = gelaende.hoehe(p.x, p.z)
		_haar_einsetzen(p, false, k, z, st.haare_duenn[k])
	lianen.aufbauen(self)
	haarfeld.fertigstellen()
	for f in Lagerausbau.freie_stellen(st.geschafft):
		haarfeld.raeumen(Vector3(f.x, 0, f.z), f.y)
	# Hier wächst kein Fell: Mühle, Hütte, Tafel mit Feuer, Zelt, der Weg vom Start und die Aussicht in den Nabel
	var kahl: Array[Vector3] = [Vector3(0, 4.4, 27), Vector3(11, 5.2, 29), Vector3(6.8, 5.2, 32.2), Vector3(12.2, 3.4, 34.8), Vector3(3, 2.6, 34), Vector3(0, 1.9, 35.3), Vector3(-3.4, 2.4, 35.4), Vector3(1, 3.6, 23)]
	kahl.append_array(Lagerausbau.freie_stellen(st.geschafft))
	if Riese.glatt():
		kahl.append(Vector3(0, 500, 0)) # glatter Bauch
	var kanonenplatz := Vector3(Pfefferkanone.ORT.x, Pfefferkanone.PLATZ_R, Pfefferkanone.ORT.y)
	var ohne_kanone := kahl.duplicate()
	kahl.append(kanonenplatz)
	flaum.aufbauen(kahl if kanone.visible else ohne_kanone) # vor ihr wächst dort Fell wie überall
	for name: String in [""] + Lagerausbau.TEILE.keys():
		if name == "" or Lagerausbau._verdient(name, st.geschafft):
			for f in Lagerausbau.flache_stellen(name):
				flaum.roden(Vector3(f.x, 0, f.z), f.y, true)
	glatthaut.aufbauen(kahl)
	flaum.aus_text(glatthaut.flaum_text(st.flaum))
	_fusseln_verteilen(z)

func _suchen(z: RandomNumberGenerator, innen: float, aussen: float, abstand: float, belegt: Array[Vector3], je: float) -> Vector3:
	var p := Vector3.ZERO
	for versuch in 200:
		p = _zufallsort(z, innen, aussen)
		if _frei(p, abstand, belegt, je * (1.0 - versuch / 260.0)):
			return p
	return p

func _haar_einsetzen(p: Vector3, dick: bool, platz: int, z: RandomNumberGenerator, rest: float) -> void:
	var l: Array = Spiel.bal.start()["feld"]["haar_laenge_m"]
	var h := haarfeld.pflanzen(p, dick, platz, z, rest, Vector2(l[0], l[1]))
	if rest < 0.0:
		haarfeld.entfernen(h)
	elif rest == 0.0:
		haarfeld.hinlegen(h)
	if dick and rest <= 0.0:
		_dicke_gefaellt += 1

func _fusseln_verteilen(z: RandomNumberGenerator) -> void:
	var st := Spiel.stand
	var n := st.lose
	var haufen := 0
	if st.geraeumt <= 0.0:
		haufen = mini(int(Spiel.bal.start()["haufen_neben_muehle_fussel"]), n)
		fusselfeld.anlegen(_auf_boden(Vector3(-3.7, 0, 33.6), 0.3), Vector3.ZERO, 1, 1, Color("d8492c"))
		haufen -= 1
		n -= 1
	for k in haufen:
		var w := k * 2.399
		var r := 0.32 * sqrt(float(k % 14))
		fusselfeld.anlegen(_auf_boden(Vector3(-5.0 + cos(w) * r, 0, 31.6 + sin(w) * r), 0.3 + 0.42 * floorf(k / 14.0)), Vector3.ZERO)
	# Fusseln sammeln sich in Haufen, nahe der Mühle dichter. Einzelne liegen dazwischen.
	var rest := n - haufen
	while rest > 0:
		var p := _zufallsort(z, 22.5, 44.0 if z.randf() < 0.6 else 33.0, 0.94)
		var gross := mini(rest, z.randi_range(5, 13) if z.randf() < 0.7 else 1)
		for k in gross:
			var w := k * 2.399
			var r := 0.36 * sqrt(float(k % 8))
			fusselfeld.anlegen(_auf_boden(p + Vector3(cos(w) * r, 0, sin(w) * r), 0.4 + 0.42 * floorf(k / 8.0)), Vector3.ZERO)
		rest -= gross
	for k in 45:
		fusselfeld.schritt(1.0 / 40.0)
	if not st.durchbruch:
		beifussel.streuen(fusselfeld.liegende())

func _auf_boden(p: Vector3, plus: float) -> Vector3:
	return Vector3(p.x, gelaende.hoehe(p.x, p.z) + plus, p.z)

# ---------- Spieler ----------

## Kurz nach dem Nieser: Staub rieselt, die Tröpfchen kommen herunter.
func nach_dem_nieser(anzahl: int) -> void:
	hatschis = Hatschis.new()
	add_child(hatschis)
	hatschis.aufbauen(self, anzahl)
	volk.arche.landen()
	volk.post.verstreuen()
	if Riese.bei_rocko() and Spiel.stand.geschafft > 11: # Rocko ist im eigenen Nieser schon wieder eingeschlafen
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			Klang.spiele_flach("garderobe_ruft")
			hinweis.emit("Von nebenan: „Alles gut, Rocko?“ Er schläft schon wieder."))
	if Nieser.hat(Spiel.stand, "taschentuch"):
		_gold_rest = GOLD_S

## Taschentuch: eine Minute lang fallen Goldfusseln wie Konfetti ins Lager.
const GOLD_S := 60.0
const GOLD_ALLE := 0.5
var _gold_rest := 0.0

func _gold_regnen(dt: float) -> void:
	var vorher := _gold_rest
	_gold_rest = maxf(0.0, _gold_rest - dt)
	if Spiel.bin_gastgeber() and int(vorher / GOLD_ALLE) != int(_gold_rest / GOLD_ALLE):
		var a := randf() * TAU
		var r := 6.0 * sqrt(randf())
		_goldfussel.rpc(Vector3(Gelaende.LAGER.x - 3.0 + cos(a) * r, 0, Gelaende.LAGER.y + 2.0 + sin(a) * r), fusselfeld.kennungen_holen(1))

@rpc("authority", "call_local", "reliable")
func _goldfussel(wo: Vector3, kennung: int) -> void:
	fusselfeld.anlegen(_auf_boden(wo, 13.0), Vector3(randf_range(-1, 1), -1.0, randf_range(-1, 1)), 1.0, float(Spiel.bal.roh["goldfussel"]["wert_mal"]), Color(1.0, 0.62, 0.1), 0, kennung)
	Klang.spiele("knistern_gold", _auf_boden(wo, 4.0), randf_range(0.9, 1.4), 0.35)

## T-Shirt-Nacht im Lager: Eine leuchtende Goldfussel schwebt irgendwo in der Nähe der Mühle herunter.
func gold_fallen() -> void:
	var a := randf() * TAU
	var r := randf_range(4.0, 13.0)
	_goldfussel.rpc(Vector3(Gelaende.LAGER.x + cos(a) * r, 0, Gelaende.LAGER.y + sin(a) * r), fusselfeld.kennungen_holen(1))

const HAAR_GOLD := {"haar_wurzel": Color(0.42, 0.19, 0.02), "haar_mitte": Color(1.0, 0.62, 0.10), "haar_spitze": Color(1.0, 0.90, 0.48)}

func _nachwirkung_anwenden() -> void:
	var leicht := Nachwirkung.SCHWERE if Nachwirkung.hat(Spiel.stand, "federleicht") else 1.0
	Fusselfeld.SCHWERKRAFT = 13.0 * leicht
	Spieler.FALL = 15.0 * leicht
	var gold := Nachwirkung.haare_gold(Spiel.stand)
	for teil: String in HAAR_GOLD:
		RenderingServer.global_shader_parameter_set(teil, HAAR_GOLD[teil] if gold else ProjectSettings.get_setting("shader_globals/" + teil)["value"])
	Fusselfeld.HAARFARBE = Color(1.0, 0.62, 0.1) if gold else Fusselfeld.HAAR_NORMAL

## Nachwirkung "Echo": Zwei Sekunden nach dem Treffer klimpert es noch einmal, leiser und tiefer.
func _echo_klingt(_betrag: float) -> void:
	var o := fusselfeld.trichter[0]
	for t in fusselfeld.trichter:
		if t.distance_to(ich.ort) < o.distance_to(ich.ort):
			o = t
	Klang.spiele("muenze", o, 0.72, 0.45)
	effekte.zeigen("flusen", o + Vector3.UP * 0.6)

## Goldregen des Zweiten Anlaufs: fällt von oben genau dorthin.
func gold_an(wo: Vector3) -> void:
	_goldfussel.rpc(wo, fusselfeld.kennungen_holen(1))

func _spieler_anlegen(id: int, lokal: bool) -> void:
	if spieler.has(id):
		return
	var s := Spieler.new()
	s.name = "Spieler%d" % id
	s.welt = self
	s.id = id
	s.lokal = lokal
	s.ort = Vector3(Gelaende.START.x + (0.0 if lokal else 1.5), 0, Gelaende.START.y)
	s.ort.y = gelaende.hoehe(s.ort.x, s.ort.z)
	add_child(s)
	spieler[id] = s
	if lokal:
		ich = s
		ich_da.emit(s)
		s.gier = -0.12
		s.nick = -0.02
		_geraeusche_verbinden(s)

func _geraeusche_verbinden(s: Spieler) -> void:
	s.schritt_getan.connect(func(_o: Vector3) -> void: Klang.spiele_flach("schritt_hall" if schichtwelt and schichtwelt.zimmer and schichtwelt.zimmer.hallt() else "watte_schritt" if s.im_nabel() and schichtwelt.wolken and Wolkenwolle.im_himmel(s.ort) else "moor_schritt" if schichtwelt and schichtwelt.moor and schichtwelt.moor.steckt(s) else "schlamm_schritt" if s.im_schlamm() else "salz_schritt" if s.im_nabel() and schichtwelt.thema.salz else "schritt_muenzen" if s.im_nabel() and schichtwelt.thema.fundgrube else "kau_schritt" if s.kleben.hoehle() and s.im_nabel() else "lack_schritt" if s.im_nabel() and schichtwelt.thema.lack else "schritt", 1.0, 0.5))
	s.gelandet.connect(func(w: float) -> void:
		if schichtwelt and schichtwelt.wolken and s.im_nabel():
			schichtwelt.wolken.gelandet(s, w)
			return
		Klang.spiele_flach("landen", 1.0, clampf(w / 12.0, 0.2, 1.0))
		if w > 5.0: effekte.zeigen("staub", s.ort))
	s.gesprungen.connect(func() -> void: Klang.spiele_flach("springen"))
	s.saugen.tank_voll.connect(func() -> void:
		Klang.spiele_flach("tank_voll")
		if s.werkzeug == "sauger":
			s.ansicht.rueckstoss(Vector3(0, 0.6, 0.8))
			effekte.zeigen("staub", s.muendung()["ort"]))
	s.saugen.geschossen.connect(func() -> void:
		s.ansicht.schuss()
		s.ansicht.rueckstoss(Vector3(randf_range(-0.12, 0.12), 0.12, 0.75), Vector3(0.5, 0, 0))
		sogklang.schiessen(s.saugen.fuellung(), s.werkzeug != "sauger")
		if Spiel.frei("glitzerfilter"): # aus Schlamm wird Munition
			Klang.spiele_flach("komet", 1.0, 0.45)
		elif schichtwelt and schichtwelt.moor:
			Klang.spiele_flach("matsch_bloerp", 1.0, 0.7))
	s.schneiden.schnitt.connect(func(da: bool, o: Vector3) -> void:
		Klang.spiele_flach("schere", 1.0 if da else 1.12, 1.0 if da else 0.6)
		if da:
			s.ansicht.rueckstoss(Vector3(0, 0, 0.7), Vector3(0.4, 0.3, 0))
			effekte.zeigen("schnipsel", o))
	s.schneiden.gemaeht.connect(func(m: float, o: Vector3) -> void:
		if m > 0.1 or randf() < 0.25:
			effekte.zeigen("schnipsel", o + Vector3.UP * 0.3))

## haufen = auch von liegenden Haufen fernhalten. Der eigene Spieler steigt hinauf, statt abzuprallen.
## von = wo der Spieler gerade steht. Steckt er schon in einem Hindernis, darf er jederzeit hinausgehen und wird nur sanft
## geschoben. Sonst klemmt er zwischen zwei Dingen fest, die ihn abwechselnd ineinander drücken.
func hindernisse_weg(p: Vector3, r: float, haufen := true, von := Vector3.INF, schub := 0.0) -> Vector3:
	_raus_von = von
	_raus_schub = schub
	p = _alle_weg(p, r, haufen)
	_raus_von = Vector3.INF
	return p

var _raus_von := Vector3.INF
var _raus_schub := 0.0
const UEBERFLUG := 9.0

func _alle_weg(p: Vector3, r: float, haufen: bool) -> Vector3:
	if schichtwelt and schichtwelt.wolken and p.y < Gelaende.LIPPE: # unter dem Bauch steht nichts vom Bauch im Weg
		return schichtwelt.hindernis_weg(p, r, haufen)
	if p.y > maxf(gelaende.haut(p.x, p.z), Gelaende.LIPPE) + UEBERFLUG: # darüber fliegt man hinweg
		return p
	for h in _hindernisse:
		p = _raus(p, h.x, h.z, h.y + r)
	for h in haarfeld.dicke:
		if h.zustand == Haarfeld.Z.STEHT:
			p = _raus(p, h.wurzel.x, h.wurzel.z, h.dicke + r)
	if schichtwelt and p.x * p.x + p.z * p.z < 420.0:
		p = schichtwelt.hindernis_weg(p, r, haufen)
	return p

## Aus einem Kasten hinaus, an der nächsten Seite. halb = halbe Breite und Tiefe samt Abstand
func aus_kasten(p: Vector3, mitte: Vector3, halb: Vector2, gier: float) -> Vector3:
	var q := (p - mitte).rotated(Vector3.UP, -gier)
	var tief := minf(halb.x - absf(q.x), halb.y - absf(q.z))
	if tief <= 0.0:
		return p
	if _raus_von != Vector3.INF: # wer schon drinsteckt, wird nur sanft geschoben
		var v := (_raus_von - mitte).rotated(Vector3.UP, -gier)
		tief -= maxf(0.0, minf(halb.x - absf(v.x), halb.y - absf(v.z)) - _raus_schub)
		if tief <= 0.0:
			return p
	if halb.x - absf(q.x) < halb.y - absf(q.z):
		q.x += tief * (1.0 if q.x >= 0.0 else -1.0)
	else:
		q.z += tief * (1.0 if q.z >= 0.0 else -1.0)
	return mitte + q.rotated(Vector3.UP, gier)

## Worauf ein Spieler steht: Boden, Masse oder die Oberseite eines großen Brockens.
func standhoehe(x: float, z: float) -> float:
	if schichtwelt and schichtwelt.wolken and ich and ich.ort.y < Gelaende.LIPPE:
		return schichtwelt.wolken.standhoehe(x, z, ich.ort.y)
	if schichtwelt == null or x * x + z * z >= 400.0:
		return gelaende.hoehe(x, z)
	if schichtwelt.see and Masse.liegt_drin(x, z): # im Schlamm sinkt man ein
		return schichtwelt.see.ente.standhoehe(x, z, schichtwelt.brocken.standhoehe(x, z, schichtwelt.see.masse.tritt(x, z)), ich.ort.y if ich else 0.0)
	if schichtwelt.moor and Masse.liegt_drin(x, z):
		return schichtwelt.moor.standhoehe(x, z)
	var h := schichtwelt.brocken.standhoehe(x, z, gelaende.hoehe(x, z))
	if schichtwelt.piercing and ich:
		return maxf(h, Ringlauf.standhoehe(x, z, ich.ort.y))
	if schichtwelt.festplatz:
		return schichtwelt.festplatz.standhoehe(x, z, h)
	return schichtwelt.blase.standhoehe(x, z, h) if schichtwelt.blase else h

## Öffnet den Nabel für eine Schicht ab Nummer 2 und baut auf, was darin liegt.
func schicht_oeffnen(nr: int) -> void:
	gelaende.nabel_offen = true
	if schichtwelt:
		schichtwelt.decke.leeren()
		fusselfeld.trichter.resize(1)
		schichtwelt.name = "Alt"
		schichtwelt.process_mode = Node.PROCESS_MODE_DISABLED # sonst rechnet sie noch ein Bild lang mit der neuen Schicht
		schichtwelt.queue_free()
		Klang.loslassen()
	Look.netze_vergessen()
	_schichtwelt_bauen(nr)
	if schichtwelt.leer_gespeichert():
		Spiel.stand.lagen[nr]["welt"] = {}
		remove_child(schichtwelt)
		schichtwelt.free()
		_schichtwelt_bauen(nr)
	bank.aufstellen()
	schichtwelt.lose_zurueck()

func _schichtwelt_bauen(nr: int) -> void:
	schichtwelt = Schichtwelt.new()
	schichtwelt.name = "Schichtwelt"
	add_child(schichtwelt)
	schichtwelt.aufbauen(self, nr)

func knurren(dauer: float) -> void:
	_knurr_soll = 0.42
	ich.wackeln(0.8)
	Klang.spiele_flach("magenknurren")
	get_tree().create_timer(dauer * 0.6, false).timeout.connect(func() -> void: _knurr_soll = 0.0)

func _raus(p: Vector3, x: float, z: float, r: float) -> Vector3:
	var dx := p.x - x
	var dz := p.z - z
	var l2 := dx * dx + dz * dz
	if _raus_von != Vector3.INF:
		r = minf(r, Vector2(_raus_von.x - x, _raus_von.z - z).length() + _raus_schub)
	if l2 >= r * r or l2 < 0.00001:
		return p
	var l := sqrt(l2)
	return Vector3(x + dx / l * r, p.y, z + dz / l * r)

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	_umgebung(dt)
	fusselfeld.koerper.clear()
	for id: int in spieler:
		var m := (spieler[id] as Spieler).muendung()
		if schichtwelt and (spieler[id] as Spieler).werkzeug in ["sauger", "beutel", "zuckerwattenmaschine"]:
			var q := schichtwelt.sogquelle(id)
			if not q.is_empty():
				m = q
		fusselfeld.muendungen[id] = m
		fusselfeld.koerper.append((spieler[id] as Spieler).ort)
	fusselfeld.blickpunkt = ich.auge()
	_benutzen(dt)
	_alte_schicht(dt)
	_ankunft()
	if _gold_rest > 0.0:
		_gold_regnen(dt)
	_dauerklang()
	_salve_nachschiessen(dt)
	_knick_uhr -= dt
	_schluerf_uhr -= dt
	_schnitt_uhr += dt
	if _schnitt_uhr > 0.08 and not _schnitt_puffer.is_empty():
		for nr: int in _schnitt_puffer:
			_schnitt_anfragen.rpc_id(1, PackedInt32Array([nr]), _schnitt_puffer[nr])
		_schnitt_puffer.clear()
		_schnitt_uhr = 0.0
	if Netz.verbunden:
		_lage_uhr += dt
		if _lage_uhr > 0.06:
			_lage_uhr = 0.0
			if ich.ring.an:
				_ringlage.rpc(schichtwelt.piercing.ringort(ich), schichtwelt.piercing.ringlage(ich), ich.gier, ich.nick, int(ich.steuerung.saugen))
			else:
				_lage.rpc(ich.ort, ich.gier, ich.nick, int(ich.steuerung.saugen) + 2 * int(ich.kleben.blase > 0.0) + 4 * int(ich.spuelung.an) + 8 * int(ich.rakete.an) + 16 * int(ich.magnet.stuermt()) + 32 * int(ich.segel.auf) + 64 * int(ich.gleitet) + 128 * int(ich.flug.an) + 256 * int(ich.schlitten.an))
	if _knopf:
		_knopf.position = _knopf_ort + Vector3.UP * (gelaende.versatz(_knopf_ort.x, _knopf_ort.z) + 0.55 + 0.08 * sin(Time.get_ticks_msec() * 0.003))
		_knopf.rotate_y(dt * 1.2)

## Ganz unten atmet der Boden nur noch leise, sonst stünden Häuser und Leute nicht ruhig aufeinander.
func in_der_stadt() -> bool:
	return schichtwelt != null and schichtwelt.stadt != null and ich.im_nabel() and ich.ort.y < -60.0

func _umgebung(dt: float) -> void:
	gelaende.atem_phase = fmod(gelaende.atem_phase + dt * TAU / (18.0 if Riese.bei_groesstem() else 5.0), TAU)
	gelaende.atem_hub = move_toward(gelaende.atem_hub, (0.0 if schichtwelt and schichtwelt.wolken and ich.im_nabel() else 0.05 if in_der_stadt() else 0.3) if Einstellungen.hole("atmen") else 0.0, dt * 0.2)
	if schichtwelt and schichtwelt.thema.fundgrube and (_knurr > 0.0 or _knurr_soll > 0.0):
		Look.huepfen_setzen(clampf(_knurr * 2.2, 0.0, 1.0)) # die Münzen hüpfen, wenn der Magen knurrt
	_knurr = move_toward(_knurr, _knurr_soll, dt * 0.35)
	gelaende.knurr_hub = _knurr + takt.beben()
	gelaende.knurr_phase = fmod(gelaende.knurr_phase + dt * 9.0, TAU * 100.0)
	RenderingServer.global_shader_parameter_set("boden_welle", gelaende.shaderwert())
	RenderingServer.global_shader_parameter_set("boden_luft", gelaende.luft)
	_schnarch = maxf(0.0, _schnarch - dt)
	kulisse.zug = anfall.wind() + (schichtwelt.orgel.zug if schichtwelt and schichtwelt.orgel else 0.0)
	kulisse.wind(dt * anfall.windtempo(), 1.0 + (5.0 * sin(clampf(_schnarch / 5.0, 0.0, 1.0) * PI) if _schnarch > 0.0 else 0.0))

func _dauerklang() -> void:
	sogklang.schritt(get_process_delta_time())
	var im_himmel := schichtwelt != null and schichtwelt.wolken != null and ich.im_nabel() and Wolkenwolle.im_himmel(ich.ort)
	Klang.hall(0.0 if not ich.im_nabel() or im_himmel else 0.1 + 0.14 * clampf(-ich.ort.y / 12.0, 0.0, 1.0))
	Klang.schleife("rasierer", ich.schneiden.anlauf, 1.0 - 0.18 * ich.schneiden.last)
	Klang.schleife("harke_zug", 1.0 if ich.harke.an else 0.0, 0.9 + 0.12 * sin(Time.get_ticks_msec() * 0.004))
	Klang.schleife("schaum_lauf", 1.0 if ich.schaum.an else 0.7 * ich.schaum.ladung, 1.0 + 0.5 * ich.schaum.ladung + 0.03 * sin(Time.get_ticks_msec() * 0.007))
	Klang.schleife("hobel", ich.hobel.schub() * (1.0 - ich.hobel.trocken), 0.9 + 0.12 * ich.hobel.schaum + 0.1 * ich.hobel.schub())
	Klang.schleife("hobel_trocken", ich.hobel.schub() * ich.hobel.trocken, 0.9 + 0.2 * ich.hobel.schub())
	Klang.schleife("schaum_frisst", minf(1.0, 0.4 + 0.1 * ich.schaum.frisst_noch()) if ich.schaum.frisst_noch() > 0 else 0.0)
	Klang.schleife("frost_lauf", 1.0 if ich.frost.an else 0.0, {"eisnebel": 0.8, "eislanze": 1.35}.get(ich.frost.art(), 1.0))
	Klang.schleife("rutsche", 1.0 if schichtwelt and schichtwelt.rutschen.faehrt() else 0.0, 1.0)
	Klang.schleife("eislawine_lauf", 1.0 if ich.lawine.an else 0.0, 1.0)
	Klang.schleife("frost_knistert", 0.35 + 0.65 * ich.frost.gemerkt if ich.frost.an and ich.frost.ziel >= 0 else 0.0, 0.85 + 0.4 * ich.frost.gemerkt)
	Klang.schleife("ballon_fuellt", 1.0 if ich.ballon.an and ich.ballon.ladung < 1.0 else 0.8 * ich.blubber.ladung, 0.75 + 0.75 * maxf(ich.ballon.ladung, ich.blubber.ladung))
	Klang.schleife("blasen", 1.0 if ich.spuelung.an else 0.0, 0.9 + 0.5 * ich.spuelung.fuellt)
	Klang.schleife("laser_lauf", 1.0 if ich.laser.an else 0.0, 1.0)
	if not lianen.haengt():
		Klang.schleife("rutschen", clampf(ich.tempo.length() / 12.0, 0.0, 1.0) if ich.rutscht else 0.0, 0.8 + ich.tempo.length() * 0.03)
	Klang.schleife("wind", 0.35 + 0.5 * clampf(_schnarch, 0.0, 1.0), 1.0)
	if Riese.bei_groesstem():
		Klang.schleife("riese3_atmet", 0.6 if Einstellungen.hole("atmen") else 0.0, 1.0, gelaende.atem_phase / TAU * 18.0)
	else:
		Klang.schleife("atem", 1.0 if Einstellungen.hole("atmen") else 0.0, 1.0, gelaende.atem_phase / TAU * 5.0)
	Klang.schleife("knurren", _knurr * 2.2, 1.0)
	# Beim Knurren und Schnarchen macht die Musik Platz
	Klang.musik.stimmung(0.0 if Klang.takt.laeuft() or takt.an or im_himmel else 1.0 - 0.75 * clampf(_knurr * 2.4 + _schnarch, 0.0, 1.0), smoothstep(0.15, 0.7, Spiel.muehlenwerk.schwung))

## Nach einer Schicht, einem Großfund oder dem Kauf der Versteigerung: Oben kommt etwas dazu.
func lager_wachsen() -> void:
	if lager.zuwachs.wachsen():
		bank.wachsen()
		_hindernisse.append_array(lager.zuwachs.hindernisse())
		get_tree().create_timer(9.0, false).timeout.connect(func() -> void: hinweis.emit("Oben im Lager steht etwas Neues."))

func _benutzen(dt: float) -> void:
	vorwarnung = maxf(0.0, vorwarnung - dt)
	if ich.steuerung.benutzen_neu and finale.benutzen() or finale.laeuft(): # im Finale gehört E den acht Bildern
		return
	if ich.steuerung.klatschen_neu and Spiel.frei("zunft_haendler") and not Spiel.stand.angebote.is_empty():
		Spiel.einschlagen()
	if ich.steuerung.hammer_neu:
		Spiel.versteigern()
	if ich.steuerung.feder_neu and Spiel.stand.feder > 0.0:
		Spiel.feder_loslassen()
	var unten := schichtwelt != null and schichtwelt.wolken != null and ich.im_nabel() # weit draußen über der Wolke liegt oben der halbe Bauch
	if unten:
		_benutzen_im_nabel()
	elif ich.steuerung.benutzen_neu and himmelslager.benutzen():
		pass
	elif ich.steuerung.benutzen_neu and not anfall.laeuft and (kanone.zielt() or (not ich.gebunden and kanone.nah(ich.ort))):
		kanone.benutzen()
	elif ich.steuerung.benutzen_neu and not ich.gebunden and not ich.sitzt and schrubbi.nah(ich) >= 0:
		schrubbi.benutzen(schrubbi.nah(ich))
	elif ich.steuerung.benutzen_neu and not ich.gebunden and not ich.sitzt and lager.zuwachs.museum.kreisel_nah(ich.ort):
		lager.zuwachs.museum.aufsitzen()
	elif ich.steuerung.benutzen_neu and not ich.gebunden and lager.zuwachs.laternen and lager.zuwachs.laternen.nah(ich.ort) >= 0:
		lager.zuwachs.laternen.zupfen.rpc(lager.zuwachs.laternen.nah(ich.ort))
	elif ich.steuerung.benutzen_neu and lager.zuwachs.sternwarte and (lager.zuwachs.sternwarte.schaut or not ich.gebunden and lager.zuwachs.sternwarte.nah(ich.ort)):
		lager.zuwachs.sternwarte.benutzen()
	elif ich.steuerung.benutzen_neu and not ich.gebunden and lager.nachttisch and lager.nachttisch.nah(ich.ort):
		lager.nachttisch.ziehen()
	elif ich.steuerung.benutzen_neu and seilbahn.benutzen():
		pass
	elif schichtwelt:
		_benutzen_im_nabel()
	if kanone.zielt():
		ich.gebunden = true
	if not unten and pfropf.kann_ziehen(ich.ort) and ich.steuerung.benutzen:
		ich.gebunden = true
		_zieht.rpc()
	elif ich.gebunden and not kanone.zielt() and not (lager.zuwachs.sternwarte and lager.zuwachs.sternwarte.schaut) and not anfall.haelt and not lianen.haengt() and not (schichtwelt and (schichtwelt.trichter.faehrt(ich.id) or _am_faden)):
		ich.gebunden = false
	if _knopf and ich.ort.distance_to(_knopf_ort) < 1.9:
		Spiel.knopf_aufheben()

var _am_faden := false

func _benutzen_im_nabel() -> void:
	var st := ich.steuerung
	if schichtwelt.orgel and schichtwelt.orgel.kino(): # der Akkord trägt alle
		_am_faden = true
		ich.gebunden = true
		return
	if schichtwelt.schnitt and (schichtwelt.schnitt.kino() or schichtwelt.kathedrale.ankunft >= 0.0): # erst die Ankunft, zuletzt der Schnitt
		_am_faden = true
		ich.gebunden = true
		return
	var faden := schichtwelt.knoten.ende_nah(ich.ort) if schichtwelt.knoten else -1
	_am_faden = faden >= 0 and st.benutzen
	if _am_faden:
		ich.gebunden = true
		schichtwelt.faden_zieht.rpc(faden)
	elif schichtwelt.stoepsel and schichtwelt.stoepsel.nah(ich.ort) and st.benutzen:
		_am_faden = true
		ich.gebunden = true
		schichtwelt.kette_zieht.rpc()
	elif schichtwelt.blase and schichtwelt.blase.nah(ich.ort) and (st.benutzen or ich.spuelung.an):
		_am_faden = true
		ich.gebunden = false # man steht auf der Blase und wird mit ihr gehoben
		schichtwelt.blase_pusten.rpc()
	elif schichtwelt.piercing and schichtwelt.piercing.benutzen(st):
		pass
	elif schichtwelt.moor and st.benutzen and schichtwelt.moor.ball.benutzen():
		_am_faden = true
		ich.gebunden = true
	elif schichtwelt.moor and st.benutzen and schichtwelt.moor.ereignisse.hand_nah(ich.ort):
		schichtwelt.moor.ereignisse.hand_ziehen.rpc()
	elif schichtwelt.zimmer and st.benutzen and schichtwelt.zimmer.benutzen(st.benutzen_neu):
		pass
	elif schichtwelt.festplatz and schichtwelt.festplatz.benutzen(st):
		pass
	elif schichtwelt.gross and schichtwelt.gross.ziehen(ich, get_process_delta_time()):
		_am_faden = true
		ich.gebunden = true
	elif schichtwelt.nest and schichtwelt.nest.tau.ziehen(ich, get_process_delta_time()):
		_am_faden = true
		ich.gebunden = true
	elif schichtwelt.trommel.dabei():
		_am_faden = true
		ich.gebunden = true
	elif st.benutzen_neu and schichtwelt.trommel.bereit() and schichtwelt.trommel.nah(ich.ort):
		schichtwelt.trommel.beginnen()
	elif schichtwelt.karte and schichtwelt.karte.nah(ich.ort) and st.benutzen:
		schichtwelt.kreuz_graben.rpc()
	elif schichtwelt.murmel and (schichtwelt.murmel.am_schieben(ich.ort, ich.laufwunsch) or st.benutzen and schichtwelt.murmel.nah(ich.ort)):
		schichtwelt.murmel_schieben.rpc()
	elif schichtwelt.fest and schichtwelt.fest.nah(ich.ort) and st.benutzen:
		_am_faden = true
		ich.gebunden = true
		schichtwelt.fest.dreht.rpc()
	elif st.benutzen_neu and schichtwelt.ereignisse and schichtwelt.ereignisse.tanz_nah(ich.ort):
		schichtwelt.ereignisse.mittanzen()
	elif st.benutzen_neu and schichtwelt.brett and schichtwelt.brett.benutzen():
		pass
	elif st.benutzen_neu and schichtwelt.schlote and schichtwelt.schlote.surft:
		pass # E lässt die Böe los
	elif st.benutzen_neu and schichtwelt.orgel and not ich.sitzt and (schichtwelt.orgel.nah(ich.ort) or schichtwelt.orgel.traegt(ich.id) >= 0):
		schichtwelt.orgel.benutzen()
	elif st.benutzen_neu and blickwahl.ist("bohne"):
		schichtwelt.bohnen.benutzen()
	elif st.benutzen_neu and not ich.sitzt and schichtwelt.muehlen.nah(ich.ort):
		schichtwelt.muehlen.benutzen()
	elif st.benutzen_neu and schichtwelt.licht and not ich.sitzt and (schichtwelt.licht.staender_nah(ich.ort) or ich.werkzeug == "laserpointer" and blickwahl.ist("")) and schichtwelt.licht.benutzen():
		pass
	elif st.benutzen_neu and st.rutschen and schichtwelt.laeufer_rufbar():
		schichtwelt.laeufer.rufen()
	elif st.benutzen_neu and schichtwelt.see and schichtwelt.see.ente.schatz_nah(ich.ort):
		schichtwelt.ente_ausraeumen.rpc()
	elif st.benutzen_neu and blickwahl.ist("feuerwerk"):
		schichtwelt.rakete.zuenden()
	elif st.benutzen_neu and blickwahl.ist("halm"):
		var nr := schichtwelt.trichter.in_der_naehe(ich.ort)
		if nr >= 0:
			schichtwelt.fahren(nr)
	if st.trichter_neu and st.rutschen and Spiel.frei("schleimrutsche"):
		schichtwelt.rutschen.ziehen(ich)
	elif st.trichter_neu:
		if Spiel.wert("fangtrichter") < 2.0:
			if Spiel.stand.schicht_nr >= 2: hinweis.emit("Dafür braucht ihr den zweiten Fangtrichter.")
		else:
			var b := ich.blick()
			var p := ich.ort + Vector3(b.x, 0, b.z).normalized() * 5.0
			if Masse.liegt_drin(p.x * 1.15, p.z * 1.15):
				schichtwelt.trichter_setzen(p.x, p.z)
			else:
				hinweis.emit("Der Trichter passt nur in den Nabel.")

@rpc("any_peer", "call_local", "unreliable_ordered")
func _zieht() -> void:
	pfropf.zieher[_absender()] = 0.3

func _absender() -> int:
	var a := multiplayer.get_remote_sender_id()
	return a if a != 0 else Netz.eigene_id()

# ---------- Lose Teile ----------

func teil_ansaugen(kennung: int) -> void:
	if Spiel.bin_gastgeber():
		_sog_bestaetigen(kennung, ich.id)
	else:
		_sog_anfragen.rpc_id(1, kennung)

@rpc("any_peer", "call_remote", "reliable")
func _sog_anfragen(kennung: int) -> void:
	if Spiel.bin_gastgeber():
		_sog_bestaetigen(kennung, multiplayer.get_remote_sender_id())

func _sog_bestaetigen(kennung: int, wer: int) -> void:
	if fusselfeld.ist_lose(kennung) or fusselfeld.im_schwarm_von(kennung, wer):
		_sog.rpc(kennung, wer)
	elif wer == ich.id:
		ich.saugen.abgelehnt(kennung)
	else:
		_sog_abgelehnt.rpc_id(wer, kennung)

@rpc("authority", "call_remote", "reliable")
func _sog_abgelehnt(kennung: int) -> void:
	ich.saugen.abgelehnt(kennung)

@rpc("authority", "call_local", "reliable")
func _sog(kennung: int, wer: int) -> void:
	var s: Spieler = spieler.get(wer)
	var dauer := 1.0 if s and s.werkzeug != "hand" else 1.25
	if s and Spiel.frei("troepfchenlupe") and (fusselfeld.ort_zu(kennung) - s.auge()).angle_to(s.blick()) < LUPE:
		dauer *= 0.5
	fusselfeld.ansaugen(kennung, wer, dauer)

func _angekommen(wer: int, teil: Dictionary, _ort: Vector3) -> void:
	if wer != ich.id:
		return
	ich.saugen.angekommen(teil)
	_plopp(teil)

func _plopp(teil: Dictionary) -> void:
	if ich.werkzeug == "hand":
		Klang.spiele_flach("aufheben")
		return
	ich.ansicht.rueckstoss(Vector3(randf_range(-0.05, 0.05), 0.05, minf(0.12 * teil["menge"], 0.45)))
	sogklang.schlucken(teil, ich.saugen.fuellung())

func teil_schiessen(ort: Vector3, tempo: Vector3, teil: Dictionary) -> void:
	var nr := fusselfeld.schiessen(ich.id, ort, tempo, teil)
	if schichtwelt and schichtwelt.licht and ich.im_nabel():
		schichtwelt.licht.geschossen(ort, tempo)
		schichtwelt.kathedrale.laut(ort)
	if schichtwelt and schichtwelt.moor:
		schichtwelt.moor.anstossen(schichtwelt.moor.kugeln.schuss(ort, tempo))
	glocke.schuss(ort, tempo)
	if Netz.verbunden and nr >= 0:
		_schuss.rpc(nr, ort, tempo, teil["menge"], teil["wert"], teil["farbe"], teil["art"])

@rpc("any_peer", "call_remote", "reliable")
func _schuss(nr: int, ort: Vector3, tempo: Vector3, menge: float, wert: float, farbe: Color, art: int) -> void:
	fusselfeld.schiessen(multiplayer.get_remote_sender_id(), ort, tempo, {"menge": menge, "wert": wert, "farbe": farbe, "art": art}, nr)

func _getroffen(wer: int, teil: Dictionary, _ort: Vector3, trichter_nr: int) -> void:
	if trichter_nr > 0 and schichtwelt:
		schichtwelt.trichter.getroffen(trichter_nr - 1, teil["menge"] / Spiel.bal.flocke(Tank.schicht_von(teil["art"])))
	if schichtwelt and schichtwelt.zimmer:
		schichtwelt.zimmer.getroffen(_ort)
	if Tank.stufe_von(teil["art"]) > 0 and Time.get_ticks_msec() - _knaeuel_uhr >= 90:
		Klang.spiele("knaeuel_trifft", _ort, 1.0, _salvenlaut(_knaeuel_uhr))
		_knaeuel_uhr = Time.get_ticks_msec()
	if Spiel.frei("schlammkugeln") and Tank.schicht_von(teil["art"]) >= 4:
		_kugel_schlaegt_ein(_ort, trichter_nr)
	if wer == ich.id:
		sogklang.treffen(_ort)
		if Tank.stufe_von(teil["art"]) > 0:
			kitzel.gepresst(_ort)
		var wert: float = teil["wert"] * (schichtwelt.stand.verkauft(teil["menge"], teil["wert"]) if schichtwelt else 1.0)
		_salve_merken(wert, _ort)
		if Tank.stufe_von(teil["art"]) == Tank.LADUNG:
			_ladung_buchen(teil, wert, _ort)
		else:
			Spiel.treffer_melden(teil["menge"], wert, Tank.schicht_von(teil["art"]), fusselfeld.flug_s)
		if schichtwelt and schichtwelt.glocken:
			schichtwelt.glocken.getroffen(trichter_nr, _ort)

## Volle Ladung: Die Riesenkugel sackt in den Trichter und rieselt in zwölf Schüben durch, damit der Schwung wie sonst mitwächst.
const LADUNG_TEILE := 12

func _ladung_buchen(teil: Dictionary, wert: float, ort: Vector3) -> void:
	var mal := float(Urnest.zahlen(Spiel.bal)["volle_ladung"]["wert_mal"])
	Klang.spiele("rums", ort, 1.3)
	effekte.zeigen("staub", ort)
	effekte.zeigen("muenzen", ort)
	for k in LADUNG_TEILE:
		var buchen := Spiel.treffer_melden.bind(float(teil["menge"]) / LADUNG_TEILE, wert * mal / LADUNG_TEILE, Tank.schicht_von(teil["art"]), fusselfeld.flug_s)
		if k == 0:
			buchen.call()
		else:
			get_tree().create_timer(k * 0.07, false).timeout.connect(buchen)

## Überdruck: Alle hören den großen Zug, wer daneben steht, spürt ihn.
func ueberdruck_melden() -> void:
	if Netz.verbunden:
		_ueberdruck.rpc(ich.ort)

@rpc("any_peer", "call_remote", "unreliable")
func _ueberdruck(ort: Vector3) -> void:
	if ort.is_finite():
		Klang.spiele("luft_zug", ort)
		effekte.zeigen("flusen", ort + Vector3.UP)
		if ort.distance_to(ich.ort) < 10.0:
			ich.wackeln(0.4)

## Schlammkugeln: trocken und schwer, sie schlagen ein wie Kanonenkugeln.
var _kugel_uhr := -10000
var _knaeuel_uhr := -10000
var _presse_uhr := -10000

## Der erste Einschlag hat volle Wucht, die übrigen einer Salve treten zurück, sonst übertönen sie alles.
func _salvenlaut(letzter: int) -> float:
	return 1.0 if Time.get_ticks_msec() - letzter > 600 else randf_range(0.45, 0.62)

func _kugel_schlaegt_ein(ort: Vector3, trichter_nr: int) -> void:
	if Time.get_ticks_msec() - _kugel_uhr < 90: # eine Salve ist ein Einschlag, kein Trommelfeuer
		return
	Klang.spiele("kugel_schlaegt", ort, 1.0, _salvenlaut(_kugel_uhr))
	_kugel_uhr = Time.get_ticks_msec()
	effekte.zeigen("staub", ort)
	effekte.zeigen("schlammspritzer", ort)
	if trichter_nr > 0 and schichtwelt:
		schichtwelt.trichter.getroffen(trichter_nr - 1, 260.0)
	if ort.distance_to(ich.ort) < 16.0:
		ich.wackeln(0.3)

## Krümelsieb: Der Staub der ganzen Salve kommt als Extraschuss hinterher und zahlt noch einmal einen Teil.
var _salve := 0.0
var _salve_uhr := 0.0
var _salve_ort := Vector3.ZERO

func _salve_merken(wert: float, ort: Vector3) -> void:
	if Spiel.frei("kruemelsieb"):
		_salve += wert
		_salve_uhr = 0.7
		_salve_ort = ort

func _salve_nachschiessen(dt: float) -> void:
	if _salve <= 0.0:
		return
	_salve_uhr -= dt
	if _salve_uhr > 0.0:
		return
	Klang.spiele_flach("staubsalve")
	ich.ansicht.rueckstoss(Vector3(0, 0.1, 0.7), Vector3(0.12, 0, 0))
	effekte.zeigen("staub", (ich.muendung()["ort"] as Vector3) + ich.blick() * 1.2)
	effekte.zeigen("staub", _salve_ort + Vector3.UP * 0.8)
	effekte.zeigen("muenzen", _salve_ort)
	Spiel.treffer_melden(0.001, _salve * 0.08, Spiel.stand.schicht_nr)
	_salve = 0.0

@rpc("authority", "call_local", "reliable")
func _streuen(ort: Vector3, anzahl: int, wert: float, basis: int, haarig: bool) -> void:
	for k in anzahl:
		var w := randf() * TAU
		fusselfeld.anlegen(ort + Vector3(cos(w) * 0.4, 0.2 + randf() * 0.8, sin(w) * 0.4), Vector3(cos(w) * randf_range(1, 3), randf_range(2, 5), sin(w) * randf_range(1, 3)), 1.0, wert,
			Fusselfeld.HAARFARBE if haarig else Color.TRANSPARENT, 0, basis + k)

func streuen(ort: Vector3, anzahl: int, wert := 1.0) -> void:
	_streuen.rpc(ort, anzahl, wert, fusselfeld.kennungen_holen(anzahl), false)

# ---------- Haare ----------

func haare_schneiden(nrs: PackedInt32Array, kraft: float) -> void:
	if Spiel.bin_gastgeber():
		_schnitt.rpc(nrs, kraft, ich.ort)
	elif nrs.size() == 1:
		_schnitt_puffer[nrs[0]] = float(_schnitt_puffer.get(nrs[0], 0.0)) + kraft
	else:
		_schnitt_anfragen.rpc_id(1, nrs, kraft)

@rpc("any_peer", "call_remote", "reliable")
func _schnitt_anfragen(nrs: PackedInt32Array, kraft: float) -> void:
	if Spiel.bin_gastgeber() and nrs.size() < 200 and kraft > 0.0 and kraft < 1e6:
		var s: Spieler = spieler.get(multiplayer.get_remote_sender_id())
		if s:
			_schnitt.rpc(nrs, kraft, s.ort)

@rpc("authority", "call_local", "reliable")
func _schnitt(nrs: PackedInt32Array, kraft: float, von: Vector3) -> void:
	for nr in nrs:
		if nr < 0 or nr >= haarfeld.haare.size():
			continue
		var h := haarfeld.haare[nr]
		if h.zustand != Haarfeld.Z.STEHT or h.platz < 0:
			continue
		haarfeld.schneiden(h, kraft, von)
		_haar_merken(h)

func _haar_merken(h: Haarfeld.Haar) -> void:
	if h.dick:
		Spiel.stand.haare_dick[h.platz] = h.rest
	else:
		Spiel.stand.haare_duenn[h.platz] = h.rest

func _haar_gefaellt(nr: int, dick: bool, ort: Vector3) -> void:
	haare_gefaellt += 1
	if dick or _knick_uhr <= 0.0:
		_knick_uhr = 0.05
		Klang.spiele("haar_knickt", ort, 0.6 if dick else 1.25, 1.0 if dick else 0.5)
	if dick:
		effekte.zeigen("schnipsel", ort + Vector3.UP * 0.4)
		flaum.maehen(ort, 1.1)
		_dicke_gefaellt += 1
		if _dicke_gefaellt >= int(Spiel.bal.start()["knopf_rot"]["unter_haar_dick_nr"]) and not Spiel.stand.knopf_rot and _knopf == null:
			_knopf_zeigen(ort)
	if Spiel.bin_gastgeber():
		var o := Spiel.bal.objekt("haar_dick" if dick else "haar_duenn")
		var h := haarfeld.haare[nr]
		if dick:
			get_tree().create_timer(0.75, false).timeout.connect(func() -> void:
				streuen(h.p[7], int(o["laesst_fallen_fussel"])))
		else: # jedes dritte dünne Haar lässt einen Fussel fallen
			_fall_rest += float(o["laesst_fallen_fussel"])
			if _fall_rest >= 1.0:
				_fall_rest -= 1.0
				streuen(h.p[5], 1)

func _haar_aufgeschlagen(_nr: int, dick: bool, ort: Vector3) -> void:
	Klang.spiele("haar_schlaegt_auf", ort, 0.75 if dick else 1.2, 1.0 if dick else 0.6)
	effekte.zeigen("staub", ort)
	if dick:
		effekte.zeigen("flusen", ort)
		ich.wackeln(clampf(1.1 - ich.ort.distance_to(ort) / 22.0, 0.0, 0.75))
		fusselfeld.stossen(ort, 2.6, Vector3.UP * 6.0)

func haar_ansaugen(nr: int, dauer: float) -> void:
	if Spiel.bin_gastgeber():
		_haar_bestaetigen(nr, ich.id, dauer)
	else:
		_haar_anfragen.rpc_id(1, nr, dauer)

@rpc("any_peer", "call_remote", "reliable")
func _haar_anfragen(nr: int, dauer: float) -> void:
	if Spiel.bin_gastgeber() and nr >= 0 and nr < haarfeld.haare.size():
		_haar_bestaetigen(nr, multiplayer.get_remote_sender_id(), dauer)

func _haar_bestaetigen(nr: int, wer: int, dauer: float) -> void:
	var h := haarfeld.haare[nr]
	if h.zustand == Haarfeld.Z.LIEGT and h.platz >= 0:
		_haar_sog.rpc(nr, wer, dauer)

@rpc("authority", "call_local", "reliable")
func _haar_sog(nr: int, wer: int, dauer: float) -> void:
	var h := haarfeld.haare[nr]
	if not fusselfeld.muendungen.has(wer):
		return
	haarfeld.ansaugen(h, wer, dauer)
	h.rest = -1.0
	_haar_merken(h)

func _haar_verschluckt(nr: int, wer: int) -> void:
	if wer != ich.id:
		return
	haare_gesaugt += 1
	var h := haarfeld.haare[nr]
	var o := Spiel.bal.objekt("haar_dick" if h.dick else "haar_duenn")
	ich.saugen.angekommen({"menge": float(o["fussel"]), "wert": float(o["wert"]) * (Nachwirkung.HAAR_MAL if Nachwirkung.haare_gold(Spiel.stand) else 1.0), "farbe": Fusselfeld.HAARFARBE, "art": 2 if h.dick else 1})
	ich.ansicht.rueckstoss(Vector3(0, 0.5, 1.6) if h.dick else Vector3(0, 0.08, 0.3), Vector3(1.2, 0, 0.6) * (1.0 if h.dick else 0.2))
	if h.dick:
		Klang.spiele_flach("haar_weg", 0.8)
	else:
		_plopp({"menge": 1.0, "art": 0})

# ---------- Nester ----------

func nest_zupfen(nr: int, anzahl: int) -> void:
	if Spiel.bin_gastgeber():
		_nest_zupfen.rpc(nr, anzahl, fusselfeld.kennungen_holen(anzahl))
	else:
		_nest_anfragen.rpc_id(1, nr, anzahl)

@rpc("any_peer", "call_remote", "reliable")
func _nest_anfragen(nr: int, anzahl: int) -> void:
	if Spiel.bin_gastgeber() and nr >= 0 and nr < nester.liste.size() and anzahl > 0 and anzahl < 50:
		_nest_zupfen.rpc(nr, anzahl, fusselfeld.kennungen_holen(anzahl))

func _nestwert() -> float:
	var o := Spiel.bal.objekt("fusselnest")
	return float(o["wert"]) / float(o["fussel"])

@rpc("authority", "call_local", "reliable")
func _nest_zupfen(nr: int, anzahl: int, basis: int) -> void:
	var teile := nester.abnehmen(nr, anzahl)
	for k in teile.size():
		var p: Vector3 = teile[k][0]
		var weg := (p - nester.ort(nr)).normalized()
		fusselfeld.anlegen(p, weg * 2.5 + Vector3.UP * 3.0, 1.0, _nestwert(), teile[k][1], 3, basis + k)
	Spiel.stand.nester[nr] = nester.menge(nr)
	Klang.spiele("nest_zupfen", nester.ort(nr))
	effekte.zeigen("flusen", nester.ort(nr))

func nest_schlucken(nr: int) -> void:
	if Spiel.bin_gastgeber():
		_nest_schluck_ok(nr, ich.id)
	else:
		_nest_schluck_anfragen.rpc_id(1, nr)

@rpc("any_peer", "call_remote", "reliable")
func _nest_schluck_anfragen(nr: int) -> void:
	if Spiel.bin_gastgeber() and nr >= 0 and nr < nester.liste.size():
		_nest_schluck_ok(nr, multiplayer.get_remote_sender_id())

func _nest_schluck_ok(nr: int, wer: int) -> void:
	var n := nester.menge(nr)
	if n > 0:
		_nest_schluck.rpc(nr, wer, fusselfeld.kennungen_holen(n))

@rpc("authority", "call_local", "reliable")
func _nest_schluck(nr: int, wer: int, basis: int) -> void:
	var ort := nester.ort(nr)
	var teile := nester.abnehmen(nr, nester.menge(nr))
	for k in teile.size():
		fusselfeld.anlegen(teile[k][0], Vector3.ZERO, 1.0, _nestwert(), teile[k][1], 3, basis + k)
		fusselfeld.ansaugen(basis + k, wer, 1.0 + 1.5 * k / teile.size())
	Spiel.stand.nester[nr] = 0.0
	Klang.spiele("nest_schluck", ort)
	effekte.zeigen("staub", ort)
	effekte.zeigen("flusen", ort)
	if wer == ich.id:
		ich.ansicht.rueckstoss(Vector3(0, 0.8, 2.6), Vector3(2.0, 0, 1.0))
		ich.wackeln(0.5)

func maehen(ort: Vector3, radius: float) -> float:
	if Netz.verbunden:
		_maehen_andere.rpc(ort, radius)
	return flaum.maehen(ort, radius)

@rpc("any_peer", "call_remote", "unreliable")
func _maehen_andere(ort: Vector3, radius: float) -> void:
	flaum.maehen(ort, minf(radius, 4.0))

# ---------- Fundstück, Ereignisse, Durchbruch ----------

func _knopf_zeigen(ort: Vector3) -> void:
	_knopf = Modelle.laden("knopf_rot")
	_knopf_ort = ort
	add_child(_knopf)
	effekte.zeigen("funken", ort + Vector3.UP * 0.6)
	Klang.spiele("fund", ort)
	knopf_da.emit()
	hinweis.emit("Da liegt etwas Rotes unter dem Haar!")
	if not Spiel.knopf_gefunden.is_connected(_knopf_weg):
		Spiel.knopf_gefunden.connect(_knopf_weg)

func _knopf_weg() -> void:
	if _knopf:
		effekte.zeigen("funken", _knopf_ort + Vector3.UP * 0.6)
		_knopf.queue_free()
		_knopf = null
	Klang.spiele_flach("fund_nehmen")
	einblendung.emit("Roter Knopf gefunden", "Ab jetzt gibt es 10 % mehr Geld für alles.")

func _rieseln(n: int, text: String) -> void:
	hinweis.emit(text)
	if Spiel.bin_gastgeber():
		var z := RandomNumberGenerator.new()
		z.randomize()
		_regen.rpc(n, z.seed, fusselfeld.kennungen_holen(n))

@rpc("authority", "call_local", "reliable")
func _regen(n: int, saat: int, basis: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	fusselfeld.rieseln(n, z, basis)

func _ereignis(id: String) -> void:
	var e: Dictionary = {}
	for x: Dictionary in Spiel.bal.start()["ereignisse"]:
		if x["id"] == id:
			e = x
	if e.is_empty():
		return
	var f := Spiel.bal.koop_menge(Spiel.stand.spielerzahl_menge)
	match id:
		"magenknurren":
			knurren(float(e["dauer_s"]))
		"schnarcher":
			_schnarch = float(e["dauer_s"])
			Klang.spiele_flach("schnarchen")
	_rieseln(int(roundf(float(e["fussel"]) * f)), e["text"])

var erklaert := ""                      # solange das gesetzt ist, erklärt jeder Hinweis diesen frischen Kauf (anzeige.gd)

func _gekauft(id: String, _stufe: int) -> void:
	erklaert = id
	_kauf_erklaeren(id)
	erklaert = ""

func _kauf_erklaeren(id: String) -> void:
	if id == "handsauger" and ich.werkzeug == "hand":
		ich.werkzeug_waehlen(1)
	elif id == "rasierer" and Spiel.frei("rasierer"):
		ich.werkzeug_waehlen(2)
		hinweis.emit("Rasierer: linke Maustaste halten und durchs Haar laufen.")
	elif id == "rotzrakete":
		hinweis.emit("Q halten: Seil spannen. Loslassen: dorthin fliegen, wo du hinschaust.")
	elif id == "troepfchenlupe":
		hinweis.emit("Der Tropfen am Rüssel bündelt den Sog: Was in der Mitte liegt, kommt doppelt so schnell.")
	elif id == "fusselharke" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Harke: an einen großen Brocken gehen, linke Maustaste halten und rückwärts ziehen.")
	elif id == "schaumkanone" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Schaumkanone: Insel einschäumen und kurz warten. Der Schlamm läuft von selbst los.")
	elif id == "rasierhobel":
		hinweis.emit("Oben auf dem Bauch, Mausrad wechselt: erst mit der Schaumkanone einschäumen, dann glatt ziehen.")
	elif id == "frostsprueher" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Frostsprüher: Klumpen einfrieren, bis er klirrt. Dann genügt ein Stoß.")
	elif id == "magnet" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Magnet: linke Maustaste halten. Danach den Sauger nehmen, der Schwarm fliegt von selbst hinein.")
	elif id == "gasballon" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Gasballon: An einem Schlot oder einer Wolke linke Maustaste halten. Loslassen, und er treibt mit dem Wind davon.")
	elif id == "zuender":
		hinweis.emit("Zünder: Mit der rechten Maustaste setzt du den Ballon ab, noch einmal rechts wirft den Funken.")
	elif id == "schlotsurfen":
		hinweis.emit("Stellt euch auf einen Schlot. Wer genau beim Puff springt, fliegt bis zur Decke.")
	elif id == "laufsauger":
		hinweis.emit("Der Laufsauger kommt am Trichter aus dem Boden. E steigt ein, vier Leute haben Platz.")
	elif id == "kettenreaktion":
		hinweis.emit("Lasst Gaswolken nah beieinander liegen. Ein Knall zündet die nächste.")
	elif id == "bohnenkanone":
		hinweis.emit("Die Bohnenkanone steht am Trichter. E schießt, dann heißt es warten.")
	elif id == "glutpresse":
		hinweis.emit("F halten: 100 Superfusseln werden ein Megafussel. Er raucht ein wenig.")
	elif id == "schwarzes_loch_im_beutel":
		if ich.im_nabel():
			ich.werkzeug_waehlen(2)
		hinweis.emit("Teebeutel mit Loch: linke Taste halten, dann fliegt er an der Schnur hinaus. Das Mausrad gibt Schnur nach.")
	elif id == "moebelschlucker":
		hinweis.emit("Stühle und Kommoden gehen nach dem ersten Knick ganz hindurch, Schränke etwas später.")
	elif id == "staubfaenger":
		hinweis.emit("Unter Brunos Bett steht jetzt ein Schild. Schaut mal nach.")
	elif id == "kissenschlacht":
		hinweis.emit("Springt auf ein Kissen! Oder E: aufheben, rechte Maustaste: werfen.")
	elif id == "wecker":
		hinweis.emit("Brunos Wecker steht neben der Tür. Er klingelt alle drei Minuten, mit E auch früher.")
	elif id == "milbenumzug":
		hinweis.emit("Das ganze Volk packt mit an. Die Beschriftung stimmt nicht.")
	elif id == "erinnerungsstuecke":
		hinweis.emit("Im Haus schimmert etwas. Haltet es ans Ohr (E).")
	elif id == "schlafwandler":
		hinweis.emit("C lange halten: „Umdrehen!“ Alles rutscht dorthin, wohin ihr schaut. Danach schläft er vier Minuten fest.")
	elif id == "moebelpresse":
		hinweis.emit("Am Trichter klappen die Pakete jetzt auf, eins stößt das nächste an.")
	elif id == "roentgenbrille":
		hinweis.emit("X: Brille auf und ab. Blau geht schnell, Gold ist ein Fund, bei Rosa lieber Abstand halten.")
	elif id == "angelhaken":
		hinweis.emit("Y: Haken schießen. Mitten im Zug loslassen, dann fliegst du im Bogen weiter.")
	elif id == "deo_rakete":
		hinweis.emit("In der Luft Umschalt halten: Die Deodose schiebt dich dorthin, wo du hinschaust.")
	elif id == "kaugummi_trampolin":
		hinweis.emit("Lass dich auf einen weichen Faden fallen. Wer genau beim Aufkommen springt, kommt bis zur Decke!")
	elif id == "splitterkette":
		hinweis.emit("Friere mehrere Klumpen, die zusammenhängen. Ein Schlag läuft durch alle.")
	elif id == "scheitelschlag" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Kamm: gedrückt halten, bis der Glanz oben ankommt, und genau dann loslassen. Die ganze Reihe zerspringt!")
	elif id == "haarspray_fackel":
		hinweis.emit("Noch einmal 2 drücken: Haarspray-Fackel. Das Feuer springt auf die Nachbarhaare über.")
	elif id == "lockenwickler":
		hinweis.emit("F halten: Gepresstes wird aufgewickelt. Triff damit die Mühle, dann hält der Schwung zehn Sekunden.")
	elif id == "stachelschlucker":
		hinweis.emit("Splitter fliegen jetzt im hohen Bogen in die Düse, auch von der Seite.")
	elif id == "foenwind":
		hinweis.emit("Im nächsten Kitzelrausch bläst Rockos Fön dorthin, wo du mit der rechten Maustaste hinzeigst.")
	elif id == "stagedive":
		hinweis.emit("Spring mit Anlauf in die Tiefe: Die Milben fangen dich auf und tragen dich, wohin du schaust.")
	elif id == "autogrammjaeger":
		hinweis.emit("Ab jetzt ist jeder fünfte Fund von Rocko signiert.")
	elif id == "glitzerfilter":
		Klang.spiele_flach("filter_an")
		hinweis.emit("Der Schlamm rieselt hinten heraus. Eure Schüsse sind jetzt Kometen!")
	elif id == "discokugel":
		if ich.im_nabel():
			ich.werkzeug_waehlen(2)
		hinweis.emit("Linke Maustaste: Kugel aufhängen. Dann auf sie zielen und halten, bis alles funkelt. Noch einmal 2: Hammer.")
	elif id == "stimmgabel":
		if ich.im_nabel():
			ich.werkzeug_waehlen(2)
		hinweis.emit("Stimmgabel: ans Metall gehen, linke Maustaste halten. Wo die Muster leuchten, brummt der ganze Ring mit.")
	elif id == "magnetschuhe":
		hinweis.emit("Lauf einfach auf den Ring zu, klack, klack. Oben ist, wo die Füße sind. Leertaste löst die Schuhe.")
	elif id == "rostregen":
		hinweis.emit("Lasst die Gabel 20 Sekunden am Stück klingen, dann rieselt der Rost eine Minute von selbst weiter.")
	elif id == "tiefer_ton":
		hinweis.emit("Der tiefe Ton lässt den Boden wandern: Alles rutscht dorthin, wohin du schaust.")
	elif id == "hoher_ton":
		hinweis.emit("Der hohe Ton geht durch Metall und Wand. Ziel auf eine Platte, auch wenn sie weit weg ist.")
	elif id == "kletterseilschaft":
		hinweis.emit("Hepp. Hepp. Hepp. Die Milben hängen in einer Kette am Ring und reichen den Rost hinunter.")
	elif id == "rostfresser":
		hinweis.emit("Der Rostfresser brummt immer tiefer, je voller der Tank ist.")
	elif id == "gravur":
		hinweis.emit("Innen auf dem Ring steht ein Spruch. Jeder freie Buchstabe bringt für immer etwas mehr Geld.")
	elif id == "glockenschlag":
		hinweis.emit("Schieß mit dem Sauger gegen eine blanke Stelle am Ring. DONG! Acht Sekunden lang zählt alles doppelt.")
	elif id == "ohrlaeppchen_echo":
		hinweis.emit("Fünf Sekunden nach jedem Schlag kommt der Ton von Rockos Ohr zurück. Das kitzelt.")
	elif id == "spiegelstiefel":
		hinweis.emit("Umschalt im Laufen: über das Moor gleiten. Eure Spur trocknet den Boden.")
	elif id == "roadies":
		hinweis.emit("Milbenpfeife in der Hand, rechte Maustaste auf den Boden: Die Roadies tragen den Trichter dorthin.")
	elif id == "glitzerbombe":
		hinweis.emit("G: Glitzerbombe. In der Wolke reicht jeder Lichtstrahl doppelt so weit.")
	elif id == "glitzerpresse":
		hinweis.emit("Gepresster Glitzer wird in der Mühle zu Konfetti und lädt die Kitzelanzeige.")
	elif id == "schatzglanz":
		hinweis.emit("Funde ziehen jetzt Glitzer an. Haltet Ausschau nach funkelnden Hügeln.")
	elif id == "schalldaempfer":
		hinweis.emit("Ein Strumpf über dem Auspuff: Der Sauger flüstert. Fast voll brüllt er und zieht kräftiger.")
	elif id == "buehnennebel":
		hinweis.emit("Alle vier Minuten zieht Niesnebel durch die Falten. Was noch festsitzt, leuchtet.")
	elif id == "schunkelkitzel":
		hinweis.emit("Im nächsten Kitzelrausch schaukelt der ganze Bauch, und alles schwappt zum Trichter.")
	elif id == "fanclub":
		Klang.spiele_flach("menge_jubel_gross")
		hinweis.emit("Aus aller Welt kommen Fans mit Koffern, Fahnen und Fragen. Schaut euch um!")
	elif id == "mottenlampe":
		if ich.im_nabel():
			ich.werkzeug_waehlen(2)
		hinweis.emit("Mottenlampe: auf ein Nest leuchten und halten. Die Motten folgen dem Licht samt Beute. Loslassen: Alles fällt herunter.")
	elif id == "essensstaende":
		hinweis.emit("Neben dem Trichter steht jetzt ein Zuckerwattestand. Für das erste Drittel jeder Ladung zahlen die Milben doppelt.")
	elif id == "glutkern":
		hinweis.emit("Beim Pressen entstehen jetzt Glutkerne. Sie leuchten, und Motten lieben sie.")
	elif id == "feuerwerk":
		hinweis.emit("Neben dem Trichter steht eine Rakete im Marmeladenglas. E: anzünden")
	elif id == "crowdsurfen":
		hinweis.emit("Umschalt im Laufen: La Ola! Die Welle trägt dich, wohin du schaust, samt allem, was lose herumliegt.")
	elif id == "baendchenkontrolle":
		Klang.spiele_flach("kordel")
		hinweis.emit("„Bändchen, bitte!“ Eine Milbe an der Düse lässt Wertvolles zuerst hinein.")
	elif id == "zahme_motten":
		hinweis.emit("Zwanzig Motten haben jetzt Namen, einen Stall und keine Angst mehr vor der Mühle.")
	elif id == "buehnenpass":
		hinweis.emit("Neben der Bühne ist eine Tür mit einem Stern: Rockos Garderobe. Geht einmal hin!")
	elif id == "blasenflug":
		hinweis.emit("In der Luft Leertaste halten: Die Kaugummiblase trägt dich.")
	elif id == "handpresse":
		hinweis.emit("F halten: Je 100 Fusseln im Tank werden ein Knäuel, 2,5-mal so viel wert.")
	elif id == "wollsocken":
		hinweis.emit("Umschalt halten: Hänge hinunterrutschen und dabei weitersaugen.")
	elif id == "haarliane":
		hinweis.emit("Acht Haare hängen in den Nabel. Spring eins an und schwing dich hinüber.")
	elif id == "laserpointer" and ich.im_nabel():
		ich.werkzeug_waehlen(2)
		hinweis.emit("Laserpointer: linke Maustaste halten. Nur Licht schneidet Salz. E stellt ihn auf den Ständer.")
	elif id == "taschenspiegel" and ich.im_nabel():
		ich.werkzeug = "laserpointer"
		ich.werkzeug_waehlen(2)
		hinweis.emit("Taschenspiegel: linke Maustaste setzt einen in den Strahl. Gehalten lenkst du das Licht dorthin, wohin du schaust.")
	elif id == "kristallsegel":
		hinweis.emit("In der Luft Leertaste halten: Das Segel geht auf. Über leuchtenden Kristallen trägt es dich nach oben.")
	elif id == "schlund":
		hinweis.emit("Angeschnittene Kristalle verschluckt der Sauger jetzt am Stück: einfach draufhalten.")
	elif id == "glaeserner_ton":
		hinweis.emit("Jede Farbe hat ihren Ton. Drei gleiche kurz nacheinander anstoßen oder beschießen: Alle dieser Farbe schwingen mit.")
	elif id == "lichtmuehle":
		hinweis.emit("Die Lichtmühle steht neben dem Trichter. Richtet einen Strahl auf sie, dann bleibt der Schwung oben.")
	elif id == "leuchtmilben":
		hinweis.emit("Leuchtmilben: Wo ein Strahl ins Leere geht, stellt sich eine Milbe mit ihrem Spiegel hin.")
	elif id == "nasenhaar_peitsche":
		hinweis.emit("Nasenhaar-Peitsche: mit 2 oder dem Mausrad in die Hand nehmen. Links knallt sie, rechts zieht sie dich hin.")
	elif id == "wolkenzieher":
		hinweis.emit("Beim Saugen mit der Maus Kreise ziehen: Die Wolke wickelt sich auf wie Zuckerwatte.")
	elif id == "blitzableiter":
		if ich.im_nabel():
			ich.werkzeug_waehlen(2)
		hinweis.emit("Rechte Maustaste auf ein Gewitter halten: Blitz ins Glas. Linke Maustaste lässt ihn los, der Rest geht von allein.")
	elif id == "windhose":
		hinweis.emit("In der Luft Leertaste halten und die Maus im Kreis drehen: Der Sauger wird zur Windhose.")
	elif id == "fliegen":
		hinweis.emit("Zweimal Leertaste.")
	elif id == "schaefchenmilben":
		hinweis.emit("Milben mit Hut und Hirtenstab treiben jetzt kleine Wolken zum Trichter.")
	elif id == "regenmuehle":
		hinweis.emit("Über der Mühle hängt eine Wolke. Solange es dort regnet, zahlt sie doppelt.")
	elif id == "eiswolke":
		hinweis.emit("Der erste Schauer jedes Gewitters fällt jetzt als Hagel, und er klingelt.")
	elif id == "wettermacher":
		hinweis.emit("Am Barometer neben der Mühle wählt ihr, wovon er als Nächstes träumt.")
	elif id == "sternschnuppen":
		hinweis.emit("Haltet Ausschau am Himmel. Wer eine Sternschnuppe im Flug fängt, hat einen Wunsch frei.")
	elif id == "doppelsprung":
		hinweis.emit("In der Luft noch einmal Leertaste drücken.")
	elif id == "sprengbrause":
		hinweis.emit("G drücken: ein Tütchen Knisterpulver werfen, und dann weglaufen!")
	elif id == "pfefferkanone":
		hinweis.emit("Sie steht am Nabelrand und schaut auf Brunos Nase. Ist Schicht %d geschafft, darf geniest werden." % Nieser.noetige_schicht(Spiel.bal, Spiel.stand))
	elif id == "zweiter_fangtrichter":
		hinweis.emit("T drücken: Der zweite Trichter kommt dorthin, wo du hinschaust.")
	elif id == "chips_schlitten":
		hinweis.emit("Er steht am Trichter. E: einsteigen, W: anschieben, der Blick lenkt.")
	elif id == "tauchpumpe":
		hinweis.emit("V drücken: Pumpe in den Schlamm werfen. Dann linke Maustaste halten, sie saugt, egal wohin du schaust.")
	elif id == "kronkorken_boot":
		hinweis.emit("Es liegt am Trichter. E: einsteigen und Schlamminseln rammen.")
	elif id == "saugmobil":
		hinweis.emit("Es steht am Trichter. E: einsteigen. Einer lenkt, drei bedienen die Schläuche.")
	elif id == "kitzelfeder":
		hinweis.emit("3 drücken: Feder nehmen und über nackte Haut streichen. Ist die Kitzelanzeige voll: C drücken.")
	elif id == "fusselangel":
		hinweis.emit("4 drücken: Angel nehmen. Linke Maustaste: im Nabel auswerfen. Beißt etwas an, gleich noch einmal klicken.")
	elif id == "rueckspuelung":
		hinweis.emit("C halten: Der Sauger pustet. Damit gehen Kaugummiblasen auf und Haufen wandern.")
	elif id == "umbaubank":
		hinweis.emit("Sie steht im Lager und am Trichter. E: Aus zwei Werkzeugen wird ein neues, es liegt dann auf Taste 5.")
	elif id == "schleimrutsche":
		hinweis.emit("Umschalt und T: Die Rutsche spannt sich dorthin, wo du hinschaust. Auch Knäuel rutschen darauf.")
	elif id == "schwungspeicher":
		hinweis.emit("Am Trichter steht jetzt eine Uhrfeder und spart einen Teil vom Geld. B drücken: sofort auszahlen.")
	elif id == "bauchtrommel":
		hinweis.emit("Sie steht neben dem Trichter. E drücken, wenn sie leuchtet, und im Takt trommeln.")
	elif id == "milbenpfeife":
		hinweis.emit("6 drücken: Pfeife nehmen. Auf ein verschüttetes Haus zeigen und linke Maustaste tippen: Alle laufen hin.")
	elif id == "auftraege":
		hinweis.emit("Das Schwarze Brett steht am Marktplatz. Was die Milben sich wünschen, hängt jetzt links als Zettel.")
	elif id == "reitmilbe":
		hinweis.emit("N drücken: Reitmilbe rufen, noch einmal N: aufsteigen.")
	elif id == "basar":
		hinweis.emit("Der Stand ist am Marktplatz und noch einmal oben im Lager. E: Angebot ansehen.")
	elif id == "wirbelsturm_im_glas":
		hinweis.emit("2 drücken: Glas nehmen. Linke Maustaste halten, bis der Deckel klappert, dann loslassen.")
	elif id == "sturmritt":
		hinweis.emit("Lauf mitten in deinen Wirbel hinein. Er fliegt, wohin du schaust.")
	elif id == "ringschlitten":
		hinweis.emit("Umschalt halten und im Kreis rodeln: Jede Runde macht dich schneller.")
	elif id == "ueberdruck":
		hinweis.emit("Mausrad gedrückt halten: Luft anhalten, bis drei zählen, dann saugst du alles ringsum ein.")
	elif id == "milbenarmee":
		hinweis.emit("6 drücken: Milbenpfeife nehmen. Rechte Maustaste halten: Fahne schwenken, und Tausende stürmen los.")
	elif id == "volle_ladung":
		hinweis.emit("Tank ganz voll saugen, dann rechte Maustaste halten: Alles fliegt als eine Riesenkugel.")

## Der Durchbruch der tiefsten Schicht. Der Gastgeber ruft, alle sehen es.
func durchbruch() -> void:
	if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
		var nr := Spiel.stand.schicht_nr
		Spiel.durchbruch_ausloesen()
		_durchbruch_zeigen.rpc(nr)

@rpc("authority", "call_local", "reliable")
func _durchbruch_zeigen(nr: int) -> void:
	ich.gebunden = false
	ich.wackeln(1.4)
	ich.kopfstoss(Vector3(0, 2.0, 0))
	if nr == 1:
		pfropf.plopp()
		for k in 5:
			effekte.zeigen("flusen", Vector3(randf_range(-12, 12), 2, randf_range(4, 20)))
		if Spiel.bin_gastgeber():
			_regen.rpc(60, randi(), fusselfeld.kennungen_holen(60))
	elif nr == 3 and Spiel.LETZTE_SCHICHT > 3: # im Fallen in den Schlamm: Bild schwarzbraun, dann taucht man im neuen See auf
		eingetaucht.emit()
		Klang.spiele_flach("schlamm_eintauchen")
		for k in 2:
			await get_tree().process_frame
		schicht_oeffnen(4)
		for s: Spieler in spieler.values():
			if s.lokal and s.ort.y < Gelaende.LIPPE:
				s.tempo = Vector3.ZERO
				s.ort.y = schichtwelt.see.masse.spiegel - 1.6
	elif Riese.geht_tiefer(Spiel.bal, nr):
		schicht_oeffnen(nr + 1)
		takt.beginnen(nr + 1)
		if schichtwelt.wolken:
			schichtwelt.wolken.ankommen()
	lager_wachsen()
	effekte.zeigen("funken", muehle.ruhe + Vector3.UP * 4.0)
	# kurze Zeitlupe, dann der Blick in die Tiefe
	if not Netz.verbunden and nr != 3 and nr != Nieser.BRUNO_ENDE:
		Engine.time_scale = 0.3
		get_tree().create_timer(0.4, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	if Riese.geht_tiefer(Spiel.bal, nr):
		var t := Thema.fuer(nr + 1)
		get_tree().create_timer(1.6, false).timeout.connect(func() -> void: einblendung.emit(t.titel, t.unter))

## Der Erste, der in einer neuen Schicht landet, schaltet ihre Knöpfe für alle frei.
func _ankunft() -> void:
	var nr := Spiel.stand.schicht_nr
	if nr <= Spiel.stand.tiefste or schichtwelt == null or schichtwelt.thema.nr != nr or not Spiel.bin_gastgeber():
		return
	for s: Spieler in spieler.values():
		if s.im_nabel() and s.ort.y < schichtwelt.thema.frisch + 10.0:
			Spiel.schicht_betreten(nr)
			return

## Nach einem Nieser: Wer eine Schicht schon kennt, muss ihr Ende nicht noch einmal von Hand öffnen.
var _alt_uhr := 0.0

func _alte_schicht(dt: float) -> void:
	var nr := Spiel.stand.schicht_nr
	if not Spiel.bin_gastgeber() or not Spiel.ist_bereit() or not Nieser.ist_alt(Spiel.stand, nr) or nr == Nieser.BRUNO_ENDE: # das Mützchen setzt man ihm jedes Mal selbst auf
		_alt_uhr = 0.0
		return
	var vorher := _alt_uhr
	_alt_uhr += dt
	if vorher < 0.5 and _alt_uhr >= 0.5:
		_von_selbst.rpc(nr)
	if nr == 1 and vorher < 1.6 and _alt_uhr >= 1.6:
		durchbruch()
	elif nr == 3 and schichtwelt.chip and int(vorher / 0.35) != int(_alt_uhr / 0.35):
		for k in 5:
			if schichtwelt.chip.offen(k):
				schichtwelt.chip_hauen(k, Chipboden.RISS_S)
				break

@rpc("authority", "call_local", "reliable")
func _von_selbst(nr: int) -> void:
	hinweis.emit("Den Weg kennt ihr schon. Er geht von selbst auf!")
	if nr == 2 and schichtwelt.knoten:
		schichtwelt.knoten.geloest.fill(true)
		schichtwelt.knoten.rollen()
	elif nr == 4 and schichtwelt.stoepsel:
		schichtwelt.stoepsel.ziehen_fertig()
	elif nr == 5 and schichtwelt.blase:
		schichtwelt.blase.von_selbst = true
	elif nr == 6 and schichtwelt.murmel:
		schichtwelt.murmel.von_selbst = true
	elif nr == 7 and schichtwelt.fest:
		schichtwelt.fest.von_selbst = true
	elif nr == 8 and schichtwelt.orgel:
		schichtwelt.orgel.von_selbst = true
	elif nr == 9 and schichtwelt.schnitt:
		schichtwelt.schnitt.von_selbst = true
	elif nr == 12 and schichtwelt.moor:
		schichtwelt.moor.ball.von_selbst()
	elif nr == 13 and schichtwelt.piercing:
		schichtwelt.piercing.laeuten.von_selbst()
	elif nr == 19 and schichtwelt.wolken:
		schichtwelt.wolken.amboss.von_selbst()
	elif nr == 17 and schichtwelt.zimmer:
		schichtwelt.zimmer.auszug.von_selbst()
	elif nr == 15 and schichtwelt.festplatz:
		schichtwelt.festplatz.motte.von_selbst()

# ---------- Mitspieler ----------

func werkzeug_melden(name: String) -> void:
	if Netz.verbunden:
		_werkzeug.rpc(name)

@rpc("any_peer", "call_remote", "reliable")
func _werkzeug(name: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not spieler.has(id):
		_spieler_anlegen(id, false)
	(spieler[id] as Spieler).werkzeug = name

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _lage(ort: Vector3, gier: float, nick: float, tut: int) -> void: # 1 arbeitet, 2 schwebt an der Kaugummiblase, 4 bläst, 8 Deo-Rakete, 16 Magnetsturm, 32 Kristallsegel, 64 gleitet, 128 Ringschlitten
	var id := multiplayer.get_remote_sender_id()
	if not spieler.has(id):
		_spieler_anlegen(id, false)
	(spieler[id] as Spieler).figur.empfangen(ort, gier, nick, tut & 1 != 0)
	(spieler[id] as Spieler).figur.blase = tut & 2 != 0
	(spieler[id] as Spieler).figur.blaest = tut & 4 != 0
	(spieler[id] as Spieler).figur.raketet = tut & 8 != 0
	(spieler[id] as Spieler).figur.stuermt = tut & 16 != 0
	(spieler[id] as Spieler).figur.rodelt = tut & 256 != 0
	(spieler[id] as Spieler).figur.segelt = tut & 32 != 0
	(spieler[id] as Spieler).figur.fliegt = tut & 128 != 0
	(spieler[id] as Spieler).gleitet = tut & 64 != 0

## Dasselbe für jemanden, der am Piercingring haftet: in Ringkoordinaten, damit es auch stimmt, während er sich dreht
@rpc("any_peer", "call_remote", "unreliable_ordered")
func _ringlage(wo: Vector3, lage: Quaternion, gier: float, nick: float, tut: int) -> void:
	var s: Spieler = spieler.get(multiplayer.get_remote_sender_id())
	if s and wo.is_finite() and lage.is_finite():
		s.figur.empfangen_ring(wo, lage.normalized(), gier, nick, tut & 1 != 0)

func _mitspieler_da(id: int) -> void:
	hinweis.emit("Ein Mitspieler ist da!")
	if Spiel.bin_gastgeber():
		Spiel.spielerzahl_setzen(Netz.mitspieler.size())
	_spieler_anlegen(id, false)

func _mitspieler_weg(id: int) -> void:
	if schichtwelt:
		schichtwelt.schlitten.vergessen(id)
		schichtwelt.boot.raus(id)
		schichtwelt.mobil.raus(id)
		if schichtwelt.laeufer:
			schichtwelt.laeufer.raus(id)
			schichtwelt.orgel.mitspieler_weg(id)
		if schichtwelt.licht:
			schichtwelt.licht.mitspieler_weg(id)
	reitmilbe.vergessen(id)
	himmelslager.vergessen(id)
	dive.getragen.erase(id)
	surfen.reiter.erase(id)
	if spieler.has(id):
		(spieler[id] as Spieler).queue_free()
		spieler.erase(id)
		fusselfeld.muendungen.erase(id)
	if Spiel.bin_gastgeber():
		Spiel.spielerzahl_setzen(Netz.mitspieler.size())

## Wird beim Beitritt gerufen, sobald die Welt des neuen Mitspielers steht. nr = die Schicht, die er gebaut hat
@rpc("any_peer", "call_remote", "reliable")
func welt_anfragen(nr: int) -> void:
	var wer := multiplayer.get_remote_sender_id()
	Netz.welt_steht(wer)
	if ich: # er soll gleich sehen, was man schon in der Hand hat
		_werkzeug.rpc_id(wer, ich.werkzeug)
	if not Spiel.bin_gastgeber():
		return
	if nr != Spiel.stand.schicht_nr:
		Spiel.welt_neu_senden(wer)
		return
	var s := Spiel.stand
	_oben_empfangen.rpc_id(wer, s.haare_duenn, s.haare_dick, s.nester, flaum.als_text())
	_welt_empfangen.rpc_id(wer, fusselfeld.packen(), schichtwelt.welt_packen() if schichtwelt else {})
	finale.nachholen(wer)

func gebaute_schicht() -> int:
	return schichtwelt.thema.nr if schichtwelt else 1

@rpc("authority", "call_remote", "reliable")
func _welt_empfangen(d: Dictionary, nabel: Dictionary) -> void:
	fusselfeld.auspacken(d)
	if schichtwelt and not nabel.is_empty():
		schichtwelt.welt_auspacken(nabel)
	if not Spiel.stand.durchbruch:
		beifussel.leeren()
		beifussel.streuen(fusselfeld.liegende())

## Was die anderen oben gemäht und gezupft haben, während hier noch gebaut wurde
@rpc("authority", "call_remote", "reliable")
func _oben_empfangen(duenn: PackedFloat32Array, dick: PackedFloat32Array, volle: PackedFloat32Array, gemaeht: String) -> void:
	for h in haarfeld.haare:
		var reste := dick if h.dick else duenn
		if h.platz < 0 or h.platz >= reste.size() or is_equal_approx(h.rest, reste[h.platz]):
			continue
		if h.dick and h.rest > 0.0 and reste[h.platz] <= 0.0:
			_dicke_gefaellt += 1
		haarfeld.nachholen(h, reste[h.platz])
		_haar_merken(h)
	for nr in mini(volle.size(), nester.liste.size()):
		if nester.menge(nr) > int(volle[nr]):
			nester.abnehmen(nr, nester.menge(nr) - int(volle[nr]))
			Spiel.stand.nester[nr] = volle[nr]
	flaum.aus_text(glatthaut.flaum_text(gemaeht))

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	RenderingServer.global_shader_parameter_set("boden_luft", 0.0)
	Klang.alle_schleifen_aus()
	RenderingServer.global_shader_parameter_set("spieler_ort", Vector4(0, -1000, 0, 0))
	# Die Stoffe gehören allen Welten: Wer mit Röntgenbrille ins Menü geht, sähe sonst auch das nächste Spiel durchscheinend
	Look.roentgen_setzen(0.0)
	for r: Array in [["haut", "glanzlauf", 0.0], ["metallstachel", "magnet", Vector3(0, -999, 0)], ["fundgrube_boden", "huepfen", 0.0], ["kleinkram", "huepfen", 0.0], ["kleinkram_fern", "huepfen", 0.0]]:
		if Look._mat.has(r[0]):
			(Look._mat[r[0]] as ShaderMaterial).set_shader_parameter(r[1], r[2])
