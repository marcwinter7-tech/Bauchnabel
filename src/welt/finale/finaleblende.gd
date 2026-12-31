class_name Finaleblende
extends CanvasLayer
## Farbe über dem ganzen Bild und die wenigen großen Worte des Finales.

var _flaeche := ColorRect.new()
var _wort: Label
var _soll := 0.0
var _dauer := 1.0
var _wort_uhr := 99.0
var _wort_s := 0.0

func _ready() -> void:
	layer = 40
	_flaeche.color = Color(0, 0, 0, 0)
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flaeche)
	_wort = Stil.schrift("", 74, Stil.CREME, true)
	_wort.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wort.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wort.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wort.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_wort.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wort.modulate.a = 0.0
	_wort.resized.connect(func() -> void: _wort.pivot_offset = _wort.size * 0.5)
	add_child(_wort)

## Bild färben: auf = Deckkraft am Ende
func farbe(f: Color, auf: float, dauer: float) -> void:
	_flaeche.color = Color(f, _flaeche.color.a)
	_soll = auf
	_dauer = maxf(0.01, dauer)

## rand = dunkler Rand um die Buchstaben, oben = wie viele Zeilen das Wort über der Mitte steht
func sprechen(text: String, sekunden: float, gross := 74, farbe_ := Stil.CREME, rand := 0, oben := 0) -> void:
	_wort.text = text + "\n".repeat(oben * 2)
	_wort.add_theme_constant_override("outline_size", rand)
	_wort.add_theme_color_override("font_outline_color", Color("4a2113"))
	_wort.add_theme_font_size_override("font_size", gross)
	_wort.add_theme_color_override("font_color", farbe_)
	_wort_uhr = 0.0
	_wort_s = sekunden

func _process(dt: float) -> void:
	_flaeche.color.a = move_toward(_flaeche.color.a, _soll, dt / _dauer)
	_wort_uhr += dt
	var auf := smoothstep(0.0, 0.14, _wort_uhr) * (1.0 - smoothstep(_wort_s - 0.5, _wort_s, _wort_uhr)) if _wort_s > 0.0 else 0.0
	_wort.modulate.a = auf
	_wort.scale = Vector2.ONE * (1.0 + 0.28 * exp(-_wort_uhr * 9.0) * cos(_wort_uhr * 16.0))
