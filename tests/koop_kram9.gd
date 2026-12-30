class_name KoopKram9
extends RefCounted
## Schicht 9 zu zweit: Der Gast leuchtet, stellt ab und setzt einen Spiegel, beide leuchten in denselben Kristall, der Gast stößt drei Töne an,
## mäht mit der Sense, nimmt das Lied auf, und beide richten die alten Spiegel aus. Beide schreiben nach jedem Schritt eine Zeile,
## die Zahlen müssen gleich sein.

const KNOEPFE: Array[String] = ["laserpointer", "taschenspiegel", "kristallsegel", "prisma", "brennglas", "schlund", "lichtmuehle", "glaeserner_ton", "regenbogenfussel", "kristalltank", "leuchtmilben", "lachtraenen", "kristallspieluhr"]
const PLAN: Array[float] = [3.0, 6.0, 16.0, 22.0, 27.0, 34.0, 38.0, 48.0, 54.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _w := 0.0
var _k := -1
var _gezeigt := false

func _ks() -> Kristalle:
	return welt.schichtwelt.brocken as Kristalle

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var rest := 0.0
	var arbeit := 0.0
	for b in sw.brocken.liste:
		rest += b.rest; arbeit += b.arbeit
	var s := sw.schnitt
	print("NEU %-11s %-9s Rest %.0f, angefangen %.1f, Ständer %d, Spiegel %d, im Licht %d, klingt %s, Tank ×%d, Milben unterwegs %d, Lied %s, Schnitt Phase %d, alte Spiegel fest %d, offen %s, geräumt %.0f Mrd." % [was, "gastgeber" if chef else "gast", rest, arbeit, sw.licht.staender.size(), sw.licht.spiegel.dinge.size(), sw.licht.im_licht, sw.licht.klingt.count(1), int(Spiel.stand.salz.get("kristalle", 0)), sw.licht.milben.milben.filter(func(m: Variant) -> bool: return m.dran).size(), (Spiel.stand.salz.get("lied", []) as Array).map(func(x: Variant) -> int: return int(x)), s.phase, s.fertige(), Spiel.stand.unten_offen(), roundf(Spiel.stand.lage()["geraeumt"] / 1.0e9)])

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

func _vor(k: int, seite: float) -> Vector3:
	var m := _ks().raum.mitte[k]
	for i in 24:
		var w := seite + i * TAU / 24.0
		var p := _boden(m.x + sin(w) * (4.0 + _ks().raum.dick[k]), m.z + cos(w) * (4.0 + _ks().raum.dick[k]))
		if Vector2(p.x, p.z).length() < 16.0 and not _ks().im_weg(p, 0.6):
			return p
	return _boden(0, 0)

## true = jetzt die Knöpfe für alle setzen
func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.benutzen_neu = false; st.benutzen = false; st.saugen = false; st.schiessen = false; st.werkzeug = 0; st.laufen = Vector2.ZERO; st.springen = false
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		_w = 0.0
		match stufe:
			1: return true
			2:
				_melden("gekauft")
				for k in _ks().liste.size(): # bei beiden derselbe
					if _k < 0 and Vector2(_ks().raum.mitte[k].x, _ks().raum.mitte[k].z).length() < 9.0:
						_k = k
				Spiel.waehlen("laser", "brennglas")
			3: _melden("geleuchtet")
			4: _melden("abgestellt")
			5: _melden("Töne")
			6: _melden("Sense")
			7: _melden("gewartet")
			8:
				_melden("Lied")
				if chef:
					Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	_w += dt
	match stufe:
		2: # beide in denselben Kristall
			if _w <= dt:
				ich.ort = _vor(_k, 0.0 if chef else 2.5)
			if ich.werkzeug != "laserpointer" and fmod(_w, 0.5) < dt:
				st.werkzeug = 2
			ich.blicke_zu(_ks().raum.mitte[_k] + Vector3.UP * 1.4)
			st.saugen = _w > 0.6
		3: # der Gast stellt ab und setzt einen Spiegel
			if not chef:
				st.benutzen_neu = _w > 0.5 and _w - dt <= 0.5
				if _w > 1.8 and _w - dt <= 1.8:
					ich.werkzeug_waehlen(11)
				st.saugen = _w > 2.6 and _w < 4.0
		4: # drei Töne derselben Farbe
			if not chef and _w <= dt:
				var n := 0
				for k in _ks().liste.size():
					if _ks().farbe_nr(k) == _ks().farbe_nr(_k) and _ks().raum.hoch[k] > 0.05 and n < 3:
						n += 1
						sw.licht.anklingen(k)
		5: # Lichtsense des Gastes
			if not chef:
				if _w <= dt:
					ich.ort = _boden(0, 9.0)
					ich.gier = 0.0
					ich.nick = 0.0
					ich.werkzeug_waehlen(7)
				st.saugen = _w > 0.5 and _w < 5.0 and ich.sense.gemaeht == 0
		7: # der Gast nimmt das Lied auf
			var u: Node3D = sw.muehlen._teile.get("kristallspieluhr")
			if not chef and u:
				ich.ort = _boden(u.position.x, u.position.z + 1.0)
				st.benutzen_neu = _w > 0.5 and _w - dt <= 0.5
				var n := int((_w - 1.0) / 0.6)
				if _w > 1.0 and n != int((_w - dt - 1.0) / 0.6) and n < 9:
					sw.licht.anklingen(n * 5 + 1)
		9: # beide an den alten Spiegeln, jeder an einem anderen
			var s := sw.schnitt
			if s.phase == Regenbogenschnitt.P.SPIEGEL:
				var offen := []
				for i in s.alte.size():
					if not s.alte[i].fest:
						offen.append(i)
				if not offen.is_empty():
					var i: int = offen[0] if chef else offen[-1]
					var o: Vector3 = s.alte[i].ort
					ich.ort = _boden(o.x * 0.88, o.z * 0.88)
					if ich.werkzeug != "sauger":
						st.werkzeug = 1
					if s.alte[i].frei < 1.0:
						ich.blicke_zu(s.alte[i].mitte)
						st.saugen = true
					else:
						ich.blicke_zu(Vector3(0, welt.gelaende.hoehe(0, 0) + 2.6, 0))
						st.benutzen = true
			elif Spiel.stand.unten_offen() and not _gezeigt:
				_gezeigt = true
				_melden("Schnitt")
	return false
