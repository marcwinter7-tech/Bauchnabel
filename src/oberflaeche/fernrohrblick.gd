class_name Fernrohrblick
extends Control
## Der Blick durchs Fernrohr der Pfefferkanone: runder Ausschnitt, Messingring und ein Fadenkreuz, das auf der Nase golden wird.

var staerke := 0.0:
	set(w):
		if w != staerke:
			staerke = w
			visible = w > 0.0
			(material as ShaderMaterial).set_shader_parameter("staerke", w)
var gold := 0.0

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/fernrohrblick.gdshader")
	material = m

func _process(_dt: float) -> void:
	if visible:
		(material as ShaderMaterial).set_shader_parameter("gross", size)
		(material as ShaderMaterial).set_shader_parameter("gold", gold)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
