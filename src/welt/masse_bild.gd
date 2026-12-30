class_name MasseBild
extends MeshInstance3D
## Zeichnet die Oberfläche der Masse unter den einzelnen Teilen. Die Höhen gehen als Textur an die Grafikkarte.

var masse: Masse
var _hoch: PackedFloat32Array
var _neu := false
var _bild: Image
var _textur: ImageTexture

func aufbauen(m: Masse, t: Thema) -> void:
	masse = m
	_hoch = m.hoch.duplicate()
	for k in _hoch.size():
		_hoch[k] = _sichtbar(k)
	_bild = Image.create_from_data(Masse.N, Masse.N, false, Image.FORMAT_RF, _hoch.to_byte_array())
	_textur = ImageTexture.create_from_image(_bild)
	var s: ShaderMaterial = Look.material(t.stoff_boden)
	s.set_shader_parameter("hoehen", _textur)
	material_override = s
	mesh = _scheibe()
	custom_aabb = AABB(Vector3(-21, -200, -21), Vector3(42, 210, 42))

## Kreisrundes Netz, doppelt so fein wie die Masse, damit die Ränder weich aussehen.
func _scheibe() -> ArrayMesh:
	var n := (Masse.N - 1) * 2 + 1
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n:
		for i in n:
			v.append(Vector3(i * Masse.M * 0.5 - Masse.HALB, 0, j * Masse.M * 0.5 - Masse.HALB))
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			if Vector2(v[k].x + 0.12, v[k].z + 0.12).length() < Masse.RAND + 0.5:
				ix.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Wo nichts mehr liegt, taucht der Grund unter die Haut, damit beide nicht flimmern.
func _sichtbar(k: int) -> float:
	return masse.hoch[k] - 0.7 * (1.0 - smoothstep(0.05, 0.55, masse.hoch[k] - masse.boden[k]))

## punkte = Schlüssel aus Masse.geaendert
func nachziehen(punkte: Dictionary) -> void:
	for k: int in punkte:
		_hoch[k] = _sichtbar(k)
	_neu = _neu or not punkte.is_empty()

func alles_neu() -> void:
	for k in _hoch.size():
		_hoch[k] = _sichtbar(k)
	_neu = true

func _process(_dt: float) -> void:
	if _neu:
		_neu = false
		_bild.set_data(Masse.N, Masse.N, false, Image.FORMAT_RF, _hoch.to_byte_array())
		_textur.update(_bild)
