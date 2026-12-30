class_name Staubdecke
extends Decke
## Sternstaub und kleine Monde: feste Plätze in langen Strömen, die langsam durch den Raum ziehen. Es gibt so viel, wie die Schicht
## lose hergibt: Ist weniger da, bleiben Plätze leer, ist mehr da (zu mehreren), wächst auf manchen etwas nach.

const STROEME := 9
const NACH_S := 20.0
const ZIEHT := 0.0012                 # Anteil der Bahn je Sekunde
const JE_BILD := 260
const NAH := 20.0
const GANZ_NAH := 7.0                 # diese rücken jedes Bild, die übrigen nahen jedes vierte

var runden := PackedByteArray()       # so oft gibt es auf diesem Platz etwas
var flut := 0.0                       # Gezeiten: 0 bis 1
var flut_zu := Vector3.ZERO
var _staub := 0
var _dreh_uhr := 0.0
var _reihum := 0
var _nah: PackedInt32Array = []
var _vorn := 0                        # so viele davon sind ganz nah
var _viertel := 0
var _in_nah := {}
var _nah_uhr := 0.0
var _versatz := PackedVector3Array()
var _groessen := PackedFloat32Array()
var _uhrzeit := 0.0

## flocken = so viele Flocken liegen in dieser Schicht insgesamt lose herum
func legen(flocken: float, gesichert: String) -> void:
	var l := Spiel.bal.schicht(20)
	_staub = int(l["brocken"][0]["anzahl"])
	var monde := int(l["brocken"][1]["anzahl"])
	var je := float(l["brocken"][1]["flocken"])
	runden.resize(_staub + monde)
	runden.fill(0)
	var uebrig := roundi(flocken)
	while uebrig > 0:
		var war := uebrig
		for p in runden.size():
			var kostet := 1 if p < _staub else roundi(je)
			if uebrig >= kostet:
				runden[p] += 1
				uebrig -= kostet
		if war == uebrig:
			break
	zaehler.resize(runden.size())
	zaehler.fill(0)
	for p in mini(gesichert.length(), zaehler.size()):
		zaehler[p] = gesichert.unicode_at(p) - 48

func aufbauen(w: Welt, m: Masse, t: Thema) -> void:
	welt = w
	masse = m
	thema = t
	_feld = w.fusselfeld
	_feld.decke = self
	_flocke = Spiel.bal.flocke(t.nr)
	_wert = float(Spiel.bal.schicht(t.nr)["wert"])
	_gold_lesen()
	Spiel.werte_geaendert.connect(_gold_lesen)
	teil.resize(runden.size())
	teil.fill(-1)
	var z := RandomNumberGenerator.new()
	z.seed = 5020
	for p in runden.size():
		heim.append(Vector2(p % STROEME, fmod(p * 0.618034, 1.0)))
		var weit := 1.3 + 3.2 * z.randf() * z.randf() + (2.0 if p >= _staub else 0.0)
		_versatz.append(Vector3(z.randfn(), z.randfn(), z.randfn()).normalized() * weit)

## Wo dieser Platz gerade ist
func platz_ort(p: int) -> Vector3:
	var o := Sternstaub.strom(int(heim[p].x), heim[p].y + _uhrzeit * ZIEHT, Gelaende.ALL_R) + _versatz[p]
	var l := Vector2(o.x, o.z).length()
	if o.length() < 12.0: # um die Mühle herum ist frei
		o = o.normalized() * 12.0 if l > 0.1 else Vector3(12, 0, 0)
	return Gelaende.ALL_MITTE + o.limit_length(Gelaende.ALL_R - 1.5)

func _setzen(p: int, wachsen: bool) -> bool:
	if zaehler[p] >= runden[p]:
		return false
	_wuerfel.seed = p * 7919 + zaehler[p] * 104729 + thema.nr
	var mittel := p >= _staub
	_wuerfel.randf()
	var gold := _wuerfel.randf() < _gold
	var g := _wuerfel.randf_range(thema.groesse_mittel.x, thema.groesse_mittel.y) if mittel else _wuerfel.randf_range(thema.groesse.x, thema.groesse.y)
	var menge := _flocke * (float(Spiel.bal.schicht(20)["brocken"][1]["flocken"]) if mittel else 1.0)
	var wert := menge * _wert * (float(Spiel.bal.roh["goldfussel"]["wert_mal"]) if gold else 1.0)
	var farbe := Color(1.0, 0.62, 0.1) if gold else thema.farbe(_wuerfel)
	var i := _feld.decke_anlegen(platz_ort(p), g, menge, wert, farbe, Tank.art_fuer(4 if gold else (5 if mittel else 0), 20), KENNUNG + p * 1000 + zaehler[p] % 1000)
	if i < 0:
		return false
	teil[p] = i
	_platz_von[i] = p
	if wachsen:
		_bewegt[i] = [0.0, 0.0, 0.0]
	return true

func fuellen() -> void:
	for p in runden.size():
		_setzen(p, false)

func genommen(i: int) -> void:
	var p: int = _platz_von.get(i, -1)
	if p < 0:
		return
	_platz_von.erase(i)
	_bewegt.erase(i)
	teil[p] = -1
	zaehler[p] += 1
	welt.beifussel.dazu(_feld._ort[i], _feld._farbe[i], _feld._wer_saugt, Beifussel.je_teil(20, _feld._menge[i] / _flocke), _feld._groesse[i] * 0.4)
	if zaehler[p] < runden[p]:
		_leer.append([p, NACH_S])

func ausduennen(_r: float) -> void:
	pass

func klumpen() -> void:
	pass

func _process(dt: float) -> void:
	if masse == null:
		return
	dt = minf(dt, 0.05)
	_uhrzeit += dt
	_dreh_uhr += dt
	for q in mini(_leer.size(), 20):
		var e: Array = _leer.pop_front()
		e[1] -= dt * maxf(1.0, _leer.size() / 20.0)
		if e[1] > 0.0:
			_leer.append(e)
		else:
			_setzen(e[0], true)
	_nah_uhr -= dt
	var auge := welt.ich.auge()
	if _nah_uhr <= 0.0:
		_nah_uhr = 0.35
		_nah.clear()
		_in_nah.clear()
		_vorn = 0
		if _feld.gelaende.im_all(auge):
			for i in _feld.im_kegel(auge, Vector3.UP, NAH, -1.0):
				if _feld._z[i] == Fusselfeld.Z.DECKE:
					_nah.append(i)
					_in_nah[i] = true
					if _feld._ort[i].distance_to(auge) < GANZ_NAH:
						_vorn = _nah.size()
				if _nah.size() >= JE_BILD:
					break
	_viertel = (_viertel + 1) % 4
	for q in _nah.size():
		if q < _vorn or q % 4 == _viertel:
			_treiben(_nah[q], dt if q < _vorn else dt * 4.0)
	for q in JE_BILD / 4: # die fernen reihum, dort sieht man das Rücken nicht
		_reihum = (_reihum + 1) % teil.size()
		if teil[_reihum] >= 0:
			_treiben(teil[_reihum], 0.0)
	for i: int in _bewegt.keys():
		if not _in_nah.has(i):
			_treiben(i, dt)

func _treiben(i: int, dt: float) -> void:
	var p: int = _platz_von.get(i, -1)
	if p < 0 or _feld._z[i] != Fusselfeld.Z.DECKE:
		return
	var o := platz_ort(p)
	if flut > 0.0:
		o = o.lerp(flut_zu + _versatz[p] * 1.6, flut * (0.55 + 0.4 * fmod(p * 0.37, 1.0)))
	if _feld.planeten:
		o = _feld.planeten.schieben(o, _feld._groesse[i] * 0.5)
	var g := _feld._groesse[i]
	var b: Array = _bewegt.get(i, [])
	if not b.is_empty():
		b[2] += dt
		if b[2] < WACHSEN_S:
			g *= clampf(b[2] / WACHSEN_S, 0.02, 1.0)
		if b[1] > 0.01:
			o += Vector3(sin(b[2] * 47.0 + i), sin(b[2] * 39.0 + i * 2.0), sin(b[2] * 53.0 + i * 3.0)) * 0.09 * b[1]
			b[1] = maxf(0.0, b[1] - dt * 3.0)
		elif b[2] >= WACHSEN_S:
			_bewegt.erase(i)
	_feld._ort[i] = _feld._ort[i].lerp(o, 1.0 if dt == 0.0 else 1.0 - exp(-dt * 5.0))
	_feld._einsortieren(i)
	if dt > 0.0:
		_feld._dreh[i] = Basis(Vector3(0.399, 0.798, 0.449).normalized(), (0.25 + 0.3 * fmod(i * 0.17, 1.0)) * dt) * _feld._dreh[i]
	_feld._zeigen(i, _feld._dreh[i].orthonormalized().scaled(Vector3.ONE * g))

## Zum Speichern: je Platz eine Ziffer
func text() -> String:
	var t := PackedByteArray()
	for q in zaehler:
		t.append(48 + mini(q, 70))
	return t.get_string_from_ascii()
