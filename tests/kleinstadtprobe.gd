extends Node
## Alles aus Schicht 18 einmal im laufenden Spiel: Juckpulver, Hand, Schübe, Schnipsen, Straßen, Stern, Uhr, Schienen, Ereignisse, Laden, Rathaus.
## godot --headless --path . --fixed-fps 30 res://tests/kleinstadtprobe.tscn -- [ab=3] [bis=5]

const ALLES := ["riesenhand", "schnipsen", "postmilben", "strassenspaghetti", "kirchturmuhr", "fusselstern", "fensterputzer", "milbenstaat", "achterbahn"]

var welt: Welt
var _szene: Node
var _teil := 0
var _bis := 99
var _seit := 0.0
var _fehler := 0
var _k := -1
var _m := 0.0
var _o := Vector3.ZERO
var _stand := ""

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(98)
	Ausgangsstand.setzen(18)
	Ausgangsstand.eingerichtet()
	for id: String in ALLES:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.stufen["klinge"] += 6
	Spiel._werte_puffer.clear()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="):
			_teil = int(a.trim_prefix("ab="))
		if a.begins_with("bis="):
			_bis = int(a.trim_prefix("bis="))
	_bauen()

func _bauen() -> void:
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func _wahr(b: bool, was: String) -> void:
	print("%s  %2d %s (%.1f s)" % ["ok    " if b else "FEHLER", _teil, was, _seit])
	_fehler += int(not b)
	_teil = _teil + 1 if _teil < _bis else 99
	_seit = 0.0
	_k = -1
	_m = 0.0

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

func _hs() -> Haeuser:
	return welt.schichtwelt.brocken as Haeuser

func _reste() -> float:
	var s := 0.0
	for b in _hs().liste:
		s += b.rest
	return s

## Das nächste freie Haus, neben das man sich stellen kann
func _haus() -> int:
	var best := -1
	for k in _hs().liste.size():
		var b := _hs().liste[k]
		if b.frei and b.rest > 0.0 and (best < 0 or absf(Vector2(b.x, b.z).length() - 9.0) < absf(Vector2(_hs().liste[best].x, _hs().liste[best].z).length() - 9.0)):
			best = k
	return best

func _hin(k: int) -> void:
	var b := _hs().liste[k]
	var p := Vector2(b.x, b.z)
	p -= p.normalized() * minf(p.length() * 0.7, 6.0)
	welt.ich.ort = _boden(p.x, p.y)

func _anteil(a: float) -> void:
	Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]) * a

func _tippen(neu: bool) -> void:
	welt.ich.steuerung.benutzen = true
	welt.ich.steuerung.benutzen_neu = neu

func _process(dt: float) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	var sw := welt.schichtwelt
	var kl := sw.kleinstadt
	var neu := _seit <= dt + 0.0001
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO
	st.saugen = false; st.schiessen = false; st.benutzen = false; st.benutzen_neu = false; st.springen = false; st.werkzeug = 0; st.blasen = false
	welt.traeume.bis = 100.0
	sw.glueck.wahl.clear()
	match _teil:
		0:
			if neu:
				ich.ort = _boden(-8, 10)
			if _seit > 1.5:
				_wahr(ich.im_nabel() and _hs().liste.size() == 127 and kl != null and ich.ort.y < -40.0, "Schicht 18 steht: %d Häuser, %d Straßen, Boden %.1f" % [_hs().liste.size(), _hs().strassen_zahl(), ich.ort.y])
		1: # streuen: die Hand kommt, ein Haus geht in vier Schüben
			if neu:
				_k = _haus()
				_hin(_k)
				_m = _reste()
			if ich.werkzeug != "juckstreuer":
				st.werkzeug = 2 if fmod(_seit, 0.4) < dt else 0
			var o := _hs().ort(_k)
			o.y = _hs().oben(_hs().liste[_k]) - 0.3
			ich.blicke_zu(o)
			st.saugen = ich.werkzeug == "juckstreuer" and fmod(_seit, 4.0) < 3.0
			if _hs().liste[_k].rest <= 0.0 or _seit > 60.0:
				_wahr(_reste() < _m - 50.0, "Häuser gehen: %.0f Teile gelöst, lose %.0f" % [_m - _reste(), sw.masse.flocken()])
		2: # Schnipsen wirft die Teile in die Nähe eines Trichters
			if neu:
				_k = _haus()
				_hin(_k)
				_m = _hs().liste[_k].rest
			var o := _hs().ort(_k)
			o.y = _hs().oben(_hs().liste[_k]) - 0.3
			ich.blicke_zu(o)
			st.saugen = fmod(_seit, 4.0) < 0.3
			if _hs().liste[_k].rest < _m or _seit > 40.0:
				_wahr(kl.hand.weise == "schnipsen" and _hs().liste[_k].rest < _m, "Schnipsen: %s, Rest %.0f von %.0f" % [Handliste.P.keys()[kl.hand.phase], _hs().liste[_k].rest, _m])
		3: # Straße: Steht kein Haus mehr daran, schlürft der Sauger sie ein
			var nr := _hs().strasse[_haus()] if neu else _k
			if neu:
				_k = nr
				for q in _hs().liste.size():
					if _hs().strasse[q] == nr:
						_hs().liste[q].rest = 0.0
						_hs().liste[q].arbeit = 1.0
			if ich.werkzeug != "sauger":
				st.werkzeug = 1
			var s := kl.strassen.liste[_k]
			if s.z == Stadtstrassen.Z.FREI:
				var e := kl.strassen.ende(s, true)
				var hin := (kl.strassen.ende(s, false) - e).normalized()
				ich.ort = _boden(e.x - hin.x * 2.0, e.z - hin.z * 2.0)
				ich.blicke_zu(e)
				st.saugen = true
			elif s.z == Stadtstrassen.Z.SCHLUERF:
				st.saugen = true
			if s.z == Stadtstrassen.Z.WEG or _seit > 50.0:
				_wahr(s.z == Stadtstrassen.Z.WEG and _seit < 40.0, "Straße %d ist geschlürft, Zustand %d" % [_k, s.z])
		4: # Turmuhr
			if neu:
				_k = kl.leben.schlaege
				kl.leben.selbst_frei = true
			ich.ort = Vector3(0, welt.gelaende.hoehe(0, 4.2), 4.2)
			_tippen(false)
			if kl.leben.schlaege > _k or _seit > 60.0:
				_wahr(kl.leben.schlaege > _k and not kl.leben.selbst_frei, "Uhr gedreht, sie schlägt")
		5: # Fenster
			if neu:
				_m = 0
			var nr := -1
			for q in kl.fenster._haus.size():
				if kl.fenster._haus[q] >= 0 and kl.fenster._bilder[q] and kl.fenster._bilder[q].visible and nr < 0:
					nr = q
			if nr >= 0 and kl.fenster.geputzt.count(1) == 0:
				var p := kl.fenster._bilder[nr].position + Vector3(sin(kl.fenster._bilder[nr].rotation.y), 0, cos(kl.fenster._bilder[nr].rotation.y)) * 1.5
				ich.ort = Vector3(p.x, p.y - 1.0, p.z)
				ich.tempo = Vector3.ZERO
				_tippen(false)
			if kl.fenster.geputzt.count(1) == 1 or _seit > 20.0:
				_wahr(kl.fenster.geputzt.count(1) == 1, "ein Fenster geputzt")
		6: # Schienen legen und fahren
			if neu:
				ich.ort = _boden(9.0, 8.0)
				ich.gier = PI * 0.5
				ich.nick = 0.1
			if ich.werkzeug != "juckstreuer" and _seit < 2.0:
				st.werkzeug = 2 if fmod(_seit, 0.4) < dt else 0
			if kl.bahn._lang < 14.0 and _seit < 25.0:
				st.schiessen = ich.werkzeug == "juckstreuer"
				ich.ort = Vector3(9.0 - _seit * 2.0, -42.0, 8.0)
				ich.tempo = Vector3.ZERO
			elif kl.bahn.gefahren == 0 and _seit < 30.0:
				ich.ort = kl.bahn.punkte[0] - Vector3.UP if kl.bahn.punkte.size() > 0 else ich.ort
				_tippen(true)
			elif not kl.bahn.faehrt() or _seit > 40.0:
				_wahr(kl.bahn.gefahren == 1 and not kl.bahn.faehrt() and not ich.gebunden, "Bahn %.0f m, einmal gefahren (Werkzeug %s, gebunden %s, sitzt %s, wahl %s)" % [kl.bahn._lang, ich.werkzeug, ich.gebunden, ich.sitzt, sw.glueck.wahl])
		7: # Wahl
			if neu:
				kl.leben.wahl_in = 0.0
				kl.leben.gesetz = ""
				kl.leben.wahl_uhr = -1.0 # lief schon von selbst eine, zählt sie nicht
				kl.leben._stimmen.clear()
				kl.leben._meine = -1
			ich.ort = _boden(Stadtleben.WAHL_ORT.x, Stadtleben.WAHL_ORT.y)
			if kl.leben.wahl_uhr > 1.0 and kl.leben._meine < 0:
				_tippen(true)
			if kl.leben.wahl_uhr > 3.0 and kl.leben.wahl_uhr < Stadtleben.WAHL_S - 2.0:
				kl.leben.wahl_uhr = Stadtleben.WAHL_S - 2.0
			if kl.leben.gesetz != "" and kl.leben.wahl_uhr < 0.0 or _seit > 30.0:
				_wahr(kl.leben.gesetz == "arbeit", "gewählt: %s" % kl.leben.gesetz)
		8: # Umleitung
			if neu:
				kl.ereignisse._starten("umleitung")
			var q := Kleinstadtereignisse.BAUSTELLE
			ich.ort = _boden(q.x - 2.8, q.y)
			ich.tempo = Vector3.ZERO
			if kl.ereignisse.umleitung == Kleinstadtereignisse.U.BELOHNT or _seit > 30.0:
				_wahr(kl.ereignisse.umleitung == Kleinstadtereignisse.U.BELOHNT, "bei Rot stehen geblieben")
		9: # Der Umzug
			if neu:
				kl.ereignisse._starten("umzug")
			if kl.ereignisse._umzug >= 0.0 and _seit > 1.0 and _m == 0.0:
				_m = 1.0
			if _m > 0.0 and kl.ereignisse._umzug < 0.0 or _seit > 60.0:
				_wahr(_m > 0.0 and kl.ereignisse.umzug_vorbei and not kl.ereignisse.laeuft(), "der Umzug ist vorbeigezogen")
		10: # Strickmilbe
			if neu:
				kl.ereignisse._starten("strick")
			if kl.ereignisse.strick == Kleinstadtereignisse.S.STRICKT and kl.ereignisse._strickt and _seit > 0.5:
				ich.ort = kl.ereignisse._strickt.position + Vector3(1.0, 0, 1.0)
				_tippen(true)
			if kl.ereignisse.strick == Kleinstadtereignisse.S.OBEN or _seit > 30.0:
				_wahr(kl.ereignisse.strick == Kleinstadtereignisse.S.OBEN and Spiel.stand.groesster.get("strickmilbe", false), "die Strickmilbe ist umgezogen")
		11: # Funde und Szenen haben Bilder, der Südhang zeigt, was unten fehlt
			if _seit > 5.0:
				for a: Array in Fundstuecke.ARTEN[18]:
					Fundstuecke.modell(a[0]).free()
				var su := Array(Spiel.stand.groesster.get("suedhang", []))
				var soll := Array(Kleinstadt.suedhang(_hs().strasse, _hs().reste(), _hs().voll))
				var passt := su.size() == soll.size() and not su.is_empty()
				for q in su.size():
					passt = passt and float(su[q]) >= float(soll[q]) - 0.02
				_wahr(passt and su.max() >= 0.99 and Spiel.stand.groesster["suedhang_plan"].size() == 127, "Südhang: Straßen %s" % [su.map(func(x: float) -> int: return int(x * 100.0))])
		12: # Speichern und laden
			if neu:
				Spiel.stand.lagen[18]["welt"] = sw.packen()
				_stand = JSON.stringify(Spiel.stand.als_daten())
				set_meta("rest", _reste())
				set_meta("lose", sw.masse.flocken())
				set_meta("stadt", JSON.stringify(JSON.parse_string(JSON.stringify(kl.packen())), "", true))
				_szene.queue_free()
				welt = null
				Spiel.stand = Spielstand.aus_daten(JSON.parse_string(_stand))
				Spiel._werte_puffer.clear()
				_bauen()
				_seit = 0.1
				return
			if _seit > 0.4:
				var jetzt := JSON.stringify(JSON.parse_string(JSON.stringify(kl.packen())), "", true)
				if kl.leben.gesetz != "arbeit" or kl.bahn._lang < 10.0 or kl.fenster.geputzt.count(1) != 1 or kl.ereignisse.strick != 3:
					print("   vorher  ", get_meta("stadt"), "\n   nachher ", jetzt)
				_wahr(absf(_reste() - float(get_meta("rest"))) < 1.0 and absf(sw.masse.flocken() - float(get_meta("lose"))) < 60.0 and kl.fenster.geputzt.count(1) == 1 and kl.bahn._lang > 10.0 and kl.leben.gesetz == "arbeit" and kl.ereignisse.strick == Kleinstadtereignisse.S.OBEN and kl.strassen.liste.any(func(s: Stadtstrassen.Strasse) -> bool: return s.z == Stadtstrassen.Z.WEG), "geladen: Häuser %.0f statt %.0f, lose %.0f statt %.0f" % [_reste(), get_meta("rest"), sw.masse.flocken(), get_meta("lose")])
		13: # Das Rathaus fliegt, danach geht es hinunter in Schicht 19
			if kl == null:
				if ich.ort.y < -50.0 or _seit > 100.0:
					_wahr(Spiel.stand.schicht_nr == 19 and ich.ort.y < -50.0, "Rathaus oben, durch das Loch in Schicht %d, %.0f m tief" % [Spiel.stand.schicht_nr, -ich.ort.y])
				return
			if neu:
				_anteil(1.0)
				_o = Vector3.ZERO
				ich.ort = _boden(3.0, 9.0)
			var f := kl.flug
			if f.phase == Rathausflug.P.SEILE:
				for q in 6:
					if f.gebunden[q] == 0:
						ich.ort = f._stelle(q)
						_tippen(true)
						break
			elif f.phase == Rathausflug.P.PULVER:
				ich.ort = _boden(4.0, 8.0)
				if ich.werkzeug != "juckstreuer":
					st.werkzeug = 2 if fmod(_seit, 0.4) < dt else 0
				ich.blicke_zu(Vector3(0, kl.rathaus_y() + 2.0, 0))
				st.saugen = true
			elif f.phase == Rathausflug.P.KLAPS:
				st.springen = fmod(_seit, 1.0) < 0.2
			if int(_m) != f.phase:
				_m = f.phase
				print("         %5.1f s  Phase %s  hoch %.1f  ich %s" % [_seit, Rathausflug.P.keys()[f.phase], f.hoch, ich.ort])
			if Spiel.stand.unten_offen() and ich.ort.y < _o.y:
				_o = ich.ort
				if ich.ort.y > -50.0:
					ich.ort.x *= 0.95
					ich.ort.z *= 0.95
			if _seit > 100.0 or f.phase == Rathausflug.P.WEG and _o.y < -52.0 and ich.ort.y > -12.0:
				_wahr(Spiel.stand.unten_offen() and _o.y < -52.0 and ich.ort.y > -12.0, "Rathaus oben, hinunter bis %.0f, vom Wind wieder nach oben %.0f" % [_o.y, ich.ort.y])
		_:
			print("%d Fehler" % _fehler)
			get_tree().quit(1 if _fehler > 0 else 0)
			set_process(false)
