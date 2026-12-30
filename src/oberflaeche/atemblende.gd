class_name Atemblende
extends CanvasLayer
## Überdruck: Wer die Luft anhält, dem beschlägt das Visier.

var welt: Welt
var _bild := ColorRect.new()

func _ready() -> void:
	layer = 4 # unter den Anzeigen
	_bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/atemblende.gdshader")
	_bild.material = m
	_bild.visible = false
	add_child(_bild)

func _process(_dt: float) -> void:
	var b := welt.ich.druck.beschlag
	_bild.visible = b > 0.01
	if _bild.visible:
		(_bild.material as ShaderMaterial).set_shader_parameter("dicht", b)
		(_bild.material as ShaderMaterial).set_shader_parameter("seite", _bild.size.x / maxf(1.0, _bild.size.y))
