class_name Schlammblende
extends CanvasLayer
## Kopf unter Schlamm: Das Bild ist einen Moment braun, dann läuft der Schlamm in Nasen herunter.

const ZU_S := 0.75
const AB_S := 1.9

var _bild := ColorRect.new()
var _uhr := 0.0
var _bilder := 0

func _ready() -> void:
	layer = 60
	_bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/schlammblende.gdshader")
	_bild.material = m
	add_child(_bild)

func _process(dt: float) -> void:
	_bilder += 1
	if _bilder < 6: # der See wird gerade gebaut, das zählt nicht mit
		return
	_uhr += minf(dt, 0.05)
	var t := clampf((_uhr - ZU_S) / AB_S, 0.0, 1.0)
	(_bild.material as ShaderMaterial).set_shader_parameter("ab", t * t * (1.6 - 0.6 * t))
	(_bild.material as ShaderMaterial).set_shader_parameter("seite", _bild.size.x / maxf(1.0, _bild.size.y))
	if t >= 1.0:
		queue_free()
