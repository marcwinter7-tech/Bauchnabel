class_name KoopKram15
extends RefCounted
## Schicht 15 zu zweit: Der Gast leuchtet ein Nest an, führt den Schwarm zum Trichter, zündet die Rakete, surft, trägt das Kind heim und lockt am Schluss die Große Motte.
## Beide schreiben nach jedem Schritt eine Zeile. Zahlen und Orte müssen zusammenpassen.

const KNOEPFE: Array[String] = ["fanclub", "backgroundchor", "mottenlampe", "essensstaende", "glutkern", "feuerwerk", "crowdsurfen", "zahme_motten", "buehnenpass"]
const PLAN: Array[float] = [3.0, 5.0, 24.0, 30.0, 36.0, 42.0, 48.0, 52.0, 60.0, 64.0, 72.0, 78.0, 125.0, 175.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _nest := -1

func _gast() -> int:
	for id: int in welt.spieler:
		if id != 1:
			return id
	return 0

func _zu(ziel: Vector3) -> void:
	var d := ziel - welt.ich.auge()
	welt.ich.gier = atan2(-d.x, -d.z)
	welt.ich.nick = atan2(d.y, Vector2(d.x, d.z).length())

## Das nächste hängende Nest vor der Garderobe, bei beiden dasselbe
func _suchen() -> int:
	var n := welt.schichtwelt.brocken as Mottennester
	var best := INF
	var wer := -1
	for k in n.liste.size():
		var o := n.ort(k)
		var weit := Vector2(o.x - 5.0, o.z - 8.0).length()
		if n.liste[k].frei and n.liste[k].rest > 0.0 and weit < best:
			best = weit
			wer = k
	return wer

func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var f := sw.festplatz
	var ich := welt.ich
	_uhr += dt
	if not chef:
		ich.steuerung.saugen = false
		ich.steuerung.rutschen = false
		ich.steuerung.laufen = Vector2.ZERO
		match stufe:
			2: # leuchten
				ich.werkzeug = "mottenlampe"
				if _nest >= 0:
					var o := sw.brocken.ort(_nest)
					ich.ort = Vector3(o.x + 2.5, welt.gelaende.hoehe(o.x + 2.5, o.z + 2.5), o.z + 2.5)
					_zu(o)
				ich.steuerung.saugen = true
			3: # den Schwarm zum Trichter ziehen
				ich.ort = Vector3(1.5, welt.gelaende.hoehe(1.5, 9.0), 9.0)
				_zu(Vector3(sw.trichter.liste[0].x, ich.auge().y - 1.0, sw.trichter.liste[0].z))
				ich.steuerung.saugen = _uhr < PLAN[2] + 4.5
			6: # surfen
				_zu(Vector3(-8.0, ich.auge().y, 2.0))
				ich.steuerung.laufen = Vector2(0, 1)
				ich.steuerung.rutschen = _uhr > PLAN[5] + 0.3
			12, 13: # die Große Motte locken
				ich.werkzeug = "mottenlampe"
				if f.motte.phase == GrosseMotte.P.SITZT or f.motte.phase == GrosseMotte.P.TANZ:
					ich.ort = Vector3(0, welt.gelaende.hoehe(0, 9.0), 9.0)
					_zu(Vector3(sin(_uhr * 0.7) * 6.0, ich.auge().y + 1.0, 0.0))
					ich.steuerung.saugen = true
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				ich.ort = Vector3(4.0 if chef else 6.0, welt.gelaende.hoehe(4.0, 8.0), 8.0)
				return true
			2:
				_nest = _suchen()
				_melden("gekauft")
			3: _melden("Nest angeleuchtet")
			4: _melden("Schwarm geführt")
			5:
				if not chef: welt.schichtwelt.rakete.zuenden()
			6: _melden("Rakete")
			7:
				_melden("La Ola")
				if chef: f.ereignisse._starten.rpc(Festivalereignisse.E.KIND, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)
			8:
				if not chef: f.ereignisse.kind_nehmen.rpc()
			9:
				_melden("Kind getragen")
				if chef: f.ereignisse._kind_daheim.rpc()
			10:
				if not chef: f.garderobe_oeffnen.rpc()
			11: _melden("Kind daheim, Garderobe")
			12:
				if chef: f.motte._beginnt.rpc()
			13: _melden("Große Motte")
			14: _melden("Schluss")
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	if sw == null or sw.festplatz == null:
		print("KRAM %-9s: %.0fs %s | schon eine Schicht tiefer: %d" % ["gastgeber" if chef else "gast", _uhr, was, Spiel.stand.schicht_nr])
		return
	var f := sw.festplatz
	var n := sw.brocken as Mottennester
	print("KRAM %-9s: %.0fs %s | Nest %d Arbeit %.2f Rest %.0f | geführt %d abgelegt %d nah %d | Rakete %d | surft %s | Kind %d | Versteck %s | Nester übrig %d | Garderobe %s | Motte %d Runde %.2f | lose %d | Abend %.2f" % ["gastgeber" if chef else "gast", _uhr, was, _nest, n.liste[_nest].arbeit if _nest >= 0 else 0.0, n.liste[_nest].rest if _nest >= 0 else 0.0, f.zug.fliegen(), f.zug.abgelegt, f.zug.abgelegt_nah, sw.rakete.gezuendet, welt.surfen.reiter.size(), f.ereignisse.kind, f.ereignisse.versteck.is_finite(), n.liste.reduce(func(a: int, b: Brocken.Berg) -> int: return a + int(b.rest > 0.0), 0), f._tuer_auf, f.motte.phase, f.motte.runde, welt.fusselfeld.lose, f.abend])
