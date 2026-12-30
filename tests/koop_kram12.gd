class_name KoopKram12
extends RefCounted
## Schicht 12 zu zweit: Der Gast hängt seine Kugel auf, wirft eine Glitzerbombe, ruft die Roadies, befreit den Handschuh, tanzt und zieht am Schluss am Seil.
## Beide schreiben nach jedem Schritt eine Zeile. Zahlen und Orte müssen zusammenpassen.

const KNOEPFE: Array[String] = ["glitzerfilter", "discokugel", "spiegelstiefel", "roadies", "glitzerbombe", "glitzerpresse", "schatzglanz", "schunkelkitzel", "doppelgold"]
const PLAN: Array[float] = [3.0, 6.0, 12.0, 16.0, 22.0, 27.0, 33.0, 38.0, 41.0, 62.0, 110.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0

func _gast() -> int:
	for id: int in welt.spieler:
		if id != 1:
			return id
	return 0

func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var m := sw.moor
	var ich := welt.ich
	_uhr += dt
	if stufe >= 2 and stufe < 8:
		m.leuchten(_gast(), 1.0) # beide strahlen die Kugel des Gastes an
	if stufe == 5 and not chef:
		m.ereignisse.hand_ziehen.rpc()
	if stufe == 6 and not chef and ich.am_boden:
		ich.steuerung.springen = true # der Gastgeber zählt, ob es im Takt war
	elif not chef:
		ich.steuerung.springen = false
	if stufe == 9 and not chef:
		ich.ort = Vector3(Buehnenkugel.STELLEN[0].x, ich.ort.y, Buehnenkugel.STELLEN[0].y)
		m.ball.benutzen()
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				ich.ort = Vector3(4.0 if chef else 6.0, welt.gelaende.hoehe(4.0, 6.0), 6.0)
				return true
			2:
				_melden("gekauft")
				if not chef: m.kugel_werfen(ich.auge(), Vector3(-5.0, -31.0, -3.0))
			3:
				_melden("Kugel hängt")
				if not chef: m.bombe_werfen(ich)
			4:
				_melden("Glitzerwolke")
				if not chef: sw.roadies.rufen(Vector3(-6.0, 0.0, 8.0))
			5: _melden("Roadies tragen")
			6:
				_melden("Handschuh")
				if chef: # ein trockener Fleck zum Tanzen, der Abgleich schickt ihn zum Gast
					m.karte.trocknen(6.0, 6.0, 5.0, 1.0)
					m._karte_setzen.rpc(m.karte.packen())
			7:
				_melden("getanzt")
				if chef: m.ereignisse._starten.rpc(Moorereignisse.E.REGEN, m.ereignisse._naechste_eins(2), PackedInt32Array())
			8:
				_melden("Glitzerregen")
				if chef: m.ereignisse._starten.rpc(Moorereignisse.E.NICHTS, 0, PackedInt32Array())
			9:
				if chef: m.ball._beginnt.rpc()
			10: _melden("Bühnenkugel")
			11: _melden("Alle sind unten durch")
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var m := sw.moor
	if m == null:
		print("KRAM %-9s: %.0fs %s | Schicht %d" % ["gastgeber" if chef else "gast", _uhr, was, Spiel.stand.schicht_nr])
		return
	var k: Discokugeln.Kugel = m.kugeln.liste.get(_gast())
	var t: Variant = sw.trichter.liste.map(func(q: Variant) -> Vector2: return Vector2(q.x, q.z).snappedf(0.1))
	print("KRAM %-9s: %.0fs %s | Kugel %s hell %.1f | Wolken %d | trocken %.1f %% | Trichter %s | Hand %d | Stampfer %d | Ereignis %d | Ball %d Züge %d | Rest %.0f" % ["gastgeber" if chef else "gast", _uhr, was, k.ort.snappedf(0.1) if k else "-", k.hell if k else 0.0, m.kugeln.wolken.size(), m.karte.anteil() * 100.0, t, m.ereignisse.hand, m.stampfer, m.ereignisse.art, m.ball.phase, m.ball.zuege, sw.brocken.liste.reduce(func(a: float, b: Brocken.Berg) -> float: return a + b.rest, 0.0)])
