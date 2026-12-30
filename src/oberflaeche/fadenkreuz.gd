class_name Fadenkreuz
extends Control
## Punkt in der Mitte und dünner Ring für den Tank.

var spieler: Spieler
var _rot := 0.0

func warnen() -> void:
	_rot = 1.0

func _process(dt: float) -> void:
	_rot = maxf(0.0, _rot - dt * 1.5)
	queue_redraw()

## Bei Rocko zieht sich ein kleiner Kreis zusammen und schließt sich genau auf dem Schlag. Die Vier leuchtet golden.
func _takt(m: Vector2) -> void:
	var t := Klang.takt
	if not t.laeuft() or not Einstellungen.hole("taktkreis") or not spieler.im_nabel():
		return
	var p := t.phase()
	var vier := posmod(floori(t.schlag()) + 1, 4) == 3
	var farbe := Stil.GARN if vier else Stil.CREME
	draw_arc(m, lerpf(46.0, 9.0, p), 0, TAU, 40, Color(farbe, (0.75 if vier else 0.4) * smoothstep(0.0, 0.35, p)), 3.0 if vier else 2.0, true)
	if p < 0.16: # kurzer Schein genau auf dem Schlag
		draw_arc(m, 9.0 + 40.0 * p, 0, TAU, 32, Color(Stil.GARN if t.zaehlzeit() == 3 else Stil.CREME, 0.9 * (1.0 - p / 0.16)), 3.0, true)
	var kanone := Basskanone.in_der_hand(spieler) and spieler.kanone.ladung > 0.0
	if kanone or spieler.werkzeug == "kamm" and spieler.kamm.ladung > 0.0:
		var voll := spieler.kanone.geladen() if kanone else spieler.kamm.geholt()
		draw_arc(m, 26.0, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(Stil.TINTE, 0.3), 5.0, true)
		draw_arc(m, 26.0, -PI * 0.5, -PI * 0.5 + TAU * voll, 48, Stil.KORALLE.lerp(Stil.GARN, voll), 4.0, true)

func _draw() -> void:
	if spieler == null:
		return
	var m := size * 0.5
	draw_circle(m, 4.5, Color(Stil.TINTE, 0.55))
	draw_circle(m, 3.0, Stil.CREME)
	_takt(m)
	var f := spieler.saugen.fuellung()
	if spieler.werkzeug in ["hand", "sauger"] and (f > 0.0 or _rot > 0.0):
		var farbe := Stil.CREME.lerp(Stil.KORALLE, maxf(_rot, 1.0 if f >= 0.999 else 0.0))
		draw_arc(m, 21.0, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(Stil.TINTE, 0.3), 5.0, true)
		draw_arc(m, 21.0, -PI * 0.5, -PI * 0.5 + TAU * minf(f, 1.0), 48, farbe, 3.0 + _rot * 3.0, true)
	elif spieler.schneiden.ziel:
		draw_arc(m, 14.0, 0, TAU, 32, Color(Stil.GARN, 0.8), 2.5, true)
