extends Node
## Reitet einmal quer durch die Milbenstadt, die Schachtwand hinauf bis ins Lager und springt wieder hinunter.
## godot --headless --path . --fixed-fps 30 res://tests/reiten.tscn

var welt: Welt
var _uhr := 0.0
var _teil := 0
var _seit := 0.0
var _fehler := 0
var _zuletzt := Vector3.INF
var _voll := 0.0
var _drehung := 0.0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(7)
	for id: String in ["milbenpfeife", "reitmilbe"]:
		Spiel.stand.stufen[id] = 1
	Spiel._werte_puffer.clear()
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s, Milbe %s, ich %s)" % ["ok    " if b else "FEHLER", was, _seit, welt.reitmilbe.meine().ort.snappedf(0.1) if welt.reitmilbe.meine() else "-", welt.ich.ort.snappedf(0.1)])
	if not b: _fehler += 1
	_teil += 1
	_seit = 0.0

func _process(dt: float) -> void:
	var st := welt.ich.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO; st.springen = false; st.milbe_neu = false
	_uhr += dt
	_seit += dt
	var ich := welt.ich
	var r := welt.reitmilbe
	var t := r.meine()
	match _teil:
		0:
			if _seit < 0.1:
				ich.ort = Vector3(2.0, -96.0, 6.0)
			elif _seit > 2.0:
				st.milbe_neu = true
				_teil = 1; _seit = 0.0
		1:
			if t and t.tat == Reitmilbe.Tat.KUSCHELT: _wahr(true, "kommt auf den Pfiff")
			elif _seit > 12.0: _wahr(false, "kommt auf den Pfiff")
		2:
			if _seit > 1.0:
				st.milbe_neu = true
				_teil = 3; _seit = 0.0
				_voll = ich.tank.menge
		3: # im Kreis über den Platz
			ich.gier += dt * 0.7 # stößt sie an Haus oder Bühne, schiebt sie sich daran entlang
			st.laufen = Vector2(0, 1)
			if _seit > 9.0: _wahr(r.reitet and ich.sitzt and r.geritten_m > 30.0, "reitet, %.0f m in 9 s, gefressen %.0f" % [r.geritten_m, ich.tank.menge - _voll])
		4: # die Terrassen und die Schachtwand hinauf
			var hin := Vector3(ich.ort.x, 0, ich.ort.z).normalized() if Vector2(ich.ort.x, ich.ort.z).length() > 1.0 else Vector3.RIGHT
			ich.gier = lerp_angle(ich.gier, atan2(-hin.x, -hin.z) + _drehung, minf(1.0, dt * 6.0))
			st.laufen = Vector2(0, 1)
			if fmod(_seit, 2.0) < dt: # steckt sie zwischen zwei Häusern, erst zurück und dann ein Stück am Ring entlang
				_drehung = 0.0 if r.an_wand or t.ort.distance_to(_zuletzt) > 1.5 else 2.2 if _drehung != 2.2 else 1.4
				_zuletzt = t.ort
			if fmod(_seit, 3.0) < dt: print("       %s Wand %s Tat %s hoch %s" % [t.ort.snappedf(0.1), r.an_wand, Reitmilbe.Tat.keys()[t.tat], t.hoch.snappedf(0.1)])
			if not r.an_wand and t.ort.y > -4.0 and Vector2(t.ort.x, t.ort.z).length() > 20.5: _wahr(true, "klettert aus dem Nabel")
			elif _seit > 60.0: _wahr(false, "klettert aus dem Nabel")
		5:
			var zum_lager := Vector3(0, 0, 34) - ich.ort
			ich.gier = atan2(-zum_lager.x, -zum_lager.z)
			st.laufen = Vector2(0, 1)
			if Vector2(zum_lager.x, zum_lager.z).length() < 4.0: _wahr(absf(t.ort.y - welt.standhoehe(t.ort.x, t.ort.z)) < 0.5, "reitet ins Lager")
			elif _seit > 25.0: _wahr(false, "reitet ins Lager")
		6: # zurück und an der Wand hinunter
			ich.gier = atan2(ich.ort.x, ich.ort.z)
			st.laufen = Vector2(0, 1)
			if fmod(_seit, 3.0) < dt: print("       %s Wand %s Tat %s" % [t.ort.snappedf(0.1), r.an_wand, Reitmilbe.Tat.keys()[t.tat]])
			if r.an_wand and t.ort.y < -30.0:
				st.springen = true
				_wahr(true, "klettert hinunter und springt ab")
			elif _seit > 40.0: _wahr(false, "klettert hinunter")
		7:
			if t.ort.y < -80.0 and not r._in_luft and not r.an_wand and _seit > 1.0: _wahr(ich.ort.is_finite(), "landet unten")
			elif _seit > 15.0: _wahr(false, "landet unten")
		8:
			if _seit > 1.0:
				st.milbe_neu = true
				_teil = 9; _seit = 0.0
		9:
			if _seit > 2.5: _wahr(not r.reitet and not ich.sitzt and ich.am_boden, "steigt ab und steht")
		10:
			Spiel.milbe_einrichten("Berta", "party")
			_teil = 11; _seit = 0.0
		11:
			if _seit > 0.5: _wahr(r.daten(ich.id)["name"] == "Berta" and t.hut == "party" and t.hut_ort.get_child_count() == 1, "Name und Hut")
		12:
			print("REITEN fertig, %d Fehler" % _fehler)
			get_tree().quit(mini(_fehler, 1))
