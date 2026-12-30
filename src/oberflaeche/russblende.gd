class_name Russblende
extends CanvasLayer
## Wer mit der Haarspray-Fackel zu nah dran steht, hat zehn Sekunden Ruß im Visier.

const DAUER := 10.0

var _bild := ColorRect.new()
var _uhr := 0.0

func _ready() -> void:
	layer = 55
	_bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/russblende.gdshader")
	_bild.material = m
	add_child(_bild)

func _process(dt: float) -> void:
	_uhr += dt
	(_bild.material as ShaderMaterial).set_shader_parameter("dicht", smoothstep(0.0, 0.25, _uhr) * (1.0 - smoothstep(DAUER * 0.55, DAUER, _uhr)))
	(_bild.material as ShaderMaterial).set_shader_parameter("seite", _bild.size.x / maxf(1.0, _bild.size.y))
	if _uhr >= DAUER:
		queue_free()
