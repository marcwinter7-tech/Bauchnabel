class_name Fortschrittsband
extends Control
## Wollfaden, der sich mit dem Fortschritt der Schicht füllt.

var anteil := 0.0
var _zeige := 0.0
var _puls := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(560, 40)

func setzen(a: float) -> void:
	if a > anteil:
		_puls = 1.0
	anteil = a

func _process(dt: float) -> void:
	_zeige = lerpf(_zeige, anteil, 1.0 - exp(-dt * 6.0))
	_puls = maxf(0.0, _puls - dt * 3.0)
	queue_redraw()

func _draw() -> void:
	var r := Rect2(0, 6, size.x, 24)
	draw_colored_polygon(Filzkasten.form(Rect2(r.position + Vector2(0, 4), r.size), 12), Color(0.05, 0.02, 0.01, 0.35))
	draw_colored_polygon(Filzkasten.form(r, 12), Color(Stil.FILZ, 0.92))
	var b := maxf(0.0, (r.size.x - 10.0) * _zeige)
	if b > 14.0:
		var voll := Rect2(r.position + Vector2(5, 5), Vector2(b, 14))
		var f := Stil.KORALLE.lerp(Stil.GARN, _zeige).lightened(_puls * 0.25)
		draw_colored_polygon(Filzkasten.form(voll, 7), f.darkened(0.25))
		# gezwirntes Garn
		var x := voll.position.x + 6.0
		while x < voll.end.x - 4.0:
			draw_line(Vector2(x - 3, voll.end.y - 2), Vector2(x + 4, voll.position.y + 2), f, 5.0, true)
			x += 8.0
	# Marke: der Haarpfropf
	var m := Vector2(r.end.x - 4, r.get_center().y)
	draw_circle(m, 17, Stil.TINTE)
	draw_circle(m, 14, Color("a5441a") if _zeige < 0.999 else Stil.GARN)
	for i in 5:
		draw_arc(m, 4.0 + i * 2.2, i * 1.3, i * 1.3 + 3.6, 14, Color("eb9a4c", 0.9), 1.6, true)
