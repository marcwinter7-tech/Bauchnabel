class_name KoopKram6
extends RefCounted
## Schicht 6 zu zweit: Karte teilen, graben, am Großfund ziehen, trommeln, Maus fangen, versteigern. Der Gast macht alles, der Gastgeber hilft nur am Seil.
## Beide schreiben nach jedem Schritt eine Zeile, die Zahlen müssen gleich sein.

const KNOEPFE: Array[String] = ["roentgenbrille", "angelhaken", "muenzkanone", "walfischmaul", "greifstrahl", "schatzkarte", "deo_rakete", "schwungspeicher", "doppelter_boden", "bauchtrommel", "versteigerung", "schrubbis_spuernase"]
const PLAN: Array[float] = [3.0, 5.0, 8.0, 14.0, 26.0, 44.0, 56.0, 60.0, 66.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _druck := 0.0
var _gehauen := 0
var _legte := false

## true = jetzt die Knöpfe für alle setzen
func schritt(dt: float) -> bool:
	var sw := welt.schichtwelt
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.benutzen_neu = false
	st.saugen = false
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		_legte = false
		match stufe:
			1: return true
			2:
				_melden("gekauft")
				if chef:
					sw.trommel._aufstellen()
					for k in 3:
						sw.kartenteil_legen.rpc(k, 2.0 + 2.5 * k, 9.0)
				else:
					sw.trommel._aufstellen()
			3: _melden("Karte")
			4: _melden("Kreuz")
			5: _melden("Schatz da")
			6:
				_melden("geborgen")
				if not chef and not Spiel.stand.angebote.is_empty(): Spiel.versteigern()
				if chef: sw.trommel.wartet = 0.0
			7: _melden("getrommelt")
			8:
				if chef: sw.maus._springt.rpc(3.0, 10.0, 0.0)
			9: _melden("Maus")
	match stufe:
		2: # der Gast holt zwei Stücke, der Gastgeber eines
			var k := 0 if chef else (1 if _uhr < 6.5 else 2)
			ich.ort = Vector3(2.0 + 2.5 * k, welt.gelaende.hoehe(2.0 + 2.5 * k, 9.0), 9.0)
		4:
			if not chef and sw.karte.kreuz.is_finite() and sw.gross.art == "":
				ich.ort = Vector3(sw.karte.kreuz.x, welt.gelaende.hoehe(sw.karte.kreuz.x, sw.karte.kreuz.y), sw.karte.kreuz.y)
				sw.kreuz_graben.rpc()
		5: # im Takt ziehen, jeder an einem anderen Seil
			if sw.gross.liegt():
				var k := 0 if chef else 1
				_druck += dt
				var takt := float(Hauruck.zahlen(Spiel.bal)["takt_s"])
				sw.seil_haelt.rpc(k)
				if _druck > takt:
					_druck -= takt
					sw.seil_ruck.rpc(k, true)
		6:
			var t := sw.trommel
			if not chef:
				ich.ort = t._ort + Vector3(1.6, 0.0, 0.0)
				if t.bereit() and not _legte:
					_legte = true
					t.beginnen()
				if t.laeuft():
					var takt := float(t._zahlen()["takt_s"])
					st.saugen = absf(t._t / takt - roundf(t._t / takt)) * takt < 0.05
		8:
			if not chef and sw.maus.da:
				ich.ort = Vector3(sw.maus.ort.x, welt.gelaende.hoehe(sw.maus.ort.x, sw.maus.ort.z), sw.maus.ort.z)
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var g := sw.gross
	var s := Spiel.stand
	print("KRAM %s: %.0fs %s | Karte %s Kreuz %s graben %.2f | Fund '%s' zug %.2f frei %s | Trommel wartet %.0f läuft %s Treffer %d | Maus da %s | Angebote %d Auktionen %d | Funde %d | Geld %.0f" % ["gastgeber" if chef else "gast", _uhr, was, sw.karte.besitz, sw.karte.kreuz.snapped(Vector2.ONE * 0.1) if sw.karte.kreuz.is_finite() else "-", sw.karte.gegraben, g.art, g.zug, g.frei_seit >= 0.0, sw.trommel.wartet, sw.trommel.laeuft(), sw.trommel._getroffen.size(), sw.maus.da, s.angebote.size(), s.auktionen.size(), s.funde.size(), s.geld])
