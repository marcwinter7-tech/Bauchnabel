class_name Bildrate
extends CanvasLayer
## F3 blendet ein, wie viele Bilder je Sekunde der Rechner schafft und woran es hängt (Autoload "Bildzaehler").

var _text: Label
var _zeiten := PackedFloat32Array()
var _uhr := 0.0
var _karte_ms := 0.0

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
		RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), visible)
		_zeiten.clear()

func _process(dt: float) -> void:
	if not visible:
		return
	_zeiten.append(dt)
	_karte_ms = lerpf(_karte_ms, RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid()), 1.0 - exp(-dt * 3.0))
	if _zeiten.size() > 240:
		_zeiten = _zeiten.slice(-240)
	_uhr -= dt
	if _uhr > 0.0:
		return
	_uhr = 0.4
	var s := _zeiten.duplicate()
	s.sort()
	var schlecht := s[int(s.size() * 0.99)] # langsamstes Hundertstel: das spürt man als Ruckler
	var fenster := get_tree().root
	var a := fenster.scaling_3d_scale
	_text.text = "%d Bilder je Sekunde   Ruckler: %d   Grafikkarte: %.1f ms   Prozessor: %.1f ms\nGrafik: %s   Welt: %d x %d   Bildschirm: %d x %d   %.1f Mio. Dreiecke\n%s" % [
		Engine.get_frames_per_second(), int(1.0 / maxf(schlecht, 0.0001)), _karte_ms, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Grafik.NAMEN[Grafik.stufe()], fenster.size.x * a, fenster.size.y * a, fenster.size.x, fenster.size.y,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_video_adapter_name()]
