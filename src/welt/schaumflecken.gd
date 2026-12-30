class_name Schaumflecken
extends MultiMeshInstance3D
## Schaum, der liegen bleibt: wächst auf, wird braun, zerfällt. Höchstens vierzig Haufen zugleich.

const ANZAHL := 40
const WUCHS_S := 0.7

var see: Schlammsee
var _orte: Array[Vector3] = []
var _alter := PackedFloat32Array()
var _gross := PackedFloat32Array()
var _dran := 0
var _kruste := 20.0

func _ready() -> void:
	_kruste = float(Schlamm.zahlen(Spiel.bal)["schaum"]["kruste_s"])
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = Look.schaumfleck_netz()
	multimesh.instance_count = ANZAHL
	material_override = Look.material("schaum_fleck")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -70, -20), Vector3(40, 50, 40))
	_orte.resize(ANZAHL)
	_alter.resize(ANZAHL)
	_gross.resize(ANZAHL)
	_alter.fill(999.0)
	for i in ANZAHL:
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -500, 0)))

## Schaum trifft auf den Boden. Nah an einem frischen Haufen wächst dieser weiter.
func dazu(ort: Vector3, menge := 1.0) -> void:
	for i in ANZAHL:
		if _alter[i] < _kruste * 0.6 and _orte[i].distance_to(ort) < 0.55 + _gross[i] * 0.35:
			_gross[i] = minf(1.7, _gross[i] + 0.05 * menge)
			_alter[i] = minf(_alter[i], WUCHS_S)
			return
	_orte[_dran] = ort
	_alter[_dran] = 0.0
	_gross[_dran] = randf_range(0.55, 0.85)
	_dran = (_dran + 1) % ANZAHL

## 0 bis 1: wie viel frischer Schaum an dieser Stelle liegt
func staerke(ort: Vector3) -> float:
	var s := 0.0
	for i in ANZAHL:
		if _alter[i] < _kruste:
			s = maxf(s, 1.0 - Vector2(_orte[i].x - ort.x, _orte[i].z - ort.z).length() / (1.1 + _gross[i]))
	return s

func _process(dt: float) -> void:
	for i in ANZAHL:
		if _alter[i] > _kruste * 1.3:
			continue
		_alter[i] += dt
		var a := _alter[i]
		var g := _gross[i] * (1.0 - pow(1.0 - clampf(a / WUCHS_S, 0.0, 1.0), 3.0)) * (1.0 - smoothstep(_kruste, _kruste * 1.3, a))
		var o := _orte[i]
		o.y = see.masse.hoehe(o.x, o.z) + 0.02
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * maxf(g, 0.001)), o))
		multimesh.set_instance_custom_data(i, Color(minf(1.0, 0.4 + g), clampf(a / _kruste, 0.0, 1.0), 0, fmod(i * 0.618, 1.0)))
