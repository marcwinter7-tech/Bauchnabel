class_name Stil
extends RefCounted
## Farben, Schriften und Formen der Oberfläche. Alles sieht aus wie genähter Filz.

const FILZ := Color("123f47")
const FILZ_HELL := Color("1c5a62")
const CREME := Color("f6e8cf")
const CREME_DUNKEL := Color("d9c4a0")
const GARN := Color("f2c36b")
const KORALLE := Color("e2502f")
const HAUT := Color("eaa582")
const TINTE := Color("3a1a10")
const GRUEN := Color("7fbf8e")

static var _anzeige: Font
static var _text: Font

static func anzeige() -> Font:
	if _anzeige == null:
		_anzeige = load("res://assets/schriften/anzeige.tres")
	return _anzeige

static func text() -> Font:
	if _text == null:
		_text = load("res://assets/schriften/text.tres")
	return _text

static func schrift(t: String, groesse: int, farbe := CREME, gross := false, umriss := 0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", anzeige() if gross else text())
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	if umriss > 0:
		l.add_theme_constant_override("outline_size", umriss)
		l.add_theme_color_override("font_outline_color", Color(TINTE, 0.85))
	return l

## Zu lange Texte in gleich lange Zeilen teilen
static func umbrochen(l: Label, text: String, breit: float) -> String:
	var zeilen := ceili(l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x / breit)
	for k in range(1, zeilen):
		var mitte := text.length() * k / zeilen
		for d in 30:
			for i: int in [mitte - d, mitte + d]:
				if i > 0 and i < text.length() and text[i] == " ":
					text[i] = "\n"
					break
			if text.count("\n") >= k: break
	return text

static func knopf(t: String, groesse := 28, farbe := KORALLE) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", anzeige())
	b.add_theme_font_size_override("font_size", groesse)
	for zustand: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(zustand, CREME)
	b.add_theme_color_override("font_disabled_color", Color(CREME, 0.45))
	b.add_theme_stylebox_override("normal", Filzkasten.neu(farbe, 18.0))
	b.add_theme_stylebox_override("hover", Filzkasten.neu(farbe.lightened(0.12), 18.0))
	b.add_theme_stylebox_override("pressed", Filzkasten.neu(farbe.darkened(0.15), 18.0))
	b.add_theme_stylebox_override("disabled", Filzkasten.neu(FILZ_HELL.darkened(0.1), 18.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func() -> void: Klang.spiele_flach("ui_drueber", 1.0, 0.5))
	b.pressed.connect(func() -> void: Klang.spiele_flach("ui_klick"))
	return b

static func kasten(farbe := FILZ, radius := 26.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Filzkasten.neu(farbe, radius))
	return p
