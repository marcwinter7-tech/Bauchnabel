class_name Filzwahl
extends Filzbedienung
## Auswahl zum Durchblättern: Pfeil links, Name, Pfeil rechts, darunter ein Punkt je Möglichkeit.

signal gewaehlt(nr: int)

const PFEIL := 46.0
var namen: PackedStringArray
var nr := 0: set = _setzen
var _seite := 0                   # über welchem Pfeil die Maus steht

func _init() -> void:
	super()
	custom_minimum_size = Vector2(320, 48)

func _setzen(x: int) -> void:
	nr = clampi(x, 0, maxi(0, namen.size() - 1))
	queue_redraw()

func _weiter(um: int) -> void:
	var neu := clampi(nr + um, 0, namen.size() - 1)
	if neu != nr:
		nr = neu
		Klang.spiele_flach("ui_klick")
		gewaehlt.emit(nr)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var s := -1 if e.position.x < size.x * 0.5 else 1
		if s != _seite:
			_seite = s
			queue_redraw()
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		grab_focus()
		_weiter(-1 if e.position.x < size.x * 0.5 else 1)
		accept_event()
	for t: Array in [["ui_left", -1], ["ui_right", 1]]:
		if e.is_action_pressed(t[0], true):
			_weiter(t[1])
			accept_event()

func _draw() -> void:
	var y := size.y * 0.5
	rille(Rect2(2, y - 21, size.x - 4, 42))
	for s: int in [-1, 1]:
		var geht := nr > 0 if s < 0 else nr < namen.size() - 1
		var m := Vector2(PFEIL * 0.5 + 2 if s < 0 else size.x - PFEIL * 0.5 - 2, y)
		var f := Stil.KORALLE if geht else Color(Stil.FILZ_HELL, 0.6)
		if geht and _drueber and _seite == s:
			f = f.lightened(0.15)
		draw_circle(m, 17.0, f.darkened(0.3), true, -1.0, true)
		draw_circle(m - Vector2(0, 1.5), 16.0, f, true, -1.0, true)
		draw_polyline(PackedVector2Array([m + Vector2(-3.5 * s, -7.5), m + Vector2(4.0 * s, -0.5), m + Vector2(-3.5 * s, 6.5)]), Color(Stil.CREME, 1.0 if geht else 0.35), 4.0, true)
	if namen.is_empty():
		return
	var viele := namen.size() > 14
	var breit := size.x - PFEIL * 2.0 - 16.0
	var gr := 23
	while gr > 14 and Stil.text().get_string_size(namen[nr], HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x > breit:
		gr -= 1
	schrift(namen[nr], Vector2(size.x * 0.5, y - (0.0 if viele else 5.0)), gr)
	if not viele:
		for i in namen.size():
			var p := Vector2(size.x * 0.5 + (i - (namen.size() - 1) * 0.5) * 13.0, y + 13.5)
			draw_circle(p, 3.4 if i == nr else 2.2, Stil.GARN if i == nr else Color(Stil.CREME, 0.35), true, -1.0, true)
