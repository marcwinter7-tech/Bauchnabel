class_name Sensenlicht
extends MeshInstance3D
## Ein breiter, flacher Lichtstreifen fährt auf Kniehöhe über den Boden, dann glüht seine Kante kurz nach.

const FAEHRT_S := 0.38
const GLUEHT_S := 0.9

var welt: Welt
var _t := 0.0
var _o := Vector3.ZERO
var _hin := Vector3.FORWARD
var _wucht := 1.0
var _lampe: OmniLight3D

func los(o: Vector3, hin: Vector3, wucht: float) -> void:
	_o = o
	_hin = hin
	_wucht = wucht
	var q := PlaneMesh.new()
	q.size = Vector2(float(Salzkristalle.zahlen(Spiel.bal)["umbau"]["breite_m"]), 1.0)
	mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/welt/sensenlicht.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lampe = OmniLight3D.new()
	_lampe.light_color = Color("ffd2c4")
	_lampe.omni_range = 11.0
	_lampe.top_level = true
	add_child(_lampe)
	_process(0.0)

func _process(dt: float) -> void:
	_t += dt
	var f := minf(1.0, _t / FAEHRT_S)
	var weit := maxf(0.4, Lichtsense.WEIT_M * f)
	var hoch := float(Salzkristalle.zahlen(Spiel.bal)["umbau"]["hoehe_m"])
	var quer := _hin.cross(Vector3.UP)
	# hinten bei einem selbst, vorn die Kante
	global_transform = Transform3D(Basis(quer, Vector3.UP, -_hin * weit), _o + _hin * weit * 0.5 + Vector3.UP * hoch)
	var rest := clampf(1.0 - (_t - FAEHRT_S) / GLUEHT_S, 0.0, 1.0)
	set_instance_shader_parameter("kraft", rest * rest * _wucht)
	_lampe.global_position = _o + _hin * weit + Vector3.UP * hoch
	_lampe.light_energy = 5.0 * rest * rest * _wucht
	if rest <= 0.0:
		queue_free()
