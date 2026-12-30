class_name Kissenschlacht
extends Node3D
## Kissen im Haus: Drauftreten, und eine Federwolke trägt einen 9 m hoch und lässt einen sanft sinken. E hebt eines auf, die
## rechte Taste wirft es. Wer getroffen wird, sitzt kurz auf dem Hintern und lacht.

const ORTE := [Vector2(-6.6, -5.8), Vector2(6.4, 3.4), Vector2(1.2, -1.6), Vector2(-7.2, 1.4), Vector2(6.8, -1.2), Vector2(0.2, 6.2), Vector2(-12.6, 5.6)]
const NEU_S := 12.0
const HOECHSTENS := 3
const WURF := 19.0
const SITZT_S := 0.8
const SINKT := 2.6                       # so schnell fällt man in der Federwolke

var welt: Welt
var getragen := 0
var _bild: Array[Node3D] = []
var _weg: Array[float] = []              # Sekunden, bis es wieder da liegt
var _wuerfe: Array = []                  # [Bild, Ort, Tempo, wer]
var _feder := 0.0                        # Restzeit in der eigenen Wolke
var _sitzt := 0.0
var _wartet := 0.0
var geflogen := 0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Kissenschlacht"
	for k in ORTE.size():
		var n := _kissen(k)
		add_child(n)
		_bild.append(n)
		_weg.append(0.0)

static func _kissen(k: int) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = Moebelform.netz("kissen")
	m.material_override = Look.material("moebel")
	m.rotation.y = k * 1.3
	n.add_child(m)
	return n

func _an() -> bool:
	return Spiel.frei("kissenschlacht") and welt.schichtwelt.zimmer.raum.visible

func _ort(k: int) -> Vector3:
	return Vector3(ORTE[k].x, welt.standhoehe(ORTE[k].x, ORTE[k].y), ORTE[k].y)

func _nah() -> int:
	for k in ORTE.size():
		if _an() and _weg[k] <= 0.0 and welt.ich.ort.distance_to(_ort(k)) < 2.4:
			return k
	return -1

func aufforderung() -> String:
	if getragen > 0:
		return "Rechte Maustaste: Kissen werfen (%d)" % getragen
	return "E: Kissen nehmen.  Oder draufspringen!" if _nah() >= 0 else ""

func benutzen() -> bool:
	var k := _nah()
	if k < 0 or getragen >= HOECHSTENS:
		return false
	getragen += 1
	_genommen.rpc(k)
	Klang.spiele_flach("aufheben", 0.8)
	return true

@rpc("any_peer", "call_local", "reliable")
func _genommen(k: int) -> void:
	if k >= 0 and k < _weg.size():
		_weg[k] = NEU_S

@rpc("any_peer", "call_local", "reliable")
func _platzt(k: int) -> void:
	if k < 0 or k >= _weg.size():
		return
	_wolke(_ort(k) + Vector3.UP * 0.5)
	_weg[k] = NEU_S

## Kissen in der Hand, oder gerade eben eines geworfen
func haelt() -> bool:
	return getragen > 0 or _wartet > 0.0

func _wolke(o: Vector3) -> void:
	Klang.spiele("kissen_platzt_%d" % (randi() % 3), o)
	welt.effekte.zeigen("daunen", o)
	welt.effekte.zeigen("daunen", o + Vector3.UP * 0.8)

func _process(dt: float) -> void:
	var ich := welt.ich
	var auf := _nah()
	for k in ORTE.size():
		_weg[k] = maxf(0.0, _weg[k] - dt)
		_bild[k].visible = _an() and _weg[k] <= 0.0
		if _bild[k].visible:
			_bild[k].position = _ort(k) + Vector3.UP * welt.gelaende.versatz(ORTE[k].x, ORTE[k].y)
	if auf >= 0 and not ich.sitzt and not ich.gebunden and ich.tempo.y <= 0.5 and Vector2(ich.ort.x - ORTE[auf].x, ich.ort.z - ORTE[auf].y).length() < 1.25 and not ich.steuerung.benutzen:
		_platzt.rpc(auf)
		_hoch()
	_schweben(dt)
	_werfen(dt)
	_fliegen(dt)

## Die Federwolke trägt 9 m hoch
func _hoch() -> void:
	var z: Dictionary = Schlafzimmer.zahlen(Spiel.bal)["kissen"]
	var ich := welt.ich
	geflogen += 1
	ich.schleudern(Vector3(ich.laufwunsch.x * 7.0, sqrt(2.0 * Spieler.FALL * float(z["feder_m"])), ich.laufwunsch.z * 7.0))
	_feder = float(z["dauer_s"])

func _schweben(dt: float) -> void:
	_feder = maxf(0.0, _feder - dt)
	var ich := welt.ich
	if _feder <= 0.0:
		return
	if ich.am_boden and _feder < 5.0:
		_feder = 0.0
	Klang.schleife("feder_flug", 0.7 * float(_feder > dt))
	if _feder <= 0.0:
		return
	ich.tempo.y = maxf(ich.tempo.y, -SINKT)
	if fmod(_feder, 0.22) < dt:
		welt.effekte.zeigen("daunen", ich.ort)

func _werfen(dt: float) -> void:
	_wartet = maxf(0.0, _wartet - dt)
	var ich := welt.ich
	if getragen <= 0 or _wartet > 0.0 or not ich.steuerung.schiessen or not ich.im_nabel():
		return
	_wartet = 0.35
	getragen -= 1
	ich.ansicht.schuss()
	_wirft.rpc(ich.auge() + ich.blick() * 0.9, ich.blick() * WURF + Vector3.UP * 2.5)

@rpc("any_peer", "call_local", "reliable")
func _wirft(von: Vector3, tempo: Vector3) -> void:
	if not von.is_finite() or not tempo.is_finite() or _wuerfe.size() > 12:
		return
	var n := _kissen(randi() % 5)
	n.scale = Vector3.ONE * 0.6
	add_child(n)
	_wuerfe.append([n, von, tempo.limit_length(WURF * 1.5), welt._absender()])
	Klang.spiele("landen", von, 1.6, 0.4)

func _fliegen(dt: float) -> void:
	if _sitzt > 0.0:
		_sitzt -= dt
		welt.ich.tempo = Vector3(0, minf(welt.ich.tempo.y, 0.0), 0)
	for a: Array in _wuerfe.duplicate():
		a[2].y -= 12.0 * dt
		a[1] += a[2] * dt
		var o: Vector3 = a[1]
		(a[0] as Node3D).position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
		(a[0] as Node3D).rotation += Vector3(5.0, 3.0, 0) * dt
		var getroffen := false
		for wer: int in welt.spieler:
			if wer != a[3] and (welt.spieler[wer] as Spieler).ort.distance_to(o - Vector3.UP * 0.9) < 1.4:
				getroffen = true
				if wer == welt.ich.id and _treffbar():
					_hinsetzen()
		if getroffen or o.y < welt.standhoehe(o.x, o.z) + 0.2:
			_wolke(o)
			(a[0] as Node3D).queue_free()
			_wuerfe.erase(a)

## Nicht im Durchbruch und nicht am Telefon
func _treffbar() -> bool:
	return not welt.schichtwelt.zimmer.laeuft() and not welt.ich.sitzt

func _hinsetzen() -> void:
	_sitzt = SITZT_S
	welt.ich.kopfstoss(Vector3(0, -4.5, 0))
	Klang.spiele_flach("spieler_lacht_%d" % (randi() % 3))
