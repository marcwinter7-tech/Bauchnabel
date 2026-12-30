class_name KoopKram7
extends RefCounted
## Schicht 7 zu zweit: Der Gast pfeift, reitet, erfüllt einen Wunsch, feilscht, tauscht am Basar, schickt Mineure los, fährt Seilbahn und sammelt Flugpost ein.
## Beide schreiben nach jedem Schritt eine Zeile. Zahlen und Orte müssen zusammenpassen.

const KNOEPFE: Array[String] = ["milbenpfeife", "auftraege", "zunft_der_traeger", "zunft_der_graeber", "zunft_der_haendler", "reitmilbe", "milbenbahn", "basar", "kitzelchor", "milbenmuehle", "nachtschicht", "flugpost"]
const PLAN: Array[float] = [3.0, 5.0, 8.0, 11.0, 14.0, 17.0, 19.0, 22.0, 25.0, 33.0, 36.0, 39.0, 41.0]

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
	var ich := welt.ich
	var volk := welt.volk
	_uhr += dt
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				Spiel.stand.umbauten.append("milben_mineure")
				Spiel.stand.funde = {"wuerfel": 12, "hemdknopf": 3}
				if chef:
					Spiel.stand.milben = 80.0
				return true
			2:
				_melden("gekauft")
				if not chef:
					ich.ort = Vector3(-6.0, -96.0, 0.5)
					volk.pfiff.rpc(ich.id, 0, (sw.brocken as Kruste).ort(3), 3)
			3:
				_melden("Pfiff")
				if not chef: welt.reitmilbe.rufen()
			4:
				if not chef: welt.reitmilbe.aufsteigen()
			5:
				_melden("reitet")
				if not chef:
					welt.reitmilbe.absteigen(false)
				else:
					for z: Dictionary in sw.brett.zettel.duplicate():
						sw.brett._weg.rpc(int(z["nr"]), false)
					sw.brett.neu_in = 9999.0
					sw.brett.fertig = 100
					sw.brett.aufhaengen("brunnen")
			6:
				_melden("Wunsch hängt")
				if not chef and not sw.brett.zettel.is_empty():
					for i in 60:
						sw.brett.mitmachen.rpc(int(sw.brett.zettel[0]["nr"]), 2.0)
				if chef: Spiel.fund_auszahlen(1.0e12, "geige")
			7:
				_melden("Wunsch erfüllt, Fund liegt")
				if not chef: Spiel.einschlagen()
			8:
				_melden("gefeilscht")
				if not chef: Spiel.basar("knopf")
			9:
				_melden("getauscht")
				if not chef:
					volk.mineure_los.rpc(ich.auge(), (sw.brocken as Kruste).ort(5))
					var m: Vector3 = welt.seilbahn._masten()[0]
					ich.ort = Vector3(m.x + 1.5, welt.gelaende.hoehe(m.x + 1.5, m.z + 1.5), m.z + 1.5)
					welt.seilbahn._einsteigen(0)
			10: _melden("Seilbahn")
			11:
				_melden("Seilbahn weiter")
				if not chef: welt.seilbahn.aussteigen()
				if chef: volk.post.verstreuen()
			12:
				_melden("Flugpost liegt")
				if not chef and not Spiel.stand.post.is_empty():
					var f: Array = Spiel.stand.post[0]
					ich.ort = Vector3(f[1] + 0.5, welt.gelaende.hoehe(f[1] + 0.5, f[2]) + 0.2, f[2])
			13: _melden("Post geholt")
	ich.steuerung.laufen = Vector2(0, -1) if stufe == 4 and not chef else Vector2.ZERO
	return false

func _melden(was: String) -> void:
	var s := Spiel.stand
	var g := _gast()
	var t: Reitmilbe.Tier = welt.reitmilbe.tiere.get(g)
	var sw := welt.schichtwelt
	var p: Milbenvolk.Trupp = welt.volk.pfiffe.get(g)
	print("KRAM %-9s: %.0fs %s | Milben %.0f Licht %d Pfiff %s | Gast %s | Milbe %s %s | Brett %s Knöpfe %d | Angebote %d Funde %d Basar %s | Bahn %.1f Trupps %d | Post %d | Geld %.0f" % ["gastgeber" if chef else "gast", _uhr, was, s.milben, s.haus_licht.size(), p.haus if p else -1, (welt.spieler[g] as Spieler).ort.snappedf(0.1), t.ort.snappedf(0.1) if t else "-", t.geritten if t else "-", sw.brett.zettel.map(func(z: Dictionary) -> String: return str(z["art"])), s.perlmutt, s.angebote.size(), s.funde.values().reduce(func(a: int, b: int) -> int: return a + b, 0), s.basar.get("angebot", {}), welt.seilbahn._weg, welt.volk.find_children("*", "Mineurtrupp", true, false).size(), s.post.size(), s.geld])
