class_name Haarliane
extends Node3D
## Haarliane: Acht lange Haare hängen über den Nabelrand. Anspringen, schwingen, mit Leertaste im richtigen Moment loslassen.

const ANZAHL := 8
const GREIFWEITE := 1.7
const LANG_MAX := 17.0
const ZUG := 7.0                  # so stark schwingt man mit den Lauftasten mit
const WIEDER_S := 0.7             # nach dem Loslassen nicht gleich wieder dasselbe Haar

class Liane:
	var haar: Haarfeld.Haar
	var wurzel := Vector3.ZERO
	var haken := Vector3.ZERO     # ab hier hängt es frei
	var ende := Vector3.ZERO
	var tempo := Vector3.ZERO

var welt: Welt
var liste: Array[Liane] = []
var an := -1                      # an welchem Haar ich hänge
var _pause := 0.0
var _uhr := 0.0
var _da := false
var _zu := false
var _haende := 1.0                # Anteil der Länge, an dem die Hände sitzen

## Vor Haarfeld.fertigstellen() rufen, die Haare brauchen dort ihren Platz.
func aufbauen(w: Welt) -> void:
	welt = w
	for k in (0 if Riese.glatt() else ANZAHL): # Rocko lässt sich enthaaren
		var a := (k + 0.5) * TAU / ANZAHL + 0.13 * sin(k * 2.3)
		var l := Liane.new()
		l.wurzel = Vector3(sin(a) * 21.6, 0, cos(a) * 21.6)
		l.wurzel.y = w.gelaende.hoehe(l.wurzel.x, l.wurzel.z) - 0.3
		l.haken = Vector3(sin(a) * 13.6, l.wurzel.y + 8.5 + sin(k * 1.7), cos(a) * 13.6)
		l.haar = w.haarfeld.sonderhaar(l.wurzel, 0.2)
		l.ende = l.haken + Vector3.DOWN * 9.0
		_formen(l)
		liste.append(l)

func _laenge(l: Liane) -> float:
	return clampf(l.haken.y - welt.gelaende.hoehe(l.haken.x, l.haken.z) - 1.9, 5.0, LANG_MAX)

func _formen(l: Liane) -> void:
	var n := Haarfeld.PUNKTE
	for i in n:
		if i < 5: # Bogen über den Rand
			var t := i / 4.0
			var oben := l.wurzel.lerp(l.haken, t)
			oben.y = lerpf(l.wurzel.y, l.haken.y, sin(t * PI * 0.5)) + sin(t * PI) * 1.2
			l.haar.p[i] = oben
		else:
			var t := (i - 4.0) / (n - 5.0)
			var schlaff := l.haken.lerp(l.ende, t)
			schlaff += Vector3(sin(_uhr * 0.9 + l.wurzel.x), 0, cos(_uhr * 0.7 + l.wurzel.z)) * 0.25 * sin(t * PI)
			l.haar.p[i] = schlaff
	welt.haarfeld.formen(l.haar)

func haengt() -> bool:
	return an >= 0

func _process(dt: float) -> void:
	var hemd := get_tree().get_first_node_in_group("hemd") != null # sonst stechen sie durchs Hemd
	var da := Spiel.frei("liane") and welt.schichtwelt != null and not hemd
	var zu := false if da else hemd or _da or _zu
	_da = da
	if zu != _zu: # auch wer mitten im Finale lädt, darf sie nicht sehen
		_zu = zu
		for l in liste:
			welt.haarfeld.zeigen(l.haar, not zu)
	if not da:
		return
	dt = minf(dt, 0.04)
	_uhr += dt
	_pause = maxf(0.0, _pause - dt)
	var ich := welt.ich
	for k in liste.size():
		var l := liste[k]
		var lang := _laenge(l)
		var kraft := Vector3.DOWN * Spieler.FALL
		if k == an:
			var vorn := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
			var wunsch := Vector3(-vorn.z, 0, vorn.x) * ich.steuerung.laufen.x + vorn * ich.steuerung.laufen.y
			kraft += wunsch.limit_length(1.0) * ZUG
		l.tempo += kraft * dt
		l.tempo *= exp(-dt * (0.12 if k == an else 0.9))
		var neu := l.ende + l.tempo * dt
		var arm := (neu - l.haken).normalized() * lang
		neu = l.haken + arm
		l.tempo = (neu - l.ende) / maxf(dt, 0.001)
		l.tempo -= arm.normalized() * l.tempo.dot(arm.normalized())
		l.ende = neu
		if k == an or l.tempo.length() > 0.05 or Engine.get_process_frames() % 4 == k % 4:
			_formen(l)
	if an >= 0:
		_haengen()
	elif _pause <= 0.0 and not ich.am_boden and not ich.gebunden and welt.autospieler == null:
		for k in liste.size():
			var hand := ich.auge() + Vector3.DOWN * 0.1
			var nah := Geometry3D.get_closest_point_to_segment(hand, liste[k].haken, liste[k].ende)
			if nah.distance_to(hand) < GREIFWEITE:
				_greifen(k)
				break

func _greifen(k: int) -> void:
	an = k
	var ich := welt.ich
	liste[k].ende = ich.auge() + Vector3.UP * 0.2
	liste[k].tempo = ich.tempo * 1.25
	ich.gebunden = true
	ich.ansicht.greifen()
	Klang.spiele_flach("spannen", 1.3)
	Klang.spiele_flach("haar_knickt", 0.7, 0.5)
	welt.hinweis.emit("Mit den Lauftasten Schwung holen, mit Leertaste loslassen.")

func _haengen() -> void:
	var ich := welt.ich
	var l := liste[an]
	ich.gebunden = true
	var p := l.ende - Vector3.UP * (Spieler.AUGE + 0.2)
	var boden := welt.gelaende.hoehe(p.x, p.z)
	if p.y < boden:
		p.y = boden
	ich.ort = welt.gelaende.begrenzen(p, 0.7)
	var v := l.tempo.length()
	Klang.schleife("rutschen", clampf(v / 16.0, 0.0, 1.0) * 0.9, 0.8 + v * 0.03)
	if ich.steuerung.springen and _pause <= 0.0:
		var weg := l.tempo * 1.15 + Vector3.UP * 5.0
		an = -1
		_pause = WIEDER_S
		ich.gebunden = false
		ich.schleudern(weg)
		Klang.schleife("rutschen", 0.0)
		Klang.spiele_flach("haar_weg", 1.1, 0.8)
		welt.effekte.zeigen("flusen", ich.ort + Vector3.UP * 2.0)
