class_name KoopKram14
extends RefCounted
## Schicht 14 zu zweit: Beide schießen auf Türme, stellen Boxen, der Gast fährt mit dem Koffer, Stromausfall, dann drehen beide den Regler auf elf.
## Beide Programme müssen danach dasselbe sehen: Arbeit an den Türmen, Ereignis, Raste, Koffer.

const KNOEPFE: Array[String] = ["basskanone", "taktmuehle", "rueckkopplung", "bassgetriebe", "plektrumwurf", "basssprung", "moshpit", "trommlermilben", "lichtshow", "zugabe", "tourkoffer"]
const PLAN: Array[float] = [3.0, 4.0, 6.0, 7.0, 8.0, 9.0, 10.0, 22.0, 24.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _tut := ""
var _phase := -1

func _hin(x: float, z: float) -> void:
	welt.ich.tempo = Vector3.ZERO
	welt.ich.ort = Vector3(x, welt.standhoehe(x, z) + 0.1, z)

func schritt(dt: float) -> bool:
	var g := welt.schichtwelt.graben
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.laufen = Vector2.ZERO
	st.saugen = false
	st.schiessen = false
	st.benutzen = false
	st.benutzen_neu = false
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1: return true
			2:
				ich.werkzeug = "basskanone"
				_hin(2.0 if chef else -1.5, 4.0 if chef else -4.0)
				_tut = "schiessen"
			3:
				_tut = ""
				_melden("nach dem Schießen")
				if chef: # einen Turm frei, der zieht bei beiden um
					g.tuerme.arbeiten(3, g.tuerme.noetig() * 1.01, 0.0, Vector3.ZERO)
				_hin(1.0 if chef else -2.0, 0.0)
				st.schiessen = true
			4: st.schiessen = true
			5:
				_melden("Boxen stehen")
				if not chef:
					welt.koffer._abstellen.rpc(0, Vector2(3.0, 5.0))
			6:
				_melden("Koffer steht unten")
				if not chef: welt.koffer._steigt_ein.rpc(0)
				if chef: g.ereignisse._starten.rpc(Grabenereignisse.E.STROM, 0, PackedInt32Array())
			7:
				_melden("Stromausfall, Gast im Lager")
				_tut = "stecker"
			8:
				_tut = ""
				_melden("Stecker steckt")
			9: 
				if chef: g.aufelf._beginnt.rpc()
				_tut = "drehen"
	match _tut:
		"schiessen":
			ich.nick = 0.0
			st.saugen = true
		"stecker":
			if g.ereignisse._griff(ich.ort) == Vector3.INF:
				_hin(Grabenereignisse.STECKER.x - (2.2 if chef else 1.9), Grabenereignisse.STECKER.z - (2.0 if chef else 3.0))
			st.benutzen = true
		"drehen":
			var a := g.aufelf
			if a.phase == AufElf.P.DREHT:
				if a._griff < 0:
					var o := a._griff_ort(0 if chef else 2)
					_hin(o.x * 1.25, o.z * 1.25 + 0.1)
				st.benutzen = true
	if g.aufelf.phase != _phase:
		_phase = g.aufelf.phase
		_melden("auf elf, Abschnitt %d" % _phase)
	return false

func _melden(was: String) -> void:
	var g := welt.schichtwelt.graben
	var arbeit := 0.0
	for b in g.tuerme.liste:
		arbeit += b.arbeit
	print("KRAM %-9s: %.0fs %s | Arbeit %.2f spielen %d Stufe %d | Boxen %s | Koffer %s | Ereignis %d dunkel %s geschoben %.2f | Raste %d Schläge %.0f | durch %s | Schlag %.1f | %s" % ["gastgeber" if chef else "gast", _uhr, was, arbeit, g.tuerme.spielend(), g.stufe, welt.schichtwelt.druck.boxen.liste.map(func(q: Variant) -> Vector3: return q.ort.snappedf(0.1)), welt.koffer.koffer.map(func(q: Variant) -> Vector2: return q.ort.snappedf(0.1)), g.ereignisse.art, g.still(), g.ereignisse._schiebt, g.aufelf._raste, g.aufelf.schlaege, Spiel.stand.unten_offen(), Klang.takt.schlag(), welt.spieler.values().map(func(s: Spieler) -> Vector3: return s.ort.snappedf(0.5))])
