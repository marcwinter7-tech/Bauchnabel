extends Node
## Spielt Schicht 1 mit dem automatischen Spieler durch und schreibt, wann was passiert.
## godot --headless --path . --fixed-fps 30 res://tests/durchspielen.tscn -- [sekunden=900] [dreh=5] [pause=1.6] [ablegen=80] [nieser=1 vor_nieser=81] [stand=81] [glatt=1] [texte=1]
## glatt=1: Runde nach einem Nieser, vor dem der ganze Bauch glatt rasiert war, es wachsen nur Inseln nach

var auto := Autospieler.new()
var welt: Welt
var _arg := {"sekunden": "900", "dreh": "5", "pause": "1.6", "zeit": "0"}
var _letzte := 0.0
var _laengste := 0.0
var _naechste_zeile := 60.0
var _echt := 0
var _fertig := -1.0
var _szene: Node
var _haenger_zeit := 0.0
var _haenger_menge := -1.0
var _runden_alt := -1
var _runden_zeit := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	Steuerung.tasten_anlegen()
	Spiel.gutgeschrieben.connect(func(betrag: float, menge: float, _s: float) -> void:
		var helfer := menge * float(Spiel.wert("preis")) * float(Spiel.bal.schicht(Spiel.stand.schicht_nr)["wert"]) * Helfer.wertfaktor(Spiel.bal, Spiel.werte())
		_geld["Helfer" if absf(betrag - helfer) < helfer * 1e-6 else "selbst"] += betrag)
	Spiel.fund_gemacht.connect(func(_id: String, betrag: float) -> void: _geld["Funde"] += betrag)
	Spiel.feder_los.connect(func(betrag: float) -> void: _geld["Feder"] += betrag)
	Spiel.speichern_erlaubt = _arg.get("speichern", "1") == "1" # wie im echten Spiel, auf Platz 97: Ein Fehler beim Speichern leerte lange jede neue Schicht, und keiner sah es
	Spiel.neues_spiel(97)
	auto.drehtempo = float(_arg["dreh"])
	auto.im_takt = float(_arg.get("takt", "0.5"))
	Klang.takt.folgt_ton = false
	auto.pause_je_kauf = float(_arg["pause"])
	auto.tanzt = _arg.get("tanz", "1") == "1"
	if _arg.has("schicht"): # gleich in einer späteren Schicht beginnen, mit dem üblichen Stand
		Ausgangsstand.setzen(int(_arg["schicht"]), float(_arg.get("geld", "-1")))
		if int(_arg["schicht"]) == 15: # Gravur, Glockenschlag und Taktmühle aus 13 und 14 fehlen auf diesem Zweig: ihr Geld ersetzen
			Spiel.wunsch_setzen({"preis": 1.9}, 1e9)
		Spiel.stand.spielzeit = 0.0 # alle Zeiten zählen ab hier
		if _arg.has("fast"): # kurz vor dem Durchbruch beginnen
			(func() -> void: Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]).call_deferred()
	if _arg.has("anteil"): # mitten in der Schicht beginnen, zum Beispiel anteil=0.25
		Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]) * float(_arg["anteil"])
	for id: String in String(_arg.get("kauf", "")).split(",", false): # zum Beispiel kauf=bohnenkanone,laufsauger
		Spiel.stand.stufen[id] = 1
	if _arg.has("stand"): # einen abgelegten Stand weiterspielen
		assert(Spiel.spiel_laden(int(_arg["stand"])))
		Spiel.platz = 97
	if Spiel.stand.spielzeit > 0.0 and not _arg.has("stand"): # bei Rocko läuft die Uhr schon, gezählt wird ab jetzt
		_arg["sekunden"] = str(float(_arg["sekunden"]) + Spiel.stand.spielzeit)
		_letzte = Spiel.stand.spielzeit
		_naechste_zeile = Spiel.stand.spielzeit + 60.0
	_szene_bauen()
	if _arg.has("glatt"):
		var r := welt.glatthaut.regel
		for i in r.felder.size():
			r.felder[i] |= Glattrasur.GLATT
		Spiel.stand.nieser = 1
		Spiel.stand.glattrasur = r.als_daten()
		Glattrasur.neue_runde(Spiel.bal, Spiel.stand)
		_szene.free()
		_szene_bauen()
	_echt = Time.get_ticks_msec()
	auto.kauf.connect(_kauf_schreiben)
	Spiel.runde_neu.connect(func(h: int) -> void:
		print("%s  GROSSER NIESER, %d Hatschis, Runde brachte %s" % [_uhr(Spiel.stand.spielzeit), h, Zahlen.geld(Spiel.stand.runde_ab)])
		await get_tree().process_frame
		await get_tree().process_frame
		_szene = get_node("Spielszene")
		welt = _szene.get_node("Welt")
		auto = Autospieler.new()
		auto.kauf.connect(_kauf_schreiben)
		auto.welt = welt
		auto.wuensche = Wunschspieler.new(auto)
		_texte())
	Spiel.zurueckgekauft.connect(func(n: int) -> void: print("%s  %d Stufen zurückgekauft, Rest %s" % [_uhr(Spiel.stand.spielzeit), n, Zahlen.geld(Spiel.stand.geld)]))
	Spiel.ereignis.connect(func(id: String) -> void: print("%s  Ereignis %s" % [_uhr(Spiel.stand.spielzeit), id]))
	Spiel.geld_geaendert.connect(func(_g: float, plus: float) -> void: # große Brocken: Funde, Wünsche, Belohnungen
		if Spiel.stand.schicht_nr > 1 and plus > maxf(1.0, Spiel.euro_pro_minute() - plus):
			print("%s  GROSSES GELD %s auf einmal, Modus %s, %s" % [_uhr(Spiel.stand.spielzeit), Zahlen.geld(plus), Autospieler.M.keys()[auto.modus], get_stack().slice(1, 6).map(func(z: Dictionary) -> String: return "%s:%d" % [z["function"], z["line"]])]))
	Spiel.knopf_gefunden.connect(func() -> void: print("%s  Roter Knopf" % _uhr(Spiel.stand.spielzeit)))
	Spiel.bereit_fuer_durchbruch.connect(func() -> void: print("%s  55 %% geschafft" % _uhr(Spiel.stand.spielzeit)))
	Spiel.durchbruch_geschafft.connect(func(b: float, nr: int) -> void:
		if nr >= int(_arg.get("bis", "1")) and Spiel.stand.nieser >= int(_arg.get("nieser", "0")):
			_fertig = Spiel.stand.spielzeit
		print("%s  DURCHBRUCH Schicht %d, Belohnung %s, längste Kaufpause bis hier %d s" % [_uhr(Spiel.stand.spielzeit), nr, Zahlen.geld(b), _laengste])
		if _arg.has("staende") and Spiel.stand.nieser == _nieser_dort(nr): # Stand vor jeder neuen Schicht, zum Weiterspielen mit stand=
			_ablegen.call_deferred(int(_arg["staende"]) + nr))

## So oft wird geniest, bevor es unter Schicht nr zum ersten Mal weitergeht.
func _nieser_dort(nr: int) -> int:
	return (Spiel.bal.roh["nieswurz"]["niesreiz_voll_nach_schicht"] as Array).filter(func(n: Variant) -> bool: return int(n) < nr).size()

func _kauf_schreiben(id: String, z: float) -> void:
	if id != "handsauger": _laengste = maxf(_laengste, z - _letzte)
	print("%s  Kauf %-14s Stufe %d  (Pause %2.0f s)  Rest %s" % [_uhr(z), id, Kaeufe.stufe(Spiel.stand, id), z - _letzte, Zahlen.geld(Spiel.stand.geld)])
	_letzte = z

func _szene_bauen() -> void:
	_szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	auto.wuensche = Wunschspieler.new(auto)
	auto.modus = Autospieler.M.DENKEN
	add_child(_szene)
	_texte()

## texte=1: jeden Text auf dem Schirm mit Dauer mitschreiben
func _texte() -> void:
	if not _arg.has("texte"):
		return
	if _spur == null:
		_spur = Textspur.new()
		_spur.process_priority = 100
		add_child(_spur)
	_spur.anzeige = _szene.get("anzeige")

var _spur: Textspur

func _abdruck() -> Dictionary:
	var z := {}
	for h in welt.haarfeld.haare:
		if h.platz >= 0:
			var k := "%s_%s" % ["dick" if h.dick else "duenn", "steht" if h.zustand == Haarfeld.Z.STEHT else ("weg" if h.zustand in [Haarfeld.Z.WEG, Haarfeld.Z.SOG] else "liegt")]
			z[k] = int(z.get(k, 0)) + 1
	var nest := 0
	for k in welt.nester.liste.size(): nest += welt.nester.menge(k)
	z.merge({"nester": nest, "lose": welt.fusselfeld.lose, "tank": welt.ich.tank.menge, "geld": roundf(Spiel.stand.geld), "geräumt": Spiel.stand.geraeumt, "stufen": JSON.stringify(Spiel.stand.stufen, "", true), "knopf": Spiel.stand.knopf_rot, "zeit": roundf(Spiel.stand.spielzeit)})
	var sw := welt.schichtwelt
	if sw:
		var rest := 0.0
		var arbeit := 0.0
		var frei := 0
		for b in sw.brocken.liste:
			rest += b.rest; arbeit += b.arbeit; frei += 1 if b.frei else 0
		z.merge({"schicht": sw.thema.nr, "masse": roundf(sw.masse.flocken()), "brocken": [roundf(rest), snappedf(arbeit, 0.1), frei], "trichter": sw.trichter.liste.map(func(t: Variant) -> Vector2: return Vector2(t.x, t.z).snappedf(0.1)), "lage": roundf(Spiel.stand.lage()["geraeumt"]), "boot": sw.boot.packen(), "mobil": sw.mobil.packen(), "finger": sw.finger.vorbei if sw.finger else false, "schweiss": roundf(sw._schweiss)})
		if sw.see:
			z.merge({"brei": roundf(sw.see.masse.brei + sw.see.blasen.unterwegs()), "spiegel": snappedf(sw.see.masse.spiegel, 0.1), "ente": [sw.see.ente.geleert, sw.see.ente.gesehen], "stoepsel": floorf(sw.stoepsel.arbeit)})
	if sw and sw.moor:
		var mo := sw.moor.packen()
		for k: String in mo:
			z["moor_" + k] = JSON.stringify(mo[k], "", true) if k != "karte" else "%d %% trocken, %s" % [roundi(sw.moor.karte.anteil() * 100.0), str(mo[k]).sha1_text().left(8)]
	if sw and sw.piercing:
		z["ring"] = JSON.stringify(sw.piercing.packen(), "", true)
		z["rocko"] = JSON.stringify(Spiel.stand.rocko, "", true)
	if sw and sw.zimmer:
		z.merge({"zimmer": JSON.stringify(sw.zimmer.packen()), "groesster": JSON.stringify(Spiel.stand.groesster, "", true)})
	if sw and sw.festplatz:
		z.merge({"festplatz": JSON.stringify(sw.festplatz.packen(), "", true), "rocko": JSON.stringify(Spiel.stand.rocko, "", true)})
	if sw and sw.gross:
		z.merge({"gross": sw.gross.packen(), "karte": sw.karte.packen(), "maus": roundf(sw.maus.uhr), "tasche": sw.tasche.vorbei, "trommel": roundf(sw.trommel.wartet), "auktionen": Spiel.stand.auktionen.size(), "feder": roundf(Spiel.stand.feder)})
	if sw and sw.stadt:
		z.merge({"häuser": sw.stadt.befreite(), "licht": Spiel.stand.haus_licht.size(), "milben": roundf(Spiel.stand.milben), "ereignisse": sw.ereignisse.packen(), "fest": sw.fest.packen(), "brett": sw.brett.packen()})
	if sw and sw.haarspray:
		var w := sw.brocken as Stachelwald
		z.merge({"haarspray": sw.haarspray.packen(), "haare": hash(w.packen()), "reihen": hash(w.reihen), "rocko": JSON.stringify(Spiel.stand.rocko, "", true), "umschlag": Spiel.stand.umschlag})
	if sw and sw.wolken:
		z.merge({"wolken": JSON.stringify(JSON.parse_string(JSON.stringify(sw.wolken.packen())), "", true), "himmel": JSON.stringify(JSON.parse_string(JSON.stringify(Spiel.stand.himmel)), "", true), "türme": hash(sw.wolken.berge.liste.map(func(b: Brocken.Berg) -> Array: return [roundf(b.rest * 100.0), roundf(b.arbeit * 1000.0)]))})
	z["kitzel"] = welt.kitzel.regel.als_daten()
	return z

## Mitten in der Schicht speichern, alles abbauen, neu laden: es muss genau gleich aussehen.
func _neu_laden() -> void:
	Spiel.speichern_erlaubt = true
	Spiel.platz = 97 # nie den Stand überschreiben, von dem aus gespielt wird
	var vorher := _abdruck()
	Spiel.sichern()
	Spiel.speichern_erlaubt = _arg.get("speichern", "1") == "1"
	remove_child(_szene)
	_szene.free()
	assert(Spiel.spiel_laden(97))
	_szene_bauen()
	var nachher := _abdruck()
	for k: String in vorher:
		var gleich: bool = str(vorher[k]) == str(nachher.get(k))
		print("   Laden %-12s %s  %s -> %s" % [k, "ok    " if gleich else "ANDERS", vorher[k], nachher.get(k)])

func _uhr(s: float) -> String:
	return "%2d:%02d" % [int(s) / 60, int(s) % 60]

func _process(dt: float) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree(): # die Welt wird gerade neu gebaut
		_haenger_zeit = Spiel.stand.spielzeit
		return
	if _arg.has("laden") and Spiel.stand.spielzeit > float(_arg["laden"]):
		_arg.erase("laden")
		_neu_laden()
		return
	auto.schritt(dt)
	if Spiel.stand.nieser < int(_arg.get("nieser", "0")) and Spiel.kann_niesen(): # ohne Schauspiel, nur die Regeln
		if _arg.has("vor_nieser"):
			_ablegen(int(_arg["vor_nieser"]))
		Spiel.nieser_starten()
		Spiel.nieser_vollenden()
		return
	if _arg.has("spur") and Spiel.stand.spielzeit > float(_arg["spur"]) and Engine.get_process_frames() % 60 == 0: # Spur ab Sekunde
		print("SPUR %s %s zug %s weg %s ort %s ziel %s maeh %s tank %.0f uhr %.1f weg %d" % [_uhr(Spiel.stand.spielzeit), Autospieler.M.keys()[auto.modus], [auto._brocken, welt.ich.harke.ziel, welt.ich.harke.an, snappedf(welt.schichtwelt.brocken.liste[auto._brocken].arbeit, 0.01), roundi(welt.schichtwelt.brocken.liste[auto._brocken].rest), roundi(Spiel.wert("loesekraft")), welt.schichtwelt.brocken.haerte] if welt.schichtwelt else [], auto._tal_weg.slice(0, 4), welt.ich.ort.snappedf(0.1), auto._ziel.snappedf(0.1), auto._maeh_ziel.snappedf(0.1), welt.ich.tank.menge, auto._uhr, auto._weg.size()])
	var z := Spiel.stand.spielzeit
	if z >= _naechste_zeile:
		_naechste_zeile += 60.0
		print("%s  -- geräumt %s von %s nötig, %s/min, lose %d, gefällt %d, gesaugt %d, Zeiten %s" % [_uhr(z), Zahlen.kurz(Spiel.stand.geraeumt if Spiel.stand.schicht_nr == 1 else Spiel.stand.lage()["geraeumt"]), Zahlen.kurz(Spiel.stand.gesamt * float(Spiel.bal.start()["durchbruch_anteil"]) if Spiel.stand.schicht_nr == 1 else Spiel.stand.lage()["noetig"]), Zahlen.geld(Spiel.euro_pro_minute()), welt.fusselfeld.lose, welt.haare_gefaellt, welt.haare_gesaugt, _zeiten()])
		if welt.schichtwelt and welt.schichtwelt.see:
			print("       ", auto.pumpenlage())
	if z - _haenger_zeit > (float(_arg.get("geduld", "45")) if Spiel.stand.schicht_nr == 1 else 100.0) and Spiel.stand.fussel_gesamt == _haenger_menge:
		var i := welt.ich
		print("HÄNGER bei %s: Modus %s, sitzt %s, Ort %s, Ziel %s, Tank %s von %s, unterwegs %s, Vorrat %.2f, Werkzeug %s, Blick %s, Angefragt %s, gebunden %s, Baum %s, Uhr %.1f, gefällt %d seit %d, dünne davor %d" % [_uhr(z), Autospieler.M.keys()[auto.modus], i.sitzt, i.ort, auto._ziel, i.tank.menge, i.saugen.tankgroesse(), i.saugen._unterwegs, i.saugen._vorrat, i.werkzeug, i.blick(), i.saugen._angefragt, i.gebunden, i.schneiden.ziel.rest if i.schneiden.ziel else -9, auto._uhr, welt.haare_gefaellt, auto._maeh_start, welt.haarfeld.duenne_vor(i.ort, i.blick(), 2.5, 2.0, 4).size()])
		print("  ", auto.pumpenlage())
		get_tree().quit(1)
	# Die Helfer verdienen weiter, aber er selbst bringt nichts mehr weg
	if auto.runden != _runden_alt:
		_runden_alt = auto.runden; _runden_zeit = z
	elif z - _runden_zeit > 150.0 and not Spiel.ist_bereit():
		_runden_zeit = z
		var i := welt.ich
		print("STEHT %s %s Ort %s Tempo %s Ziel %s Tank %d unterwegs %s Vorrat %.2f Werkzeug %s Tasten %s sitzt %s gebunden %s Steuerung saugen %s laufen %s Weg %s" % [_uhr(z), Autospieler.M.keys()[auto.modus], i.ort.snappedf(0.1), i.tempo.snappedf(0.1), auto._ziel.snappedf(0.1), i.tank.menge, i.saugen._unterwegs, i.saugen._vorrat, i.werkzeug, auto._pause, i.sitzt, i.gebunden, i.steuerung.saugen, i.steuerung.laufen, auto._tal_weg.slice(0, 3)])
	if Spiel.stand.fussel_gesamt != _haenger_menge:
		_haenger_menge = Spiel.stand.fussel_gesamt; _haenger_zeit = z
	if (_fertig > 0.0 and z > _fertig + 8.0) or z > float(_arg["sekunden"]):
		if not Klang.vergessen.is_empty():
			print("VERGESSENE DAUERGERÄUSCHE ", Klang.vergessen)
		print("ERGEBNIS Durchbruch %s, längste Kaufpause %d s, Rechenzeit %d s, Käufe %s" % [_uhr(_fertig) if _fertig > 0 else "nie", _laengste, (Time.get_ticks_msec() - _echt) / 1000, Spiel.stand.stufen])
		if _arg.has("ablegen"):
			_ablegen(int(_arg["ablegen"]))
		get_tree().quit(0 if _fertig > 0.0 else 1)

## Stand für werkzeuge/bild.sh stand=<Platz> oder zum Weiterspielen
func _ablegen(platz: int) -> void:
	var war := Spiel.speichern_erlaubt
	Spiel.speichern_erlaubt = true
	Spiel.platz = platz
	Spiel.sichern()
	Spiel.platz = 97
	Spiel.speichern_erlaubt = war

var _getragen_alt := 0.0
var _geld := {"selbst": 0.0, "Helfer": 0.0, "Funde": 0.0, "Feder": 0.0} # der letzten Minute, nach Herkunft
var _alles_alt := 0.0

func _zeiten() -> String:
	var t: Array[String] = []
	for m: Variant in auto.zeiten:
		t.append("%s %d" % [(Autospieler.M.keys()[m] as String).to_lower() if m is int else str(m), auto.zeiten[m]])
	if auto.schlaege[0] > 0:
		t.append("Schläge %d, im Takt %d" % auto.schlaege)
	var r := Kaufmodell.raten(Spiel.bal, Spiel.stand)
	var selbst := auto.getragen - _getragen_alt
	var alles := float(Spiel.stand.fussel_gesamt) - _alles_alt
	_getragen_alt = auto.getragen
	_alles_alt = float(Spiel.stand.fussel_gesamt)
	t.append("je Sekunde selbst %d (Modell %d), Rest %d (Modell %d), Tank %s, Modell je Füllung saugen %.1f lösen %.1f schießen %.1f Runde %.1f pressen %.1f" % [selbst / 60.0, r[0], (alles - selbst) / 60.0, r[1], Zahlen.kurz(r[2]), r[3], r[4], r[5], r[6], r[7]])
	t.append("Geld " + ", ".join(_geld.keys().map(func(k: String) -> String: return k + " " + Zahlen.geld(_geld[k]))))
	for k: String in _geld:
		_geld[k] = 0.0
	t.append("Runden %d, je %s" % [auto.runden, Zahlen.kurz(auto.getragen / maxi(1, auto.runden))])
	if welt.schichtwelt and welt.schichtwelt.gas:
		var g := welt.schichtwelt.gas
		var weg := 0
		var rest := 0.0
		for b in welt.schichtwelt.brocken.liste:
			weg += int(b.rest <= 0.0)
			rest += b.rest
		t.append("Ballons %d, Knalle %d, Ketten im Schnitt %.1f, Platten weg %d von %d, Rest %d, lose Asche %d, Bohnen %d" % [auto.baelle, g.ketten.size(), Array(g.ketten).reduce(func(a: int, b: int) -> int: return a + b, 0) / maxf(1.0, g.ketten.size()), weg, welt.schichtwelt.brocken.liste.size(), rest, welt.schichtwelt.masse.flocken(), welt.schichtwelt.bohnen.schuesse])
	if welt.schichtwelt and welt.schichtwelt.licht:
		var l := welt.schichtwelt.licht
		var ks := welt.schichtwelt.brocken as Kristalle
		var m: Dictionary = l.messung
		var an := maxf(0.1, m["an"])
		t.append("Licht an %d %%, Ständer %d %%, dabei im Schnitt %.1f Kristalle, gefallen %d Stücke, stehen %d von %d, lose %d, Leuchtmilben %d" % [100 * m["an"] / maxf(0.1, m["zeit"]), 100 * m["staender"] / maxf(0.1, m["zeit"]), m["treffer"] / an, ks.gefallen, ks.offene(), ks.liste.size(), welt.schichtwelt.masse.flocken(), l.milben.gefangen])
		var am := 0.0
		for b in ks.liste:
			am = maxf(am, b.arbeit)
		t.append("ein Kristall allein %.0f s, am weitesten %d %%" % [ks.noetig() / maxf(1.0, Lichtwerk.kraft_von(Spiel.profil)), 100 * am])
		for w: String in m:
			m[w] = 0.0
	if welt.schichtwelt and welt.schichtwelt.zimmer:
		var mb := welt.schichtwelt.brocken as Moebel
		var flocke := Spiel.bal.flocke(17)
		t.append("Möbel weg %d von %d, eines allein %.0f s, Beutel draußen %.0f s, Tank %.0f Teile, lose %.0f" % [mb.liste.filter(func(b: Brocken.Berg) -> bool: return not b.frei).size(), mb.liste.size(), mb.voll * flocke * mb.haerte / Schlafzimmer.beutel_kraft(Spiel.bal, Spiel.wert("loesekraft")), welt.ich.beutel.draussen_s, welt.ich.saugen.tankgroesse() / flocke, welt.schichtwelt.masse.flocken()])
		welt.ich.beutel.draussen_s = 0.0
	var mo := welt.schichtwelt.moor if welt.schichtwelt else null
	if mo:
		var kn := mo.kugeln
		t.append("Moor: Stampfer %d, trocken %d %%, Klumpen frei %d weg %d, Kugel dreht %d von %d s, Tänze %d" % [mo.stampfer, mo.karte.anteil() * 100.0, welt.schichtwelt.brocken.liste.filter(func(b: Brocken.Berg) -> bool: return b.frei).size(), welt.schichtwelt.brocken.liste.filter(func(b: Brocken.Berg) -> bool: return b.rest <= 0.0).size(), kn.gedreht_s, kn.gedreht_s + kn.gestanden_s, mo.ereignisse.gewonnen])
	var pr := welt.schichtwelt.piercing if welt.schichtwelt else null
	if pr:
		t.append("Boden %d Flocken, Ring: blank %d %%, Platten frei %d, Felsen %d, senkrecht oder kopfüber %d %%, im Bauch %d %% der Gabelzeit (%d s), Glocke %d, gestimmt %d, Rad %s" % [welt.schichtwelt.masse.flocken(), pr.rost.sauber() * 100.0, pr.rost.erreichbare().size(), pr.rost.felsen().size(), 100.0 * auto.schraeg_s / maxf(1.0, auto.am_ring_s), 100.0 * auto.bauch_s / maxf(1.0, auto.gabel_s), auto.gabel_s, welt.glocke.schlaege, pr.ereignisse.gestimmt, pr.ereignisse.rad_war])
	var fp := welt.schichtwelt.festplatz if welt.schichtwelt else null
	if fp:
		var br := welt.schichtwelt.brocken
		t.append("Festival: Nester weg %d von %d, geführt %d mal %d s, abgelegt %d, nah am Trichter %d, Wellen %d, Raketen %d, Verstecke %d" % [br.liste.filter(func(b: Brocken.Berg) -> bool: return b.rest <= 0.0).size(), br.liste.size(), auto.fuehrte[0], auto.fuehrte[1], fp.zug.abgelegt, fp.zug.abgelegt_nah, welt.surfen.geritten, welt.schichtwelt.rakete.gezuendet, fp.ereignisse.gefunden])
	return ", ".join(t)
