extends Node
## Schicht 10: geht die drei Akte durch und prüft Junge, Krusten, Tauziehen, Sturm und Speichern.
## godot --headless --path . --fixed-fps 30 res://tests/urnest.tscn -- [ab=0]

var welt: Welt
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _ohr := Klangpruefung.new()
var _merk: Variant
var _gesamt := 0.0
var _szene: Node

func _ready() -> void:
	add_child(_ohr)
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(10)
	Spiel._werte_puffer.clear()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="): _teil = int(a.substr(3))
	_bauen()

func _bauen() -> void:
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s)" % ["ok    " if b else "FEHLER", was, _seit])
	if not b: _fehler += 1

func _weiter(n := -1) -> void:
	_teil = n if n >= 0 else _teil + 1
	_seit = 0.0
	_merk = null

func _anteil(p: float) -> void:
	var l := Spiel.stand.lage()
	l["geraeumt"] = float(l["noetig"]) * p / 0.55

func _process(dt: float) -> void:
	_seit += dt
	_gesamt += dt
	var ich := welt.ich
	var st := ich.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO; st.springen = false; st.benutzen = false; st.benutzen_neu = false; st.werkzeug = 0
	var sw := welt.schichtwelt
	var n := sw.nest
	if _gesamt > 400.0:
		_wahr(false, "zu lange in Teil %d" % _teil)
		get_tree().quit(1)
		return
	match _teil:
		0: # Ankunft
			if _seit < 0.1:
				ich.ort = Vector3(2.0, -136.0, 12.5)
			elif _seit > 3.0:
				var f := sw.brocken as Fell
				_wahr(f.liste.size() == 127, "127 Büschel")
				_wahr(n.figur.gross > 11.5, "er ist 12 m groß (%.1f)" % n.figur.gross)
				var oben := -INF
				var frei := 0
				for k in Urnest.AM_LEIB:
					oben = maxf(oben, f.ort(k).y + 140.0)
					frei += 1 if f.liste[k].frei else 0
				_wahr(oben > 5.0 and oben < 14.0 and frei == Urnest.FELL, "Fell sitzt an ihm: höchstes %.1f m, %d frei" % [oben, frei])
				_wahr(ich.ort.y > -141.0 and ich.ort.y < -130.0, "ich stehe unten auf %.1f" % ich.ort.y)
				_weiter()
		1: # Junge kommen, sammeln, kleben an
			if _seit > 3.0 and n.junge.liste.size() >= 3 and _merk == null:
				_merk = n.junge.liste.size()
				_wahr(true, "%d Junge springen los" % _merk)
			if n.junge.angekommen >= 2:
				_wahr(n.junge.angekommen > 0, "Junge bringen ihr Bündel heim")
				_weiter()
			elif _seit > 60.0:
				_wahr(false, "Junge kommen an: %s" % [n.junge.liste.map(func(i: Fusseljunge.Kind) -> Array: return [i.zustand, i.ort.snappedf(0.1), i.menge])])
				_weiter()
		2: # eines einsaugen
			ich.werkzeug_waehlen(1)
			var i: Fusseljunge.Kind = n.junge.liste[0] if not n.junge.liste.is_empty() else null
			if i and i.zustand != Fusseljunge.Z.KLEBT:
				ich.ort = i.ort + ((ich.ort - i.ort) * Vector3(1, 0, 1)).normalized() * 1.8 + Vector3.UP * 0.1
				ich.blicke_zu(i.ort + Vector3.UP * 0.3)
				st.saugen = true
			if n.junge.alle_mit() >= 1:
				st.saugen = false
				_wahr(true, "Plopp, eines reist mit")
				_weiter()
			elif _seit > 40.0:
				_wahr(false, "Junges eingesaugt")
				_weiter()
		3: # Wirbelsturm
			if _merk == null:
				Spiel.stand.stufen["wirbelsturm_im_glas"] = 1
				Spiel._werte_puffer.clear()
				Spiel.werte_geaendert.emit()
				ich.ort = Vector3(3.0, -137.0, 13.0)
				ich.werkzeug_waehlen(2)
				_wahr(ich.werkzeug == "wirbelglas", "Taste 2 gibt das Wirbelglas (%s)" % ich.werkzeug)
				_merk = [Spiel.stand.lage()["geraeumt"], _arbeit()]
				print("        ein Büschel braucht %.0f s Arbeit" % (sw.brocken.voll * Spiel.bal.flocke(10) * sw.brocken.haerte / ich.glas.kraft()))
			var t := sw.trichter.liste[0]
			ich.blicke_zu(Vector3(-6.0, -138.0, 11.0) if _seit < 11.0 else Vector3(t.x, t.y, t.z))
			st.saugen = _seit < 4.0 or _seit > 5.5 and _seit < 17.0
			if sw.stuerme.liste.size() > 0 and int(_seit * 30) % 30 == 0:
				var q := sw.stuerme.liste[-1]
				print("        ", q.ort.snappedf(0.1), " trägt ", q.teile.size(), " Arbeit ", snappedf(q.arbeit / q.arbeit_ganz, 0.01))
			if _seit > 4.8 and _seit < 4.85:
				_wahr(sw.stuerme.liste.size() == 1, "ein Sturm tobt")
			if _seit > 17.0:
				st.saugen = false
				_wahr(_arbeit() > _merk[1], "er löst Festes: %.3f Büschel" % (_arbeit() - _merk[1]))
				_wahr(sw.stuerme.geschuettet > 0.0, "er verbeugt sich, %.0f Teile direkt im Trichter" % (sw.stuerme.geschuettet / Spiel.bal.flocke(10)))
				_weiter()
		4: # hineinlaufen: dreimal herum und wieder abgesetzt
			var s := sw.stuerme.eigener(1)
			if _merk == null:
				if s:
					ich.ort = s.ort
				st.saugen = _seit < 1.5
				if sw.stuerme.reitet():
					_merk = _seit
					_wahr(true, "der Sturm nimmt mich mit")
				elif _seit > 14.0:
					_wahr(false, "der Sturm nimmt mich mit")
					_weiter()
			elif not sw.stuerme.reitet():
				_wahr(not ich.sitzt, "und setzt mich nach %.1f s wieder ab" % (_seit - float(_merk)))
				_weiter()
		5: # Akt 2
			if _merk == null:
				_merk = true
				_anteil(0.13)
			if n.akt == Urnest.EINGEROLLT and _krusten() > 0:
				_wahr(_krusten() == 7, "er rollt sich ein, %d Krusten" % _krusten())
				_weiter()
			elif _seit > 30.0:
				_wahr(false, "Akt 2 beginnt")
				_weiter()
		6: # jede Kruste mit ihrem Werkzeug
			var f := sw.brocken as Fell
			if _merk == null:
				_merk = 0
			var k: int = Urnest.FELL + int(_merk)
			if int(_merk) >= 7:
				_weiter()
			elif _seit > 0.4:
				var o := f.ort(k)
				var weg := ((o - n.figur.ort) * Vector3(1, 0, 1)).normalized()
				ich.ort = o + weg * 3.4 - Vector3.UP * 1.6
				ich.tempo = Vector3.ZERO
				ich.blicke_zu(o)
				if _seit < 0.45:
					ich.werkzeug = "sauger"
					ich.werkzeug_waehlen(2)
					var soll := Urnest.griff(int(_merk))
					_wahr(ich.werkzeug == soll and soll != "", "Kruste %s: %s" % [Urnest.KRUSTEN[int(_merk)][1], ich.werkzeug])
					f.liste[k].arbeit = 0.2
				st.saugen = true
				if _seit > 1.6:
					st.saugen = false
					if ich.werkzeug != "gasballon":
						_wahr(f.liste[k].arbeit > 0.2 or f.liste[k].rest < f.voll, "… wirkt (%.4f)" % f.liste[k].arbeit)
					_merk += 1
					_seit = 0.0
		7: # Rollen
			if _merk == null:
				_merk = true
				n._los(Urfusselnest.E.WACKELN, 0)
				ich.ort = Vector3(0.0, -137.0, 12.0)
			if n.tut == Urfusselnest.E.ROLLEN and ich.ort.distance_to(n.figur.ort) > n.figur.radius() + 0.4 and not ich.sitzt:
				ich.ort = n.figur.ort + Vector3(sin(n.figur.gier), 0.1, cos(n.figur.gier)) * (n.figur.radius() + 0.3)
				ich.ort.y = welt.gelaende.hoehe(ich.ort.x, ich.ort.z)
			if n.tut == Urfusselnest.E.ROLLEN and ich.sitzt and typeof(_merk) == TYPE_BOOL:
				_merk = "klebt"
				_wahr(true, "ich klebe an ihm")
			if _seit > 5.0 and n.tut == Urfusselnest.E.NICHTS:
				_wahr(typeof(_merk) == TYPE_STRING and not ich.sitzt, "er rollt eine Runde und lässt mich los")
				_weiter()
			elif _seit > 25.0:
				_wahr(false, "Rollen endet")
				_weiter()
		8: # Speichern und Laden mittendrin
			_anteil(0.25)
			var vorher := [n.akt, n.junge.alle_mit(), _rest(), n.tau.geschafft]
			n = _neu_laden()
			_wahr([n.akt, n.junge.alle_mit(), _rest(), n.tau.geschafft] == vorher, "Laden: %s, vorher %s" % [[n.akt, n.junge.alle_mit(), _rest(), n.tau.geschafft], vorher])
			_weiter()
		9: # Akt 3 und dreimal Tauziehen
			if _merk == null:
				_merk = 0
				_anteil(0.36)
				ich.ort = Vector3(0, -137, 12)
			if n.tau.an:
				ich.ort = n.tau.seil_ort(0)
				st.benutzen = true
				st.benutzen_neu = fmod(n.tau._uhr, n.tau._takt()) < 0.034 or _seit < 0.3
			if n.tau.geschafft > int(_merk):
				_merk = n.tau.geschafft
				_wahr(true, "Runde %d geschafft" % _merk)
				_anteil(0.43 if _merk == 1 else 0.50)
				if _merk == 3:
					_weiter()
			elif _seit > 170.0:
				_wahr(false, "Tauziehen fertig, geschafft %d, Akt %d" % [n.tau.geschafft, n.akt])
				_weiter()
		10: # alles auf einmal: er wird klein
			if _merk == null:
				_merk = true
				_anteil(0.55)
			if n.akt == Urnest.KLEIN and n.figur.pelz < 0.05:
				_wahr(n.figur.gross < 1.4 and n.figur.pelz < 0.1, "er ist klein und nackt (%.2f m)" % n.figur.gross)
				var liegt := 0
				for k in Urnest.AM_LEIB:
					if sw.brocken.liste[k].rest > 0.0 and sw.brocken.liste[k].y < -134.0: liegt += 1
				_wahr(liegt > 40, "%d Büschel liegen jetzt im Nest" % liegt)
				_weiter()
			elif _seit > 40.0:
				_wahr(false, "Akt 4")
				_weiter()
		11: # und so geladen bleibt er nackt, sein Fell liegt noch im Nest
			var rest := _rest()
			n = _neu_laden()
			_wahr(n.akt == Urnest.KLEIN and n.figur.pelz == 0.0 and _rest() == rest, "geladen ist er immer noch nackt")
			var unten := 0
			for k in Urnest.AM_LEIB:
				var b := welt.schichtwelt.brocken.liste[k]
				if b.rest > 0.0 and b.y < -134.0 and Vector2(b.x, b.z).length() > 6.0: unten += 1
			_wahr(unten > 40, "%d Büschel liegen nach dem Laden im Nest" % unten)
			_weiter()
		12:
			print("FERTIG, %d Fehler" % _fehler)
			_fehler += _ohr.bericht()
			get_tree().quit(1 if _fehler else 0)

func _neu_laden() -> Urfusselnest:
	Spiel.speichern_erlaubt = true
	Spiel.sichern()
	Spiel.speichern_erlaubt = false
	remove_child(_szene)
	_szene.free()
	Spiel.spiel_laden(97)
	_bauen()
	return welt.schichtwelt.nest

func _rest() -> float:
	var r := 0.0
	for b in welt.schichtwelt.brocken.liste: r += b.rest
	return roundf(r)

func _arbeit() -> float:
	var a := 0.0
	for b in welt.schichtwelt.brocken.liste: a += b.arbeit + (1.0 - b.rest / welt.schichtwelt.brocken.voll)
	return a

func _krusten() -> int:
	var c := 0
	for k in range(Urnest.FELL, Urnest.AM_LEIB):
		c += 1 if welt.schichtwelt.brocken.liste[k].frei else 0
	return c
