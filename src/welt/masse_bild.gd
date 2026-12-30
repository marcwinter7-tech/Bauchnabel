class_name MasseBild
extends MeshInstance3D
## Zeichnet die Oberfläche der Masse unter den einzelnen Teilen. Die Höhen gehen als Textur an die Grafikkarte.

var masse: Masse
var geaendert := false
var _bild: Image
var _textur: ImageTexture

func aufbauen(m: Masse, t: Thema) -> void:
	masse = m
	_bild = Image.create_from_data(Masse.N, Masse.N, false, Image.FORMAT_RF, m.hoch.to_byte_array())
	_textur = ImageTexture.create_from_image(_bild)
	var s := ShaderMaterial.new()
	s.shader = load("res://src/welt/masse.gdshader")
	s.set_shader_parameter("hoehen", _textur)
	s.set_shader_parameter("haut", ImageTexture.create_from_image(Image.create_from_data(Masse.N, Masse.N, false, Image.FORMAT_RF, m.boden.to_byte_array())))
	s.set_shader_parameter("faser", load(Look.T + "faser_hoehe.png"))
	s.set_shader_parameter("faser_n", load(Look.T + "faser_normal.png"))
	s.set_shader_parameter("tief", t.grund[0])
	s.set_shader_parameter("hell", t.grund[1])
	var z := RandomNumberGenerator.new()
	z.seed = 40 + t.nr
	var farben := PackedColorArray()
	for k in 8:
		farben.append(t.farbe(z).lerp((t.grund[1] as Color).srgb_to_linear(), 0.4))
	s.set_shader_parameter("sorten", farben)
	s.set_shader_parameter("licht_oben", Vector3(Look.LICHT_OBEN.r, Look.LICHT_OBEN.g, Look.LICHT_OBEN.b))
	s.set_shader_parameter("licht_unten", Vector3(Look.LICHT_UNTEN.r, Look.LICHT_UNTEN.g, Look.LICHT_UNTEN.b))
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

func _process(_dt: float) -> void:
	if geaendert:
		geaendert = false
		_bild.set_data(Masse.N, Masse.N, false, Image.FORMAT_RF, masse.hoch.to_byte_array())
		_textur.update(_bild)
