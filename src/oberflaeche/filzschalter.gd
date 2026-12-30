class_name Filzschalter
extends Filzbedienung
## An oder aus: Der Kleiderknopf rutscht in seinem Knopfloch hin und her.

signal umgelegt(an: bool)

var an := false: set = _setzen
var _weg := 0.0

func _init() -> void:
	super()
	custom_minimum_size = Vector2(170, 44)

func _setzen(x: bool) -> void:
	an = x
	if not is_inside_tree():
		_weg = float(an)
	set_process(true)
	queue_redraw()

func _process(dt: float) -> void:
	_weg = move_toward(_weg, float(an), dt * 8.0)
	queue_redraw()
	if _weg == float(an):
		set_process(false)

func _gui_input(e: InputEvent) -> void:
	if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or e.is_action_pressed("ui_accept"):
		grab_focus()
		an = not an
		umgelegt.emit(an)
		accept_event()

func _draw() -> void:
	var y := size.y * 0.5
	rille(Rect2(2, y - 17, 76, 34))
	if _weg > 0.05:
		draw_colored_polygon(Filzkasten.form(Rect2(5, y - 14, 70, 28), 99.0), Color(Color("2d6b52"), _weg))
	knopf(Vector2(lerpf(19, 61, smoothstep(0.0, 1.0, _weg)), y), 15.0, Color("7d8f8f").lerp(Stil.KORALLE, _weg))
	schrift("An" if an else "Aus", Vector2(108, y), 23, Stil.CREME if an else Color(Stil.CREME, 0.65))
