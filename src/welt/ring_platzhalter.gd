class_name RingPlatzhalter
extends RockoPlatzhalter
## Einfache Netze für Schicht 13, solange es die Blender-Modelle nicht gibt: Ring, Rostplatten, Klangmuster, Stimmgabel, Funde.

const ALLE := ["funde_13", "schloss", "glockenring", "kletterseil", "glockenturm", "rostfresser", "magnetschuhe"]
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

# ---------- Werkzeuge ----------

static func in_haenden(datei: String, fremd := false) -> Node3D:
	if RockoPlatzhalter.gibt_es(datei):
		return Look.werkzeug_laden(datei)
	var w := _griffe("fusselharke", fremd)
	var stiel := w.find_child("Stiel", true, false) as MeshInstance3D
	for n: String in ["Kamm", "Baumel"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	stiel.mesh = _liegend(0.034, 0.62, 0.30)
	_stoffen(stiel, "Leder")
	_hand(stiel, _liegend(0.020, 0.34, -0.16), "Stahl")
	_hand(stiel, kasten(0.26, 0.030, 0.045), "Stahl", Vector3(0, 0, -0.34))
	var zinken := Node3D.new()
	zinken.name = "Zinken"
	stiel.add_child(zinken)
	for s: float in [-0.115, 0.115]:
		_hand(zinken, kasten(0.030, 0.026, 0.50), "Stahl", Vector3(s, 0, -0.60))
	for s: float in [-0.04, 0.04]: # hier sind zwei abgebrochen
		_hand(stiel, kasten(0.030, 0.026, 0.05), "Stahl", Vector3(s, 0, -0.38), Vector3(0, 0, s * 8.0))
	var tief := Node3D.new()
	tief.name = "kauf_tief"
	zinken.add_child(tief)
	var hoch := Node3D.new()
	hoch.name = "kauf_hoch"
	zinken.add_child(hoch)
	for s: float in [-0.115, 0.115]:
		for k in 2:
			_hand(tief, rolle(0.055, 0.055, 0.04, 6), "Messing", Vector3(s, 0, -0.62 - k * 0.09), Vector3(PI * 0.5, 0, 0))
		_hand(hoch, _liegend(0.034, 0.22, 0.0), "Glas", Vector3(s, 0, -0.76))
	if datei == "klangprisma":
		var p := _hand(zinken, rolle(0.085, 0.085, 0.20, 3), "Spiegel", Vector3(0, 0, -0.62), Vector3.ZERO, "Prisma")
		p.rotation.x = 0.3
	return _fremd(w) if fremd else w

# ---------- Dinge ----------

func _schloss() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(0.62, 0.56, 0.24), "Kupfer", Vector3(0, -0.18, 0), Vector3.ZERO, Vector3.ONE, "Koerper")
	teil(n, reif(0.22, 0.045), "Stahl", Vector3(0, 0.14, 0), Vector3(PI * 0.5, 0, 0), Vector3(1, 1, 1.3))
	for s: float in [-0.06, 0.06]:
		teil(n, kugel(0.085), "Koralle", Vector3(s, -0.12, 0.12), Vector3.ZERO, Vector3(1, 1, 0.4))
	teil(n, kasten(0.115, 0.115, 0.06), "Koralle", Vector3(0, -0.18, 0.12), Vector3(0, 0, PI * 0.25))
	return n

func _glockenring() -> Node3D:
	var n := Node3D.new()
	teil(n, reif(0.34, 0.075), "Stahl", Vector3(0, -0.36, 0), Vector3(PI * 0.5, 0, 0))
	teil(n, rolle(0.035, 0.035, 0.5), "HolzDunkel", Vector3(0, 0.12, -0.12), Vector3(0.5, 0, 0))
	return n

func _rostfresser() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(0.24, 0.20, 0.05), "Kupfer")
	teil(n, rolle(0.07, 0.07, 0.03), "Creme", Vector3(0, 0.02, 0.03), Vector3(PI * 0.5, 0, 0))
	teil(n, kasten(0.012, 0.07, 0.012), "Koralle", Vector3(0, 0.05, 0.05), Vector3.ZERO, Vector3.ONE, "Nadel")
	return n

func _magnetschuhe() -> Node3D:
	var n := Node3D.new()
	for s: float in [-0.13, 0.13]:
		teil(n, kasten(0.17, 0.12, 0.36), "Koralle", Vector3(s, 0.06, -0.03))
		for q: float in [-0.06, 0.06]:
			teil(n, kasten(0.05, 0.06, 0.12), "Stahl", Vector3(s + q, 0.03, -0.25))
	return n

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

func _funde_13() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("nietenarmband")
	teil(f, rolle(0.46, 0.46, 0.34, 26), "LederDunkel")
	teil(f, rolle(0.41, 0.41, 0.36, 26), "Kohle")
	for k in 9:
		var a := k * TAU / 9.0
		teil(f, rolle(0.08, 0.0, 0.16, 8), "Stahl", Vector3(cos(a), 0, sin(a)) * 0.52, Vector3(0, -a, -PI * 0.5))
	f = neu.call("sicherheitsnadel")
	for s: float in [-0.12, 0.10]:
		teil(f, rolle(0.028, 0.028, 0.95), "Stahl", Vector3(s, 0, 0), Vector3(0, 0, s * 0.35))
	teil(f, kasten(0.34, 0.2, 0.09), "Stahl", Vector3(0, 0.48, 0))
	teil(f, reif(0.09, 0.028), "Stahl", Vector3(0, -0.5, 0), Vector3(PI * 0.5, 0, 0))
	f = neu.call("dietrich")
	teil(f, reif(0.18, 0.04), "Messing", Vector3(0, 0.42, 0), Vector3(PI * 0.5, 0, 0))
	teil(f, rolle(0.035, 0.03, 0.8), "Messing", Vector3(0, -0.14, 0))
	teil(f, kasten(0.2, 0.05, 0.05), "Messing", Vector3(0.08, -0.52, 0))
	f = neu.call("saite")
	for k in 3:
		teil(f, reif(0.42 - k * 0.05, 0.014), "Kupfer", Vector3(0, 0.02 * k, 0), Vector3(PI * 0.5 + 0.12 * k, 0, 0.2 * k))
	teil(f, rolle(0.05, 0.05, 0.05), "Messing", Vector3(0, -0.44, 0))
	f = neu.call("lochmuenze")
	teil(f, reif(0.33, 0.17), "Messing", Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(1, 0.32, 1))
	f = neu.call("ohrstecker")
	teil(f, kugel(0.34), "Koralle", Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 0.55))
	teil(f, kugel(0.16), "Kohle", Vector3(0, 0.36, 0.02))
	teil(f, kasten(0.03, 0.72, 0.03), "Kohle", Vector3(0, 0, 0.18))
	for p: Vector2 in [Vector2(-0.17, 0.1), Vector2(0.17, 0.1), Vector2(-0.14, -0.16), Vector2(0.14, -0.16)]:
		teil(f, kugel(0.06), "Kohle", Vector3(p.x, p.y, 0.15), Vector3.ZERO, Vector3(1, 1, 0.4))
	teil(f, rolle(0.025, 0.025, 0.4), "Stahl", Vector3(0, 0, -0.3), Vector3(PI * 0.5, 0, 0))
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

## Rolle, die entlang der Blickrichtung liegt. mitte = Verschiebung nach hinten
static func _liegend(r: float, lang: float, mitte: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(rolle(r, r, lang, 24), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, mitte)))
	return st.commit()
