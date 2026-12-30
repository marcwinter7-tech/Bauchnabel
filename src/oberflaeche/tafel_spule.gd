class_name TafelSpule
extends Button
## Garnrolle in der linken Leiste: führt zu ihrem Zweig und zeigt, wie viele Knöpfe dort bezahlbar sind.

var zweig := ""
var anzahl := 0
var offen := true
var _hoch := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(134, 120)
	focus_mode = Control.FOCUS_NONE
	flat = true
	for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_entered.connect(func() -> void: Klang.spiele_flach("ui_drueber", 1.0, 0.5))

func setzen(n: int, da: bool) -> void:
	if n > anzahl and is_visible_in_tree():
		_hoch = 1.0
	anzahl = n
	offen = da
	visible = da
	queue_redraw()

func _process(dt: float) -> void:
	var ziel := 0.55 if is_hovered() else 0.0
	if not is_equal_approx(_hoch, ziel):
		_hoch = move_toward(_hoch, ziel, dt * 4.0)
		queue_redraw()

func _draw() -> void:
	var b := TafelKnopf.bild("rolle_" + zweig)
	var y := -10.0 * _hoch
	var m := size.x * 0.5
	draw_set_transform(Vector2(m, 82), 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, 36.0 - 4.0 * _hoch, Color(0, 0, 0, 0.32))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(b, Rect2(m - 38, 0 + y, 76, 91), false, Color.WHITE if anzahl > 0 or _hoch > 0.1 else Color(0.8, 0.78, 0.78))
	var schrift := Stil.text()
	var name := str(Spiel.bal.roh.get("zweige", {}).get(zweig, zweig)).split(" und ")[0].trim_prefix("Der ")
	var gr := 24
	var l := schrift.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	draw_string_outline(schrift, Vector2(m - l * 0.5, 113), name, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(0.1, 0.04, 0.05, 0.75))
	draw_string(schrift, Vector2(m - l * 0.5, 113), name, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, Stil.CREME)
	if anzahl > 0:
		var p := Vector2(m + 34, 18 + y)
		draw_circle(p + Vector2(1, 3), 18, Color(0, 0, 0, 0.35))
		draw_circle(p, 18, Color("f8ecd2"))
		var z := str(anzahl)
		var zl := Stil.anzeige().get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		draw_string(Stil.anzeige(), p + Vector2(-zl * 0.5, 9), z, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("a5371c"))
