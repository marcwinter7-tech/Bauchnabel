extends Node
## Spielt Brunos Finale wie ein Mensch durch: alle acht Bilder, Speichern und Laden mittendrin, danach die neue Runde.
## godot --headless --path . --fixed-fps 30 res://tests/finale.tscn -- [ab=1..8] [bis=1..8] [laden=1]
## Normal ist nach Bild 8 Schluss, es geht bei Bruno weiter, und zuletzt springt derselbe Stand zum geöffneten Rocko. rocko=1: gleich zu Rocko
## Am Stück: spielen=1 [anteil=0.95] [danach=600] [stand=91] [zweites=1] [texte=1]: Der Bot räumt erst Schicht 10 leer (ab anteil), dann kommt das Finale, danach
## spielt er danach Sekunden in der neuen Runde bei Bruno weiter. Es wird dabei gesichert wie im echten Spiel (Platz 97).
## Zu zweit: werkzeuge/koop.sh finale ab=1 (rolle=gastgeber und rolle=gast)
## Mit einem Spielstand aus einem älteren Paket: alt=/pfad/platz93.json. Er wird geladen, landet in Schicht 10, spielt das Finale und
## läuft bei Rocko weiter: ankommen, sichern, laden. Danach liegt er auf Platz 97 (weiter mit durchspielen.tscn -- stand=97).
## Mit Bildern (ohne --headless, unter xvfb-run): fotos=4:2.0,4:12.5,5:6 aus=/tmp/bilder  (Bild:Sekunde)

var welt: Welt
var _szene: Node
var _ab := 1
var _rolle := ""
var _bis := 8
var _laden := false
var _alt := ""
var _vorher := {}                      # das hatte man vor dem Finale
var _seit := 0.0
var _gesamt := 0.0
var _fehler := 0
var _ohr := Klangpruefung.new()
var _bild := -1
var _dauer: Dictionary = {}
var _merk: Dictionary = {}
var _geld := 0.0
var _laden_lief := false
var _runde := false

var _fotos: Array[Vector2] = []
var _aus := "/tmp/bilder"
var _knipst := false
var _bot: Autospieler                  # am Stück: räumt vor und nach dem Finale
var _anteil := 0.0
var _danach := 0.0
var _stand := 0
var _minute := 0.0
var _spur: Textspur                    # texte=1: schreibt mit, was auf dem Schirm steht
var _bot_ab := 0.0
var _bot_menge := -1.0
var _bot_stand := 0.0
var _spitze := 0.0
var _laengstes := 0.0                  # längstes Bild der letzten Minute, nur Rechnen

func _ready() -> void:
	add_child(_ohr)
	Steuerung.tasten_anlegen()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="): _ab = int(a.substr(3))
		if a == "rocko=1": Riese.offen_bis = Riese.ROCKO
		if a.begins_with("bis="): _bis = int(a.substr(4))
		if a == "laden=1": _laden = true
		if a == "texte=1":
			_spur = Textspur.new()
			_spur.process_priority = 100
			add_child(_spur)
		if a == "spielen=1": _bot = Autospieler.new()
		if a.begins_with("anteil="): _anteil = float(a.substr(7))
		if a.begins_with("danach="): _danach = float(a.substr(7))
		if a.begins_with("stand="): _stand = int(a.substr(6))
		if a.begins_with("alt="): _alt = a.substr(4)
		if a.begins_with("rolle="): _rolle = a.substr(6)
		if a.begins_with("aus="): _aus = a.substr(4)
		if a.begins_with("fotos="):
			for f in a.substr(6).split(","):
				_fotos.append(Vector2(float(f.get_slice(":", 0)), float(f.get_slice(":", 1))))
	if not _fotos.is_empty():
		DirAccess.make_dir_recursive_absolute(_aus)
		get_window().size = Vector2i(1280, 720)
		Einstellungen.werte["qualitaet"] = 2
		Grafik.anwenden(get_tree().root)
		get_viewport().disable_3d = true
	Spiel.speichern_erlaubt = true # wie im echten Spiel
	Spiel.runde_neu.connect(func(_h: int) -> void: _runde = true)
	if _rolle == "gast":
		await get_tree().create_timer(3.0).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_bauen, CONNECT_ONE_SHOT)
		Netz.getrennt.connect(func(g: String) -> void: print("GAST getrennt: ", g))
		assert(Netz.beitreten("127.0.0.1") == OK)
		return
	Spiel.neues_spiel(97)
	if _alt != "":
		_altes_laden()
	elif _stand > 0:
		_wahr(Spiel.spiel_laden(_stand), "Platz %d lässt sich laden" % _stand)
		Spiel.platz = 97
	else:
		Ausgangsstand.setzen(10)
		if OS.get_cmdline_user_args().has("zweites=1"): # das Finale noch einmal, in der Runde nach dem ersten
			Spiel.stand.geschafft = 10
			Spiel.stand.bruno_fertig = true
	Spiel._werte_puffer.clear()
	assert(_rolle == "" or Netz.gastgeber_werden() == OK)
	_bauen()
	if _rolle != "":
		await get_tree().process_frame
	var l := Spiel.stand.lage()
	if _bot:
		Spiel.speichern_erlaubt = true
		if _anteil > 0.0:
			l["geraeumt"] = float(l["noetig"]) * _anteil
		Klang.takt.folgt_ton = false
		_bot.kauf.connect(func(id: String, z: float) -> void: print("%s  Kauf %s Stufe %d" % [Zahlen.zeit(z), id, Kaeufe.stufe(Spiel.stand, id)]))
		if _ab == 1:
			_bot_an()
			return
	l["geraeumt"] = float(l["noetig"])
	l["verdient"] = 1e9
	if _rolle == "" and _ab == 1:
		welt.schichtwelt.nest._klein_werden()

func _bot_an() -> void:
	_bot.welt = welt
	_bot.wuensche = Wunschspieler.new(_bot)
	_bot.modus = Autospieler.M.DENKEN
	_bot_ab = Spiel.stand.spielzeit
	_minute = _bot_ab
	_bot_stand = _bot_ab

func _bot_raeumt(dt: float) -> void:
	_bot.schritt(dt)
	var bild := Performance.get_monitor(Performance.TIME_PROCESS)
	if bild > 0.15 and not is_equal_approx(bild, _spitze):
		print("%s  langes Bild: %d ms in Schicht %d, %s" % [Zahlen.zeit(Spiel.stand.spielzeit), bild * 1000.0, Spiel.stand.schicht_nr, Autospieler.M.keys()[_bot.modus]])
	_spitze = bild
	_laengstes = maxf(_laengstes, bild)
	var s := Spiel.stand
	if float(s.fussel_gesamt) != _bot_menge:
		_bot_menge = float(s.fussel_gesamt)
		_bot_stand = s.spielzeit
	elif s.spielzeit - _bot_stand > 120.0:
		_bot_stand = s.spielzeit
		_wahr(false, "zwei Minuten nichts geräumt: %s, Ort %s" % [Autospieler.M.keys()[_bot.modus], welt.ich.ort])
	if s.spielzeit >= _minute:
		_minute += 60.0
		print("%s  Schicht %d, geräumt %.1f %%, Geld %s, %s, längstes Bild %d ms" % [Zahlen.zeit(s.spielzeit), s.schicht_nr, 100.0 * s.anteil(Spiel.bal), Zahlen.geld(s.geld), Autospieler.M.keys()[_bot.modus], _laengstes * 1000.0])
		_laengstes = 0.0

func _altes_laden() -> void:
	DirAccess.copy_absolute(_alt, ProjectSettings.globalize_path(Speicher.pfad(97)))
	_wahr(Spiel.spiel_laden(97), "der alte Stand lässt sich laden")
	var s := Spiel.stand
	_wahr(s.schicht_nr == 10 and s.geschafft == 9, "er steht jetzt in Schicht 10, Nieser %d" % s.nieser)
	Spiel.speichern_erlaubt = true
	_vorher = {"nieser": s.nieser, "funde": s.funde.duplicate(true), "perlmutt": s.perlmutt, "nieswurz": s.nieswurz.duplicate(), "hatschi": s.hatschi_gesamt}

func _bauen() -> void:
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	if _rolle == "":
		add_child(_szene)
	else: # in beiden Programmen derselbe Pfad, wie im echten Spiel
		get_tree().root.add_child.call_deferred(_szene)

func _wahr(b: bool, was: String) -> void:
	print("%s %s %s (Bild %d, %.1f s)" % ["ok    " if b else "FEHLER", _rolle, was, _bild, _seit])
	if not b: _fehler += 1

func _fertig() -> void:
	print("Dauer je Bild: ", _dauer, "  zusammen %.0f s" % _dauer.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0))
	print("ENDE %s Nieser %d, Schicht %d, Andenken %s, Geld %.0f, Meister %s" % [_rolle, Spiel.stand.nieser, Spiel.stand.schicht_nr, Spiel.stand.andenken, Spiel.stand.geld, Spiel.stand.get("meister")])
	print("FINALE fertig, %d Fehler" % _fehler)
	_fehler += _ohr.bericht()
	get_tree().quit(mini(_fehler, 1))
	set_process(false)

## Zwischen den Fotos ruht die 3D-Ansicht, sonst dauert es hier ohne Grafikchip ewig. Beim Knipsen steht die Zeit.
func _knipsen(f: Vector2) -> void:
	_knipst = true
	_fotos.erase(f)
	get_viewport().disable_3d = false
	Engine.time_scale = 0.0
	for k in 2:
		await RenderingServer.frame_post_draw
	var bild := get_viewport().get_texture().get_image()
	bild.save_png("%s/finale_%d_%04.1f.png" % [_aus, int(f.x), f.y])
	if OS.get_cmdline_user_args().has("fleck=1"):
		await Fleckfinder.suchen(_szene, bild)
	print("Foto %d bei %.1f s: %s" % [int(f.x), f.y, Stoffpruefung.szene(_szene).slice(0, 8)])
	Engine.time_scale = 1.0
	get_viewport().disable_3d = true
	_knipst = false
	if _fotos.is_empty() and OS.get_cmdline_user_args().has("nurfotos=1"):
		get_tree().quit()

func _process(dt: float) -> void:
	if _spur and is_instance_valid(welt) and welt.is_inside_tree():
		_spur.anzeige = welt.get_parent().get("anzeige")
	if _knipst:
		return
	if _bot and is_instance_valid(welt) and welt.is_inside_tree() and welt.finale.bild == 0 and (_bild <= 0 and _ab == 1 or _bild == 9):
		_bot_raeumt(dt)
		if _bild == 9 and Spiel.stand.spielzeit - _bot_ab > _danach:
			_fertig()
		return
	for f in _fotos:
		if int(f.x) == _bild and _seit >= f.y:
			_knipsen(f)
			return
	_seit += dt
	_gesamt += dt
	if _runde and not Riese.offen(Riese.ROCKO):
		set_process(false)
		_weiter_bei_bruno()
		return
	if _runde:
		_neue_runde()
		return
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	var f := welt.finale
	if _rolle != "" and welt.spieler.size() < 2 and _bild <= 0: # erst wenn beide da sind
		_gesamt = 0.0
		return
	if _rolle != "" and Spiel.bin_gastgeber() and _einmal_je("los"):
		if _ab == 1: welt.schichtwelt.nest._klein_werden.rpc()
	if _ab > 1 and _rolle != "gast" and f.bild == 0 and _gesamt > 0.5 and _bild <= 0 and not _laden_lief:
		if _rolle == "": f._zeigen(_ab)
		else: f._zeigen.rpc(_ab)
	if _bild == 8 and f.bild == 0 and _seit < 60.0: # der Gast erfährt erst kurz danach von der neuen Runde
		return
	if f.bild != _bild:
		if _bild > 0:
			_dauer[_bild] = snappedf(_seit, 0.1)
			if _bild >= _bis:
				_fertig()
				return
		_bild = f.bild
		_seit = 0.0
		_merk = {}
		print("        --- Bild %d" % _bild)
	if _seit > 200.0:
		_wahr(false, "hängt fest")
		_fertig()
		return
	var st := welt.ich.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO; st.springen = false; st.springen_halten = false
	st.benutzen = false; st.benutzen_neu = false; st.saugen = false; st.werkzeug = 0
	if f.akt:
		call("_b%d" % _bild, f.akt)

var _je: Dictionary = {}
func _einmal_je(name: String) -> bool:
	if _je.has(name):
		return false
	_je[name] = true
	return true

func _einmal(name: String) -> bool:
	if _merk.has(name):
		return false
	_merk[name] = true
	return true

func _e() -> void:
	welt.ich.steuerung.benutzen_neu = true
	welt.ich.steuerung.benutzen = true

func _geh(o: Vector3, bis: float) -> bool:
	var ich := welt.ich
	var d := (o - ich.ort) * Vector3(1, 0, 1)
	if d.length() < bis:
		return true
	ich.gier = atan2(-d.x, -d.z)
	ich.steuerung.laufen = Vector2(0, 1)
	return false

## Fürs Foto geht man nah heran, wie es jeder tun würde.
func _ansehen(o: Vector3) -> void:
	if not _fotos.is_empty() and _geh(o, 3.2):
		welt.ich.blicke_zu(o + Vector3.UP * 0.6)

func _b1(b: BildKlein) -> void:
	var fig := welt.schichtwelt.nest.figur
	if _seit < 0.2:
		welt.ich.ort = Vector3(4.0, welt.gelaende.hoehe(4.0, 9.0), 9.0)
		if not _fotos.is_empty(): # von vorn, damit man sein Gesicht sieht
			welt.ich.ort = fig.ort + Vector3(sin(fig.gier), 0, cos(fig.gier)) * 5.0
	if _seit > 1.0 and _seit < 10.0:
		_ansehen(fig.ort)
	if _seit > 10.0 and _geh(fig.ort, 2.6):
		if b.aufforderung() != "":
			if _einmal("e"): _wahr(true, "Mützchen kann aufgesetzt werden")
			_e()

func _b2(b: BildMuetze) -> void:
	if _einmal("start"):
		_wahr(Spiel.stand.unten_offen(), "der Durchbruch ist gebucht")
	if _seit > 14.0 and _einmal("jung"):
		_wahr(b._junge.all(func(j: Node3D) -> bool: return j.visible and j.position.distance_to(b.klein.position) < 1.2), "die Jungen kuscheln")
	if _seit < 17.0:
		_ansehen(b.klein.position)
		return
	for k in 4:
		if not b.haken & (1 << k):
			if _geh(b._marke(k), 1.6) and b.aufforderung() != "":
				_e()
			return
	if _einmal("haken"): _wahr(true, "vier Haken von Hand eingehängt")

func _b3(b: BildFahrt) -> void:
	var st := welt.ich.steuerung
	st.saugen = fmod(_seit, 9.0) > 5.0
	st.laufen = Vector2(0, 1) if fmod(_seit, 7.0) < 2.0 else Vector2.ZERO
	welt.ich.ansicht.visible = _fotos.is_empty() or not OS.get_cmdline_user_args().has("ohne=1") # für Fotos ohne Werkzeug
	st.springen = fmod(_seit, 5.0) < 0.04
	if welt.ich.ort.distance_to(b.ring.position) > 7.5 and _einmal("weg"):
		_wahr(false, "ich falle vom Ring: %s, Ring %s" % [welt.ich.ort, b.ring.position])
	if b.rueck._da.size() > 3 and _einmal("viele"):
		_wahr(false, "zu viele Schichten auf einmal")
	if _seit > b.dauer * 0.6 and _einmal("mitte"):
		_wahr(welt.finale.orchester >= 5 and not b.rueck._da.is_empty(), "das Orchester wächst (%d Instrumente), Schicht %d zieht vorbei" % [welt.finale.orchester, b._schicht])

func _b4(b: BildFinger) -> void:
	var ich := welt.ich
	match b.phase:
		BildFinger.P.ROLLT:
			if _einmal("rollt"): _wahr(ich.ort.y > -5.0, "ich stehe oben auf dem Bauch")
			_geh(b.ring.position, 5.2)
			ich.steuerung.benutzen = b._am_ring(BildFinger.SCHIEBEN_NAH)
			if not _fotos.is_empty() and fmod(_seit, 1.0) < 0.6: # ein paar Schritte zurück, damit er ganz ins Bild passt
				ich.ort = b._boden(Vector2(b.ring.position.x + 5.0, b.ring.position.z + 13.0)) + Vector3.UP * 1.5
				ich.blicke_zu(b.ring.position)
		BildFinger.P.SUCHT:
			if _einmal("sucht"): _wahr(b._haken_nr == 3, "dreimal am Haar hängen geblieben")
			if b._kreis == Vector2.ZERO and not _geh(b.ring.position, 5.6):
				return
			ich.steuerung.benutzen = true
			if not _fotos.is_empty(): # für ein Foto schaut man zum Finger, nicht dorthin, wohin man trägt
				ich.blicke_zu(b.finger.position + Vector3.UP * 5.0)
				if b._griff > 1: return
			var hin := b._ziel - b._lage
			ich.gier = atan2(-hin.x, -hin.y)
			if hin.length() > 0.4: ich.steuerung.laufen = Vector2(0, 1)
		BildFinger.P.STECKT:
			if not _fotos.is_empty(): # vom Lager aus, wo man alles sieht
				ich.ort = b._boden(b._lage + Vector2(11.0, 3.0))
				ich.blicke_zu(b.ring.position + Vector3.UP * 4.0)
			if _einmal("steckt"): _wahr(b._griff <= 8, "Pling beim %d. Griff" % b._griff)

func _b5(b: BildAufwachen) -> void:
	welt.ich.steuerung.benutzen = _seit > BildAufwachen.KIPPT - 0.5 and _seit < BildAufwachen.HEMD
	if _seit > 8.0 and _einmal("wach"): _wahr(welt.anfall.gesicht.visible, "Gesicht ist zu sehen")
	if _seit > 16.0 and _einmal("haelt"): _wahr(b.haelt, "Festhalten geht")
	if _seit > BildAufwachen.HEMD + 4.0 and _einmal("hemd"): _wahr(b._hemd != null, "das Hemd ist gefallen")

func _b6(b: BildHochzeit) -> void:
	var ich := welt.ich
	if _laden and _seit > 8.0 and _einmal("laden"):
		_speichern_und_laden()
		return
	if _seit < BildHochzeit.REIS + 1.0:
		return
	var naechstes := INF
	var o := Vector3.INF
	for i in b._koerner:
		if i.n and i.sog < 0.0 and i.n.position.distance_to(ich.ort) < naechstes:
			naechstes = i.n.position.distance_to(ich.ort)
			o = i.n.position
	if o != Vector3.INF:
		_geh(o, 4.0)
		ich.blicke_zu(o)
		ich.steuerung.saugen = true
	if _seit > BildHochzeit.REIS + b._reis_s + 3.0 and _einmal("reis"):
		_wahr(b._gezaehlt > 25.0 and welt.finale.reisgeld > 0.0, "%d Reiskörner, %s" % [b._gezaehlt, Zahlen.geld(welt.finale.reisgeld)])

func _b7(b: BildAndenken) -> void:
	var ich := welt.ich
	if b._entschieden == "":
		if _seit > 2.0 and _geh(b._orte[1], 2.2):
			ich.blicke_zu(b._orte[1] + Vector3.UP * 0.5)
			if b._nahes() >= 0 and not b._stimmen.has(ich.id): _e()
		return
	if _einmal("wahl"):
		_wahr(Spiel.stand.andenken.has(b._entschieden), "Andenken %s kommt mit" % b._entschieden)
		_merk["id"] = b._entschieden
	if not b._gold.has(ich.id):
		if ich.werkzeug not in Andenken.VERGOLDBAR:
			ich.werkzeug_waehlen(1)
		if _seit > 6.0 and _geh(Vector3(Umbaubank.ORT.x, 0, Umbaubank.ORT.y), 3.4): _e()
	elif _einmal("gold"):
		_wahr(Andenken.meister(Spiel.stand, Spiel.profil).size() == 1, "ein Werkzeug ist golden: %s" % [Andenken.meister(Spiel.stand, Spiel.profil)])

func _b8(bild_8: Finalebild) -> void:
	if bild_8 is BildAbschluss:
		_abschluss()
		return
	var b: BildSprung = bild_8
	if _einmal("geld"): _geld = Spiel.stand.geld
	if b._nah(): _e()
	elif b.u < 0.0 and _seit > 8.0: _geh(b._ort, 4.0)
	welt.ich.steuerung.benutzen = welt.ich.steuerung.benutzen or b.u > 1.0
	if b.u > 1.0 and _einmal("bord"): _wahr(b._an_bord.has(welt.ich.id), "ich bin an Bord")
	if b.u > BildSprung.DRUEBEN and _einmal("drueben"): _wahr(welt.ich.ort.distance_to(b.arche.position) < 9.0, "die Arche nimmt mich mit")

var _runde_seit := 0.0
func _neue_runde() -> void:
	if _runde_seit == 0.0:
		_dauer[_bild] = snappedf(_seit, 0.1)
		_wahr(Spiel.stand.nieser >= 1 and Spiel.stand.schicht_nr != 10, "neue Runde: Nieser %d, Schicht %d" % [Spiel.stand.nieser, Spiel.stand.schicht_nr])
		_wahr(_ab > 7 or not Spiel.stand.andenken.is_empty(), "Andenken übersteht den Umzug")
	_runde_seit += get_process_delta_time()
	if _alt != "" and _runde_seit < 45.0:
		_bei_rocko()
		return
	if _runde_seit > 6.0:
		welt = (get_children() if _rolle == "" else get_tree().root.get_children()).back().get_node_or_null("Welt") # die Spielszene hat sich neu aufgebaut
		_wahr(welt != null and not welt.finale.laeuft(), "danach läuft das Finale nicht mehr")
		_fertig()

## Das Ende des Spiels: Abschluss, Endtafel, neue Runde bei Bruno. Danach geht Rocko auf, und derselbe Stand kommt drüben an.
func _abschluss() -> void:
	var tafel: Endtafel = welt.get_parent().get("ende")
	if _seit > 3.0 and _einmal("satz"):
		_wahr(welt.finale.akt is BildAbschluss and not tafel.visible and welt.finale.orchester == 10, "Abschluss am Nabelrand mit ganzem Orchester")
	if not tafel.visible or _seit < BildAbschluss.TAFEL + 4.0:
		return
	if _einmal("tafel"):
		_wahr(tafel._weiter.visible == Spiel.bin_gastgeber(), "Endtafel nach Bruno ist da")
		_wahr(Spiel.stand.schicht_nr == 10 and welt.finale.packen()["bild"] == 8, "ein Stand von hier beginnt beim Laden mit Bild 8")
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("ablegen="): # Stand für die Startprobe des fertigen Pakets
				Spiel.speichern_erlaubt = true
				Spiel.sichern()
				Spiel.speichern_erlaubt = true # wie im echten Spiel
				DirAccess.copy_absolute(ProjectSettings.globalize_path(Speicher.pfad(97)), arg.substr(8))
		if _laden:
			_speichern_und_laden(8)
			return
	if Spiel.bin_gastgeber():
		tafel._weiter.pressed.emit()

func _weiter_bei_bruno() -> void:
	var s := Spiel.stand
	_dauer[_bild] = snappedf(_seit, 0.1)
	_wahr(s.bruno_fertig and s.nieser == 4 and s.schicht_nr == 1 and Riese.nummer(Spiel.bal, s) == Riese.BRUNO, "neue Runde bei Bruno: Nieser %d, Schicht %d" % [s.nieser, s.schicht_nr])
	_wahr(_ab > 7 or not s.andenken.is_empty(), "Andenken bleibt")
	_wahr(Nieser.noetige_schicht(Spiel.bal, s) == 10 and s.anteil(Spiel.bal) < 0.02, "Schicht 1 liegt voll da, der nächste Nieser kommt wieder nach Schicht 10")
	_wahr(not Spiel.kann_niesen(), "oben kann man nicht gleich wieder niesen")
	_wahr(not Adminwerk.gebaute().has(11) and Adminwerk.gebaute().size() == 10, "im Admin-Modus stehen zehn Schichten")
	await get_tree().create_timer(14.0).timeout
	welt = (get_children() if _rolle == "" else get_tree().root.get_children()).back().get_node_or_null("Welt")
	_wahr(welt != null and not welt.finale.laeuft() and welt.ich.ort.y > -3.0, "ich stehe wieder oben auf dem Bauch")
	if _rolle != "":
		_fertig()
		return
	if _bot: # derselbe Bot räumt in der neuen Runde weiter
		_szene = welt.get_parent()
		welt.autospieler = self
		_runde = false
		_bild = 9
		_bot = Autospieler.new()
		_bot_an()
		set_process(true)
		return
	# später, wenn Rocko auf ist: derselbe Stand springt hinüber
	Riese.offen_bis = Riese.ROCKO
	_runde = false
	_szene = welt.get_parent()
	await _speichern_und_laden(0)
	welt.finale._zeigen(8)
	_ab = 8
	_bild = 0
	_wahr(welt.finale.akt is BildSprung, "mit offenem Rocko ist Bild 8 der Sprung")
	set_process(true)

## Mitten im Bild sichern, alles wegwerfen und laden: Das Bild beginnt von vorn.
func _speichern_und_laden(nr := 6) -> void:
	Spiel.speichern_erlaubt = true
	Spiel.sichern()
	Spiel.speichern_erlaubt = true
	_szene.queue_free()
	welt = null
	await get_tree().process_frame
	await get_tree().process_frame
	_wahr(Spiel.spiel_laden(97), "Stand lässt sich laden")
	_bild = 0
	_bauen()
	for k in 10:
		await get_tree().process_frame
	_wahr(welt.finale.bild == nr and welt.finale.t < 1.0, "nach dem Laden beginnt Bild %d von vorn" % welt.finale.bild)
	_laden = false
	_laden_lief = true
	_merk = {}

## Nach dem Umzug: ankommen, umsehen, sichern und laden.
func _bei_rocko() -> void:
	welt = (get_children() if _rolle == "" else get_tree().root.get_children()).back().get_node_or_null("Welt")
	if welt == null or not welt.is_inside_tree() or welt.ich == null:
		return
	var s := Spiel.stand
	if _runde_seit > 20.0:
		welt.ich.steuerung.laufen = Vector2(0, 1)
		welt.ich.steuerung.saugen = true
		welt.ich.gier += get_process_delta_time() * 0.3
	if _runde_seit > 38.0 and _einmal_je("da"):
		_wahr(Riese.bei_rocko() and s.nieser == 5 and s.schicht_nr == 11, "bei Rocko: Nieser %d, Schicht %d" % [s.nieser, s.schicht_nr])
		if _vorher.is_empty(): # der Gast hat den alten Stand nie selbst geladen
			return
		for k: String in _vorher["funde"]:
			if not s.funde.has(k): _wahr(false, "Fund %s fehlt" % k)
		_wahr(s.perlmutt >= int(_vorher["perlmutt"]) and s.hatschi_gesamt > int(_vorher["hatschi"]), "Perlmutt %d und Hatschis %d sind mitgekommen" % [s.perlmutt, s.hatschi_gesamt])
		_wahr(_vorher["nieswurz"].all(func(n: String) -> bool: return s.nieswurz.has(n)), "der Nieswurz blüht noch")
		_wahr(not s.unten_offen() and not Riese.schluss(Spiel.bal, s), "Schicht 11 liegt voll da, kein Schluss-Hinweis")
		_wahr(welt.ich.ort.is_finite() and welt.ich.ort.y > -60.0, "ich stehe auf Rocko: %s" % welt.ich.ort)
		_wahr(FileAccess.file_exists(Speicher.pfad(97)), "der neue Stand ist gesichert")
		Spiel.sichern()
		var g := Speicher.laden(97)
		_wahr(g != null and g.nieser == 5 and g.schicht_nr == 11 and g.andenken == s.andenken and is_equal_approx(g.geld, s.geld), "und lässt sich wieder laden, Geld %.0f, gelesen %s" % [s.geld, [g.nieser, g.schicht_nr, g.andenken, s.andenken, g.geld] if g else null])
