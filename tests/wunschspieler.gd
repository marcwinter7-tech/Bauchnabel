class_name Wunschspieler
extends RefCounted
## Erfüllt die Wünsche vom Schwarzen Brett so, wie es ein Mensch täte: hinlaufen, richtige Taste. Gehört zum automatischen Spieler.

## Diese nimmt er im langen Lauf an, die übrigen kosten mehr Geschick als Zeit
const NIMMT := ["brunnen", "schule", "laterne", "foto", "umzug", "ausreisser", "wettsaugen"]
const GEDULD_S := 100.0

var auto: Autospieler
var arten: Array = NIMMT
var _uhr := 0.0
var _nr := -1
var _tankt := false
var _klavier := Vector3.INF           # wo es zuletzt vorankam
var _steht := 0.0
var _lass: Array[int] = []            # aufgegeben

func _init(a: Autospieler) -> void:
	auto = a

## true = dieses Bild gehört dem Wunsch
func schritt(dt: float) -> bool:
	var b := auto.welt.schichtwelt.brett if auto.welt.schichtwelt else null
	auto.welt.ich.steuerung.blasen = false
	if b == null or not b.offen() or not auto.welt.ich.im_nabel():
		return false
	var z := b._von(_nr)
	if z.is_empty() or _uhr > GEDULD_S:
		if not z.is_empty():
			_lass.append(_nr)
		_nr = -1
		_uhr = 0.0
		for q: Dictionary in b.zettel:
			if q["art"] in arten and int(q["nr"]) not in _lass:
				_nr = q["nr"]
				break
		return false
	_uhr += dt
	return _tun(z, dt)

func _tun(z: Dictionary, dt: float) -> bool:
	var sp := auto.welt.ich
	var st := sp.steuerung
	var o: Vector3 = z["ort"]
	var weg := Vector2(o.x - sp.ort.x, o.z - sp.ort.z).length()
	match z["art"]:
		"brunnen":
			var platz := Vector3(sp.ort.x, 0, sp.ort.z).normalized() * 3.7 + Vector3.UP * o.y # ohne die Höhe suchte er den Brunnen ganz oben
			if weg < 4.6 or _geh(platz, dt, 0.8):
				auto._schau(o + Vector3.UP, dt)
				st.blasen = true
		"laterne":
			_geh(o, dt, 0.5)
		"foto":
			_geh(o, dt, 1.6)
		"schule":
			_geh(z["ziel"] if int(z.get("traegt", 0)) != 0 else o, dt, 0.5)
		"umzug":
			if o.distance_to(_klavier) > 0.4:
				_klavier = o
				_steht = 0.0
			_steht += dt
			if weg > 7.5 or _steht > 5.0: # hängt es an einem Haus, holt er es dort ab
				_geh(o, dt, 1.8 if _steht > 5.0 else 5.0)
				if weg < 3.0: _steht = 0.0
			elif weg < 6.0:
				_geh(z["ziel"], dt, 0.5)
		"ausreisser":
			if _geh(o, dt, 1.4) or sp.ort.distance_to(o) < 2.3:
				st.benutzen_neu = true
		"wettsaugen":
			if z.has("uhr"):
				return false # einfach weiter saugen, so schnell es geht
			if _geh(o, dt, 2.6):
				st.benutzen_neu = true
		"oma", "schlafende":
			var soll: String = z["werkzeug"] if z["art"] == "oma" else "harke"
			if sp.werkzeug != soll and fmod(_uhr, 0.3) < dt:
				st.werkzeug = 2
			var kr := auto.welt.schichtwelt.brocken
			var k := int(z["kruste"])
			if kr.ort(k).distance_to(sp.auge()) - kr.groesse(kr.liste[k]) > 3.6:
				_geh(kr.ort(k), dt)
			else:
				auto._schau(kr.ort(k), dt)
				st.saugen = sp.werkzeug == soll
		"hochzeit":
			if sp.werkzeug != "sauger":
				st.werkzeug = 1
			if _leer():
				return false
			if weg > 6.0:
				_geh(o, dt, 5.0)
			else:
				st.schiessen = auto._schau(o + Vector3.UP * 3.0, dt) < 0.15
		"bruecke":
			if weg > 3.0:
				_geh(o, dt, 2.0)
			elif auto._schau(Vector3(0, sp.auge().y - 2.0, 0), dt) < 0.1 and fmod(_uhr, 1.0) < dt:
				st.trichter_neu = true
				st.rutschen = true
		"konzert":
			if sp.werkzeug != "sauger":
				st.werkzeug = 1
			if _leer():
				return false
			if weg > 9.0:
				_geh(o, dt, 8.0)
			else:
				auto._schau(o + Vector3.UP * 2.0, dt)
				st.schiessen = Auftraege.im_takt(auto.welt.schichtwelt.brett.takt(), Brett.SCHLAG_S * 2.0, 0.06)
	return true

## Auf den Terrassen geht es nur über die Treppen hinauf, hinunter springt man.
func _geh(ziel: Vector3, dt: float, bis := 0.5) -> bool:
	var o := auto.welt.ich.ort
	var ich := _stufe(o)
	if _stufe(ziel) < ich or _stufe(ziel) == 0:
		return auto._geradeaus(ziel, dt, bis)
	var w := atan2(o.x, o.z)
	if _stufe(ziel) == ich:
		if absf(angle_difference(w, atan2(ziel.x, ziel.z))) < 0.22:
			return auto._geradeaus(ziel, dt, bis)
		_rundherum(ich, atan2(ziel.x, ziel.z), dt)
		return false
	var best := INF
	var q: Array = []
	for r: Array in Look.RAMPEN:
		if is_equal_approx(r[0], Look.STADTKANTEN[ich]) and absf(angle_difference(w, r[1])) < best:
			best = absf(angle_difference(w, r[1]))
			q = r
	var hin := Vector3(sin(q[1]), 0, cos(q[1]))
	var quer := absf(o.dot(Vector3(hin.z, 0, -hin.x)))
	if quer < 0.9 and o.dot(hin) > float(q[0]) - 3.4:
		_los(hin * (float(q[0]) + 2.4), dt)
	elif ich > 0 and best > 0.12:
		_rundherum(ich, q[1], dt)
	elif ich > 0:
		_los(hin * (float(q[0]) - 2.9), dt)
	else:
		var fuss := hin * (float(q[0]) - 2.7)
		auto._geradeaus(Vector3(fuss.x, o.y, fuss.z), dt, 0.3)
	return false

## Auf der Terrasse ist vor den Häusern nur ein schmaler Weg
func _rundherum(stufe: int, w: float, dt: float) -> void:
	var o := auto.welt.ich.ort
	var jetzt := atan2(o.x, o.z)
	var n := jetzt + clampf(angle_difference(jetzt, w), -0.16, 0.16)
	_los(Vector3(sin(n), 0, cos(n)) * (float(Look.STADTKANTEN[stufe - 1]) + 0.75), dt)

func _los(p: Vector3, dt: float) -> void:
	if auto._schau(Vector3(p.x, auto.welt.ich.auge().y - 0.4, p.z), dt) < 0.5:
		auto.welt.ich.steuerung.laufen = Vector2(0, 1)

func _stufe(p: Vector3) -> int:
	return clampi(roundi((p.y - Brett.GRUND - 0.8) / 4.0), 0, 3)

## Erst wieder ordentlich vollsaugen, nicht für jede einzelne Fluse zurücklaufen
func _leer() -> bool:
	var voll := auto.welt.ich.tank.menge / maxf(1.0, auto.welt.ich.saugen.tankgroesse())
	_tankt = voll < 0.25 if _tankt else voll <= 0.0
	return _tankt
