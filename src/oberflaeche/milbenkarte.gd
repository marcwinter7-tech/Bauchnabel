class_name Milbenkarte
extends CanvasLayer
## Kleine Karte für die eigene Reitmilbe: Name eintippen, Hut aussuchen.

const HUT_NAMEN := {"": "Ohne Hut", "nuss": "Nussschale", "erbse": "Erbse", "zylinder": "Zylinder", "party": "Partyhut"}

var _name: LineEdit
var _huete: Dictionary = {}
var _hut := ""

func _ready() -> void:
	layer = 24
	visible = false
	var m := CenterContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	var k := Stil.kasten(Stil.FILZ, 34.0)
	k.custom_minimum_size = Vector2(620, 0)
	m.add_child(k)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	k.add_child(v)
	var t := Stil.schrift("Deine Reitmilbe", 44, Stil.CREME, true, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_name = LineEdit.new()
	_name.max_length = 16
	_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.placeholder_text = "Name"
	_name.add_theme_font_override("font", Stil.anzeige())
	_name.add_theme_font_size_override("font_size", 34)
	_name.add_theme_color_override("font_color", Stil.TINTE)
	_name.add_theme_color_override("font_placeholder_color", Color(Stil.TINTE, 0.4))
	_name.add_theme_color_override("caret_color", Stil.TINTE)
	_name.add_theme_stylebox_override("normal", Filzkasten.neu(Stil.CREME, 18.0))
	_name.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_name.text_submitted.connect(func(_t: String) -> void: schliessen())
	v.add_child(_name)
	var reihe := HFlowContainer.new()
	reihe.alignment = FlowContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("h_separation", 12)
	reihe.add_theme_constant_override("v_separation", 12)
	v.add_child(reihe)
	for h: String in Reitmilbe.HUETE:
		var b := Stil.knopf(HUT_NAMEN[h], 24, Stil.FILZ_HELL)
		b.pressed.connect(func() -> void:
			_hut = h
			_sichern())
		reihe.add_child(b)
		_huete[h] = b
	var fertig := Stil.knopf("Fertig", 30)
	fertig.pressed.connect(schliessen)
	v.add_child(fertig)

func oeffnen(daten: Dictionary) -> void:
	_name.text = str(daten["name"])
	_hut = str(daten["hut"])
	visible = true
	_markieren()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("tafel_auf", 1.2)
	_name.grab_focus()
	_name.select_all()

func schliessen() -> void:
	if not visible:
		return
	_sichern()
	visible = false
	_name.release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu", 1.2)

func _sichern() -> void:
	Spiel.milbe_einrichten(_name.text if _name.text.strip_edges() != "" else Reitmilbe.NAMEN[0], _hut)
	_markieren()

func _markieren() -> void:
	for h: String in _huete:
		(_huete[h] as Button).add_theme_stylebox_override("normal", Filzkasten.neu(Stil.KORALLE if h == _hut else Stil.FILZ_HELL, 18.0))

## Beim Tippen gehört die Tastatur dem Namen: E schließt die Karte nicht, Esc schon.
func _input(e: InputEvent) -> void:
	if visible and e.is_action_pressed("menue"):
		schliessen()
		get_viewport().set_input_as_handled()
