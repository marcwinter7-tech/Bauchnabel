extends Node
## Schicht 10: Glocken, Ringschlitten, Überdruck, Volle Ladung, Milbenarmee, Lachanfall, Urfund und Schatztornado.
## godot --headless --path . --fixed-fps 30 res://tests/urkoennen.tscn -- [ab=0]

var welt: Welt
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _ohr := Klangpruefung.new()
var _merk: Variant
var _gesamt := 0.0
var _kam := 0.0
var _leer := false

func _ready() -> void:
	add_child(_ohr)
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(10)
	for id in ["wirbelsturm_im_glas", "sturmritt", "hochzeitsglocken", "ringschlitten", "ueberdruck", "milbenarmee", "volle_ladung", "lachanfall"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.stufen["saugerklasse"] = 70 # wie gegen Ende der Schicht
	Spiel.stand.milben = 0.0
	Spiel._werte_puffer.clear()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ab="): _teil = int(a.substr(3))
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	Spiel.gutgeschrieben.connect(func(_b: float, m: float, _s: float) -> void: _kam += m if _merk is Array and m > float(_merk[1]) * 0.02 else 0.0) # ohne das Tröpfeln der Helfer

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s)" % ["ok    " if b else "FEHLER", was, _seit])
	if not b: _fehler += 1

func _weiter() -> void:
	_teil += 1
	_seit = 0.0
	_merk = null

func _tank_fuellen(anteil: float) -> void:
	var ich := welt.ich
	ich.tank.inhalt.clear()
	ich.tank.menge = 0.0
	var f := Spiel.bal.flocke(10)
	var n := int(Spiel.wert("tank") * anteil / f)
	var je := maxi(1, n / 500)
	while n > 0:
		ich.tank.inhalt.append({"menge": f * mini(je, n), "wert": f * mini(je, n), "farbe": Color.WHITE, "art": Tank.art_fuer(0, 10)})
		ich.tank.menge += f * mini(je, n)
		n -= je

func _process(dt: float) -> void:
	_seit += dt
	_gesamt += dt
	var ich := welt.ich
	var st := ich.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO; st.springen = false; st.benutzen = false; st.benutzen_neu = false; st.werkzeug = 0
	st.saugen = false; st.schiessen = false; st.rutschen = false; st.luft = false; st.kitzeln_neu = false
	var sw := welt.schichtwelt
	var t := sw.trichter.liste[0]
	if _gesamt > 260.0:
		_wahr(false, "zu lange in Teil %d" % _teil)
		get_tree().quit(1)
		return
	match _teil:
		0: # Glocken: genau zielen
			if _merk == null:
				_merk = Spiel.stand.geld
				ich.werkzeug_waehlen(1)
				_tank_fuellen(0.8)
				print("        Tank fasst %.0f Flocken, Rate %.0f je s" % [Spiel.wert("tank") / Spiel.bal.flocke(10), Spiel.wert("schussrate") / Spiel.bal.flocke(10)])
				ich.ort = Vector3(t.x + 6.5, welt.gelaende.hoehe(t.x + 6.5, t.z), t.z)
			ich.blicke_zu(Vector3(t.x, t.y, t.z))
			if ich.tank.menge < Spiel.wert("tank") * 0.3:
				_tank_fuellen(0.8)
			st.schiessen = _seit > 0.5
			if sw.glocken.reis > 0.0:
				_wahr(true, "alle fünf Glocken, es regnet Reis. Schwung brachte %s" % Zahlen.geld(sw.glocken._schwung_geld))
				_wahr(Spiel.stand.geld > float(_merk), "das Geld kam an")
				_weiter()
			elif _seit > 25.0:
				_wahr(false, "fünf Glocken, geklungen %d" % sw.glocken.geklungen)
				_weiter()
		1: # Volle Ladung
			ich.blicke_zu(Vector3(t.x, t.y, t.z))
			ich.ort = Vector3(t.x + 6.5, welt.gelaende.hoehe(t.x + 6.5, t.z), t.z) if _seit < 3.0 else ich.ort
			if _merk == null and _seit > 3.0:
				_leer = false
				_tank_fuellen(1.0)
				_kam = 0.0
				_merk = [Spiel.stand.lage()["geraeumt"], ich.tank.menge, ich.ort]
			if _merk != null and not _leer:
				_merk[1] = maxf(_merk[1], ich.tank.menge) # bis zum Schuss fliegt noch Loses in den Tank
			if _merk != null and _seit > 3.2:
				st.schiessen = _seit < 4.6 and not _leer
				_leer = _leer or ich.tank.menge < 1.0
				if _seit > 8.0:
					var kam: float = float(Spiel.stand.lage()["geraeumt"]) - float(_merk[0])
					_wahr(_leer, "der Tank ist mit einem Schuss leer")
					_wahr(_kam / float(_merk[1]) > 0.999 and _kam / float(_merk[1]) < 1.06, "alles kam an, höchstens ein paar Nachzügler vom Wirbel dazu (%.4f, mit Milben %.3f)" % [_kam / float(_merk[1]), kam / float(_merk[1])])
					_wahr(ich.ort.distance_to(_merk[2]) > 1.0, "der Rückstoß schob %.1f m" % ich.ort.distance_to(_merk[2]))
					_weiter()
		2: # Riesenkugel daneben: liegt da und wird ein gewöhnliches Knäuel
			if _merk == null:
				_tank_fuellen(1.0)
				_merk = ich.tank.menge
				var b := ich.tank.ballen()
				_wahr(absf(b["menge"] - _merk) < 1.0 and ich.tank.menge < 1.0, "geballt")
				ich.tank.fuellen(b)
				_wahr(ich.tank.inhalt.size() == 1 and Tank.stufe_von(ich.tank.inhalt[0]["art"]) == 1 and Tank.schicht_von(ich.tank.inhalt[0]["art"]) == 10, "wieder eingesaugt")
				_weiter()
		3: # Ringschlitten
			if _merk == null:
				_merk = 0.0
				ich.ort = Vector3(13.0, welt.gelaende.hoehe(13.0, 0.0), 0.0)
				ich.tempo = Vector3.ZERO
			st.rutschen = _seit < 17.0
			var w := atan2(ich.ort.x, ich.ort.z) + 0.5
			ich.blicke_zu(Vector3(sin(w) * 17.0, ich.ort.y + 1.7, cos(w) * 17.0))
			if _seit < 17.0:
				_merk = maxf(_merk, ich.schlitten.tempo)
				if int(_seit * 30.0) % 90 == 0:
					print("        %.1f m/s, %.1f Runden, %.1f m hoch, r %.1f" % [ich.schlitten.tempo, ich.schlitten.runden, ich.schlitten.hoch, Vector2(ich.ort.x, ich.ort.z).length()])
			elif _seit > 18.0:
				_wahr(ich.schlitten.runden > 2.0 and _merk > 16.0, "%.1f Runden, bis %.1f m/s" % [ich.schlitten.runden, _merk])
				_wahr(not ich.schlitten.an and ich.ort.y < welt.gelaende.hoehe(ich.ort.x, ich.ort.z) + 6.0, "danach zu Fuß")
				_weiter()
		4: # Überdruck
			if _merk == null:
				ich.ort = Vector3(3.0, welt.gelaende.hoehe(3.0, 11.0), 11.0)
				ich.tank.inhalt.clear()
				ich.tank.menge = 0.0
				_merk = 0
			st.luft = _seit > 0.5 and _seit < 4.8
			if _seit > 6.5:
				print("        lose ringsum: %d" % welt.fusselfeld.im_kegel(ich.auge(), ich.blick(), 12.0, -1.0).size())
				_wahr(ich.druck.geholt > 20 and ich.saugen.fuellung() > 0.05, "%d Teile auf einen Zug, Tank zu %d %% voll" % [ich.druck.geholt, int(ich.saugen.fuellung() * 100.0)])
				_weiter()
		5: # Milbenarmee
			if _merk == null:
				_merk = 0
				Spiel.stand.milben = 9000.0
				ich.ort = Vector3(0.0, welt.gelaende.hoehe(0.0, 14.0), 14.0)
				ich.werkzeug_waehlen(8)
			ich.blicke_zu(Vector3(0, -136.0, 0))
			st.schiessen = _seit > 0.5 and _seit < 3.0
			_merk = maxi(_merk, sw.armee._mm.visible_instance_count if sw.armee._mm else 0)
			if _seit > 16.0:
				_wahr(_merk > 300, "%d Milben stürmen zugleich" % _merk)
				_wahr(sw.armee._leute.is_empty(), "und sind danach wieder fort (%d)" % sw.armee._leute.size())
				_weiter()
		6: # Lachanfall
			if _merk == null:
				_merk = 0
				welt.kitzel.regel.pause = 0.5
				welt.kitzel.regel.doppelt = false
				welt.kitzel.regel.anzeige = 0.0
				Spiel.wunsch_setzen({}, 0.0, "")
			if _seit > 1.0 and _merk == 0:
				_merk = 1
				_wahr(welt.kitzel.fenster() > 50.0, "nach der Pause bleiben %.0f s" % welt.kitzel.fenster())
				welt.kitzel.regel.anzeige = 100.0
				st.kitzeln_neu = true
			if _seit > 4.0:
				_wahr(welt.kitzel.lacht() and welt.kitzel.regel.doppelt, "Lachanfall")
				_wahr(Spiel.wunsch_text().begins_with("Lachanfall"), "Anzeige: %s" % Spiel.wunsch_text())
				_weiter()
		7: # Urfund
			if _merk == null:
				_merk = true
				sw.funde.liegt = ""
				Spiel.stand.stufen["urfund"] = 1
				Spiel._werte_puffer.clear()
				Spiel.gekauft.emit("urfund", 1)
			if sw.funde.liegt != "" and typeof(_merk) == TYPE_BOOL:
				_wahr(sw.funde.uralt and sw.funde.liegt == "schnuller", "der erste Urfund: %s" % sw.funde.liegt)
				_merk = "da"
			if typeof(_merk) == TYPE_STRING and sw.funde.liegt != "":
				ich.ort = Vector3(sw.funde.ort.x, welt.gelaende.hoehe(sw.funde.ort.x, sw.funde.ort.z), sw.funde.ort.z)
			if _seit > 6.0:
				_wahr(sw.funde.liegt == "" and not sw.funde.urfund_da(), "gefunden, je Schicht nur einer")
				_weiter()
		8:
			print("FERTIG, %d Fehler" % _fehler)
			_fehler += _ohr.bericht()
			get_tree().quit(1 if _fehler else 0)
