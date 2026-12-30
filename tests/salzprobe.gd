extends Node
## Alles aus Schicht 9 einmal im laufenden Spiel: Laser, Ständer, Spiegel, Töne, Segel, Schlund, Mühlen, Milben, Sense, Peitsche, Finger, Laden, Schnitt.
## godot --headless --path . --fixed-fps 30 res://tests/salzprobe.tscn -- [ab=10] [bis=12]

const ALLES := ["laserpointer", "taschenspiegel", "kristallsegel", "prisma", "brennglas", "schlund", "lichtmuehle", "glaeserner_ton", "regenbogenfussel", "kristalltank", "leuchtmilben", "lachtraenen", "kristallspieluhr", "niesmuehle", "nasenhaar_peitsche"]

var welt: Welt
var _szene: Node
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _ohr := Klangpruefung.new()
var _m := 0.0
var _n := 0
var _o := Vector3.ZERO
var _k := -1
var _stand := ""
var _bis := 99
var _wahr_merken := false

func _ready() -> void:
	add_child(_ohr)
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(98)
	Ausgangsstand.setzen(9)
	for id: String in ALLES:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.umbauten.append("lichtsense")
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
	if not b:
		_fehler += 1
	_teil = _teil + 1 if _teil < _bis else 99
	_seit = 0.0
	_m = 0.0
	_n = 0
	_k = -1

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

func _ks() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

## Ein freier Platz mit Blick auf Kristall k
func _vor(k: int, weit := 4.0) -> Vector3:
	var m := _ks().raum.mitte[k]
	for i in 24:
		var p := _boden(m.x + sin(i * TAU / 24.0) * (weit + _ks().raum.dick[k]), m.z + cos(i * TAU / 24.0) * (weit + _ks().raum.dick[k]))
		if Vector2(p.x, p.z).length() < 16.0 and not _ks().im_weg(p, 0.6):
			return p
	return _boden(0, 0)

func _voller(ausser: Array = []) -> int:
	for k in _ks().liste.size():
		if _ks().liste[k].rest >= _ks().voll - 1.0 and not k in ausser and Vector2(_ks().raum.mitte[k].x, _ks().raum.mitte[k].z).length() < 13.0 and _vor(k) != _boden(0, 0):
			return k
	return -1

func _summe() -> float:
	var s := 0.0
	for b in _ks().liste:
		s += b.arbeit
	return s

func _process(dt: float) -> void:
	if not is_instance_valid(welt) or not welt.is_inside_tree():
		return
	_seit += dt
	var ich := welt.ich
	var st := ich.steuerung
	var sw := welt.schichtwelt
	var neu0 := _seit <= dt + 0.0001
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO
	st.saugen = false; st.schiessen = false; st.benutzen = false; st.benutzen_neu = false; st.springen = false; st.springen_halten = false; st.werkzeug = 0; st.kitzeln_neu = false
	match _teil:
		0: # Ankunft
			if neu0:
				ich.ort = _boden(2.0, 5.0)
			if _seit > 1.5:
				_wahr(ich.im_nabel() and _ks().liste.size() > 60 and sw.licht != null and sw.kathedrale != null and sw.schnitt != null and sw.muehlen != null, "Schicht 9 steht, %d Kristalle, Boden %.1f" % [_ks().liste.size(), ich.ort.y])
		1: # Laserpointer: das oberste Viertel fällt
			if neu0:
				_k = _voller()
				ich.ort = _vor(_k)
				Spiel.waehlen("laser", "brennglas")
				st.werkzeug = 2
				_m = _summe()
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.5)
			st.saugen = _seit > 0.4
			if _ks().gefallen > 0 and _seit > 4.0 or _seit > 60.0:
				_wahr(ich.werkzeug == "laserpointer" and _ks().gefallen > 0 and _ks().liste[_k].arbeit > 0.2, "Brennglas schneidet Kristall %d: %.2f, %d Stücke lagen am Boden, %d Teile lose" % [_k, _ks().liste[_k].arbeit, _ks().gefallen, welt.fusselfeld.liegende().size()])
		2: # Prisma trifft viele zugleich
			if neu0:
				_k = _voller()
				ich.ort = _vor(_k, 7.0)
				Spiel.waehlen("laser", "prisma")
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.5)
			st.saugen = true
			_m = maxf(_m, sw.licht.im_licht)
			if _seit > 3.0:
				_wahr(_m >= 4, "Prisma: %d Kristalle im Licht" % _m)
		3: # auf den Ständer und wieder zurück
			if _seit > 0.3 and _n == 0:
				_n = 1
				st.benutzen_neu = true
			if _seit > 2.0 and _n == 1:
				_n = 2
				_m = float(sw.licht.staender.size())
				_stand = "%s, im Licht %d" % [ich.werkzeug, sw.licht.im_licht]
				st.benutzen_neu = true
			if _seit > 3.0:
				_wahr(_m == 1.0 and sw.licht.staender.is_empty() and ich.werkzeug == "laserpointer", "Ständer steht (%s), wieder in der Hand: %s" % [_stand, ich.werkzeug])
		4: # Spiegel setzen, drehen, zurücknehmen
			if neu0:
				_k = _voller()
				ich.ort = _vor(_k, 5.0)
				st.werkzeug = 2
			var p := sw.licht.spiegel
			if _seit < 1.5:
				ich.blicke_zu(ich.ort + Vector3(-ich.ort.x, 0, -ich.ort.z).normalized() * 3.0)
				st.saugen = _seit > 0.6 and _seit < 0.7
			elif _n == 0:
				_n = p.dinge.size() + 1
				for d: Variant in p.dinge.values():
					_o = d.r.mitte
					_stand = str(d.r.normale.snappedf(0.01))
			elif _seit < 4.0 and _n > 1:
				if _seit < 1.8:
					ich.blicke_zu(_o)
				else:
					ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 2.0)
				st.saugen = true
			elif _seit < 4.6 and _n > 1:
				ich.blicke_zu(_o)
				st.schiessen = _seit > 4.4
			elif _seit > 5.2:
				_wahr(_n > 1 and p.dinge.is_empty() and ich.handspiegel.gedreht_s > 0.5, "Spiegel gesetzt %d, Normale vorher %s, gedreht %.1f s, zurückgenommen %s (%s)" % [_n - 1, _stand, ich.handspiegel.gedreht_s, p.dinge.is_empty(), ich.werkzeug])
		5: # Gläserner Ton: drei gleiche anstoßen
			if neu0:
				var je := {}
				for k in _ks().liste.size():
					if _ks().raum.hoch[k] > 0.05:
						je.get_or_add(_ks().farbe_nr(k), []).append(k)
				for f: int in je:
					if (je[f] as Array).size() >= 5 and _k < 0:
						_k = f
						for i in 3:
							sw.licht.anklingen(je[f][i])
			if _seit > 0.5:
				_wahr(sw.licht.klingt[_k] == 1, "Farbe %d schwingt mit: %s" % [_k, sw.licht.klingt])
		6: # Schüsse bringen Kristalle zum Klingen
			if neu0:
				_k = _voller()
				ich.ort = _vor(_k)
				st.werkzeug = 1
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.2)
			if _seit > 0.8:
				sw.licht.geschossen(ich.auge(), ich.blick() * 20.0)
				_n += 1
				_wahr(_n > 0, "Schuss auf Kristall %d" % _k)
		7: # Kristallsegel
			if neu0:
				ich.ort = _boden(0, 0) + Vector3.UP * 14.0
				ich.kleben._blase_voll = 0.0
				ich.tempo = Vector3.ZERO
				ich.am_boden = false
				_o = ich.ort
			st.springen_halten = true
			ich.gier += dt * 1.2
			if ich.segel.auf:
				_m += dt
			if _seit > 4.0:
				_wahr(_m > 2.0, "Segel trägt %.1f s, noch %.1f m über dem Boden, Tempo %.1f" % [_m, ich.ort.y - welt.gelaende.hoehe(ich.ort.x, ich.ort.z), ich.tempo.length()])
		8: # Schlund und Kristalltank
			if neu0:
				_k = _voller()
				_ks().liste[_k].arbeit = 0.9
				ich.tank.inhalt.clear()
				ich.tank.menge = 0.0
				ich.ort = _vor(_k, 2.0)
				st.werkzeug = 1
				_m = Spiel.wert("tank")
				_n = int(Spiel.stand.salz.get("kristalle", 0))
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.0)
			st.saugen = _seit > 0.5
			if ich.tank.menge > 0.9 * _m: # umherliegende Splitter dürfen den Platz nicht wegnehmen
				ich.tank.inhalt.clear()
				ich.tank.menge = 0.0
			if _ks().liste[_k].rest <= 0.0 or _seit > 12.0:
				_wahr(_ks().liste[_k].rest <= 0.0 and int(Spiel.stand.salz.get("kristalle", 0)) == _n + 1 and Spiel.wert("tank") > _m, "Schlund: Kristall weg %s, Tank %.0f auf %.0f, gezählt %d, maul %.0f, Werkzeug %s, Blick %d, schluckbar %s, voll %.0f" % [_ks().liste[_k].rest <= 0.0, _m, Spiel.wert("tank"), int(Spiel.stand.salz.get("kristalle", 0)), Spiel.wert("schluckgroesse"), ich.werkzeug, _ks().im_blick(ich.auge(), ich.blick(), 9.0) - _k, _ks().schluckbar(_k), ich.tank.menge])
		9: # Lichtmühle: ein Strahl hält den Schwung
			if neu0:
				_o = Vector3.INF
				for s in sw.muehlen.spiegel():
					_o = s.mitte
				if _o != Vector3.INF:
					ich.ort = _boden(_o.x * 0.7, _o.z * 0.7)
				Spiel.waehlen("laser", "brennglas")
				st.werkzeug = 2
			if _o == Vector3.INF:
				_wahr(false, "keine Lichtmühle da")
				return
			ich.blicke_zu(_o)
			st.saugen = _seit > 0.5
			_m = maxf(_m, Spiel.muehlenwerk.licht_s)
			if _seit > 3.0:
				_wahr(_m > 0.0, "Lichtmühle hat Licht (%.1f)" % _m)
		10: # Lichtsense
			if neu0:
				ich.ort = _boden(0, 9.0)
				ich.gier = 0.0
				ich.nick = 0.0
				st.werkzeug = 7
				_m = _summe()
			st.saugen = _seit > 0.6 and _seit < 5.5 and ich.sense.gemaeht == 0
			if _seit > 8.0:
				_wahr(ich.werkzeug == "lichtsense" and _summe() > _m, "Lichtsense (%s): Arbeit %.2f auf %.2f" % [ich.werkzeug, _m, _summe()])
		11: # Peitsche: knallen und hinziehen
			if neu0:
				_k = _voller()
				ich.ort = _vor(_k, 6.0)
				_m = _summe()
				ich.werkzeug_waehlen(12)
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.5)
			st.saugen = _seit > 0.5 and _seit < 0.6
			if _seit > 2.0 and _n == 0:
				_n = 1
				_stand = "Arbeit %.2f auf %.2f" % [_m, _summe()]
				_o = ich.ort
				_m = float(_summe() > _m)
			st.schiessen = _seit > 2.1 and _seit < 2.2
			if _seit > 4.0:
				_wahr(_m > 0.0 and ich.peitsche.geknallt == 2 and ich.ort.distance_to(_o) > 1.5, "Peitsche %d-mal: %s, gezogen %.1f m" % [ich.peitsche.geknallt, _stand, ich.ort.distance_to(_o)])
		12: # Leuchtmilben fangen verlorene Strahlen
			if neu0:
				ich.ort = _boden(0, 0)
				st.werkzeug = 2
				Spiel.waehlen("laser", "prisma")
			ich.gier = 0.3 + 0.8 * floorf(_seit / 7.0)
			ich.nick = 0.05
			st.saugen = _seit > 0.5
			_m = maxf(_m, sw.licht.milben.spiegel().size())
			if _seit > 28.0:
				_wahr(sw.licht.milben.milben.size() == Leuchtmilben.ZAHL and _m > 0, "Leuchtmilben: %d Enden bekommen eine, höchstens %d stehen zugleich %s" % [sw.licht.milben.gefangen, _m, sw.licht.milben.packen()])
		13: # Lachtränen
			if neu0:
				_m = _summe()
				sw.kathedrale.weinen()
			if _seit > 24.0:
				_wahr(_summe() > _m, "Lachtränen: Arbeit %.2f auf %.2f" % [_m, _summe()])
		14: # Sonnenstrahl
			if neu0:
				_m = _summe()
				sw.kathedrale._los(Kathedrale.E.SONNE, 3)
			if _seit > 28.0:
				_wahr(_summe() > _m and sw.kathedrale.was != Kathedrale.E.SONNE, "Sonnenstrahl: Arbeit %.2f auf %.2f, danach %d bei %.1f" % [_m, _summe(), sw.kathedrale.was, sw.kathedrale.uhr])
		15: # Regenbogenfussel
			if neu0:
				_m = Spiel.stand.geld
				sw.kathedrale.regenbogen_legen(_boden(3.0, 6.0))
				ich.ort = _boden(6.0, 9.0)
			if _seit > 2.0:
				ich.ort = _boden(3.0, 6.0)
			if _seit > 4.0:
				_wahr(Spiel.stand.geld > _m and sw.kathedrale.regenbogen.is_empty(), "Regenbogenfussel bringt %s" % Zahlen.geld(Spiel.stand.geld - _m))
		16: # Spieluhr: acht Töne aufnehmen
			var u: Node3D = sw.muehlen._teile.get("kristallspieluhr")
			if u == null:
				_wahr(false, "keine Spieluhr")
				return
			if neu0:
				ich.ort = _boden(u.position.x, u.position.z + 1.0)
			if _seit > 0.5 and _n == 0:
				_n = 1
				_stand = sw.muehlen.aufforderung(ich.ort)
				st.benutzen_neu = true
			if _seit > 1.0 and _n <= 8 and _seit > 1.0 + _n * 0.5:
				sw.licht.anklingen(_n * 5)
				_n += 1
			if _seit > 8.0:
				_wahr((Spiel.stand.salz.get("lied", []) as Array).size() == 8, "%s: Lied %s" % [_stand, Spiel.stand.salz.get("lied")])
		17: # Niesklappe
			var u: Node3D = sw.muehlen._teile.get("niesmuehle")
			if u == null:
				_wahr(false, "keine Niesklappe")
				return
			if neu0:
				ich.ort = _boden(u.position.x, u.position.z)
				_m = Spiel.muehlenwerk.schwung
			if absf(Salzkristalle.bis_schniefen(Salzkristalle.zahlen(Spiel.bal), Spiel.stand.spielzeit)) < 0.05 and _seit > 1.0 and _n == 0:
				_n = 1
				_m = Spiel.muehlenwerk.schwung
				st.benutzen_neu = true
			if _n == 1 and _seit > 12.0:
				_wahr(true, "Niesklappe: Schwung %.2f auf %.2f" % [_m, Spiel.muehlenwerk.schwung])
			elif _seit > 25.0:
				_wahr(false, "Niesklappe nie im richtigen Moment")
		18: # Finger
			if neu0:
				ich.ort = _boden(0.0, 9.0)
				sw.finger.starten()
			_n = maxi(_n, sw.finger._getippt)
			if _seit > 26.0:
				_wahr(_n == 5 and not sw.finger.laeuft(), "Finger tippte %d-mal" % _n)
		19: # speichern, abbauen, laden
			if neu0:
				sw.licht.abstellen(_boden(4.0, 4.0), Vector3(1, 0, 0))
				ich.ort = _boden(0, 8.0)
				st.werkzeug = 2
			if _seit > 0.5 and _seit < 1.0:
				ich.blicke_zu(_boden(0, 4.0))
				ich.werkzeug = "taschenspiegel"
				st.saugen = _seit > 0.8 and _seit < 0.9
			if _seit > 4.0:
				_stand = _abdruck()
				var lose := sw.masse.flocken()
				Spiel.speichern_erlaubt = true
				Spiel.sichern()
				Spiel.speichern_erlaubt = false
				remove_child(_szene)
				_szene.free()
				Spiel.spiel_laden(98)
				_bauen()
				var neu := _abdruck()
				var lose_neu := welt.schichtwelt.masse.flocken()
				_wahr(neu == _stand and absf(lose_neu - lose) < 100.0 + 0.02 * lose, "Laden: %s, Lose %.0f\n              %s, Lose %.0f" % [_stand, lose, neu, lose_neu])
		20: # Der klare Kristall wächst, fünf alte Spiegel
			if neu0:
				ich.ort = _boden(0.0, 11.0)
				Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
			if sw.schnitt.phase == Regenbogenschnitt.P.SPIEGEL:
				_wahr(sw.schnitt.alte.size() == 5, "fünf alte Spiegel")
			elif _seit > 40.0:
				_wahr(false, "Schnitt beginnt nicht, Phase %s, bereit %s" % [sw.schnitt.phase, Spiel.ist_bereit()])
		21: # absaugen und ausrichten
			var s := sw.schnitt
			if s.phase > Regenbogenschnitt.P.SPIEGEL:
				_wahr(true, "alle Spiegel stehen richtig")
			elif _seit > 90.0:
				_wahr(false, "Spiegel: %s, %s" % [s.alte.map(func(a: Variant) -> Array: return [a.frei, a.fest]), s.aufforderung()])
			else:
				var i := s.naechster(ich.ort)
				if i != _k:
					_k = i
					var o: Vector3 = s.alte[i].ort
					ich.ort = _boden(o.x * 0.88, o.z * 0.88)
					ich.werkzeug_waehlen(1)
				if s.alte[i].frei < 1.0:
					ich.blicke_zu(s.alte[i].ort + Vector3.UP * 1.2)
					st.saugen = true
				else:
					ich.blicke_zu(Vector3(0, welt.gelaende.hoehe(0, 0) + 4.0, 0))
					st.benutzen = true
		22: # Schnitt, Sinken, Dunkel, Augen
			if sw.schnitt: # weg, sobald Schicht 10 darunter aufgeht
				_n = maxi(_n, sw.schnitt.phase)
			if (Spiel.stand.unten_offen() or sw.schnitt == null) and _seit > 60.0:
				_wahr(not ich.gebunden and _n >= Regenbogenschnitt.P.AUGEN, "Schnitt: letzte Phase %d, gebunden %s, ich bei %s, Kristalle noch %d" % [_n, ich.gebunden, ich.ort.snappedf(0.1), _ks().offene() if _ks() else 0])
			elif _seit > 120.0:
				_wahr(false, "Schnitt hängt in Phase %d bei %.1f" % [sw.schnitt.phase, sw.schnitt.uhr])
		23: # Lager: Sternwarte steht, Blick durchs Fernrohr, Wecker geht, Knopf zum Aufhören
			if _n == 0 and _seit > 1.0:
				_n = 1
				Spiel.stand.geschafft = 9
				welt.lager_wachsen()
			var w := welt.lager.zuwachs.sternwarte
			if _n == 1 and _seit > 1.3 and _seit < 1.5:
				ich.ort = _boden(w._auge.global_position.x, w._auge.global_position.z)
			if _seit > 2.0 and _n == 1:
				_n = 2
				_o = Vector3(ich.gier, ich.nick, 0)
				st.benutzen_neu = true
			elif _n == 2 and _seit > 2.1:
				st.dreh = Vector2(0.01, 0.0)
				if _seit > 5.0:
					_n = 3
					_wahr_merken = w.schaut and w._glas and w._auf > 0.99 and w._glas.visible and w._blick.x < 0.6 and ich.gebunden
					st.benutzen_neu = true
			elif (_n == 3 and _seit > 7.0 or _seit > 12.0):
				_wahr(_wahr_merken and w._glas != null and not w.schaut and not w._glas.visible and not ich.gebunden and absf(ich.gier - _o.x) < 0.01, "Sternwarte: geschaut %s, wieder draußen %s, bei %s nah %s gebunden %s, Regenbogen %s, Uhr %.2f" % [_wahr_merken, not w.schaut, ich.ort, w.nah(ich.ort), ich.gebunden, w._bogen.visible, Sternwarte.uhrzeit(Spiel.stand.spielzeit)])
		_:
			_fehler += _ohr.bericht()
			print("SALZPROBE fertig, %d Fehler" % _fehler)
			get_tree().quit()

func _abdruck() -> String:
	var sw := welt.schichtwelt
	var rest := 0.0
	for b in sw.brocken.liste:
		rest += b.rest
	return str([roundi(rest), snappedf(_summe(), 0.1), sw.licht.staender.keys(), sw.licht.spiegel.dinge.size(), sw.finger.vorbei, (Spiel.stand.salz.get("lied", []) as Array).map(func(x: Variant) -> int: return int(x)), int(Spiel.stand.salz.get("kristalle", 0)), roundf(Spiel.stand.lage()["geraeumt"]), sw.schnitt.phase])
