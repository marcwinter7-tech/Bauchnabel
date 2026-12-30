class_name Haarkatapult
extends Node3D
## Gebogene Haare: draufspringen, spannen, fliegen. Geht erst nach dem Kauf.

const ORTE: Array[Vector2] = [Vector2(-9.0, 37.0), Vector2(-22.0, 29.0), Vector2(24.0, 30.0), Vector2(-13.0, 39.0), Vector2(14.5, 39.5)]
const SPANNEN := 0.4
const WEITE := 19.0

class Bogen:
	var ort := Vector3.ZERO
	var richtung := Vector3.FORWARD
	var haar: Haarfeld.Haar
	var uhr := -1.0             # läuft während Spannen und Nachschwingen
	var wer := 0

var welt: Welt
var liste: Array[Bogen] = []
var _uhr := 0.0

func aufbauen() -> void:
	for o in ORTE:
		var b := Bogen.new()
		b.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.y), o.y)
		b.richtung = Vector3(-o.x, 0, 27.0 - o.y).normalized()
		b.haar = welt.haarfeld.sonderhaar(b.ort - b.richtung * 3.4, 0.24)
		liste.append(b)
		_form(b, 0.0)

## spannung: 0 Ruhe, 1 ganz gespannt, negativ = nach dem Abschuss gestreckt
func _form(b: Bogen, spannung: float) -> void:
	var fuss := b.ort - b.richtung * 3.4 - Vector3.UP * 0.2
	var laenge := 7.4
	var kruemmung := 2.75 + spannung * 0.55
	var p := fuss
	var schritt := laenge / 11.0
	for i in Haarfeld.PUNKTE:
		b.haar.p[i] = p
		var t := i / 11.0
		var w := PI * 0.5 + 0.35 - kruemmung * smoothstep(0.0, 1.0, t)
		var naechst := p + (b.richtung * cos(w) + Vector3.UP * sin(w)) * schritt
		naechst.y = maxf(naechst.y, welt.gelaende.hoehe(naechst.x, naechst.z) + 0.3)
		p = naechst
	welt.haarfeld.formen(b.haar)

func pruefen(sp: Spieler) -> void:
	if not Spiel.frei("katapult") or sp.geschleudert or sp.gebunden:
		return
	for k in liste.size():
		var b := liste[k]
		if b.uhr < 0.0 and Vector2(sp.ort.x - b.ort.x, sp.ort.z - b.ort.z).length() < 1.5:
			ausloesen(k, sp.id)
			sp.gebunden = true
			welt.katapult_melden(k)
			return

func ausloesen(k: int, wer: int) -> void:
	liste[k].uhr = 0.0
	liste[k].wer = wer
	Klang.spiele("spannen", liste[k].ort)

func _process(dt: float) -> void:
	_uhr += dt
	for b in liste:
		if b.uhr < 0.0:
			continue
		var vorher := b.uhr
		b.uhr += dt
		var sp: Spieler = welt.spieler.get(b.wer)
		if b.uhr < SPANNEN:
			var t := b.uhr / SPANNEN
			_form(b, 1.0 - pow(1.0 - t, 2.5))
			if sp and sp.lokal:
				var ziel := b.ort + Vector3.UP * (0.55 - 0.4 * t)
				sp.ort = sp.ort.lerp(ziel, 1.0 - exp(-dt * 16.0))
		else:
			if vorher < SPANNEN:
				Klang.spiele("katapult", b.ort)
				welt.effekte.zeigen("staub", b.ort)
				if sp and sp.lokal:
					sp.gebunden = false
					var bl := sp.blick()
					var flach := Vector3(bl.x, 0, bl.z).normalized()
					# Weite und Steigung so, dass man etwa WEITE Meter in Blickrichtung landet
					var vy := 12.6
					sp.schleudern(flach * (WEITE / (2.0 * vy / Spieler.FALL)) + Vector3.UP * vy)
					sp.kopfstoss(Vector3(0, -2.5, 0))
			var t := b.uhr - SPANNEN
			_form(b, -2.6 * exp(-t * 3.2) * cos(t * 19.0))
			if t > 1.6:
				b.uhr = -1.0
				_form(b, 0.0)
