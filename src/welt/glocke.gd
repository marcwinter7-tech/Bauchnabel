class_name Glocke
extends Node3D
## Glockenschlag: Ein Schuss gegen eine blanke Stelle des Piercingrings, und acht Sekunden lang zählt alles doppelt.
## In allen anderen Schichten hängt dafür ein kleiner Ring über dem ersten Trichter. Fünf Sekunden später kommt das Echo von
## Rockos Ohrläppchen zurück und kitzelt ihn. Eine Milbe hebt die Hand, wenn es wieder geht.

const KLEIN_R := 0.75                 # so nah muss ein Schuss am kleinen Ring vorbeikommen
const KLEIN_HOCH := 4.3
const FLUG_S := 1.6
const SCHRITT_S := 0.02

var welt: Welt
var letzter := -99.0
var schlaege := 0                     # nur zum Messen
var _echo := -1.0
var _bild: Node3D
var _schwingt := 0.0
var _meldet := 0.0
var _milbe: Node3D
var _bereit := true

static func _zahlen() -> Dictionary:
	return Piercing.zahlen(Spiel.bal)["glocke"]

func bereit() -> bool:
	return Spiel.frei("glockenschlag") and Piercing.glocke_bereit(Spiel.bal, letzter, Spiel.stand.spielzeit)

func wartet() -> float:
	return maxf(0.0, float(_zahlen()["pause_s"]) - (Spiel.stand.spielzeit - letzter))

func _im_ring() -> Piercingring:
	return welt.schichtwelt.piercing if welt.schichtwelt else null

## Hier hängt der kleine Ring, INF = nirgends
func klein_ort() -> Vector3:
	if not Spiel.frei("glockenschlag") or _im_ring() or welt.schichtwelt == null or welt.schichtwelt.trichter.liste.is_empty():
		return Vector3.INF
	var t := welt.schichtwelt.trichter.liste[0]
	return Vector3(t.x, welt.gelaende.hoehe(t.x, t.z) + KLEIN_HOCH, t.z)

## Ein eigener Schuss fliegt los: Trifft er unterwegs eine blanke Stelle?
func schuss(von: Vector3, tempo: Vector3) -> void:
	_meldet -= get_process_delta_time()
	if not Spiel.frei("glockenschlag") or not bereit() or _meldet > 0.0:
		return
	var klein := klein_ort()
	var p := von
	var v := tempo
	for k in roundi(FLUG_S / SCHRITT_S):
		p += v * SCHRITT_S
		v.y -= Fusselfeld.SCHWERKRAFT * SCHRITT_S
		if klein != Vector3.INF:
			if p.distance_to(klein) < KLEIN_R:
				_schlagen(klein)
				return
		elif _im_ring():
			var l := Piercing.lage(Spiel.bal, p)
			if l[2] < 0.25:
				if _im_ring().blank(l[0], l[1]):
					_schlagen(Piercing.punkt(Spiel.bal, l[0], l[1]))
				return

func _schlagen(o: Vector3) -> void:
	_meldet = 0.3
	_anfragen.rpc_id(1, o)

@rpc("any_peer", "call_local", "reliable")
func _anfragen(o: Vector3) -> void:
	if Spiel.bin_gastgeber() and bereit() and o.is_finite():
		letzter = Spiel.stand.spielzeit
		_dong.rpc(o)

@rpc("authority", "call_local", "reliable")
func _dong(o: Vector3) -> void:
	letzter = Spiel.stand.spielzeit
	schlaege += 1
	_bereit = false
	_schwingt = 1.0
	var z := _zahlen()
	Spiel.wunsch_setzen({"preis": float(z["mal"])}, float(z["dauer_s"]), "DONG! Alles zählt doppelt, noch")
	Klang.spiele("glocke_dong" if _im_ring() else "glocke_klein", o, 1.0, 1.0)
	welt.effekte.zeigen("funken", o)
	if _im_ring():
		_im_ring().anschlagen(o, 1.0)
		welt.ich.wackeln(0.35)
	if Spiel.frei("echo"):
		_echo = float(Piercing.zahlen(Spiel.bal)["echo"]["nach_s"])

func _process(dt: float) -> void:
	_meldet = maxf(0.0, _meldet - dt)
	if _echo >= 0.0:
		_echo -= dt
		if _echo < 0.0:
			_zurueck()
	if not _bereit and bereit():
		_bereit = true
		Klang.spiele_flach("glocke_klein", 1.5, 0.25)
	_zeigen(dt)

## Der Ton war oben am Ohr und kommt zurück.
func _zurueck() -> void:
	Klang.spiele_flach("echo_ohr", 1.0, 0.8)
	welt.effekte.zeigen("glitzer", welt.ich.auge() + welt.ich.blick() * 3.0)
	if randf() < 0.35:
		Klang.spiele_flach("rocko_hihi", 1.0, 0.7)
	if Spiel.bin_gastgeber():
		welt.kitzel.regel.dazu(welt.kitzel.zahlen(), float(Piercing.zahlen(Spiel.bal)["echo"]["kitzel"]))

func _zeigen(dt: float) -> void:
	_schwingt = maxf(0.0, _schwingt - dt / 3.0)
	var o := klein_ort()
	if o != Vector3.INF and _bild == null:
		_bild = Modelle.laden("glockenring")
		_bild.scale = Vector3.ONE * 1.3
		add_child(_bild)
	if _bild:
		_bild.visible = o != Vector3.INF
		if _bild.visible:
			_bild.position = o + Vector3.UP * (welt.gelaende.versatz(o.x, o.z) + 0.45)
			(_bild.find_child("Ring", true, false) as Node3D).rotation.x = sin(_schwingt * 26.0) * 0.6 * _schwingt # der Halter bleibt stehen
	if not Spiel.frei("glockenschlag") or welt.schichtwelt == null or welt.schichtwelt.trichter.liste.is_empty():
		return
	if _milbe == null:
		_milbe = Modelle.laden("milbe")
		for n: String in ["Hut_*", "Koffer", "Klammer", "Zunge"]:
			for h: Node3D in _milbe.find_children(n, "Node3D", true, false):
				h.visible = false
		RockoPlatzhalter.teil(_milbe, RockoPlatzhalter.kugel(0.07), "Koralle", Vector3(0.42, 1.12, 0), Vector3.ZERO, Vector3.ONE, "Hand")
		_milbe.scale = Vector3.ONE * 1.3
		add_child(_milbe)
	var t := welt.schichtwelt.trichter.liste[0]
	var p := Vector2(t.x, t.z) + Vector2(2.3, 0.9)
	_milbe.position = Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + welt.gelaende.versatz(p.x, p.y), p.y)
	var hin := welt.ich.ort - _milbe.position
	_milbe.rotation.y = atan2(hin.x, hin.z)
	(_milbe.find_child("Hand", true, false) as Node3D).visible = _bereit
	_milbe.position.y += absf(sin(Time.get_ticks_msec() * 0.007)) * 0.14 if _bereit else 0.0
