class_name Filzbedienung
extends Control
## Gemeinsames der Bedienteile in den Einstellungen: genähte Rille, Kleiderknopf zum Schieben, Tastatur und Klick.

const RILLE := Color("0b2a30")
var _drueber := false

func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS # die Zeile darunter zeigt die Erklärung
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: _drueber = true; queue_redraw())
	mouse_exited.connect(func() -> void: _drueber = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func hell() -> bool:
	return _drueber or has_focus()

func rille(r: Rect2) -> void:
	draw_colored_polygon(Filzkasten.form(r.grow(1.5), 99.0), Color(1, 1, 1, 0.10 if hell() else 0.05))
	draw_colored_polygon(Filzkasten.form(r, 99.0), RILLE)

## Naht von links nach rechts, einzelne Stiche
func naht(von: Vector2, bis: float, farbe: Color) -> void:
	var x := von.x
	while x < bis - 2.0:
		var e := minf(x + 11.0, bis)
		draw_line(Vector2(x, von.y + 1.5), Vector2(e, von.y + 1.5), Color(0, 0, 0, 0.35), 4.0, true)
		draw_line(Vector2(x, von.y), Vector2(e, von.y), farbe, 3.6, true)
		x += 17.0

## Ein angenähter Kleiderknopf mit vier Löchern
func knopf(m: Vector2, r: float, farbe: Color) -> void:
	if hell():
		farbe = farbe.lightened(0.12)
	draw_circle(m + Vector2(1, 4), r + 0.5, Color(0, 0, 0, 0.4), true, -1.0, true)
	draw_circle(m, r, farbe.darkened(0.35), true, -1.0, true)
	draw_circle(m - Vector2(0, 1.2), r - 1.0, farbe, true, -1.0, true)
	draw_arc(m, r * 0.72, 0, TAU, 32, farbe.darkened(0.25), 1.8, true)
	draw_arc(m - Vector2(0, 0.6), r * 0.92, PI * 1.1, PI * 1.9, 20, farbe.lightened(0.35), 1.6, true)
	var a := r * 0.26
	for ecke: Vector2 in [Vector2(-a, -a), Vector2(a, -a), Vector2(a, a), Vector2(-a, a)]:
		draw_circle(m + ecke, r * 0.14, farbe.darkened(0.6), true, -1.0, true)
	draw_line(m + Vector2(-a, -a), m + Vector2(a, a), Stil.GARN, r * 0.15, true)
	draw_line(m + Vector2(a, -a), m + Vector2(-a, a), Stil.GARN, r * 0.15, true)

func schrift(t: String, mitte: Vector2, groesse: int, farbe := Stil.CREME) -> void:
	var f := Stil.text()
	var b := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x
	draw_string(f, mitte + Vector2(-b * 0.5, (f.get_ascent(groesse) - f.get_descent(groesse)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse, farbe)
