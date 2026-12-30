class_name FestivalPlatzhalter
extends RockoPlatzhalter
## Einfache Netze für das Milben-Festival (Schicht 15), bis die Blender-Modelle da sind. Knotennamen wie in der Bauvorlage.

static var _seide: ShaderMaterial
static var _motte: ShaderMaterial
static var _mottennetz: ArrayMesh
static var _papier: Dictionary = {}

static func bau(name: String) -> Node3D:
	if gibt_es(name):
		return Modelle.laden(name)
	var n: Node3D = (new() as FestivalPlatzhalter).call("_" + name)
	n.name = name
	return n

# ---------- Stoffe ----------

static func seide() -> ShaderMaterial:
	if _seide == null:
		_seide = Look.shader_material("seide_platz", Look._licht_werte().merged({"rausch": load(Look.T + "rausch3d.res")}))
		_anmelden("seide_platz", _seide)
	return _seide

static func mottenstoff() -> ShaderMaterial:
	if _motte == null:
		_motte = Look.shader_material("motte_platz", Look._licht_werte())
		_anmelden("motte_platz", _motte)
	return _motte

## Look setzt Tiefe und Abend auf allen Stoffen, die es kennt.
static func _anmelden(name: String, m: ShaderMaterial) -> void:
	for q: String in Look._tiefe:
		m.set_shader_parameter(q, Look._tiefe[q])
	Look._mat[name] = m

## Von selbst leuchtend, ohne Schatten: Lampions, Glühbirnen, Mond
static func leuchtet(farbe: Color, hell := 1.0) -> StandardMaterial3D:
	var k := farbe.to_html() + "%.2f" % hell
	if not _papier.has(k):
		var s := StandardMaterial3D.new()
		s.albedo_color = farbe * 0.5
		s.emission_enabled = true
		s.emission = farbe
		s.emission_energy_multiplier = hell
		s.roughness = 0.8
		_papier[k] = s
	return _papier[k]

static func zuglicht(farbe: Color) -> StandardMaterial3D:
	var q := StandardMaterial3D.new()
	q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.albedo_color = farbe
	return q

# ---------- Nest und Motte ----------

## Kokon, 1 m im Durchmesser, oben zu einem Faden gezogen. Drei Formen
static func nestnetz(k: int) -> ArrayMesh:
	var name := "mottennest%d" % k
	if _netze.has(name):
		return _netze[name]
	const RINGE := 18
	const RUND := 26
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var bauch: float = [0.42, 0.5, 0.36][k]
	var punkt := func(i: int, j: int) -> Vector3:
		var t := i / float(RINGE)
		var r := bauch * pow(sin(PI * pow(t, 0.72)), 0.75) if t < 1.0 else 0.0
		var a := j * TAU / RUND
		r *= 1.0 + 0.07 * sin(a * 3.0 + k * 2.0 + t * 5.0) + 0.04 * sin(a * 5.0 - t * 9.0)
		return Vector3(sin(a) * r, 0.62 - 1.14 * t, cos(a) * r)
	for i in RINGE:
		for j in RUND:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				st.add_vertex(punkt.call(i + q.x, (j + q.y) % RUND))
	st.index()
	st.generate_normals()
	_netze[name] = st.commit()
	return _netze[name]

## 0,9 m Spannweite, schaut nach -Z. Die Flügel bewegt der Shader.
static func mottennetz() -> ArrayMesh:
	if _mottennetz:
		return _mottennetz
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dazu := func(m: Mesh, lage: Transform3D, farbe: Color) -> void:
		var a := m.surface_get_arrays(0)
		for i: int in a[Mesh.ARRAY_INDEX]:
			st.set_color(farbe)
			st.set_normal((lage.basis * (a[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			st.add_vertex(lage * (a[Mesh.ARRAY_VERTEX][i] as Vector3))
	var rund := kugel(0.5)
	rund.radial_segments = 10
	rund.rings = 6
	var pelz := Color(0, 0, 0)
	dazu.call(rund, Transform3D(Basis().scaled(Vector3(0.26, 0.24, 0.46)), Vector3(0, 0, 0.12)), pelz)
	dazu.call(rund, Transform3D(Basis().scaled(Vector3(0.27, 0.26, 0.26)), Vector3(0, 0.03, -0.17)), pelz)
	for s: float in [-1.0, 1.0]:
		dazu.call(rund, Transform3D(Basis().scaled(Vector3.ONE * 0.115), Vector3(0.075 * s, 0.07, -0.27)), Color(0, 0, 0.5))
		dazu.call(kasten(0.015, 0.2, 0.05), Transform3D(Basis.from_euler(Vector3(-0.7, 0, -0.5 * s)), Vector3(0.09 * s, 0.2, -0.27)), Color(0, 0, 1))
		var f := Color(0.0 if s < 0.0 else 1.0, 1, 0)
		for w: Array in [[Vector2(0.05, -0.22), Vector2(0.34, -0.40), Vector2(0.80, -0.30), Vector2(0.78, 0.02), Vector2(0.40, 0.10), Vector2(0.05, 0.06)], [Vector2(0.05, 0.02), Vector2(0.42, 0.08), Vector2(0.60, 0.26), Vector2(0.44, 0.48), Vector2(0.18, 0.40), Vector2(0.05, 0.20)]]:
			for q in range(1, 5):
				for e: int in [0, q, q + 1]:
					st.set_color(f)
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(w[e].x * s * 0.62, 0.05, w[e].y * 0.8))
	_mottennetz = st.commit()
	return _mottennetz

static func motte(silbern := 0.0, zufall := 0.3, leuchten := 0.0, tempo := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mottennetz()
	m.material_override = mottenstoff()
	m.set_instance_shader_parameter("allein", 1.0)
	m.set_instance_shader_parameter("werte", Vector4(tempo, zufall, silbern, leuchten))
	return m

## 9 m Spannweite, silbern, unter dem Bauch ein Haken für den Mond
func _grosse_motte() -> Node3D:
	var n := Node3D.new()
	var m := motte(1.0, 0.6, 0.12, 0.17)
	m.name = "Leib"
	m.scale = Vector3.ONE * 9.0
	m.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	n.add_child(m)
	for k in 4:
		var s := -1.0 if k % 2 else 1.0
		teil(n, rolle(0.07, 0.11, 2.2), "Creme", Vector3(0.7 * s, -1.6, -0.9 + 1.7 * (k / 2)), Vector3(0.15, 0, 0.25 * s), Vector3.ONE, "Bein_%d" % (k + 1))
	for p: Array in [["Mond", Vector3(0, -2.9, 0.2)], ["Sitz", Vector3(0, 1.4, 0.4)]]:
		var q := Node3D.new()
		q.name = p[0]
		q.position = p[1]
		n.add_child(q)
	return n

## Der Hauptscheinwerfer der Bühne, als Mond bemalt
func _mond() -> Node3D:
	var n := Node3D.new()
	eigen(n, kugel(1.5), leuchtet(Color(0.95, 0.94, 0.82), 1.5))
	var z := RandomNumberGenerator.new()
	z.seed = 4
	for k in 11:
		var d := Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)).normalized()
		var g := z.randf_range(0.16, 0.42)
		var m := eigen(n, kugel(1.0), leuchtet(Color(0.72, 0.70, 0.62), 1.0), d * 1.47)
		m.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(g, g, 0.07))
	teil(n, reif(0.26, 0.07), "Messing", Vector3(0, 1.65, 0), Vector3(PI * 0.5, 0, 0))
	return n

# ---------- Festplatz ----------

func _hauptbuehne() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(8.0, 1.0, 4.4), "HolzDunkel", Vector3(0, 0.3, 0))
	teil(n, kasten(8.3, 0.16, 4.7), "Holz", Vector3(0, 0.86, 0))
	for s: float in [-1.0, 1.0]:
		teil(n, rolle(0.16, 0.2, 5.6), "Holz", Vector3(3.8 * s, 3.2, 1.9))
		teil(n, rolle(0.16, 0.2, 5.6), "Holz", Vector3(3.8 * s, 3.2, -1.9))
		teil(n, kasten(1.1, 2.4, 1.0), "Kohle", Vector3(3.1 * s, 2.1, 1.2)) # Boxentürme
		for q in 2:
			teil(n, rolle(0.36, 0.36, 0.08, 26), "Stahl", Vector3(3.1 * s, 1.5 + 1.15 * q, 1.72), Vector3(PI * 0.5, 0, 0))
	for k in 9: # gestreiftes Dach
		teil(n, kasten(0.98, 0.12, 4.9), "Koralle" if k % 2 else "Creme", Vector3(-3.92 + 0.98 * k, 6.0 + 0.5 * cos((k - 4) * 0.36), 0), Vector3(0.10, 0, 0))
	teil(n, kasten(8.0, 4.6, 0.12), "Petrol", Vector3(0, 3.3, -2.1))
	teil(n, reif(0.55, 0.09), "Messing", Vector3(0, 7.2, 1.6), Vector3(PI * 0.5, 0, 0), Vector3.ONE, "Haken")
	for k in 9:
		eigen(n, kugel(0.13), leuchtet(Color(1.0, 0.76, 0.38), 2.2), Vector3(-3.8 + 0.95 * k, 5.75, 2.35))
	for p: Array in [["Tanz_0", Vector3(-1.3, 0.94, 0.2)], ["Tanz_1", Vector3(0, 0.94, 0.7)], ["Tanz_2", Vector3(1.3, 0.94, 0.2)], ["Tanz_3", Vector3(0, 0.94, -0.9)]]:
		var q := Node3D.new()
		q.name = p[0]
		q.position = p[1]
		n.add_child(q)
	return n

## Tor aus Zahnstochern mit Wimpeln
func _festtor() -> Node3D:
	var n := Node3D.new()
	for s: float in [-1.0, 1.0]:
		for k in 3:
			teil(n, rolle(0.08, 0.03, 4.6), "Holz", Vector3(2.0 * s + 0.12 * (k - 1), 2.1, 0.1 * k), Vector3(0, 0, 0.06 * (k - 1)))
	teil(n, rolle(0.07, 0.07, 4.8), "Holz", Vector3(0, 4.1, 0.1), Vector3(0, 0, PI * 0.5))
	teil(n, kasten(3.0, 0.8, 0.08), "Creme", Vector3(0, 3.6, 0.2))
	var t := Label3D.new()
	t.text = "MILBEN-FESTIVAL"
	t.font = Stil.anzeige()
	t.font_size = 64
	t.pixel_size = 0.0058
	t.modulate = Color("8a2f2a")
	t.outline_size = 0
	t.position = Vector3(0, 3.6, 0.26)
	n.add_child(t)
	for k in 8:
		var w := PrismMesh.new()
		w.size = Vector3(0.32, 0.4, 0.03)
		teil(n, w, ["Koralle", "Gelb", "Petrol", "Creme"][k % 4], Vector3(-1.75 + 0.5 * k, 3.0, 0.2), Vector3(PI, 0, 0))
	return n

## Teebeutelzelt, damit nicht alle Zelte gleich aussehen
func _teezelt() -> Node3D:
	var n := Node3D.new()
	var p := PrismMesh.new()
	p.size = Vector3(2.8, 2.1, 3.0)
	teil(n, p, "Papier", Vector3(0, 1.0, 0))
	p = PrismMesh.new()
	p.size = Vector3(1.0, 1.3, 0.1)
	eigen(n, p, leuchtet(Color(1.0, 0.68, 0.34), 1.3), Vector3(0, 0.62, 1.48))
	teil(n, kasten(0.5, 0.6, 0.05), "Koralle", Vector3(0.9, 1.9, 1.3), Vector3(0, 0, 0.3))
	return n

func _infozelt() -> Node3D:
	var n := _teezelt()
	teil(n, rolle(0.05, 0.05, 3.4), "Holz", Vector3(-1.5, 1.7, 1.4))
	teil(n, rolle(0.55, 0.55, 0.12, 28), "Petrol", Vector3(-1.5, 3.4, 1.4), Vector3(PI * 0.5, 0, 0))
	teil(n, kasten(0.14, 0.5, 0.2), "Creme", Vector3(-1.5, 3.3, 1.42))
	teil(n, kugel(0.09), "Creme", Vector3(-1.5, 3.68, 1.46))
	return n

func _zuckerwattestand() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(2.4, 1.0, 1.0), "Holz", Vector3(0, 0.5, 0))
	teil(n, kasten(2.6, 0.1, 1.2), "Creme", Vector3(0, 1.05, 0))
	for s: float in [-1.0, 1.0]:
		teil(n, rolle(0.05, 0.05, 1.7), "Creme", Vector3(1.15 * s, 1.9, 0.5))
	for k in 7:
		teil(n, kasten(0.38, 0.06, 1.5), "Rosa" if k % 2 else "Creme", Vector3(-1.14 + 0.38 * k, 2.72, 0.05), Vector3(0.32, 0, 0))
	for k in 4: # Zuckerwatte am Stiel
		teil(n, rolle(0.02, 0.02, 0.5), "Holz", Vector3(-0.8 + 0.5 * k, 1.3, 0.2))
		teil(n, kugel(0.2), "LampionRosa" if k % 2 else "Rosa", Vector3(-0.8 + 0.5 * k, 1.68, 0.2), Vector3.ZERO, Vector3(1, 1.15, 1))
	eigen(n, kugel(0.12), leuchtet(Color(1.0, 0.76, 0.38), 2.2), Vector3(0, 2.4, 0.4))
	var q := Node3D.new()
	q.name = "Schlange"
	q.position = Vector3(0, 0, 1.3)
	n.add_child(q)
	return n

## Streichholzrakete im Marmeladenglas
func _rakete() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(0.42, 0.42, 0.9, 28), "Glas", Vector3(0, 0.45, 0))
	teil(n, reif(0.42, 0.03), "Creme", Vector3(0, 0.88, 0))
	teil(n, rolle(0.36, 0.36, 0.2, 24), "Koralle", Vector3(0, 0.12, 0))
	var r := Node3D.new()
	r.name = "Rakete"
	n.add_child(r)
	teil(r, kasten(0.07, 1.5, 0.07), "Holz", Vector3(0.05, 0.9, 0))
	teil(r, rolle(0.15, 0.15, 0.62), "Koralle", Vector3(0, 1.5, 0))
	teil(r, rolle(0.17, 0.0, 0.3), "Gold", Vector3(0, 1.96, 0))
	for k in 3:
		teil(r, reif(0.15, 0.02), "Creme", Vector3(0, 1.3 + 0.17 * k, 0))
	return n

## Rockos Garderobe, wie er sie sich als Junge vorgestellt hat: offene Streichholzschachtel, 5 x 4 m. Die Tür schaut nach +Z.
func _garderobe() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(5.0, 0.16, 4.0), "Holz", Vector3(0, 0.08, 0))
	teil(n, kasten(5.0, 2.9, 0.12), "Creme", Vector3(0, 1.5, -1.95))
	for s: float in [-1.0, 1.0]:
		teil(n, kasten(0.12, 2.9, 4.0), "Creme", Vector3(2.45 * s, 1.5, 0))
		teil(n, kasten(1.75, 2.9, 0.12), "Koralle", Vector3(1.6 * s, 1.5, 1.95))
	teil(n, kasten(5.2, 0.14, 4.2), "Petrol", Vector3(0, 3.0, 0))
	var t := Node3D.new()
	t.name = "Tuer"
	t.position = Vector3(-0.72, 0, 1.97)
	n.add_child(t)
	teil(t, kasten(1.44, 2.5, 0.1), "HolzDunkel", Vector3(0.72, 1.36, 0))
	eigen(t, stern(0.36), leuchtet(Color(1.0, 0.8, 0.3), 1.3), Vector3(0.72, 1.8, 0.07))
	teil(t, kugel(0.07), "Messing", Vector3(1.28, 1.25, 0.09))
	teil(n, kasten(2.4, 0.7, 1.1), "Rosa", Vector3(-0.9, 0.55, -1.2)) # ein viel zu großes Sofa
	teil(n, kasten(2.4, 1.0, 0.35), "Rosa", Vector3(-0.9, 1.1, -1.7))
	teil(n, kasten(1.2, 1.4, 0.05), "Spiegel", Vector3(1.5, 1.7, -1.86))
	for k in 8:
		eigen(n, kugel(0.07), leuchtet(Color(1.0, 0.86, 0.6), 2.4), Vector3(1.5 + (0.7 if k % 2 else -0.7), 1.1 + 0.4 * (k / 2), -1.8))
	teil(n, kasten(0.5, 0.36, 0.02), "Papier", Vector3(1.5, 1.9, -1.82), Vector3(0, 0, 0.1))
	var zettel := Label3D.new()
	zettel.text = "Wenn ich mal berühmt bin,\ndarf Mutti in der ersten\nReihe sitzen."
	zettel.font = Stil.anzeige()
	zettel.font_size = 32
	zettel.pixel_size = 0.0011
	zettel.modulate = Color("2a3a7a")
	zettel.outline_size = 0
	zettel.position = Vector3(1.5, 1.9, -1.80)
	zettel.rotation.z = 0.1
	n.add_child(zettel)
	return n

static func stern(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for k in 10:
		var a := k * TAU / 10.0
		var b := (k + 1) * TAU / 10.0
		for p: Vector2 in [Vector2.ZERO, Vector2(sin(b), cos(b)) * (r * 0.42 if k % 2 == 0 else r), Vector2(sin(a), cos(a)) * (r if k % 2 == 0 else r * 0.42)]:
			st.add_vertex(Vector3(p.x, p.y, 0))
	return st.commit()

## Eine winzige Milbe mit Kopfhörern und einem einzelnen Schuh
func _kopfhoererkind() -> Node3D:
	var n := Modelle.laden("milbenkind")
	teil(n, reif(0.2, 0.025), "Kohle", Vector3(0, 0.34, 0), Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		teil(n, rolle(0.08, 0.08, 0.06), "Koralle", Vector3(0.2 * s, 0.32, 0), Vector3(0, 0, PI * 0.5))
	teil(n, kugel(0.1), "Petrol", Vector3(0.24, 0.12, 0.14), Vector3.ZERO, Vector3(0.7, 0.6, 1.2))
	return n

# ---------- In der Hand ----------

## Taschenlampe mit Spitzenschirm. Die Hand kommt von der Kitzelfeder.
static func lampe_in_der_hand(schwarm: bool) -> Node3D:
	if gibt_es("mottenlampe"):
		return Look.werkzeug_laden("mottenlampe")
	var w := Look.werkzeug_laden("kitzelfeder")
	for k in range(1, 6):
		var f := w.find_child("Feder_%d" % k, true, false) as MeshInstance3D
		if f:
			f.mesh = null
	var stiel := w.find_child("Stiel", true, false) as MeshInstance3D
	var kopf := Node3D.new()
	kopf.position = Vector3(0, 0, -0.16)
	stiel.add_child(kopf)
	teil(kopf, rolle(0.035, 0.045, 0.16), "Messing", Vector3(0, 0, 0.02), Vector3(-PI * 0.5, 0, 0))
	teil(kopf, rolle(0.045, 0.085, 0.09), "Petrol", Vector3(0, 0, -0.09), Vector3(-PI * 0.5, 0, 0))
	teil(kopf, rolle(0.088, 0.135, 0.07), "Spitze", Vector3(0, 0, -0.16), Vector3(-PI * 0.5, 0, 0))
	for k in 7:
		var a := k * TAU / 7.0
		teil(kopf, kugel(0.013), "Rosa", Vector3(sin(a) * 0.137, cos(a) * 0.137, -0.195))
	if schwarm:
		teil(kopf, rolle(0.018, 0.018, 0.11), "Gold", Vector3(0.05, 0.03, 0.05), Vector3(PI * 0.5, 0, 0))
	in_die_hand(kopf)
	var linse := MeshInstance3D.new()
	linse.name = "Linse"
	linse.mesh = rolle(0.07, 0.07, 0.01)
	linse.material_override = Look.stoff("Lampe", true)
	linse.position = Vector3(0, 0, -0.135)
	linse.rotation.x = PI * 0.5
	linse.layers = 3
	linse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	linse.visible = false
	kopf.add_child(linse)
	return w

# ---------- Funde ----------

func _funde_15() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("gummistiefel")
	teil(f, rolle(0.2, 0.25, 0.85), "Gelb", Vector3(0, 0.12, -0.12))
	teil(f, kugel(0.26), "Gelb", Vector3(0, -0.34, 0.14), Vector3.ZERO, Vector3(0.85, 0.7, 1.5))
	teil(f, kasten(0.42, 0.09, 0.85), "Kohle", Vector3(0, -0.52, 0.1))
	teil(f, reif(0.25, 0.035), "Kohle", Vector3(0, 0.54, -0.12))
	f = neu.call("hering")
	teil(f, rolle(0.05, 0.02, 1.1), "Stahl", Vector3(0, -0.05, 0))
	teil(f, reif(0.14, 0.045), "Stahl", Vector3(0.08, 0.52, 0), Vector3(PI * 0.5, 0, 0))
	f = neu.call("hut")
	teil(f, rolle(0.62, 0.6, 0.06, 32), "Holz", Vector3(0, -0.12, 0))
	teil(f, rolle(0.34, 0.27, 0.36, 28), "Holz", Vector3(0, 0.08, 0))
	teil(f, rolle(0.35, 0.33, 0.1, 28), "Koralle", Vector3(0, -0.04, 0))
	f = neu.call("grillzange")
	for s: float in [-1.0, 1.0]:
		teil(f, kasten(0.09, 1.15, 0.04), "Stahl", Vector3(0.13 * s, 0, 0), Vector3(0, 0, 0.16 * s))
		teil(f, kugel(0.1), "Stahl", Vector3(0.22 * s, -0.56, 0), Vector3.ZERO, Vector3(1, 1.2, 0.5))
	teil(f, kugel(0.09), "Koralle", Vector3(0, 0.58, 0))
	f = neu.call("sofortbild")
	teil(f, kasten(0.86, 1.04, 0.03), "Weiss")
	teil(f, kasten(0.72, 0.7, 0.034), "Petrol", Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, "Bild")
	for k in 4:
		teil(f, kugel(0.09), ["Koralle", "Gelb", "Creme", "Rosa"][k], Vector3(-0.24 + 0.16 * k, -0.02 + 0.05 * (k % 2), 0.02), Vector3.ZERO, Vector3(1, 1.2, 0.3))
	f = neu.call("stempel")
	teil(f, rolle(0.12, 0.09, 0.5), "Holz", Vector3(0, 0.22, 0))
	teil(f, kugel(0.17), "Holz", Vector3(0, 0.52, 0))
	teil(f, kasten(0.7, 0.2, 0.4), "HolzDunkel", Vector3(0, -0.12, 0))
	teil(f, kasten(0.66, 0.06, 0.36), "Rosa", Vector3(0, -0.24, 0))
	return n
