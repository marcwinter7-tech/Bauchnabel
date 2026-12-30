class_name RingPlatzhalter
extends RockoPlatzhalter
## Einfache Netze für Schicht 13, solange es die Blender-Modelle nicht gibt: Ring, Rostplatten, Klangmuster und Glockenturm.

const ALLE := ["glockenturm"]
const RUND := 104                      # Ecken rund um den Ring
const UMS_ROHR := 20
const ROSTTOENE := [Color("6e2f14"), Color("9a4a1e"), Color("b9622a"), Color("4c2415"), Color("83401f")]

static var _bilder: Array[ImageTexture] = []

static func rost() -> StandardMaterial3D:
	if not _stoffe.has("rost"):
		var s := Moor._rost()
		s.vertex_color_use_as_albedo = false
		_stoffe["rost"] = s
	return _stoffe["rost"]

## Der Ring selbst: Farbe je Eckpunkt, von Rost bis Silber
static func ringstoff() -> StandardMaterial3D:
	if not _stoffe.has("ring"):
		var s := StandardMaterial3D.new()
		s.vertex_color_use_as_albedo = true
		s.metallic = 0.55
		s.roughness = 0.36
		_stoffe["ring"] = s
	return _stoffe["ring"]

## Leuchtende Klangfigur auf dem Metall
static func musterstoff() -> StandardMaterial3D:
	if not _stoffe.has("muster"):
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
		s.albedo_texture = muster(0)
		_stoffe["muster"] = s
	return _stoffe["muster"]

## Acht Klangfiguren wie Sand auf einer Platte: Linien, auf denen sie stillsteht
static func muster(form: int) -> ImageTexture:
	if _bilder.is_empty():
		for f in 8:
			var b := Image.create(96, 96, true, Image.FORMAT_RGBA8)
			for y in 96:
				for x in 96:
					var p := Vector2(x - 47.5, y - 47.5) / 47.5
					var r := p.length()
					var a := p.angle()
					var n := 2 + f % 4
					var h := cos(r * (5.0 + f)) * cos(a * n) if f < 4 else cos(p.x * (4.0 + f)) * cos(p.y * 5.0) - cos(p.x * 5.0) * cos(p.y * (4.0 + f)) * 0.8
					var hell := exp(-absf(h) * 9.0) * smoothstep(1.0, 0.75, r) + 0.7 * exp(-absf(r - 0.86) * 26.0)
					b.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(hell, 0.0, 1.0)))
			b.generate_mipmaps()
			_bilder.append(ImageTexture.create_from_image(b))
	return _bilder[form % 8]

## Ein Stück, das sich auf das Rohr legt. breit = halbe Kantenlänge in Metern
static func auflage(breit: float) -> ArrayMesh:
	const N := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in N + 1:
		for i in N + 1:
			var u := Vector2(i, j) / N
			var q := (u * 2.0 - Vector2.ONE) * breit
			st.set_uv(u)
			st.set_normal(_auf_rohr(q, 0.0) - _auf_rohr(q, -1.0))
			st.add_vertex(_auf_rohr(q, 0.0))
	for j in N:
		for i in N:
			var a := j * (N + 1) + i
			for e: int in [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]:
				st.add_index(e)
	return st.commit()

## Punkt über dem Rohr: x den Ring entlang, y um das Rohr herum (beides in Metern), hoch über dem Metall. Ursprung liegt auf dem Metall.
static func _auf_rohr(q: Vector2, hoch: float) -> Vector3:
	var r := Piercing.rohr(Spiel.bal)
	var a := q.y / (r + 0.3)
	return Vector3(q.x, cos(a) * (r + hoch) - r - q.x * q.x / (2.0 * (Piercing.gross(Spiel.bal) + r)), sin(a) * (r + hoch))

## Schuppige Rostplatte, gewölbt wie das Rohr. In echter Größe, Halbmesser 1,45 m
static func platte(form: int) -> ArrayMesh:
	var k := "platte%d" % form
	if _netze.has(k):
		return _netze[k]
	const ECKEN := 18
	const DICK := [0.0, 0.26, 0.34, 0.30, 0.36]
	const WEIT := [1.0, 0.93, 0.62, 0.55, 0.12]
	var z := RandomNumberGenerator.new()
	z.seed = 70 + form
	var rand := PackedFloat32Array()
	for i in ECKEN:
		rand.append(1.45 * z.randf_range(0.82, 1.08))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var punkt := func(s: int, i: int) -> Vector3:
		var a := (i % ECKEN) * TAU / ECKEN
		var r: float = rand[i % ECKEN] * WEIT[s]
		return _auf_rohr(Vector2(cos(a), sin(a)) * r, DICK[s] + 0.03 * sin((i % ECKEN) * 2.3 + s * 1.7 + form))
	for s in 4:
		for i in ECKEN:
			var e := [punkt.call(s, i), punkt.call(s, i + 1), punkt.call(s + 1, i), punkt.call(s + 1, i + 1)]
			for q: int in [0, 1, 2, 1, 3, 2]:
				st.add_vertex(e[q])
	for i in ECKEN:
		for v: Vector3 in [punkt.call(4, i), punkt.call(4, i + 1), Vector3(0, 0.36, 0)]:
			st.add_vertex(v)
	st.generate_normals()
	_netze[k] = st.commit()
	return _netze[k]

## Kantiger Rostfels, 1 m breit
static func fels(form: int) -> ArrayMesh:
	var k := "fels%d" % form
	if _netze.has(k):
		return _netze[k]
	var f := FastNoiseLite.new()
	f.seed = 40 + form
	f.frequency = 1.1
	var q := SphereMesh.new()
	q.radial_segments = 13
	q.rings = 7
	var a := q.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i: int in a[Mesh.ARRAY_INDEX]:
		var p := v[i]
		var g := p * (1.0 + 0.55 * f.get_noise_3dv(p * 2.0))
		st.add_vertex(Vector3(snappedf(g.x, 0.13), snappedf(g.y, 0.17), snappedf(g.z, 0.13)))
	st.generate_normals()
	_netze[k] = st.commit()
	return _netze[k]

# ---------- Dinge ----------

func _glockenturm() -> Node3D:
	var n := Node3D.new()
	for k in 4:
		var a := (k + 0.5) * TAU / 4.0
		var p := Vector3(cos(a), 0, sin(a))
		var st := teil(n, rolle(0.10, 0.07, 3.6), "HolzHell", p * 0.72 + Vector3.UP * 1.75)
		st.basis = Basis(Vector3.UP.cross(p).normalized(), -0.18)
		teil(n, kugel(0.13), "HolzHell", p * 0.42 + Vector3.UP * 3.5)
	teil(n, rolle(0.62, 0.62, 0.12), "HolzDunkel", Vector3(0, 3.5, 0))
	var g := Node3D.new()
	g.name = "Ring"
	g.position = Vector3(0, 3.35, 0)
	n.add_child(g)
	teil(g, reif(0.45, 0.09), "Stahl", Vector3(0, -0.52, 0), Vector3(PI * 0.5, 0, 0))
	teil(n, rolle(0.022, 0.022, 1.9), "Papier", Vector3(0.55, 2.3, 0), Vector3.ZERO, Vector3.ONE, "Seil")
	teil(n, kugel(0.07), "Koralle", Vector3(0.55, 1.35, 0))
	return n

## Vier Trommelstöcke, oben ein kleiner Piercingring, daneben hängt das Seil
static func turm() -> Node3D:
	var n := Node3D.new()
	for k in 4:
		var x := -1.0 if k % 2 else 1.0
		var z := -1.0 if k < 2 else 1.0
		teil(n, rolle(0.13, 0.10, 4.3), "HolzHell", Vector3(x * 0.75, 2.0, z * 0.75), Vector3(-z * 0.13, 0, x * 0.13))
		teil(n, kugel(0.21), "HolzHell", Vector3(x * 0.47, 4.12, z * 0.47), Vector3.ZERO, Vector3(1.0, 1.35, 1.0))
	for hoch: float in [0.9, 3.55]:
		for k in 4:
			var a := k * PI * 0.5
			var weit := 0.92 if hoch < 2.0 else 0.56
			teil(n, rolle(0.055, 0.055, weit * 2.0), "Koralle" if hoch < 2.0 else "Messing", Vector3(cos(a) * weit, hoch, sin(a) * weit), Vector3(PI * 0.5, 0, 0) if k % 2 == 0 else Vector3(0, 0, PI * 0.5))
	teil(n, rolle(0.06, 0.06, 1.2), "Messing", Vector3(0, 3.55, 0), Vector3(0, 0, PI * 0.5))
	var ring := Node3D.new()
	ring.name = "Ring"
	ring.position = Vector3(0, 3.5, 0)
	n.add_child(ring)
	teil(ring, reif(0.62, 0.10), "Stahl", Vector3(0, -0.66, 0), Vector3(PI * 0.5, 0, 0))
	teil(ring, kugel(0.17), "Messing", Vector3(0, -1.28, 0))
	var seil := Node3D.new()
	seil.name = "Seil"
	seil.position = Vector3(0, 0, 0.95)
	n.add_child(seil)
	teil(seil, rolle(0.03, 0.03, 2.5), "Creme", Vector3(0, 2.3, 0))
	teil(seil, rolle(0.07, 0.10, 0.32), "Koralle", Vector3(0, 1.0, 0))
	return n
