extends Node
## Spielt Schicht 1 mit dem automatischen Spieler durch und schreibt, wann was passiert.
## godot --headless --path . --fixed-fps 30 res://tests/durchspielen.tscn -- [sekunden=900] [dreh=5] [pause=1.6]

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

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = _arg.has("laden")
	Spiel.neues_spiel(97)
	auto.drehtempo = float(_arg["dreh"])
	auto.pause_je_kauf = float(_arg["pause"])
	if _arg.has("schicht"): # gleich in einer späteren Schicht beginnen, mit dem üblichen Stand
		for id: String in ["handsauger", "motor", "tank", "mahlwerk", "schuhe", "rasierer", "klinge", "schwung", "grosses_maul", "duese_breit", "haarkatapult", "schwungmasse"]:
			Spiel.stand.stufen[id] = int(Spiel.bal.nach_id[id]["stufen"])
		Spiel.stand.durchbruch = true
		Spiel.stand.schicht_nr = int(_arg["schicht"])
		if _arg.has("fast"): # kurz vor dem Durchbruch beginnen
			(func() -> void: Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]).call_deferred()
		Spiel.stand.geld = float(_arg.get("geld", "5300"))
		for nr in range(2, Spiel.stand.schicht_nr + 1):
			Spiel.stand.lage_beginnen(Spiel.bal, nr)
	_szene_bauen()
	_echt = Time.get_ticks_msec()
	auto.kauf.connect(func(id: String, z: float) -> void:
		if id != "handsauger": _laengste = maxf(_laengste, z - _letzte)
		print("%s  Kauf %-14s Stufe %d  (Pause %2.0f s)  Rest %s" % [_uhr(z), id, Kaeufe.stufe(Spiel.stand, id), z - _letzte, Zahlen.geld(Spiel.stand.geld)])
		_letzte = z)
	Spiel.ereignis.connect(func(id: String) -> void: print("%s  Ereignis %s" % [_uhr(Spiel.stand.spielzeit), id]))
	Spiel.knopf_gefunden.connect(func() -> void: print("%s  Roter Knopf" % _uhr(Spiel.stand.spielzeit)))
	Spiel.bereit_fuer_durchbruch.connect(func() -> void: print("%s  55 %% geschafft" % _uhr(Spiel.stand.spielzeit)))
	Spiel.durchbruch_geschafft.connect(func(b: float, nr: int) -> void:
		if nr >= int(_arg.get("bis", "1")):
			_fertig = Spiel.stand.spielzeit
		print("%s  DURCHBRUCH Schicht %d, Belohnung %s, längste Kaufpause bis hier %d s" % [_uhr(Spiel.stand.spielzeit), nr, Zahlen.geld(b), _laengste]))

func _szene_bauen() -> void:
	_szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	auto.modus = Autospieler.M.DENKEN
	add_child(_szene)

func _abdruck() -> Dictionary:
	var z := {}
	for h in welt.haarfeld.haare:
		if h.platz >= 0:
			var k := "%s_%s" % ["dick" if h.dick else "duenn", "steht" if h.zustand == Haarfeld.Z.STEHT else ("weg" if h.zustand in [Haarfeld.Z.WEG, Haarfeld.Z.SOG] else "liegt")]
			z[k] = int(z.get(k, 0)) + 1
	var nest := 0
	for k in welt.nester.liste.size(): nest += welt.nester.menge(k)
	z.merge({"nester": nest, "lose": welt.fusselfeld.lose, "tank": welt.ich.tank.menge, "geld": roundf(Spiel.stand.geld), "geräumt": Spiel.stand.geraeumt, "stufen": str(Spiel.stand.stufen), "knopf": Spiel.stand.knopf_rot, "zeit": roundf(Spiel.stand.spielzeit)})
	return z

## Mitten in der Schicht speichern, alles abbauen, neu laden: es muss genau gleich aussehen.
func _neu_laden() -> void:
	var vorher := _abdruck()
	Spiel.sichern()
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
	if _arg.has("laden") and Spiel.stand.spielzeit > float(_arg["laden"]):
		_arg.erase("laden")
		_neu_laden()
		return
	auto.schritt(dt)
	if _arg.has("spur") and Spiel.stand.spielzeit > float(_arg["spur"]) and Engine.get_process_frames() % 60 == 0: # Spur ab Sekunde
		print("SPUR %s %s zug %s weg %s ort %s ziel %s maeh %s tank %.0f uhr %.1f weg %d" % [_uhr(Spiel.stand.spielzeit), Autospieler.M.keys()[auto.modus], [auto._brocken, welt.ich.harke.ziel, welt.ich.harke.an, snappedf(welt.schichtwelt.brocken.liste[auto._brocken].arbeit, 0.01), roundi(welt.schichtwelt.brocken.liste[auto._brocken].rest), roundi(Spiel.wert("loesekraft")), welt.schichtwelt.brocken.haerte] if welt.schichtwelt else [], auto._tal_weg.slice(0, 4), welt.ich.ort.snappedf(0.1), auto._ziel.snappedf(0.1), auto._maeh_ziel.snappedf(0.1), welt.ich.tank.menge, auto._uhr, auto._weg.size()])
	var z := Spiel.stand.spielzeit
	if z >= _naechste_zeile:
		_naechste_zeile += 60.0
		print("%s  -- geräumt %d von %d nötig, %s/min, lose %d, gefällt %d, gesaugt %d, Zeiten %s" % [_uhr(z), (Spiel.stand.geraeumt if Spiel.stand.schicht_nr == 1 else Spiel.stand.lage()["geraeumt"]), (Spiel.stand.gesamt * float(Spiel.bal.start()["durchbruch_anteil"]) if Spiel.stand.schicht_nr == 1 else Spiel.stand.lage()["noetig"]), Zahlen.geld(Spiel.euro_pro_minute()), welt.fusselfeld.lose, welt.haare_gefaellt, welt.haare_gesaugt, _zeiten()])
	if z - _haenger_zeit > (45.0 if Spiel.stand.schicht_nr == 1 else 100.0) and Spiel.stand.fussel_gesamt == _haenger_menge:
		var i := welt.ich
		print("HÄNGER bei %s: Modus %s, Ort %s, Ziel %s, Tank %s von %s, unterwegs %s, Vorrat %.2f, Werkzeug %s, Blick %s, Angefragt %s, gebunden %s, Baum %s, Uhr %.1f, gefällt %d seit %d, dünne davor %d" % [_uhr(z), Autospieler.M.keys()[auto.modus], i.ort, auto._ziel, i.tank.menge, i.saugen.tankgroesse(), i.saugen._unterwegs, i.saugen._vorrat, i.werkzeug, i.blick(), i.saugen._angefragt, i.gebunden, i.schneiden.ziel.rest if i.schneiden.ziel else -9, auto._uhr, welt.haare_gefaellt, auto._maeh_start, welt.haarfeld.duenne_vor(i.ort, i.blick(), 2.5, 2.0, 4).size()])
		get_tree().quit(1)
	if Spiel.stand.fussel_gesamt != _haenger_menge:
		_haenger_menge = Spiel.stand.fussel_gesamt; _haenger_zeit = z
	if (_fertig > 0.0 and z > _fertig + 8.0) or z > float(_arg["sekunden"]):
		print("ERGEBNIS Durchbruch %s, längste Kaufpause %d s, Rechenzeit %d s, Käufe %s" % [_uhr(_fertig) if _fertig > 0 else "nie", _laengste, (Time.get_ticks_msec() - _echt) / 1000, Spiel.stand.stufen])
		get_tree().quit(0 if _fertig > 0.0 else 1)

func _zeiten() -> String:
	var t: Array[String] = []
	for m: int in auto.zeiten:
		t.append("%s %d" % [(Autospieler.M.keys()[m] as String).to_lower(), auto.zeiten[m]])
	return ", ".join(t)
