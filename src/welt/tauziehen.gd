class_name Tauziehen
extends Node3D
## Dreimal greift man gemeinsam nach dem Ring: vier Seile, E im Takt der Trommel. Freie Seile nehmen Schrubbi und Schrubbine.
## Jedes Mal rutscht der Ring heraus, und jedes Mal holt der Urfussel ihn zurück und deckt ihn zu.

const NAH := 2.6
const LOSE_R := 7.4                   # hier liegen die Seilenden
const HERAUS := 1.5                   # so weit rutscht der Ring
const ZUDECKEN_S := 3.4

var welt: Welt
var nest: Urfusselnest
var geschafft := 0
var an := false
var zug := 0.0
var _zeigt := 0.0
var _uhr := 0.0
var _schlag := 0
var _zieher: Dictionary = {}          # Spieler -> [Restzeit, Seil]
var _seile: Array[Seil] = []
var _enden: Array[Vector3] = []
var _taste := 99.0
var _nachher := -1.0
var _abgleich := 0.0
var _hin := Vector3.ZERO

func aufbauen(w: Welt, n: Urfusselnest, runden: int) -> void:
	welt = w
	nest = n
	geschafft = runden
	for k in 4:
		var s := Seil.new()
		s.visible = false
		add_child(s)
		_seile.append(s)
		var a := k * PI / 2.0 + PI / 4.0
		_enden.append(Vector3(sin(a) * LOSE_R, 0, cos(a) * LOSE_R))

func laeuft() -> bool:
	return an or _nachher >= 0.0

func kann() -> bool:
	return not laeuft() and welt.spieler.values().any(func(s: Spieler) -> bool: return s.ort.y < Urfusselnest.GRUND + 20.0)

func _takt() -> float:
	return float(Urnest.zahlen(Spiel.bal)["tauziehen"]["takt_s"])

@rpc("authority", "call_local", "reliable")
func beginnen() -> void:
	an = true
	zug = 0.0
	_zeigt = 0.0
	_uhr = 0.0
	_schlag = 0
	_nachher = -1.0
	nest.figur.ruhe("stemmen", 0.4)
	for s in _seile:
		s.visible = true
	Klang.spiele_flach("hauruck")
	welt.hinweis.emit(["Der Ring wackelt! Packt ein Seil und zieht im Takt: E", "Noch einmal! Packt die Seile und zieht im Takt: E", "Jetzt aber! Alle ans Seil: E im Takt"][clampi(geschafft, 0, 2)])

func nah(p: Vector3) -> int:
	if not an:
		return -1
	var k := -1
	var best := NAH
	for i in 4:
		var d := Vector2(_enden[i].x - p.x, _enden[i].z - p.z).length()
		if d < best:
			best = d
			k = i
	return k

func seil_ort(k: int) -> Vector3:
	return _enden[k]

## Was gerade dran ist, für die Zielzeile. Leer = kein Seil liegt aus
func ziel() -> String:
	return "Packt ein Seil und zieht im Takt!" if an else ""

## Das nächste Seilende, dorthin zeigt der Pfeil neben dem Ziel
func wohin(von: Vector3) -> Vector3:
	var best := _enden[0]
	for o in _enden:
		if Vector2(o.x - von.x, o.z - von.z).length() < Vector2(best.x - von.x, best.z - von.z).length():
			best = o
	return Vector3(best.x, welt.gelaende.hoehe(best.x, best.z), best.z)

func aufforderung() -> String:
	return "E im Takt: Hau ruck!" if _zieher.has(welt.ich.id) else "E: Am Seil ziehen, immer beim Trommelschlag"

## Vom eigenen Spieler, jedes Bild. true = hält ein Seil
func ziehen(s: Spieler, dt: float) -> bool:
	_taste += dt
	var k := nah(s.ort)
	if k < 0:
		return false
	var st := s.steuerung
	if st.benutzen_neu:
		_taste = 0.0
		var gut := _zieher.has(s.id) and Hauruck.im_takt(_uhr, _takt())
		_ruck.rpc(k, gut)
		s.kopfstoss(Vector3(0, -0.5, 1.4) if gut else Vector3(0, -0.2, 0.5))
		if gut:
			s.wackeln(0.15)
	if not st.benutzen and _taste > Hauruck.HAELT_S:
		return false
	_haelt.rpc(k)
	return true

@rpc("any_peer", "call_local", "unreliable_ordered")
func _haelt(k: int) -> void:
	if an and k >= 0 and k < 4:
		_zieher[welt._absender()] = [0.35, k]

@rpc("any_peer", "call_local", "reliable")
func _ruck(k: int, gut: bool) -> void:
	if not an or k < 0 or k >= 4:
		return
	_zieher[welt._absender()] = [0.35, k]
	Klang.spiele("hauruck", _enden[k], 1.15 if gut else 0.9, 1.0 if gut else 0.4)
	if gut:
		nest.ring_hoch.stoss(Vector3(0, 2.4, 0))
		nest.figur.gezupft(_enden[k], false)
		welt.effekte.zeigen("flusen", nest.figur.ort + Vector3.UP * nest.figur.gross * 0.5)
		if Spiel.bin_gastgeber():
			zug += Urnest.ruck(Spiel.bal, _zieher.size())

@rpc("authority", "call_remote", "unreliable_ordered")
func _stand(z: float) -> void:
	zug = z

## Er holt ihn im letzten Moment zurück und wärmt ihn.
@rpc("authority", "call_local", "reliable")
func _fertig() -> void:
	an = false
	_nachher = 0.0
	geschafft += 1
	_zieher.clear()
	welt.schrubbi.seile.clear()
	nest.ring_hoch.stoss(Vector3(0, 8.0, 0))
	Klang.spiele("ur_quiek", nest.figur.ort + Vector3.UP * 2.0, nest.stimme())
	welt.effekte.zeigen("funken", nest.figur.ort + Vector3.UP * 2.0)
	welt.ich.wackeln(0.4)
	Klang.schleife("ur_stemmt", 0.0)

func _process(dt: float) -> void:
	if an:
		_ziehen_alle(dt)
	elif _nachher >= 0.0:
		var vorher := _nachher
		_nachher += dt
		_zeigt = lerpf(1.0, 0.0, smoothstep(0.7, 1.7, _nachher))
		if vorher < 0.8 and _nachher >= 0.8:
			nest.figur.tut("zudecken", 0.25, "stehen")
			Klang.spiele("ur_seufzt", nest.figur.ort + Vector3.UP * 2.0, nest.stimme())
		if vorher < 1.9 and _nachher >= 1.9:
			welt.hinweis.emit(["Er hat ihn zurückgeholt und mit seinem Fell zugedeckt.", "Wieder zurück. Er pustet auf den Ring und reibt ihn warm.", "Er lässt nicht los. Er wärmt ihn. Er glaubt, es ist ein Ei."][clampi(geschafft - 1, 0, 2)])
		if _nachher > ZUDECKEN_S:
			_nachher = -1.0
			nest.figur.ruhe("stehen")
	nest.ring_lage = _hin * _zeigt * HERAUS
	_seile_stellen(dt)

func _ziehen_alle(dt: float) -> void:
	_uhr += dt
	for wer: int in _zieher.keys():
		_zieher[wer][0] -= dt
		if _zieher[wer][0] <= 0.0 or not welt.spieler.has(wer):
			_zieher.erase(wer)
	var n := int(_uhr / _takt())
	if n != _schlag:
		_schlag = n
		if welt.ich.im_nabel():
			Klang.spiele("trommel_schlag", nest.figur.ort + Vector3.UP, 1.0, 1.0 if not _zieher.is_empty() else 0.45)
	Klang.schleife("ur_stemmt", 0.7 if not _zieher.is_empty() else 0.0, nest.stimme())
	if not _zieher.is_empty():
		var hin := Vector3.ZERO
		for wer: int in _zieher:
			hin += _enden[_zieher[wer][1]]
		if hin.length() > 0.5:
			_hin = _hin.lerp(hin.normalized(), 1.0 - exp(-dt * 2.0))
			nest.figur.gier = lerp_angle(nest.figur.gier, atan2(-_hin.x, -_hin.z), 1.0 - exp(-dt * 2.0)) # stemmt sich dagegen
	if Spiel.bin_gastgeber():
		zug = maxf(0.0, zug + (Urnest.zug(Spiel.bal, dt) if not _zieher.is_empty() else -dt * 0.01))
		_abgleich -= dt
		if _abgleich <= 0.0 and Netz.verbunden:
			_abgleich = 0.1
			_stand.rpc(zug)
		if zug >= 1.0:
			_fertig.rpc()
			return
	_zeigt = lerpf(_zeigt, zug, 1.0 - exp(-dt * 4.0))

func _seile_stellen(dt: float) -> void:
	var g := welt.gelaende
	var frei := 0
	if an:
		welt.schrubbi.seile.clear()
	var robos := welt.schrubbi.liste.size() if not _zieher.is_empty() else 0
	for k in 4:
		_seile[k].visible = an
		if not an:
			continue
		var a := (nest.ring.find_child("Seil_%d" % (k + 1), true, false) as Node3D).global_position
		var ruht := _enden[k]
		ruht.y = g.hoehe(ruht.x, ruht.z) + 0.12
		_enden[k].y = ruht.y
		var wer := 0
		for id: int in _zieher:
			if _zieher[id][1] == k:
				wer = id
		if wer != 0 and welt.spieler.has(wer):
			var s: Spieler = welt.spieler[wer]
			_seile[k].spannen(a, s.ort + Vector3.UP * 1.05 + Vector3(-sin(s.gier), 0, -cos(s.gier)) * 0.55, 1.0, dt)
		elif frei < robos:
			welt.schrubbi.seile[frei] = [ruht, nest.figur.ort]
			var r := welt.schrubbi.liste[frei]
			var dran := r.ort.distance_to(ruht) < 1.6
			_seile[k].spannen(a, r.ansicht + Vector3.UP * 0.7 if dran else ruht, 0.9 if dran else 0.0, dt)
			frei += 1
		else:
			_seile[k].spannen(a, ruht, 0.0, dt)
