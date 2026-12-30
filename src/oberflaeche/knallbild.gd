class_name Knallbild
extends CanvasLayer
## Was ein Knall mit dem Bild macht: Die Luft biegt sich ringförmig, und auf dem Visier bleibt für sechs Sekunden Ruß.

const RUSS_S := 6.0
const RING_S := 0.55

static var _da: Knallbild

var _welle := ColorRect.new()
var _russ := ColorRect.new()
var _ringe: Array = []                # [Ort in der Welt, Stärke, Zeit]
var _menge := 0.0
var _uhr := RUSS_S

func _ready() -> void:
	_da = self
	name = "Knallbild"
	layer = 0
	for r: Array in [[_welle, "knallwelle"], [_russ, "russvisier"]]:
		var c: ColorRect = r[0]
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.visible = false
		var m := ShaderMaterial.new()
		m.shader = load("res://src/oberflaeche/%s.gdshader" % r[1])
		c.material = m
		add_child(c)

static func welle(ort: Vector3, staerke: float) -> void:
	if is_instance_valid(_da) and Einstellungen.hole("wackeln"):
		if _da._ringe.size() >= 2:
			_da._ringe.pop_front()
		_da._ringe.append([ort, clampf(staerke, 0.0, 1.6), 0.0])

## Solange es kracht, hat außer dem Knall nichts im Bild zu suchen.
static func kracht() -> bool:
	return is_instance_valid(_da) and (not _da._ringe.is_empty() or _da._uhr < 1.2)

static func russig(menge: float) -> void:
	if is_instance_valid(_da):
		_da._menge = maxf(menge, _da._menge * (1.0 - _da._uhr / RUSS_S))
		_da._uhr = 0.0
		(_da._russ.material as ShaderMaterial).set_shader_parameter("saat", randf() * 50.0)

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	var gross := _welle.size
	var seite := gross.x / maxf(1.0, gross.y)
	var kam := get_viewport().get_camera_3d()
	var i := 0
	while i < _ringe.size():
		_ringe[i][2] += dt / RING_S
		if _ringe[i][2] >= 1.0:
			_ringe.remove_at(i)
		else:
			i += 1
	_welle.visible = false
	var m := _welle.material as ShaderMaterial
	m.set_shader_parameter("seite", seite)
	for k in 2:
		var wert := Vector4(0.5, 0.5, 0.0, 0.0)
		if k < _ringe.size() and kam and not kam.is_position_behind(_ringe[k][0]):
			var p := kam.unproject_position(_ringe[k][0]) / gross
			var t: float = _ringe[k][2]
			var nah := clampf(14.0 / maxf(4.0, kam.global_position.distance_to(_ringe[k][0])), 0.3, 2.0)
			wert = Vector4(p.x, p.y, (1.0 - pow(1.0 - t, 2.0)) * 0.85 * nah, _ringe[k][1] * (1.0 - t))
			_welle.visible = true
		m.set_shader_parameter("ring_a" if k == 0 else "ring_b", wert)
	_uhr = minf(RUSS_S, _uhr + dt)
	_russ.visible = _uhr < RUSS_S
	if _russ.visible:
		var r := _russ.material as ShaderMaterial
		r.set_shader_parameter("menge", _menge)
		r.set_shader_parameter("ab", _uhr / RUSS_S)
		r.set_shader_parameter("seite", seite)
