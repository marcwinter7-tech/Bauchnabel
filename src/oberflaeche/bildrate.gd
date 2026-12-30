class_name Bildrate
extends CanvasLayer
## F3 blendet ein, wie viele Bilder je Sekunde der Rechner schafft (Autoload "Bildzaehler").

var _text: Label
var _zeiten := PackedFloat32Array()
var _uhr := 0.0

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_text = Stil.schrift("", 20, Stil.CREME, false, 8)
	_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_text.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_text)
	visible = false

func _unhandled_key_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k and k.pressed and not k.echo and k.keycode == KEY_F3:
		visible = not visible
		_zeiten.clear()

func _process(dt: float) -> void:
	if not visible:
		return
	_zeiten.append(dt)
	if _zeiten.size() > 240:
		_zeiten = _zeiten.slice(-240)
	_uhr -= dt
	if _uhr > 0.0:
		return
	_uhr = 0.4
	var s := _zeiten.duplicate()
	s.sort()
	var schlecht := s[int(s.size() * 0.99)] # langsamstes Hundertstel: das spürt man als Ruckler
	_text.text = "%d Bilder je Sekunde   Ruckler: %d   Grafik: %s   %.1f Mio. Dreiecke" % [Engine.get_frames_per_second(), int(1.0 / maxf(schlecht, 0.0001)), Grafik.NAMEN[Grafik.stufe()], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6]
