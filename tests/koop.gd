extends Node
## Zwei echte Programme spielen zusammen: rolle=gastgeber | gast. Aufruf über werkzeuge/koop.sh. rolle=allein läuft ohne Netz.
## weg=gastgeber|gast|allein: Der verlässt das Spiel mitten im Nieser, bei Sekunde weg_t.
## Beide schreiben alle 10 s ihren Stand, am Ende müssen beide gleich sein.

var auto := Autospieler.new()
var welt: Welt
var rolle := "gastgeber"
var dauer := 45.0
var _t := 0.0
var _t0 := -1.0
var _naechst := 10.0
var _ruhe := false
var _schicht := 1
var _kram := false                # kram=1: Schlitten und Glückskeks zu zweit
var _bruch := false               # bruch=1: Bei Sekunde 14 bricht die Schicht durch, am Ende darf bei beiden nichts schweben
var _ende := false                # ende=1: Die Schicht ist fertig geräumt, zusammen lösen alle das Schlussrätsel
var _finger := false              # finger=1: Bruno kratzt sich, bei beiden müssen Ort, Haufen und Ballen gleich sein
var _finger_naechst := 1.0
var _nies := false                # nieser=1: Großer Nieser zu zweit, danach neue Welt und Hatschis
var _stufe := 0
var _weg := ""
var _weg_t := 8.0
var _vorher := {}
var _k_uhr := 0.0
var _weit := 0.0
var _ab := 3.0                    # so lange nach dem Start tritt dieser Gast bei
var _geht := 1e9                  # bei dieser Spielzeit steigt er aus, ohne sich zu verabschieden
var _neubau := 1e9                # dann tut dieser Gast so, als hätte er die falsche Schicht gebaut
var _geraeumt := -1.0
var _laedt := 0.0                 # so lange braucht dieser Gast zum Laden wie auf einem langsamen Rechner, das Spiel geht derweil weiter
var _adresse := "127.0.0.1"        # adresse=127.0.0.1:24600 geht über die nachgestellte Internetleitung (koop.sh fern=1)
var _versatz := 0.0               # so viele Sekunden liegt der Nieser hier vor (plus) oder hinter (minus) der Uhr der anderen
var _nr := ""                     # zweiter, dritter Gast
var _viele := 2                   # erst wenn so viele da sind, geht es los
var _alt := Vector3.INF

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("weg=")) else Node.PROCESS_MODE_INHERIT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rolle="): rolle = a.substr(6)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dauer="): dauer = float(a.substr(6))
		if a.begins_with("schicht="): _schicht = int(a.substr(8))
		if a.begins_with("weg="): _weg = a.substr(4)
		if a.begins_with("weg_t="): _weg_t = float(a.substr(6))
		if a == "kram=1": _kram = true
		if a.begins_with("ab="): _ab = float(a.substr(3))
		if a.begins_with("geht="): _geht = float(a.substr(5))
		if a.begins_with("gastgeber_geht=") and rolle == "gastgeber": _geht = float(a.substr(15))
		if a.begins_with("neubau="): _neubau = float(a.substr(7))
		if a.begins_with("laedt="): _laedt = float(a.substr(6))
		if a.begins_with("adresse="): _adresse = a.substr(8)
		if a.begins_with("fassung="): Netz.fassung = {"nr": int(a.substr(8))}
		if a.begins_with("nr="): _nr = a.substr(3)
		if a.begins_with("versatz="): _versatz = float(a.substr(8))
		if a.begins_with("spieler="): _viele = int(a.substr(8))
		if a == "bruch=1": _bruch = true
		if a == "ende=1": _ende = true
		if a == "finger=1": _finger = true
		if a.begins_with("nieser="): _nies = a == "nieser=1"
	Steuerung.tasten_anlegen()
	if rolle != "gast": # gespeichert wird wie im echten Spiel, jedes Programm hat seinen eigenen Ordner
		Spiel.neues_spiel(97 if _weg == "" else Speicher.PROBE_PLATZ)
		if _schicht > 1:
			Ausgangsstand.setzen(_schicht)
			if _schicht == 17:
				Ausgangsstand.eingerichtet()
			Spiel.stand.spielzeit = 0.0
			if _ende:
				Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
				Spiel.stand.stufen["presslufthammer"] = 1
		assert(rolle == "allein" or Netz.gastgeber_werden() == OK)
		_los()
	else:
		await get_tree().create_timer(_ab).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_los, CONNECT_ONE_SHOT)
		Netz.getrennt.connect(func(g: String) -> void:
			print("GAST getrennt: ", g)
			_geraeumt = float(Spiel.stand.fussel_gesamt)
			await get_tree().process_frame
			if welt: (welt.get_parent().get("pause") as Pausenmenue).schliessen())
		assert(Netz.beitreten(_adresse) == OK)

func _los() -> void:
	var d: Dictionary = Spiel.stand.spieler_daten(Spiel.profil)
	print("PROFIL %s%s ist %s, Tank %d Einträge, Milbe %s" % [rolle, _nr, Spiel.profil, d["tank"].size(), d.get("milbe", {})])
	if _laedt > 0.0:
		await get_tree().create_timer(_laedt).timeout
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	auto.kauft = rolle == "gastgeber" or Array(OS.get_cmdline_user_args()).has("kauf=alle") # sonst kauft nur der Gastgeber
	auto.kauf.connect(func(id: String, _z: float) -> void: print("%s kauft %s" % [rolle, id]))
	# In beiden Programmen muss die Welt unter demselben Pfad liegen, wie im echten Spiel
	get_tree().root.add_child.call_deferred(sz)
	Spiel.runde_neu.connect(func(_h: int) -> void:
		if _nies:
			return
		print("BAUT NEU %s%s" % [rolle, _nr])
		for i in 3: await get_tree().process_frame
		welt = get_tree().root.get_node("Spielszene/Welt")
		auto = Autospieler.new()
		auto.kauft = rolle == "gastgeber" or Array(OS.get_cmdline_user_args()).has("kauf=alle") # sonst kauft nur der Gastgeber
		auto.welt = welt)

func _process(dt: float) -> void:
	if _nies and (_stufe > 0 or welt != null):
		_nies_schritt(dt)
		return
	if welt == null or not welt.is_inside_tree() or welt.ich == null: return
	if _t0 < 0.0:
		if _ende: welt.ich.ort = Vector3(2.0 if rolle == "gastgeber" else -2.0, 1.0, 12.0) # gleich in den Nabel, neben der Mühle klemmt sich der Testspieler fest
		_t0 = 0.0 if Spiel.stand.spielzeit < 600.0 else roundf(Spiel.stand.spielzeit) # ein Ausgangsstand hat schon Stunden hinter sich
	_t = Spiel.stand.spielzeit - _t0
	if _kram and _t < dauer:
		if KRAM.has(_schicht): _kramspiel_schritt(dt)
		elif _schicht == 6: _kram6_schritt(dt)
		elif _schicht == 5: _kram5(dt)
		elif _schicht == 4: _kram4(dt)
		else: _kram_schritt(dt)
	elif _t < dauer:
		auto.schritt(dt)
	elif not _ruhe: # alles loslassen und ankommen lassen
		_ruhe = true
		var st := welt.ich.steuerung
		st.laufen = Vector2.ZERO; st.saugen = false; st.schiessen = false; st.dreh = Vector2.ZERO
	if _t > _geht:
		print("GEHT %s%s bei %.0f s, Tank %d Einträge" % [rolle, _nr, _t, welt.ich.tank.inhalt.size()])
		set_process(false)
		get_tree().quit()
		return
	if _nr == "1" and _t > 12.0 and _t < 12.1:
		Spiel.milbe_einrichten("Hugo", Reitmilbe.HUETE[1])
	if _t > _neubau:
		_neubau = 1e9
		welt.welt_anfragen.rpc_id(1, 99)
	if _finger:
		_finger_schritt()
	if _ende and Spiel.stand.schicht_nr > _schicht:
		_ende = false
		print("ENDE Schicht %d gemeinsam geschafft, %s%s bei %.0f s" % [_schicht, rolle, _nr, _t])
	if _bruch and _t > (14.0 if _geraeumt < 0.0 else 24.0) and (rolle == "gastgeber" or _geraeumt >= 0.0):
		_bruch = false
		if _schicht > 1:
			Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
		welt.durchbruch()
	if _t > _naechst:
		_naechst += 10.0
		_schreiben("Stand")
		_zugleich_schicken()
	if _t > dauer + 6.0:
		_schreiben("ENDE")
		_gleich()
		_zugleich_schicken()
		if _geraeumt >= 0.0: # der Gastgeber ist weg, hier geht es allein weiter
			var gut := float(Spiel.stand.fussel_gesamt) > _geraeumt and welt.spieler.size() == 1 and Spiel.stand.spielerzahl_preis == 1 and Netz.mitspieler.size() == 1
			print("%s %s%s allein weiter: %.0f geräumt seitdem, %d Figuren, Preise für %d" % ["ENDE" if gut else "FEHLER", rolle, _nr, float(Spiel.stand.fussel_gesamt) - _geraeumt, welt.spieler.size(), Spiel.stand.spielerzahl_preis])
		_pause_pruefen()
		set_process(false)
		await get_tree().create_timer(10.0 if rolle == "gastgeber" else 6.0).timeout # auch wer später fertig ist, soll noch alle sehen
		get_tree().quit()

func _finger_schritt() -> void:
	var sw := welt.schichtwelt
	if rolle == "gastgeber" and _t > 14.0 and not sw.finger.vorbei:
		sw._finger.rpc()
	if not sw.finger.laeuft():
		if _finger_naechst > 1.0 and _finger_naechst < 99.0:
			_finger_naechst = 99.0
			_finger_schreiben("danach")
	elif sw.finger._t >= _finger_naechst:
		_finger_schreiben("%4.1f s" % _finger_naechst)
		_finger_naechst += 1.5

func _finger_schreiben(wann: String) -> void:
	var sw := welt.schichtwelt
	var spitze := 0.0
	for k in Masse.N * Masse.N:
		spitze = maxf(spitze, sw.masse.hoch[k] - sw.masse.boden[k])
	print("FINGER %s %-9s Uhr %.1f, Hand bei %s, Masse %.0f, höchster Haufen %.2f, geworfen %d, lose %d" % [wann, rolle, _t, sw.finger._bild.position.snapped(Vector3.ONE * 0.1), sw.masse.flocken(), spitze, sw.finger._geworfen, welt.fusselfeld.lose])

## Öffnen und speichern kann nur der Gastgeber, beim Gast stehen die Knöpfe gar nicht erst da.
func _pause_pruefen() -> void:
	var p: Pausenmenue = welt.get_parent().get("pause")
	p.oeffnen()
	if _geraeumt >= 0.0:
		p.schliessen()
		return
	var stimmt := p._koop.visible == (rolle != "gast") and p._ende.text.begins_with("Zum") == (rolle == "gast")
	print("%s Pausenmenü %s: „%s“" % ["ENDE" if stimmt else "FEHLER", rolle, p._ende.text])
	p.schliessen()

## Jede Zeile hier muss bei allen Programmen genau gleich sein, koop.sh zählt nach.
func _gleich() -> void:
	var s := Spiel.stand
	var w := welt
	var kauf := s.stufen.keys()
	kauf.sort()
	print("GLEICH Schicht %d, tiefste %d, geschafft %d, Nieser %d, Preise für %d" % [s.schicht_nr, s.tiefste, s.geschafft, s.nieser, s.spielerzahl_preis])
	print("GLEICH Geld %.2f, Käufe %d Prüfzahl %d" % [s.geld, kauf.size(), hash(kauf.map(func(id: String) -> Array: return [id, int(s.stufen[id])]))])
	print("GLEICH Plätze %s, Profile %d, Figuren %d" % [Netz.sitze, Netz.mitspieler.map(func(id: int) -> String: return Netz.profil_von(id)).reduce(func(a: int, p: String) -> int: return a + hash(p), 0), w.spieler.size()])
	var arten := {}
	for h in w.haarfeld.haare: arten[Haarfeld.Z.keys()[h.zustand]] = int(arten.get(Haarfeld.Z.keys()[h.zustand], 0)) + 1
	arten.sort()
	print("GLEICH Haare gezählt: %s" % arten)
	print("GLEICH Haare: %s" % hash(w.haarfeld.haare.map(func(h: Variant) -> int: return h.zustand)))
	for id: int in w.spieler:
		var q: Spieler = w.spieler[id]
		print("ORT %d von %s%s: %s" % [id, rolle, _nr, q.ort.snapped(Vector3.ONE * 0.1)])
	if w.schichtwelt:
		var rest := 0.0
		for b in w.schichtwelt.brocken.liste: rest += b.rest
		print("GLEICH Masse %.0f, Brocken Rest %.0f, geräumt %.0f" % [w.schichtwelt.masse.flocken(), rest, s.lage()["geraeumt"]])

## Beide Uhren laufen nie ganz gleich, und die Mühle nimmt weiter ein. Darum schickt der Gastgeber seine Zahlen in derselben
## Reihe wie jede Buchung hinterher: Was davor gebucht wurde, muss beim Gast schon da sein, was danach kommt, noch nicht.
func _zugleich_schicken() -> void:
	if rolle != "gastgeber" or not Netz.verbunden or multiplayer.get_peers().is_empty(): return
	_zugleich.rpc(_t, _zahlen(), welt.schichtwelt.masse.packen() if welt.schichtwelt else "")

func _zahlen() -> Array:
	var s := Spiel.stand
	return [s.geld, s.verdient, s.geraeumt if s.schicht_nr <= 1 else float(s.lage()["geraeumt"]), float(s.fussel_gesamt), s.feder]

@rpc("any_peer", "call_remote", "reliable")
func _zugleich(wann: float, soll: Array, masse: String) -> void:
	var ist := _zahlen()
	var gut := true
	for i in soll.size():
		gut = gut and absf(float(ist[i]) - float(soll[i])) <= maxf(0.01, absf(float(soll[i])) * 1e-9)
	print("%s zugleich bei %.0f s: Geld, verdient, geräumt, Fusseln, Feder %s %s" % ["ZUGLEICH" if gut else "FEHLER", wann, soll, "bei beiden gleich" if gut else "beim Gast aber %s" % [ist]])
	if masse != "" and welt and welt.schichtwelt:
		var m := welt.schichtwelt.masse
		var b := Marshalls.base64_to_raw(masse).decompress(Masse.N * Masse.N * 2, FileAccess.COMPRESSION_ZSTD)
		var mehr := 0.0
		var weniger := 0.0
		for k in m.hoch.size():
			var d := m.hoch[k] - m.boden[k] - b.decode_u16(k * 2) * 0.01
			if d > 0.0: mehr += d
			else: weniger -= d
		var je := Masse.M * Masse.M / m.flocke_m3
		print("ZUGLEICH Masse bei %.0f s: Gast %.0f Flocken, davon %.0f zu viel und %.0f zu wenig" % [wann, m.flocken(), mehr * je, weniger * je])

func _schreiben(was: String) -> void:
	var s := Spiel.stand
	var st := 0
	for h in welt.haarfeld.haare:
		if h.zustand == Haarfeld.Z.STEHT and h.platz >= 0: st += 1
	var n := 0
	for k in welt.nester.liste.size(): n += welt.nester.menge(k)
	print("%s %-9s geld %.2f geräumt %.1f steht %d weg %d nester %d lose %d stufen %d spieler %d preis×%d gebuckelt %.0f" % [was, rolle, s.geld, s.geraeumt, st, s.haare_duenn.count(-1.0), n, welt.fusselfeld.lose, s.stufen.size(), welt.spieler.size(), s.spielerzahl_preis, welt.ich.tank.menge])
	for q: Spieler in welt.spieler.values():
		print("%s %-9s Werkzeug von %s: %s%s" % [was, rolle, "Gastgeber" if q.id == 1 else "Gast", q.werkzeug, "" if q.lokal else ", sichtbar %s, Hand %.0f cm daneben" % [q.figur.werkzeug._aktuell, q.figur.werkzeug.daneben * 100.0]])
	if welt.schichtwelt:
		var sw := welt.schichtwelt
		var rest := 0.0
		var arbeit := 0.0
		for b in sw.brocken.liste:
			rest += b.rest
			arbeit += b.arbeit
		var luft := 0
		for i in Fusselfeld.MAX:
			if welt.fusselfeld._z[i] == Fusselfeld.Z.LIEGT and not welt.fusselfeld.hat_halt(i): luft += 1
		var wand := 0
		if sw.raum.kram:
			for w in sw.raum.kram.liste: if w.z != Wandkram.Z.WEG: wand += 1
		print("%s %-9s ohne Halt %d, in den Wandfalten %d" % [was, rolle, luft, wand])
		print("%s %-9s Schicht %d: Masse %.0f Flocken, Brocken Rest %.0f, Arbeit %.2f, Trichter %d, geräumt %.0f" % [was, rolle, s.schicht_nr, sw.masse.flocken(), rest, arbeit, sw.trichter.liste.size(), s.lage()["geraeumt"]])

## Beide steigen zugleich in den Schlitten, der eine lenkt, der andere fährt mit. Danach knackt der Gast den Glückskeks.
func _kram_schritt(dt: float) -> void:
	var ich := welt.ich
	var st := ich.steuerung
	var chef := rolle == "gastgeber"
	var sw := welt.schichtwelt
	st.benutzen_neu = false
	if welt.spieler.size() < 2 or sw == null:
		return
	_k_uhr += dt
	var s := sw.schlitten
	match _stufe:
		0:
			if chef:
				for id: String in ["chips_schlitten", "glueckskeks"]:
					Spiel.stand.stufen[id] = 1
				_kram_kaufen()
				_kram_kaufen.rpc()
			_stufe = 1
		1:
			if s.da and _k_uhr > 3.0:
				ich.ort = s.ort + Vector3(0.8 if chef else -0.8, 0.3, 0.8)
				if _k_uhr > 4.0:
					_stufe = 2
					st.benutzen_neu = true
		2:
			if _k_uhr > 5.0:
				print("KRAM %s sitzt auf Platz %d, Plätze %s" % [rolle, s.mein_platz(), s.sitze])
				_alt = s.ort
				_stufe = 3
		3:
			st.laufen.y = 1.0 if s.mein_platz() == 0 else 0.0
			_weit += s.ort.distance_to(_alt)
			_alt = s.ort
			if s.mein_platz() == 0:
				ich.gier += dt * 0.6
			if _k_uhr > 13.0:
				print("KRAM %s fuhr %.0f m, Schlitten bei %s, ich %.1f m daneben" % [rolle, _weit, s.ort.snapped(Vector3.ONE * 0.1), ich.ort.distance_to(s.ort)])
				st.laufen = Vector2.ZERO
				st.benutzen_neu = true
				_stufe = 4
		4:
			if _k_uhr > 15.0:
				print("KRAM %s ausgestiegen: %s, Plätze %s" % [rolle, not ich.gebunden, s.sitze])
				if chef:
					sw.glueck._legen.rpc(2.0, 2.0)
				_stufe = 5
		5:
			if sw.glueck.da and not chef and _k_uhr > 17.0:
				ich.ort = sw.glueck.ort + Vector3(1.5, 0.3, 0)
			if _k_uhr > 23.0:
				print("KRAM %s Wunsch noch %.0f s, Keks weg: %s, Werte %s" % [rolle, Spiel.wunsch_rest(), not sw.glueck.da, [Spiel.wert("saugkraft"), Spiel.wert("loesekraft"), Spiel.wert("lauftempo"), Spiel.wert("schwung_je_fussel")]])
				_stufe = 6

@rpc("any_peer", "reliable")
func _kram_kaufen() -> void:
	for id: String in (["chips_schlitten", "glueckskeks"] if _schicht == 3 else KRAM[_schicht].KNOEPFE if KRAM.has(_schicht) else KoopKram6.KNOEPFE if _schicht == 6 else KRAM_5 if _schicht == 5 else KRAM_4):
		Spiel.stand.stufen[id] = 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()

## Der Gast lädt, zielt und feuert die Pfefferkanone, beide halten sich fest. Danach räumen beide in derselben neuen Welt weiter.
func _nies_schritt(dt: float) -> void:
	_k_uhr += dt
	var gast := rolle == "gast" and _nr in ["", "1"] or rolle == "allein" # einer schießt, die anderen sind nur dabei
	if _weg != "" and _stufe >= 4 and _stufe < 9 and _weg_schritt():
		return
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		var sz := get_tree().root.get_node_or_null("Spielszene")
		for k in get_tree().root.get_children():
			if k.has_node("Welt"): sz = k
		if sz: welt = sz.get_node("Welt")
		return
	var ich := welt.ich
	if ich == null: return
	var st := ich.steuerung
	st.benutzen_neu = false
	_nies_ablauf()
	match _stufe:
		0:
			if welt.spieler.size() < _viele and rolle != "allein":
				_k_uhr = 0.0
			elif _k_uhr > 1.0:
				Spiel.stand.geschafft = 3
				Spiel.stand.tiefste = 3
				Spiel.stand.verdient = 26.0e6
				Spiel.stand.stufen["pfefferkanone"] = 1
				Spiel._werte_puffer.clear()
				Spiel.werte_geaendert.emit()
				_stufe = 1
		1:
			var p := Pfefferkanone.ORT + (Vector2(-0.4, 2.6) if gast else Vector2(2.6, 5.0))
			ich.ort = Vector3(p.x, welt.gelaende.hoehe(p.x, p.y), p.y)
			if _k_uhr > 3.0 and gast:
				welt.kanone.benutzen() # laden
			if _k_uhr > 3.0:
				_stufe = 2
		2:
			if _k_uhr > 7.0:
				if gast: welt.kanone.benutzen() # ans Fernrohr
				_stufe = 3
		3:
			if gast and welt.kanone.zielt():
				welt.kanone.gier = 0.004
				welt.kanone.nick = BrunosGesicht.NASE_HOEHE
				st.saugen = _k_uhr > 8.0
				if not welt.kanone.auf_nase() or welt.kanone.fehlende() > 0:
					print("NIES gast zielt daneben oder %d fehlen" % welt.kanone.fehlende())
			if welt.anfall.laeuft:
				st.saugen = false
				print("NIES %s: Bruno holt Luft bei %.1f s" % [rolle, _k_uhr])
				welt.anfall.t += _versatz
				_stufe = 4
			elif _k_uhr > 25.0:
				print("FEHLER %s: kein Nieser, Kanone Zustand %d, Schütze %d" % [rolle, welt.kanone.zustand, welt.kanone.schuetze])
				_stufe = 9
		4:
			st.benutzen = welt.anfall.t > 5.2
			if welt.anfall.t > 12.0:
				print("NIES %s Stille: hält %s, Luft %.2f, Kamera frei %s" % [rolle, welt.anfall.haelt, welt.gelaende.luft, not ich.gefuehrt.is_valid()])
				_alt = ich.ort
				_stufe = 5
		5:
			if Spiel.stand.nieser > 0 and welt.schichtwelt == null and welt.is_inside_tree() and welt.spieler.size() > 0:
				_stufe = 6
				_weit = _k_uhr
		6:
			auto.welt = welt
			if _k_uhr > _weit + 6.0:
				_stufe = -1 # sonst käme jedes Bild noch einmal hierher, während die Tafel offen ist
				_schreiben("NEU")
				print("NIES %s: Nieser %d, Hatschis %d, Pfad %s, gebunden %s, geführt %s, Tempo %.2f" % [rolle, Spiel.stand.nieser, Spiel.stand.hatschi_gesamt, welt.get_path(), ich.gebunden, ich.gefuehrt.is_valid(), Engine.time_scale])
				var tafel: Tafel = welt.get_parent().get("tafel")
				tafel.oeffnen()
				await get_tree().create_timer(2.5).timeout
				var ab := 0
				var lose := 0
				for k: TafelKnopf in tafel._brett.knoepfe.values():
					ab += 1 if k.visible and k.ist_abgefallen() else 0
					lose += 1 if k._lose > 0.0 else 0
				print("NIES %s Tafel: %d Knöpfe abgefallen, %d davon hängen lose" % [rolle, ab, lose])
				tafel.schliessen()
				await get_tree().create_timer(3.0).timeout # erst zählen beide, dann kauft der Gast zurück
				if gast: Spiel.alles_zurueckkaufen()
				_stufe = 7
		7:
			auto.schritt(dt)
			if _k_uhr > _weit + 32.0:
				st.laufen = Vector2.ZERO; st.saugen = false; st.schiessen = false; st.dreh = Vector2.ZERO
				_stufe = 8
				var weiss := is_instance_valid(Nieserblende.da)
				print("%s NIES %s%s: weißes Bild %s, Tempo %.2f, Versatz %.1f s" % ["FEHLER" if weiss or Engine.time_scale != 1.0 else "ENDE", rolle, _nr, "steht noch" if weiss else "ist weg", Engine.time_scale, _versatz])
		8:
			if _k_uhr > _weit + 38.0:
				_schreiben("ENDE")
				_gleich()
				_stufe = 9
				await get_tree().create_timer(10.0 if rolle == "gastgeber" else 6.0).timeout
				get_tree().quit()

## Jede halbe Sekunde Nieser eine Zeile mit der Uhrzeit des Rechners: So sieht man, ob alle dasselbe zur selben Zeit sehen.
var _ablauf_k := 0

func _nies_ablauf() -> void:
	var a := welt.anfall
	if not a.laeuft or a.t < _ablauf_k * 0.5:
		return
	_ablauf_k = int(a.t / 0.5) + 1
	var k := get_viewport().get_camera_3d()
	print("ABLAUF %s%s t %.1f um %.2f Bauch %.2f Luft %.2f Kino %s hält %s Tempo %.2f Kamera %s Blick %s" % [rolle, _nr, floorf(a.t * 2.0) / 2.0, fmod(Time.get_unix_time_from_system(), 1000.0) - (a.t - floorf(a.t * 2.0) / 2.0), a._hub.wert if "wert" in a._hub else 0.0, welt.gelaende.luft, a.kino(), a.haelt, Engine.time_scale, k.global_position.snappedf(0.1), (-k.global_basis.z).snappedf(0.01)])

## Einer geht mitten im Nieser. Beim Gastgeber muss der Nieser zählen, wer bleibt, darf nicht hängen.
func _weg_schritt() -> bool:
	if _stufe == 4 and is_instance_valid(welt) and welt.anfall.laeuft and welt.anfall.t < _weg_t:
		return false
	if _vorher.is_empty():
		_vorher = {"nieser": Spiel.stand.nieser, "uhr": _k_uhr}
		print("NIES %s: %s geht jetzt, Nieser bisher %d, einmalige Käufe %d" % [rolle, _weg, Spiel.stand.nieser, _einmalige(Spiel.stand)])
		if _weg == rolle:
			if rolle == "gast":
				get_tree().quit()
				return true
			Spiel.speichern_erlaubt = true
			Spiel.stand_sofort_sichern()
			Spiel._notification(NOTIFICATION_WM_CLOSE_REQUEST)
			var s := Speicher.laden(Speicher.PROBE_PLATZ)
			print("%s %s: gespeichert mit Nieser %d, Hatschis %d, Schicht %d, einmalige Käufe %d, Geld %.0f" % ["ENDE" if s.nieser == int(_vorher["nieser"]) + 1 else "FEHLER", rolle, s.nieser, s.hatschi_gesamt, s.schicht_nr, _einmalige(s), s.geld])
			get_tree().quit()
			return true
	if _k_uhr < float(_vorher["uhr"]) + 22.0:
		return false
	_stufe = 9
	var blende := is_instance_valid(Nieserblende.da)
	print("ENDE %s blieb: Nieser %d, Pause %s, Tempo %.2f, Blende noch da %s, verbunden %s" % [rolle, Spiel.stand.nieser, get_tree().paused, Engine.time_scale, blende, Netz.verbunden])
	get_tree().quit()
	return true

func _einmalige(s: Spielstand) -> int:
	return s.stufen.keys().filter(func(id: String) -> bool: return Kaeufe.ist_einmalig(Spiel.bal.nach_id[id])).size()

const KRAM_4: Array[String] = ["schaumkanone", "tauchpumpe", "schrubbi", "kronkorken_boot", "saugmobil", "kitzelfeder", "kicherpunkte", "fusselangel", "seifenblasen", "schlammkugeln"]

## Schicht 4 zu zweit: Der Gast wirft die Pumpe, beide fahren im Saugmobil, der Gast kitzelt Bruno, danach regnet es.
func _kram4(dt: float) -> void:
	var ich := welt.ich
	var st := ich.steuerung
	var chef := rolle == "gastgeber"
	var sw := welt.schichtwelt
	st.benutzen_neu = false
	st.pumpe_neu = false
	st.kitzeln_neu = false
	if welt.spieler.size() < 2 or sw == null:
		return
	_k_uhr += dt
	var m := sw.mobil
	match _stufe:
		0:
			_kram_kaufen()
			_stufe = 1
		1:
			if _k_uhr > 3.0 and m.da:
				ich.ort = Vector3(2.0 if chef else -2.0, welt.gelaende.hoehe(0, 12) + 0.5, 12)
				ich.werkzeug_waehlen(1)
				ich.gier = 0.0
				st.pumpe_neu = not chef
				_stufe = 2
		2:
			if _k_uhr > 6.5:
				print("KRAM %s: Pumpen liegen bei %s, bereit für Gast: %s" % [rolle, sw.pumpen.get_children().filter(func(n: Node) -> bool: return n is Node3D).map(func(n: Node3D) -> Vector3: return n.position.snappedf(0.1)).slice(0, 3), welt.spieler.keys().map(func(id: int) -> bool: return sw.pumpen.bereit(id))])
				ich.ort = m.ort + Vector3(1.4 if chef else -1.4, 0.4, 1.0)
				_stufe = 3
		3:
			if _k_uhr > (7.0 if chef else 7.8):
				ich.ort = m.ort + Vector3(1.4 if chef else -1.4, 0.4, 1.0)
				st.benutzen_neu = true
				_stufe = 4
				_alt = m.ort
		4:
			_weit += m.ort.distance_to(_alt)
			_alt = m.ort
			st.laufen = Vector2(0.5, 1.0) if chef and _k_uhr > 8.5 else Vector2.ZERO
			st.saugen = chef
			if _k_uhr > 15.0:
				print("KRAM %s: Mobil fuhr %.0f m, steht bei %s, Plätze %s, ich %.1f m daneben, Tank %.0f" % [rolle, _weit, m.ort.snappedf(0.1), m.sitze, ich.ort.distance_to(m.ort), ich.tank.menge])
				st.laufen = Vector2.ZERO
				st.saugen = false
				st.benutzen_neu = true
				_stufe = 5
		5:
			if _k_uhr > 16.0:
				var o: Vector3 = welt.kitzel._orte[0]
				ich.ort = Vector3(o.x * 0.86, welt.gelaende.hoehe(o.x * 0.86, o.z * 0.86), o.z * 0.86)
				ich.blicke_zu(o)
				if not chef: ich.werkzeug_waehlen(5)
				_stufe = 6
		6:
			ich.blicke_zu(welt.kitzel._orte[0])
			st.saugen = not chef and _k_uhr > 17.0
			if not chef and welt.kitzel.regel.voll(welt.kitzel.zahlen()):
				print("KRAM gast: Anzeige voll nach %.1f s" % (_k_uhr - 17.0))
				st.kitzeln_neu = true
				_stufe = 7
			if chef and welt.kitzel.lacht():
				_stufe = 7
			if _k_uhr > 34.0:
				print("FEHLER %s: Kitzelanzeige nur %.0f" % [rolle, welt.kitzel.regel.anzeige])
				_stufe = 7
			_weit = _k_uhr
		7:
			st.saugen = false
			if _k_uhr > _weit + 4.0:
				print("KRAM %s: lacht %s, schwebt %.2f, Wunsch %.0f s, Preis ×%.1f, Pause %.0f" % [rolle, welt.kitzel.lacht(), welt.kitzel.schweben, Spiel.wunsch_rest(), Spiel.wert("preis"), welt.kitzel.regel.pause])
				_stufe = 8
		8:
			if _k_uhr > _weit + 24.0:
				if chef: sw._schweiss = 0.01
				_stufe = 9
		9:
			if _k_uhr > _weit + 30.0:
				print("KRAM %s: regnet %s, Schirm offen %s, Schrubbi bei %s" % [rolle, sw.regen.laeuft(), sw.regen._schirm != null and sw.regen._schirm.visible, welt.schrubbi.liste.map(func(r: Variant) -> Vector3: return r.ansicht.snappedf(1.0))])
				_stufe = 10

const KRAM_5: Array[String] = ["frostsprueher", "kaugummi_trampolin", "splitterkette", "ueberraschungskugel", "schleimrutsche", "umbaubank", "blasenflug"]
var _k5: Array[int] = []

var _kram6: KoopKram6
var KRAM := {7: KoopKram7, 8: KoopKram8, 9: KoopKram9, 11: KoopKram11, 12: KoopKram12, 13: KoopKram13, 17: KoopKram17, 19: KoopKram19, 15: KoopKram15}
var _kramspiel: RefCounted

func _kramspiel_schritt(dt: float) -> void:
	if welt.spieler.size() < 2 or welt.schichtwelt == null:
		return
	if _kramspiel == null:
		_kramspiel = KRAM[_schicht].new()
		_kramspiel.welt = welt
		_kramspiel.chef = rolle == "gastgeber"
	if _kramspiel.schritt(dt):
		_kram_kaufen()

func _kram6_schritt(dt: float) -> void:
	if welt.spieler.size() < 2 or welt.schichtwelt == null:
		return
	if _kram6 == null:
		_kram6 = KoopKram6.new()
		_kram6.welt = welt
		_kram6.chef = rolle == "gastgeber"
	if _kram6.schritt(dt):
		_kram_kaufen()

## Alles in der Kaugummihöhle macht der Gast, der Gastgeber schaut zu. Danach pusten beide die Riesenblase auf.
func _kram5(dt: float) -> void:
	var ich := welt.ich
	var chef := rolle == "gastgeber"
	var sw := welt.schichtwelt
	if welt.spieler.size() < 2 or sw == null:
		return
	_k_uhr += dt
	var kl := sw.brocken as Klumpen
	if kl == null: # die Blase ist geplatzt, beide sind schon eine Schicht tiefer
		return
	var plan: Array[float] = [3.0, 4.0, 7.0, 9.0, 11.0, 14.0, 17.0, 20.0, 24.0, 26.0, 28.0]
	if _stufe < plan.size() and _k_uhr > plan[_stufe]:
		_stufe += 1
		match _stufe:
			1:
				_kram_kaufen()
				Spiel.stand.perlmutt = 5
				for k in kl.liste.size():
					if kl.liste[k].rest > 0.0 and _k5.size() < 3: _k5.append(k)
				ich.ort = Vector3(3, welt.gelaende.hoehe(3, 9), 9)
			2: pass
			3:
				_melde5("gefroren")
				if not chef: sw.schlag_melden(_k5[0])
			4:
				_melde5("zerschlagen")
				if not chef: sw.aufpumpen_melden(_k5[1])
			5:
				_melde5("steigt")
				if not chef:
					var a := ich.ort + Vector3(0, 1, 0)
					sw.rutsche_legen.rpc(a, a + Vector3(-7, 1, -4))
					Spiel.umbauen("eislawine")
			6:
				if not chef: sw.eisbahn_legen.rpc(ich.ort, 0.4)
				if chef: sw.kugel_legen.rpc("flummi", ich.ort + Vector3(0, 0, 4), -1)
			7:
				_melde5("gebaut")
				if not chef: sw.kugel_nehmen.rpc_id(1)
			8:
				_melde5("Kugel offen")
				Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * 1.01
			9: _melde5("Blase da")
	if _stufe == 2 and not chef and kl.liste[_k5[0]].hart <= 0.0:
		sw.frieren_melden(PackedInt32Array([_k5[0]]), Spiel.wert("loesekraft") * 6.0, Spiel.wert("loesekraft"))
	if _stufe >= 9 and sw.blase and sw.blase.offen():
		sw.blase_pusten.rpc()
		if _k_uhr > _weit + 5.0:
			_weit = _k_uhr
			_melde5("pusten")
	elif _stufe >= 9 and Spiel.stand.unten_offen() and _stufe < 50:
		_stufe = 50
		_melde5("GEPLATZT")

func _melde5(was: String) -> void:
	var sw := welt.schichtwelt
	var kl := sw.brocken as Klumpen
	print("KRAM %s: %.0fs %s | Klumpen %s | Bahnen %d Rutschen %d Umbau %s Perlmutt %d | Kugel da %s | Blase %.2f offen %s | geschafft %d" % [rolle, _k_uhr, was, _k5.map(func(k: int) -> String: return "%.0f/%.1f/%d" % [kl.liste[k].rest, kl.liste[k].hart, kl.liste[k].wo]), sw.bahnen.liste.size(), sw.rutschen.liste.size(), Spiel.stand.umbauten, Spiel.stand.perlmutt, sw.kugel.da(), sw.blase.stand, sw.blase.offen(), Spiel.stand.geschafft])
