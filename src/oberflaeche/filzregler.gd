class_name Filzregler
extends Filzbedienung
## Schieberegler: eine Naht mit einem Kleiderknopf zum Ziehen, rechts daneben der Wert.

signal gezogen(wert: float)
signal losgelassen

const TEXT_B := 96.0
var von := 0.0
var bis := 1.0
var schritt := 0.05
var wert := 0.0: set = _setzen
var als_text: Callable = func(x: float) -> String: return "%d %%" % roundi(x * 100.0)
var normal := INF                 # Marke an der Stelle der Voreinstellung
var _zieht := false

func _init() -> void:
	super()
	custom_minimum_size = Vector2(320, 44)

func _setzen(x: float) -> void:
	wert = clampf(x, von, bis)
	queue_redraw()

func _x(w: float) -> float:
	return lerpf(18.0, size.x - TEXT_B - 18.0, inverse_lerp(von, bis, w))

func _aendern(x: float) -> void:
	x = clampf(snappedf(x, schritt), von, bis)
	if not is_equal_approx(x, wert):
		wert = x
		gezogen.emit(wert)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			grab_focus()
		elif _zieht:
			losgelassen.emit()
		_zieht = e.pressed
	if (e is InputEventMouseButton and _zieht) or (e is InputEventMouseMotion and _zieht):
		_aendern(lerpf(von, bis, inverse_lerp(_x(von), _x(bis), e.position.x)))
		accept_event()
	for t: Array in [["ui_left", -1.0], ["ui_right", 1.0]]:
		if e.is_action_pressed(t[0], true):
			_aendern(wert + schritt * t[1])
			losgelassen.emit()
			accept_event()

func _draw() -> void:
	var y := size.y * 0.5
	rille(Rect2(4, y - 9, size.x - TEXT_B - 8, 18))
	if normal != INF:
		draw_line(Vector2(_x(normal), y - 17), Vector2(_x(normal), y - 11), Color(Stil.CREME, 0.5), 2.5, true)
	naht(Vector2(13, y), _x(wert) - 8, Stil.GARN)
	knopf(Vector2(_x(wert), y), 17.0, Stil.KORALLE)
	schrift(als_text.call(wert), Vector2(size.x - TEXT_B * 0.5 + 4, y), 23)
