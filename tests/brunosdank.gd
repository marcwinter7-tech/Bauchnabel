extends Node
## Die zwei Knöpfe des fünften Niesers bei Rocko: Brunos Dank (Torte fliegt, Rocko lacht im Schlaf) und die Umzugskiste.
## godot --headless --fixed-fps 30 --path . res://tests/brunosdank.tscn

var welt: Welt
var _t := 0.0
var _schritt := 0
var _fehler := 0
var _pause := 0.0
var _landung := 0.0

func _wahr(ja: bool, was: String) -> void:
	print("%s %s (%.1f s)" % ["ok     " if ja else "FEHLER ", was, _t])
	_fehler += int(not ja)

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(11)
	Spiel.stand.stufen["brunos_dank"] = 1
	Spiel.stand.funde = {}
	for a: Array in Fundstuecke.ARTEN[9]:
		Spiel.stand.funde[a[0]] = 1
	Spiel._werte_puffer.clear()
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)

func _process(dt: float) -> void:
	_t += dt
	match _schritt:
		0:
			if _t > 1.0:
				_wahr(Riese.bei_rocko() and Spiel.frei("brunos_dank"), "bei Rocko in Schicht %d, Brunos Dank ist da" % Spiel.stand.schicht_nr)
				_wahr(not welt.lager.zuwachs._da.has("umzugskiste"), "ohne Knopf keine Kiste")
				Spiel.stand.stufen["umzugskiste"] = 1
				Spiel.gekauft.emit("umzugskiste", 1)
				_schritt = 1
		1:
			if _t > 2.0:
				var k: Node3D = welt.lager.zuwachs._da["umzugskiste"][0]
				var voll := k.find_children("Fach_*", "", true, false).filter(func(n: Node) -> bool: return n.get_child_count() > 0).size()
				_wahr(voll == mini(12, Fundstuecke.ARTEN[9].size()), "%d Funde von Bruno in der Kiste" % voll)
				_pause = welt.kitzel.regel.pause
				_schritt = 2
		2:
			if welt.torte.fliegt():
				_wahr(_t > 20.0, "die Torte fliegt")
				_schritt = 3
			elif _t > 60.0:
				_wahr(false, "keine Torte"); _schritt = 9
		3:
			if welt.kitzel.lacht():
				_landung = _t
				var o := welt.torte._stueck.position
				_wahr(absf(o.y - welt.gelaende.hoehe(o.x, o.z)) < 0.3, "sie liegt auf dem Boden, bei %s, ich bei %s" % [o, welt.ich.ort])
				_wahr(Spiel.wert("preis") > 0.0 and Spiel.wunsch_rest() > 15.0, "alles zählt mehr, noch %.0f s" % Spiel.wunsch_rest())
				_schritt = 4
			elif _t > 70.0:
				_wahr(false, "niemand lacht"); _schritt = 9
		4:
			if not welt.kitzel.lacht():
				_wahr(absf(_t - _landung - 20.0) < 1.0, "gelacht %.1f s" % (_t - _landung))
				_wahr(is_equal_approx(welt.kitzel.regel.pause, _pause), "die Verschnaufpause bleibt, wie sie war")
				_schritt = 5
		5:
			if _t > _landung + 25.0:
				_wahr(not welt.torte.fliegt() and welt.torte._stueck == null, "das Stück ist weg")
				_schritt = 9
		9:
			print("BRUNOSDANK fertig, %d Fehler" % _fehler)
			set_process(false)
			get_tree().quit(1 if _fehler else 0)
