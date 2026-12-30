class_name KoopKram17
extends RefCounted
## Schicht 17 zu zweit: Beide falten denselben Schrank, der Gast stellt den Wecker, ruft das Umdrehen, hebt mit ab, nimmt eine Erinnerung.
## Am Schluss legen beide die Hand auf den Schalter und segeln hinunter. Zahlen müssen auf beiden Seiten zusammenpassen.

const KNOEPFE: Array[String] = ["schwarzes_loch_im_beutel", "staubfaenger", "kissenschlacht", "wecker", "erinnerungsstuecke", "schlafwandler"]
const PLAN: Array[float] = [2.0, 4.0, 14.0, 24.0, 27.0, 37.0, 47.0, 74.0, 78.0, 80.0, 83.0, 92.0, 126.0]
const SCHRANK := 8

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _kipp := 0.0
var _tief := 0.0

func _hin(x: float, z: float) -> void:
	welt.ich.ort = Vector3(x, welt.gelaende.hoehe(x, z), z)
	welt.ich.tempo = Vector3.ZERO

func schritt(dt: float) -> bool:
	var zi := welt.schichtwelt.zimmer
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.saugen = false; st.benutzen = false; st.benutzen_neu = false; st.werkzeug = 0; st.schiessen = false
	_kipp = maxf(_kipp, maxf(absf(ich.kippen), absf(ich.schunkeln)))
	_tief = minf(_tief, ich.ort.y)
	if Spiel.bin_gastgeber():
		if stufe < 3:
			zi.ereignisse.wecker_in = 60.0
		welt.traeume.bis = 100.0
	match stufe:
		2, 3: # beide mit dem Beutel am selben Schrank
			st.werkzeug = 2 if ich.werkzeug != "beutel" else 0
			ich.blicke_zu(zi.moebel().ort(SCHRANK))
			st.saugen = true
		6:
			if not chef and zi.ereignisse.rufbar():
				zi.ereignisse._gerufen.rpc(Vector3.RIGHT)
		7:
			st.benutzen = zi.ereignisse.art == Zimmerereignisse.E.TELEFON
		11, 12:
			if zi.auszug.phase == Auszug.P.SCHALTER and (not chef or _uhr > 100.0): # der Gastgeber kommt später dazu
				_hin(zi.auszug.schalter_ort().x + (1.0 if chef else 1.6), 3.0)
				st.benutzen = true
				st.benutzen_neu = true
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1:
				_hin(0.4 if chef else 1.8, 1.0)
				return true
			2: _melden("gekauft")
			3: _melden("beide falten")
			4:
				_melden("Schrank")
				if not chef:
					zi.ereignisse._wecker_stellen.rpc()
					zi.kissen._platzt.rpc(1)
			5: _melden("Wecker, Kissen")
			6:
				_kipp = 0.0
			7:
				_melden("dreht sich")
				_hin(1.4 if chef else 2.4, -5.0)
				if chef:
					zi.ereignisse._vorbei()
					zi.ereignisse._starten.rpc(Zimmerereignisse.E.TELEFON, Vector3.ZERO)
			8:
				_melden("telefoniert")
				if chef: zi.erinnerungen._zeigen.rpc(4)
			9:
				if not chef: zi.erinnerungen._nehmen.rpc(4)
			10:
				_melden("Erinnerung")
			11:
				if chef: Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
				_hin(-6.0 if chef else -5.0, 3.0)
			12: _melden("leer")
			13: _melden("unten durch")
	return false

func _melden(was: String) -> void:
	var sw := welt.schichtwelt
	var zi := sw.zimmer
	var m := zi.moebel()
	var b: Brocken.Berg = m.liste[SCHRANK]
	print("KRAM %-9s: %.0fs %s | Schrank %.2f Rest %.2f | weg %d | Beutel draußen %s | Kissen %s | Ereignis %d | gekippt %.0f | Telefon %s | Erinnerungen %s | Auszug %s Hände %d | tiefste Stelle %.0f" % ["gastgeber" if chef else "gast", _uhr, was, b.arbeit, b.rest / m.voll, m.liste.filter(func(q: Brocken.Berg) -> bool: return q.rest <= 0.0).size(), welt.spieler.keys().map(func(id: int) -> bool: return sw.beutelwerk.hat(id)), zi.kissen._weg.map(func(w: float) -> bool: return w > 0.0), zi.ereignisse.art, rad_to_deg(_kipp), Spiel.stand.groesster.get("telefon", false), Erinnerungen.gehoert(), Auszug.P.keys()[zi.auszug.phase], zi.auszug._haende.size(), _tief])
