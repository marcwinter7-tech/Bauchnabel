extends Node
## Fährt mit der Milbenbahn vom Markt ins Lager und wieder hinunter und misst, ob ein Korb irgendwo anstößt.
## godot --headless --path . --fixed-fps 30 res://tests/bahnfahrt.tscn

var welt: Welt
var _teil := 0
var _seit := 0.0
var _fehler := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(7)
	Spiel.stand.stufen["milbenpfeife"] = 1
	Spiel.stand.stufen["milbenbahn"] = 1
	Spiel._werte_puffer.clear()
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)

func _wahr(b: bool, was: String) -> void:
	print("%s  %s (%.1f s, ich %s)" % ["ok    " if b else "FEHLER", was, _seit, welt.ich.ort.snappedf(0.1)])
	if not b: _fehler += 1
	_teil += 1
	_seit = 0.0

func _process(dt: float) -> void:
	var st := welt.ich.steuerung
	st.laufen = Vector2.ZERO; st.dreh = Vector2.ZERO; st.springen = false; st.benutzen_neu = false
	_seit += dt
	var ich := welt.ich
	var b := welt.seilbahn
	match _teil:
		0:
			if _seit < 1.0: return
			var eng := INF
			var wo := Vector3.ZERO
			var boden := INF
			var wo_boden := Vector3.ZERO
			var halm := INF
			var w := 0.0
			while w < b._umlauf:
				var o: Vector3 = b._bei(w)[0]
				for q: Array in welt.schichtwelt.stadt.sperren:
					var h := 4.0 if float(q[1]) < 1.6 else float(q[2]) + 0.3
					if (q[0] as Vector3).distance_to(Vector3(b.UNTEN.x, -98, b.UNTEN.y)) < 0.5 or o.y - 3.1 > q[0].y + h:
						continue
					var d: float = Vector2(q[0].x - o.x, q[0].z - o.z).length() - float(q[1]) - 0.95
					if d < eng: eng = d; wo = o
				var luft := o.y - 3.07 - welt.gelaende.hoehe(o.x, o.z)
				if luft < boden: boden = luft; wo_boden = o
				var halmbahn: Curve3D = welt.schichtwelt.trichter.liste[0].bahn
				for t: float in [0.0, 1.5, 3.0]:
					halm = minf(halm, halmbahn.get_closest_point(o - Vector3.UP * t).distance_to(o - Vector3.UP * t) - 0.62 - (0.95 if t > 1.0 else 0.1))
				w += 0.5
			_wahr(eng > 0.0 and boden > -0.2 and halm > 0.1, "Umlauf %.0f m, %d Körbe, Luft zu Häusern %.2f bei %s, zum Boden %.2f bei %s, zum Halm %.2f" % [b._umlauf, b._koerbe.size(), eng, wo.snappedf(0.1), boden, wo_boden.snappedf(0.1), halm])
			ich.ort = Vector3(b.UNTEN.x + 0.6, -97.0, b.UNTEN.y + 1.6)
		1:
			if _seit > 1.0:
				_wahr(b.aufforderung().begins_with("E:"), "Aufforderung am Mast")
				st.benutzen_neu = true
		2:
			if b.faehrt >= 0: _wahr(true, "steigt ein")
			elif _seit > 9.0: _wahr(false, "steigt ein, wartet %s nah %s" % [b.wartet, b.nah(ich.ort)])
		3:
			if fmod(_seit, 6.0) < dt: print("       ", ich.ort.snappedf(0.1), ich.sitzt, ich.gebunden, b.faehrt, " ", b._hinauf, " ", b.wartet)
			if b.faehrt < 0: _wahr(ich.ort.y > 0.0, "kommt oben an")
			elif _seit > 60.0: _wahr(false, "kommt oben an")
		4:
			if _seit > 1.5: _wahr(ich.am_boden and not ich.sitzt, "steht im Lager")
		5:
			var hin := Vector3(b.OBEN.x + 1.5, 0, b.OBEN.y + 1.5)
			ich.ort = Vector3(hin.x, welt.standhoehe(hin.x, hin.z), hin.z)
			st.benutzen_neu = true
			_teil = 6; _seit = 0.0
		6:
			if b.faehrt >= 0: _wahr(true, "steigt oben ein")
			elif _seit > 9.0: _wahr(false, "steigt oben ein")
		7:
			if b.faehrt < 0: _wahr(ich.ort.y < -90.0, "kommt unten an")
			elif _seit > 60.0: _wahr(false, "kommt unten an")
		8:
			if _seit > 2.0: _wahr(ich.am_boden and not ich.sitzt, "steht auf dem Markt")
		9:
			print("BAHN fertig, %d Fehler" % _fehler)
			get_tree().quit(mini(_fehler, 1))
