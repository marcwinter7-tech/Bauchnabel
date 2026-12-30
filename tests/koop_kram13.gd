class_name KoopKram13
extends RefCounted
## Schicht 13 zu zweit: Beide haften am Ring, singen im Akkord, fahren Riesenrad, schießen die Glocke an und läuten.
## Orte stehen in Ringkoordinaten ohne die Drehung, dann müssen sie in beiden Programmen gleich sein, auch mitten in der Fahrt.

const KNOEPFE: Array[String] = ["stimmgabel", "magnetschuhe", "rostregen", "kletterseilschaft", "rostfresser", "gravur", "glockenschlag", "ohrlaeppchen_echo"]
const PLAN: Array[float] = [3.0, 6.0, 10.0, 16.0, 19.0, 24.0, 26.0, 36.0, 40.0, 44.0, 48.0]

var welt: Welt
var chef := false
var stufe := 0
var _uhr := 0.0
var _bauch := -1
var _laut := false

func schritt(dt: float) -> bool:
	var p := welt.schichtwelt.piercing
	var ich := welt.ich
	var st := ich.steuerung
	_uhr += dt
	st.laufen = Vector2.ZERO
	st.saugen = false
	st.springen = false
	st.benutzen = false
	if stufe < PLAN.size() and _uhr > PLAN[stufe]:
		stufe += 1
		match stufe:
			1: return true
			2:
				ich.werkzeug = "stimmgabel"
				ich.ring.haften(0.35 if chef else -0.35, PI, false) # beide kopfüber innen am oberen Bogen
			3:
				_melden("kopfüber")
				_bauch = 0 if chef else 1
			4:
				_melden("Akkord")
				_bauch = -1
				ich.ring.haften(-0.6 if chef else -0.9, PI * 0.5, false)
			5: if chef: p.ereignisse._starten.rpc(Ringereignisse.E.RAD)
			6: _melden("mitten im Riesenrad")
			7: _melden("zwei Sekunden später")
			8:
				_melden("nach dem Riesenrad")
				if not chef: st.springen = true
			9:
				_melden("Gast springt ab")
				if not chef: welt.glocke._schlagen(p.rost.ort_metall(0))
			10:
				_melden("Glocke")
				if chef: p.laeuten._beginnt.rpc()
				ich.ring.loesen(Vector3.ZERO)
				ich.ort = Vector3(-4.0, welt.gelaende.hoehe(-4.0, 1.0) + 0.1, 1.0 if chef else -1.0)
			11: _laut = true
	if _bauch >= 0 and p.baeuche.size() > _bauch: # der Bauch wandert, also hinterher
		var q := p.rost.ring[p.baeuche[_bauch]] if p.rost.am_ring(p.baeuche[_bauch]) else Vector2.ZERO
		if p.bauch_bei(ich.gabel.ziel) != _bauch:
			ich.ring.haften(q.x + p.rost.dreh + 0.12, q.y, false)
		ich.blicke_zu(p.rost.ort(p.baeuche[_bauch]))
		st.saugen = true
	var l := p.laeuten
	if _laut and l.phase == Laeuten.P.PENDELT:
		var t := l._bis_umkehr()
		st.benutzen = not chef and t > -1.2 and t < 0.0
	if _laut and l.phase != _phase:
		_phase = l.phase
		_melden("Läuten Abschnitt %d" % l.phase)
	return false

var _phase := -1

func _melden(was: String) -> void:
	var p := welt.schichtwelt.piercing
	var t := ""
	var ids := welt.spieler.keys()
	ids.sort()
	for id: int in ids:
		var s: Spieler = welt.spieler[id]
		var l := Piercing.lage(Spiel.bal, s.ort)
		var o := s.ring.lage.y.rotated(Vector3.FORWARD, -p.rost.dreh)
		t += " | %s %s w %.2f v %.2f über %.2f oben %s" % ["Chef" if id == 1 else "Gast", "haftet" if s.ring.an else "steht", wrapf(l[0] - p.rost.dreh, -PI, PI), l[1], l[2], o.snappedf(0.1)]
	var rest := 0.0
	for b in p.rost.liste:
		rest += b.rest + b.arbeit
	var klingt := p.gabeln.values().filter(func(g: Piercingring.Gabel) -> bool: return p.klingt(g))
	print("KRAM %-9s: %.0fs %s | dreh %.2f Rest %.1f Bäuche %s | klingen %d Akkord %s | Glocke %d | Stöße %d sauber %.2f%s" % ["gastgeber" if chef else "gast", _uhr, was, p.rost.dreh, rest, p.baeuche, klingt.size(), klingt.any(func(g: Piercingring.Gabel) -> bool: return p.akkord(g)), welt.glocke.schlaege, p.laeuten.stoesse, p.rost.sauber(), t])
