class_name Ladebild
extends CanvasLayer
## Liegt über allem, während das Spiel startet: übersetzt die Oberflächen, baut die Welt und gibt den
## Blick erst frei, wenn alles fertig ist. An der Grafik stellt es nichts um.

signal weg

const SZENE := "res://src/oberflaeche/spielszene.tscn"
const EINPENDELN := 12                  # so viele Bilder darf die neue Welt im Verborgenen zeichnen

static var da: Ladebild
var _balken: ProgressBar
var _text: Label
var _flaeche: Control

static func starten(baum: SceneTree) -> void:
	if is_instance_valid(da):
		return
	da = Ladebild.new()
	baum.root.add_child(da)
	da._laden()

func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flaeche = Control.new()
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flaeche.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_flaeche)
	_flaeche.add_child(Titelbild.holen())
	var teile := balken(_flaeche, "Die Schuhe werden geschnürt …")
	_text = teile[0]
	_balken = teile[1]

## Schriftzug oben, unten Text und Balken auf dunklem Verlauf. Gibt [Text, Balken] zurück. Das Update sieht genauso aus.
static func balken(auf: Control, was: String) -> Array:
	var g := Gradient.new() # nur unten dunkel, wo der Balken steht
	g.colors = PackedColorArray([Color(Stil.FILZ.darkened(0.55), 0.0), Color(Stil.FILZ.darkened(0.55), 0.85)])
	var verlauf := GradientTexture2D.new()
	verlauf.gradient = g
	verlauf.fill_to = Vector2(0, 1)
	var dunkel := TextureRect.new()
	dunkel.texture = verlauf
	dunkel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dunkel.set_anchors_preset(Control.PRESET_FULL_RECT)
	dunkel.anchor_top = 0.68
	auf.add_child(dunkel)
	auf.add_child(Titelbild.schriftzug())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	auf.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 90)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var text := Stil.schrift(was, 30, Stil.CREME, false, 12)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(text)
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.001
	b.show_percentage = false
	b.custom_minimum_size = Vector2(620, 26)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("background", _rund(Color(Stil.FILZ.darkened(0.5), 0.9)))
	b.add_theme_stylebox_override("fill", _rund(Stil.KORALLE))
	v.add_child(b)
	return [text, b]

static func _rund(farbe: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farbe
	s.set_corner_radius_all(13)
	s.set_border_width_all(4)
	s.border_color = Color(Stil.FILZ.darkened(0.5), 0.9)
	return s

func _stand(anteil: float, text := "") -> void:
	_balken.value = anteil
	if text != "":
		_text.text = text

func _laden() -> void:
	var baum := get_tree()
	var t0 := Time.get_ticks_msec()
	# Ohne Bildsperre, sonst wartet jeder kleine Ladeschritt auf den Bildschirm
	Einstellungen.laden_ohne_bremse(true)
	await Aufwaermen.alles(baum, func(x: float) -> void: _stand(0.8 * x))
	var t1 := Time.get_ticks_msec()
	_stand(0.82, "Brunos Haare werden gekämmt …")
	for i in 2:
		await baum.process_frame
	if Netz.verbunden and not Spiel.bin_gastgeber(): # das Laden dauert, der Gastgeber hat inzwischen weitergespielt
		await _stand_holen(baum)
	baum.change_scene_to_file(SZENE)
	while baum.current_scene == null or baum.current_scene.scene_file_path != SZENE:
		await baum.process_frame
	var anhalten := not Netz.verbunden
	baum.paused = anhalten # das Spiel fängt erst an, wenn man es sieht
	var t2 := Time.get_ticks_msec()
	for i in EINPENDELN:
		_stand(0.86 + 0.06 * i / EINPENDELN)
		await baum.process_frame
	_stand(1.0)
	Einstellungen.laden_ohne_bremse(false)
	print("Laden: Oberflächen %.1f s, Welt %.1f s, Einpendeln %.1f s" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_msec() - t2) / 1000.0])
	da = null
	if anhalten:
		baum.paused = false
	weg.emit()
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(_flaeche, "modulate:a", 0.0, 0.7)
	await tw.finished
	queue_free()

func _stand_holen(baum: SceneTree) -> void:
	var da_ist := [false]
	Spiel.stand_ersetzt.connect(func() -> void: da_ist[0] = true, CONNECT_ONE_SHOT)
	Spiel.stand_erbitten()
	while Netz.verbunden and not da_ist[0]:
		await baum.process_frame
