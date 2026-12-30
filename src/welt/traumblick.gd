class_name Traumblick
extends CanvasLayer
## Schleier eines Traums über dem Bild: Farben werden weicher, der Rand der Welt wellt sich. Entsteht erst beim ersten Traum.

static var _da: Traumblick
var _stoff := ShaderMaterial.new()

static func stellen(welt: Welt, farbe: Color, staerke: float) -> void:
	if not is_instance_valid(_da):
		if staerke <= 0.0:
			return
		_da = Traumblick.new()
		welt.add_child(_da)
	_da.visible = staerke > 0.002
	_da._stoff.set_shader_parameter("farbe", farbe)
	_da._stoff.set_shader_parameter("staerke", staerke)

func _init() -> void:
	layer = -1 # unter der Anzeige
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stoff.shader = load("res://src/welt/traumblick.gdshader")
	r.material = _stoff
	add_child(r)
