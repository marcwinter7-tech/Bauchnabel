class_name KoopKram16
extends RefCounted
## Schicht 16 zu zweit: Beide kurbeln den Wurm an verschiedene Waben, der Gast dreht die Platte um und nimmt die Kassette,
## danach die Schleife mit allem Drum und Dran. Beide schreiben nach jedem Schritt eine Zeile. Zahlen und Orte müssen zusammenpassen.

const KNOEPFE: Array[String] = ["beutel_ohne_boden", "gegenmelodie", "notenfaenger", "taktlose_milben", "gaensehaut", "stagehand_sprung", "goldene_schallplatte", "dauerschleife", "ohrwurmkur"]
const PLAN: Array[float] = [3.0, 6.0, 18.0, 20.0, 24.0, 30.0, 34.0, 60.0, 92.0, 116.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _melde := 0.0

func schritt(dt: float) -> bool:
	var h := welt.schichtwelt.wurmhoehle
	var ich := welt.ich
	_uhr += dt
	if h and stufe >= 2 and stufe not in [3, 4, 5, 6]:
		_melde -= dt
		if _melde <= 0.0 and h.kurbelbar():
			_melde = 0.25
			h.kurbeln_melden(h.schleife._punkt(h.schleife.weg + 5.0) if h.schleife.offen() else h.waben.ort(3 if chef else 20), 0.25, 1.0)
	if not chef and h and h.schleife.stand == Wurmschleife.S.ZIEHEN:
		var e := h.schleife._mitte() + Wurmschleife.FORM[15]
		ich.ort = Vector3(e.x, ich.ort.y, e.z)
		h.schleife.benutzen()
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				var o := Vector3(3.0 if chef else -3.0, 0, 10.0)
				ich.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z), o.z)
				return true
			2: _melden("gekauft")
			3: _melden("zu zweit gekurbelt")
			4:
				if not chef: Spiel.platte_wenden()
				else: h.ereignisse._starten.rpc(Wurmereignisse.E.REFRAIN)
			5:
				_melden("Platte und Refrain")
				if chef:
					h.ereignisse._starten.rpc(Wurmereignisse.E.NICHTS)
					h.ereignisse._kassette_faellt.rpc(Vector3(-3.0, 0, 9.0))
			6:
				if not chef:
					ich.ort = Vector3(-3.0, ich.ort.y, 9.5)
					h.ereignisse.benutzen()
			7:
				_melden("Kassette")
				if chef: # genug geräumt für die Schleife
					var l := Spiel.stand.lage()
					l["geraeumt"] = maxf(float(l["geraeumt"]), float(l["noetig"]))
			8: _melden("Schleife")
			9: _melden("Ziehen und Luft")
			10: _melden("im Glas")
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var h := sw.wurmhoehle
	if h == null:
		print("KRAM %-9s: %.0fs %s | keine Höhle" % ["gastgeber" if chef else "gast", _uhr, was])
		return
	print("KRAM %-9s: %.0fs %s | Lage %.1f Kopf %s Hinten %s | Waben %.2f | Platte %s | Ereignis %d Kassette %d | Schleife %d Weg %.0f | offen %s Finale %d" % ["gastgeber" if chef else "gast", _uhr, was, h.gang.lage, h.kopf().snappedf(0.1), h.hinterteil().snappedf(0.1),
		h.waben.liste.reduce(func(a: float, b: Brocken.Berg) -> float: return a + b.arbeit, 0.0), Schallplatte.laeuft(Spiel.stand), h.ereignisse.art, h.ereignisse.kassette, h.schleife.stand, h.schleife.weg, Spiel.stand.unten_offen(), welt.finale.bild])
