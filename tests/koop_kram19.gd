class_name KoopKram19
extends RefCounted
## Schicht 19 zu zweit: Der Gast fängt Blitze, wirft einen dem Gastgeber zu, fliegt, fängt eine Sternschnuppe, wählt das Wetter und bringt am Schluss dem Amboss Blitze.
## Beide schreiben nach jedem Schritt eine Zeile. Zahlen und Orte müssen zusammenpassen.

const KNOEPFE: Array[String] = ["wolkenzieher", "blitzableiter", "windhose", "fliegen", "schaefchenmilben", "regenmuehle", "eiswolke", "wettermacher", "sternschnuppen"]
const PLAN: Array[float] = [3.0, 6.0, 12.0, 17.0, 24.0, 31.0, 38.0, 42.0, 62.0, 100.0, 140.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _druck := 0.0
var _turm := 0

func _anderer() -> Spieler:
	for id: int in welt.spieler:
		if welt.spieler[id] != welt.ich:
			return welt.spieler[id]
	return null

func schritt(dt: float) -> bool:
	var w := welt.schichtwelt.wolken
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.springen = false; st.saugen = false; st.schiessen = false; st.benutzen_neu = false; st.zahl = 0
	match stufe:
		2: # drei Blitze ins Glas
			if not chef:
				ich.blicke_zu(w.berge.ort(_turm))
				st.schiessen = ich.blitzgabel.glas.size() < 3
		3: # einen davon dem Gastgeber zuwerfen
			ich.blicke_zu(_anderer().ort + Vector3.UP * 0.9)
			_druck += dt
			if not chef and _druck > 1.0 and _druck < 1.1:
				st.saugen = true
		4: # die übrigen in den Berg
			if not chef:
				ich.blicke_zu(w.berge.ort(_turm))
				st.saugen = fmod(_uhr, 1.0) < 0.1
		5:
			if not chef and not ich.flug.an:
				_druck += dt
				if _druck > 0.35:
					_druck = 0.0
					st.springen = true
			elif not chef:
				ich.nick = 0.4
				st.laufen = Vector2(0, 1)
		6:
			st.laufen = Vector2.ZERO
			if not chef and welt.schnuppen.da:
				ich.ort = welt.schnuppen.ort
			if not chef and not welt.schnuppen.wahl.is_empty():
				st.zahl = 1
		9: # beide bringen Blitze, der Regen beginnt
			if w.amboss.phase == Amboss.P.SAMMELN:
				_druck += dt
				if _druck > 1.0:
					_druck = 0.0
					w.amboss.blitz_bringen(ich.ort)
		10:
			if w.amboss.phase == Amboss.P.SPIEGEL and w.amboss.uhr > 6.0:
				_druck += dt
				st.benutzen_neu = _druck > 1.0
				if _druck > 1.0: _druck = 0.0
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		_druck = 0.0
		match stufe:
			1:
				var o := w.berge
				for k in o.liste.size():
					if o.liste[k].frei and o.ort(k).length() < o.ort(_turm).length() + (0.0 if o.liste[_turm].frei else 1e6):
						_turm = k
				var t := o.ort(_turm)
				ich.ort = Vector3(t.x, 0, t.z).limit_length(8.0 if chef else 13.0) + Vector3(-2.0, 0, 0)
				ich.ort.y = welt.gelaende.hoehe(ich.ort.x, ich.ort.z) + 6.0
				return true
			2: ich.werkzeug_waehlen(2)
			3: _melden("drei Blitze")
			4:
				_melden("zugeworfen")
				if chef: ich.ort = Vector3(-ich.ort.x, ich.ort.y, -ich.ort.z)
			5: _melden("losgelassen")

			6:
				_melden("Gast fliegt")
				if chef: welt.schnuppen.schicken(true)
			7:
				_melden("Schnuppe")
				if not chef: Spiel.himmel_wunsch("wetter", "goldregen")
			8:
				_melden("Wetter")
				if chef: Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
			9: _melden("Amboss da")
			10: _melden("Amboss regnet")
			11: _melden("Durchbruch")
	return false

func _melden(was: String) -> void:
	var w := welt.schichtwelt.wolken
	var gast := _anderer() if chef else welt.ich
	var h := Spiel.stand.himmel
	print("KRAM %-9s: %.0fs %s | Turm %d Arbeit %.2f Rest %.2f, alle %.1f | Glas %s (%s) | Gast fliegt %s bei %s | himmel %s | Amboss %s %d/12 | lose %d | geschafft %d" % ["gastgeber" if chef else "gast", _uhr, was, _turm, w.berge.liste[_turm].arbeit, w.berge.liste[_turm].rest,
		w.berge.liste.reduce(func(a: float, b: Brocken.Berg) -> float: return a + b.rest, 0.0), welt.ich.blitzgabel.glas, welt.ich.werkzeug, gast.figur.fliegt if chef else gast.flug.an, gast.ort.snappedf(1.0), h, Amboss.P.keys()[w.amboss.phase], w.amboss.zusammen(), welt.fusselfeld.lose, Spiel.stand.geschafft])
