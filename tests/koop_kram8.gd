class_name KoopKram8
extends RefCounted
## Schicht 8 zu zweit: Der Gast füllt, setzt ab und zündet, beide fahren im Laufsauger, der Gast schießt die Bohne, beide tragen Korken,
## der Gast legt die Schnur. Beide schreiben nach jedem Schritt eine Zeile, die Zahlen müssen gleich sein.

const KNOEPFE: Array[String] = ["gasballon", "zuender", "schlotsurfen", "laufsauger", "kettenreaktion", "glutpresse", "der_grosse_rums", "knallfroesche", "bohnenkanone", "nachbrenner", "gasmasken", "lachgas", "russdiamanten"]
const PLAN: Array[float] = [3.0, 5.0, 24.0, 32.0, 36.0, 44.0, 52.0, 73.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _takt := 0.0
var _w := 0.0
var _phase := -1
var _abgesetzt := false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var rest := 0.0
	var arbeit := 0.0
	for b in sw.brocken.liste:
		rest += b.rest; arbeit += b.arbeit
	var o := sw.orgel
	print("NEU %-11s %-9s Ballons %d, Rest %.0f, angefangen %.1f, Laufsauger %s, Bohne %.0f, Hochdruck %.0f, Wolken %d, Orgel Phase %d, Korken %d, umrundet %d, Schicht offen %s, geräumt %.0f Mrd." % [was, "gastgeber" if chef else "gast", sw.gas.ballons.size(), rest, arbeit, sw.laeufer.sitze, sw.bohnen.wartet, sw.schlote.hochdruck, sw.schlote.offene().size(), o.phase, o.stecken(), o.umrundet() if not o.straenge.is_empty() else 0, Spiel.stand.unten_offen(), roundf(Spiel.stand.lage()["geraeumt"] / 1.0e9)])

func _boden(x: float, z: float) -> Vector3:
	return Vector3(x, welt.gelaende.hoehe(x, z), z)

## true = jetzt die Knöpfe für alle setzen
func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	_takt += dt
	st.benutzen_neu = false; st.saugen = false; st.schiessen = false; st.werkzeug = 0; st.laufen = Vector2.ZERO; st.springen = false
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1: return true
			2: _melden("gekauft")
			3: _melden("gelegt")
			4: _melden("geknallt")
			5: pass
			6: _melden("sitzen")
			7: _melden("ausgest.")
			8:
				_melden("Bohne")
				if chef:
					Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	match stufe:
		2: # der Gast füllt am Schlot, geht mit dem Ballon weg und setzt ihn ab
			if chef:
				ich.ort = _boden(0.0, 9.0)
			else:
				if ich.werkzeug != "gasballon":
					ich.werkzeug_waehlen(2)
				if ich.ballon.ladung < 0.5 and not _abgesetzt:
					ich.ort = _boden(sw.schlote.muendung[0].x * 0.6, sw.schlote.muendung[0].z * 0.6)
					ich.blicke_zu(sw.schlote.muendung[0])
					st.saugen = true
				elif not _abgesetzt and sw.gas.an_der_schnur(ich.id):
					_abgesetzt = true
					st.schiessen = true
		3:
			if not chef and _uhr < 25.0 and not sw.gas.ballons.is_empty():
				sw.gas._zuenden.rpc_id(1, "ballon", sw.gas.ballons[0].id)
		5:
			var l := sw.laeufer
			if _uhr < 36.5:
				ich.ort = _boden(l.ort.x + (1.0 if chef else -1.0), l.ort.z)
			elif not ich.sitzt and _takt > 0.6 and (chef or l.sitze[0] > 0):
				_takt = 0.0
				st.benutzen_neu = true
			if chef and ich.sitzt:
				st.laufen.y = 1.0
			st.saugen = ich.sitzt
		6:
			if ich.sitzt and _takt > 0.6:
				_takt = 0.0
				st.benutzen_neu = true
		7:
			if not chef:
				ich.ort = _boden(sw.bohnen._platz.x * 0.9, sw.bohnen._platz.z * 0.9)
				if sw.bohnen.bereit() and _takt > 1.0:
					_takt = 0.0
					sw.bohnen.benutzen()
		8:
			_orgel(sw.orgel, ich, st, dt)
	return false

func _orgel(o: Orgel, ich: Spieler, st: Steuerung, dt: float) -> void:
	if o.phase != _phase:
		_phase = o.phase
		_melden("Phase")
	var s := welt.schichtwelt.schlote
	if o.phase == Orgel.P.KORKEN and o.uhr > Orgel.ABSEILEN_S + 1.0:
		if o.traegt(ich.id) < 0:
			var liegt := o.korken.filter(func(c: Orgel.Korken) -> bool: return c.art == Orgel.K.LIEGT)
			if not liegt.is_empty():
				var c: Orgel.Korken = liegt[0 if chef else -1]
				ich.ort = _boden(c.ort.x * 0.75, c.ort.z * 0.75)
				_druecken(st)
		else:
			for i in 5:
				var k := i if chef else 4 - i
				if s.korken & (1 << k) == 0 and s.seit_puff(k) == INF:
					ich.ort = s.muendung[k]
					_druecken(st)
					break
	elif o.phase == Orgel.P.SCHNUR:
		if o.fertig():
			ich.ort = _boden(o.trichter().x * 0.85, o.trichter().z * 0.85) + Vector3.UP * 0.1
			if not chef:
				_druecken(st)
		elif not chef:
			if o.haelt_ende(ich.id) < 0:
				ich.ort = o.straenge[0].punkte[-1]
				_w = atan2(ich.ort.z, ich.ort.x)
				_druecken(st)
			else:
				_w += dt * 0.45
				ich.ort = _boden(cos(_w) * Pupsschlote.AUSSEN_M, sin(_w) * Pupsschlote.AUSSEN_M)

func _druecken(st: Steuerung) -> void:
	if _takt > 0.7:
		_takt = 0.0
		st.benutzen_neu = true
