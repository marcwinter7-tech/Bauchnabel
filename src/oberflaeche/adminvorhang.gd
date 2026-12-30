class_name Adminvorhang
extends CanvasLayer
## Verdeckt das Bild, während der Admin-Modus die Welt austauscht.

const AUF_S := 0.45

var _flaeche: ColorRect
var _auf := false

func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flaeche = ColorRect.new()
	_flaeche.color = Stil.FILZ.darkened(0.35)
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flaeche)
	var l := Stil.schrift("Der Bauch wird umgebaut ...", 46, Stil.CREME, true, 10)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flaeche.add_child(l)

func aufziehen() -> void:
	_auf = true
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if _auf:
		_flaeche.modulate.a -= Admin.echt_dt / AUF_S
		if _flaeche.modulate.a <= 0.0:
			queue_free()
