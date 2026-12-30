extends Node
## Zwei echte Programme spielen zusammen: rolle=gastgeber | gast. Aufruf über werkzeuge/koop.sh.
## Beide schreiben alle 10 s ihren Stand, am Ende müssen beide gleich sein.

var auto := Autospieler.new()
var welt: Welt
var rolle := "gastgeber"
var dauer := 45.0
var _t := 0.0
var _naechst := 10.0
var _ruhe := false
var _schicht := 1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rolle="): rolle = a.substr(6)
		if a.begins_with("dauer="): dauer = float(a.substr(6))
		if a.begins_with("schicht="): _schicht = int(a.substr(8))
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	if rolle == "gastgeber":
		Spiel.neues_spiel(97)
		if _schicht > 1:
			Ausgangsstand.setzen(_schicht)
		assert(Netz.gastgeber_werden() == OK)
		_los()
	else:
		await get_tree().create_timer(3.0).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.profil = "gast%d" % Netz.eigene_id()
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_los, CONNECT_ONE_SHOT)
		Netz.getrennt.connect(func(g: String) -> void: print("GAST getrennt: ", g))
		assert(Netz.beitreten("127.0.0.1") == OK)

func _los() -> void:
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	auto.kauft = rolle == "gastgeber"
	auto.kauf.connect(func(id: String, _z: float) -> void: print("%s kauft %s" % [rolle, id]))
	# In beiden Programmen muss die Welt unter demselben Pfad liegen, wie im echten Spiel
	get_tree().root.add_child.call_deferred(sz)

func _process(dt: float) -> void:
	if welt == null or not welt.is_inside_tree() or welt.ich == null: return
	_t = Spiel.stand.spielzeit
	if _t < dauer:
		auto.schritt(dt)
	elif not _ruhe: # alles loslassen und ankommen lassen
		_ruhe = true
		var st := welt.ich.steuerung
		st.laufen = Vector2.ZERO; st.saugen = false; st.schiessen = false; st.dreh = Vector2.ZERO
	if _t > _naechst:
		_naechst += 10.0
		_schreiben("Stand")
	if _t > dauer + 6.0:
		_schreiben("ENDE")
		set_process(false)
		await get_tree().create_timer(4.0 if rolle == "gastgeber" else 0.5).timeout
		get_tree().quit()

func _schreiben(was: String) -> void:
	var s := Spiel.stand
	var st := 0
	for h in welt.haarfeld.haare:
		if h.zustand == Haarfeld.Z.STEHT and h.platz >= 0: st += 1
	var n := 0
	for k in welt.nester.liste.size(): n += welt.nester.menge(k)
	print("%s %-9s geld %.2f geräumt %.1f steht %d weg %d nester %d lose %d stufen %d spieler %d preis×%d gebuckelt %.0f" % [was, rolle, s.geld, s.geraeumt, st, s.haare_duenn.count(-1.0), n, welt.fusselfeld.lose, s.stufen.size(), welt.spieler.size(), s.spielerzahl_preis, welt.ich.tank.menge])
	if welt.schichtwelt:
		var sw := welt.schichtwelt
		var rest := 0.0
		var arbeit := 0.0
		for b in sw.brocken.liste:
			rest += b.rest
			arbeit += b.arbeit
		print("%s %-9s Schicht %d: Masse %.0f Flocken, Brocken Rest %.0f, Arbeit %.2f, Trichter %d, geräumt %.0f" % [was, rolle, s.schicht_nr, sw.masse.flocken(), rest, arbeit, sw.trichter.liste.size(), s.lage()["geraeumt"]])
