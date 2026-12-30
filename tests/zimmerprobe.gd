extends Node
## Alles aus Schicht 17 einmal im laufenden Spiel: Haus, Beutel, Schlucken, Kissen, Wecker, Umdrehen, Blume, Telefon, Funde, Laden, Auszug.
## godot --headless --path . --fixed-fps 30 res://tests/zimmerprobe.tscn -- [ab=3] [bis=5]

const ALLES := ["schwarzes_loch_im_beutel", "staubfaenger", "kissenschlacht", "wecker", "milbenumzug", "erinnerungsstuecke", "schlafwandler", "moebelpresse"]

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
	Ausgangsstand.setzen(17)
	Ausgangsstand.eingerichtet()
	for id: String in ALLES:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.daneben = 12345.0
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

func _mb() -> Moebel:
	return welt.schichtwelt.brocken as Moebel

func _tippen(neu: bool) -> void:
	welt.ich.steuerung.benutzen = true
	welt.ich.steuerung.benutzen_neu = neu

func _anteil(a: float) -> void:
	Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]) * a

func _process(dt: float) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	var sw := welt.schichtwelt
	var zi := sw.zimmer
	var neu := _seit <= dt + 0.0001
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO
	st.saugen = false; st.schiessen = false; st.benutzen = false; st.benutzen_neu = false; st.springen = false; st.werkzeug = 0; st.blasen = false
	if _teil < 9:
		zi.ereignisse.wecker_in = 60.0
	welt.traeume.bis = 100.0
	match _teil:
		0:
			if neu:
				ich.ort = _boden(2.6, 6.8)
			if _seit > 1.5:
				_wahr(ich.im_nabel() and _mb().liste.size() >= 100 and zi != null and sw.beutelwerk != null and ich.ort.y < -20.0, "Schicht 17 steht: %d Möbel, Boden %.1f" % [_mb().liste.size(), ich.ort.y])
		1: # Wände und Möbel halten auf, Türen nicht
			if neu:
				ich.ort = _boden(-5.8, 5.0)
				ich.gier = PI * 0.5
			st.laufen = Vector2(0, 1)
			if ich.ort.x < -11.5 or _seit > 5.0:
				_wahr(ich.ort.x < -11.5, "durch die Tür nach draußen, x %.1f" % ich.ort.x)
		2:
			if neu:
				ich.ort = _boden(-8.3, 3.2)
				ich.gier = PI * 0.5
			st.laufen = Vector2(0, 1)
			if _seit > 2.0:
				_wahr(ich.ort.x > -9.9, "die Wand hält auf, x %.2f" % ich.ort.x)
		3: # Beutel: fliegt hinaus, faltet und saugt am selben Ort
			if neu:
				ich.ort = _boden(1.0, 1.0)
				st.werkzeug = 2
				_k = 8 # der Schrank
				_m = _mb().gefaltet_n
				Spiel.stand.stufen["klinge"] += 5 # so viel Kraft wie nach drei Minuten
				Spiel._werte_puffer.clear()
			ich.blicke_zu(_mb().ort(_k))
			st.saugen = _seit > 0.4
			if _seit > 0.4 and _mb().gefaltet_n > int(_m) or _seit > 60.0:
				_wahr(ich.werkzeug == "beutel" and _mb().gefaltet_n > int(_m) and ich.tank.menge > 0.0, "ein Möbel faltet sich ganz, Tank %.0f %%, draußen %.1f s, gerechnet %.1f s, Arbeit %.2f, Ziel %d" % [ich.saugen.fuellung() * 100.0, ich.beutel.draussen_s, _mb().voll * Spiel.bal.flocke(17) * _mb().haerte / Schlafzimmer.beutel_kraft(Spiel.bal, Spiel.wert("loesekraft")), _mb().liste[_k].arbeit, ich.beutel.ziel])
		4:
			st.saugen = false
			if not ich.beutel.aussen or _seit > 3.0:
				_wahr(not ich.beutel.aussen and not sw.beutelwerk.hat(ich.id), "losgelassen kommt er zurück")
		5: # Möbelschlucker
			if neu:
				Spiel.stand.stufen["moebelschlucker"] = 1
				Spiel._werte_puffer.clear()
				_k = 9
				ich.tank.menge = 0.0
				ich.ort = _boden(4.5, 0.5)
				_mb().liste[_k].arbeit = 0.26
				_mb().liste[_k].rest = _mb().voll * (1.0 - Schlafzimmer.geloest(0.26))
			ich.blicke_zu(_mb().ort(_k))
			st.saugen = _seit > 0.3
			if _mb().liste[_k].rest <= 0.0 or _seit > 12.0:
				_wahr(_mb().liste[_k].rest <= 0.0 and _seit < 4.0, "eine Kommode geht am Stück hindurch")
		6: # Kissen
			if neu:
				ich.ort = _boden(Kissenschlacht.ORTE[2].x, Kissenschlacht.ORTE[2].y) + Vector3.UP * 1.5
				_m = -99.0
			_m = maxf(_m, ich.ort.y - welt.gelaende.hoehe(ich.ort.x, ich.ort.z))
			if _seit > 4.5:
				_wahr(_m > 7.5 and _m < 11.0, "das Kissen platzt, %.1f m hoch" % _m)
		7:
			if neu:
				ich.ort = _boden(Kissenschlacht.ORTE[1].x - 1.8, Kissenschlacht.ORTE[1].y)
				ich.tempo = Vector3.ZERO
			if _seit > 0.3 and _seit < 0.35:
				_tippen(true)
			st.schiessen = _seit > 1.0
			if _seit > 1.4:
				_wahr(zi.kissen.getragen == 0 and zi.kissen._wartet > 0.0 or zi.kissen._weg[1] > 0.0 and zi.kissen.getragen == 0, "Kissen aufgehoben und geworfen, noch %d, unterwegs %d, %s" % [zi.kissen.getragen, zi.kissen._wuerfe.size(), zi.aufforderung()])
		8: # Umdrehen
			if neu:
				ich.ort = _boden(0, 3)
				ich.gier = 0.0
			st.blasen = _seit < 1.2 and _seit > 0.2
			_m = maxf(_m, absf(ich.kippen))
			if _seit > 9.0:
				_wahr(rad_to_deg(_m) > 14.0 and is_zero_approx(ich.kippen) and zi.ereignisse.dreht_in > 200.0, "umgedreht, %.1f Grad, danach wieder gerade" % rad_to_deg(_m))
		9: # Wecker
			if neu:
				ich.ort = _boden(Zimmerereignisse.WECKER.x + 1.6, Zimmerereignisse.WECKER.y - 0.6)
			if _seit > 0.3 and _seit < 0.35:
				_tippen(true)
			if _seit > 9.5:
				var n := _mb().liste.filter(func(b: Brocken.Berg) -> bool: return b.frei and b.arbeit < 0.2).size()
				_wahr(n == 0 and zi.ereignisse.art == Zimmerereignisse.E.NICHTS, "Wecker gestellt, danach %d ohne Riss" % n)
		10: # Postkarte, dann Blume
			if neu:
				_anteil(0.12)
			ich.ort = _boden(4.4, -4.9) if _seit < 1.0 else ich.ort
			if Spiel.stand.groesster.get("postkarte", false):
				_tippen(true)
			if Spiel.stand.groesster.get("blume", false) or _seit > 30.0:
				_wahr(Spiel.stand.groesster.get("blume", false), "Postkarte gelandet, Blume gegossen")
		11: # Telefon
			if neu:
				_anteil(0.7)
				ich.ort = _boden(1.4, -5.0)
			if zi.ereignisse.art == Zimmerereignisse.E.TELEFON:
				_tippen(false)
			if Spiel.stand.groesster.get("telefon", false) or _seit > 40.0:
				_wahr(Spiel.stand.groesster.get("telefon", false), "abgehoben und Bruno zugehört")
		12: # Erinnerung
			if zi.erinnerungen.da >= 0:
				if _m == 0.0:
					_m = _seit
					var p: Vector2 = Erinnerungen.LISTE[zi.erinnerungen.da][4]
					ich.ort = Vector3(p.x, welt.standhoehe(p.x, p.y), p.y)
				if _seit > _m + 0.3:
					_tippen(true)
			var l := Erinnerungen.gehoert()
			if not l.is_empty() or _seit > 60.0:
				_wahr(l.size() == 1, "eine Erinnerung gehört: %s" % (Fundstuecke.name_von(Erinnerungen.VORNE + str(l[0])) if l.size() else "keine"))
		13: # Alle sechs Funde und zwölf Erinnerungen haben ein Bild, das Schild kennt die Zahl
			for a: Array in Fundstuecke.ARTEN[17]:
				Fundstuecke.modell(a[0]).free()
			for a: Array in Erinnerungen.LISTE:
				Erinnerungen._modell(a[3]).free()
			_wahr(Schlafzimmer.schild(Spiel.stand.daneben).contains("12"), "Bilder da, Schild: %s" % Schlafzimmer.schild(Spiel.stand.daneben))
		14: # Speichern und laden
			if neu:
				_mb().liste[20].arbeit = 0.6
				_mb().liste[20].rest = _mb().voll * 0.5
				Spiel.stand.lagen[17]["welt"] = sw.packen()
				_stand = JSON.stringify(Spiel.stand.als_daten())
				_m = _mb().liste.filter(func(b: Brocken.Berg) -> bool: return b.frei).size()
				set_meta("frei", _m)
				_szene.queue_free()
				welt = null
				var d: Dictionary = JSON.parse_string(_stand)
				Spiel.stand = Spielstand.aus_daten(d)
				Spiel._werte_puffer.clear()
				_bauen()
				_seit = 0.1
				return
			if _seit > 1.5:
				var n := _mb().liste.filter(func(b: Brocken.Berg) -> bool: return b.frei).size()
				_wahr(n == int(get_meta("frei")) and absf(_mb().liste[20].arbeit - 0.6) < 0.01 and Erinnerungen.gehoert().size() == 1 and Spiel.stand.groesster.get("blume", false), "geladen: %d Möbel wie vorher, Blume und Erinnerung auch" % n)
		15: # Auszug
			if neu:
				_anteil(1.0)
				_m = 0.0
				ich.ort = _boden(-7.0, 3.0)
			var a := zi.auszug
			if a.phase == Auszug.P.SCHALTER:
				ich.ort = Vector3(a.schalter_ort().x + 1.0, welt.gelaende.hoehe(-8.8, 3.0), 3.0)
				_tippen(true)
			if int(_m) != a.phase:
				_m = a.phase
				print("         %5.1f s  Phase %s  Boden %.1f  ich %.1f" % [_seit, Auszug.P.keys()[a.phase], welt.gelaende.hoehe(0, 0), ich.ort.y])
			if a.phase == Auszug.P.WEG and _o == Vector3.ZERO:
				_o = ich.ort
				_seit = 100.0
			if _seit > 107.0 or _o == Vector3.ZERO and _seit > 70.0:
				_wahr(Spiel.stand.unten_offen() and _o.y < -50.0 and Spiel.stand.groesster.get("blume_gerettet", false) and ich.ort.y > -12.0, "Haus gefaltet, auf dem Rasen bis %.0f, dann wieder oben bei %.0f" % [_o.y, ich.ort.y])
		_:
			print("fertig, %d Fehler" % _fehler)
			get_tree().quit(1 if _fehler else 0)
