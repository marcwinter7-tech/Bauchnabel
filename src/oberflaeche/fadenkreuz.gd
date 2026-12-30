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

func _draw() -> void:
	if spieler == null:
		return
	var m := size * 0.5
	draw_circle(m, 4.5, Color(Stil.TINTE, 0.55))
	draw_circle(m, 3.0, Stil.CREME)
	var f := spieler.saugen.fuellung()
	if spieler.werkzeug in ["hand", "sauger"] and (f > 0.0 or _rot > 0.0):
		var farbe := Stil.CREME.lerp(Stil.KORALLE, maxf(_rot, 1.0 if f >= 0.999 else 0.0))
		draw_arc(m, 21.0, -PI * 0.5, -PI * 0.5 + TAU, 48, Color(Stil.TINTE, 0.3), 5.0, true)
		draw_arc(m, 21.0, -PI * 0.5, -PI * 0.5 + TAU * minf(f, 1.0), 48, farbe, 3.0 + _rot * 3.0, true)
	elif spieler.schneiden.ziel:
		draw_arc(m, 14.0, 0, TAU, 32, Color(Stil.GARN, 0.8), 2.5, true)
