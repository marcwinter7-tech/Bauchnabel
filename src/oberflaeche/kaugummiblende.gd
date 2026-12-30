class_name Kaugummiblende
extends CanvasLayer
## PATSCH: Die Riesenblase klebt am Visier, reißt auf und rutscht in Fetzen herunter.

const ZU_S := 1.05
const AB_S := 3.4

var _bild := ColorRect.new()
var _uhr := 0.0

func _ready() -> void:
	layer = 60
	_bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/kaugummiblende.gdshader")
	_bild.material = m
	add_child(_bild)

func _process(dt: float) -> void:
	_uhr += minf(dt, 0.05)
	var t := clampf((_uhr - ZU_S) / AB_S, 0.0, 1.0)
	(_bild.material as ShaderMaterial).set_shader_parameter("ab", t)
	(_bild.material as ShaderMaterial).set_shader_parameter("seite", _bild.size.x / maxf(1.0, _bild.size.y))
	if t >= 1.0:
		queue_free()
