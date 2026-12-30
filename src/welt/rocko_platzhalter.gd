class_name RockoPlatzhalter
extends RefCounted
## Einfache Netze für alles bei Rocko, wofür es noch kein Blender-Modell gibt. Liegt die richtige Datei im Projekt, nimmt das
## Spiel automatisch sie (siehe modell()). Ist alles gebaut, kann diese Datei weg.

static var _stoffe: Dictionary = {}
static var _netze: Dictionary = {}

## Das echte Modell, sobald es da ist, sonst der Platzhalter mit denselben Knotennamen.
static func modell(name: String) -> Node3D:
	if ResourceLoader.exists(Look.M + name + ".glb"):
		return Modelle.laden(name)
	var bauer := (GrabenPlatzhalter.new() if name in GrabenPlatzhalter.ALLE else new()) as RockoPlatzhalter
	if not bauer.has_method("_" + name): # Schicht 15 hat eine eigene Datei
		return FestivalPlatzhalter.bau(name)
	var n: Node3D = bauer.call("_" + name)
	n.name = name
	return n

static func gibt_es(name: String) -> bool:
	return ResourceLoader.exists(Look.M + name + ".glb")

static func teil(eltern: Node3D, netz: Mesh, stoff: String, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz
	m.material_override = Look.stoff(stoff)
	m.set_meta("stoff", stoff)
	m.position = ort
	m.rotation = dreh
	m.scale = mass
	if name != "":
		m.name = name
	eltern.add_child(m)
	return m

static func kasten(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func rolle(unten: float, oben: float, hoch: float, seiten := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = unten
	c.top_radius = oben
	c.height = hoch
	c.radial_segments = seiten
	c.rings = 1
	return c

static func kugel(r: float) -> SphereMesh:
	var k := SphereMesh.new()
	k.radius = r
	k.height = 2.0 * r
	k.radial_segments = 20
	k.rings = 10
	return k

static func reif(r: float, dick: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - dick
	t.outer_radius = r + dick
	t.rings = 28
	t.ring_segments = 10
	return t

static func eigen(eltern: Node3D, netz: Mesh, stoff: Material, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "") -> MeshInstance3D:
	var m := teil(eltern, netz, "Creme", ort, dreh, mass, name)
	m.material_override = stoff
	return m

# ---------- Werkzeuge in der Hand ----------

## Solange das Modell der Discokugel fehlt, halten die Hände des Wirbelglases einen Nachbau am kurzen Seil.
static func werkzeug(datei: String, fremd := false) -> Node3D:
	if gibt_es(datei):
		return Look.werkzeug_laden(datei)
	var w := _griffe("wirbelglas", fremd)
	var weg := w.find_child("Glas", true, false) as Node3D
	for n: Node3D in weg.get_children():
		n.visible = false
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	if datei in ["juckstreuer", "fingerfarben"]:
		(weg as MeshInstance3D).mesh = rolle(0.075, 0.055, 0.17, 24)
		(weg as MeshInstance3D).position.y += 0.05
		(weg as MeshInstance3D).material_override = Look.stoff("Creme" if datei == "juckstreuer" else "Petrol", true)
		_hand(weg, rolle(0.062, 0.045, 0.05, 24), "Messing", Vector3(0, 0.105, 0))
		for k in 7: # Löcher im Deckel
			_hand(weg, rolle(0.006, 0.006, 0.004, 8), "Kohle", Vector3(0, 0.131, 0) + (Vector3(sin(k * 1.047), 0, cos(k * 1.047)) * 0.024 if k else Vector3.ZERO))
		_hand(weg, reif(0.071, 0.008), "Koralle", Vector3(0, -0.045, 0))
		for s: float in [-1.0, 1.0]: # Totenkopf, der sich kratzt
			_hand(weg, kugel(0.009), "Kohle", Vector3(0.016 * s, 0.022, 0.066))
		_hand(weg, kasten(0.03, 0.005, 0.006), "Kohle", Vector3(0, -0.004, 0.07))
		return w
	(weg as MeshInstance3D).mesh = spiegelkugel(0.105, 11)
	(weg as MeshInstance3D).position.y += 0.05
	_stoffen(weg, "Spiegel")
	_hand(weg, reif(0.022, 0.006), "Messing", Vector3(0, 0.12, 0), Vector3(PI * 0.5, 0, 0))
	return _fremd(w) if fremd else w

## Fertige Hände samt Bewegungen, auf die ein Nachbau gesetzt wird. fremd: für die Figur eines Mitspielers statt vor der Kamera
static func _griffe(datei: String, fremd: bool) -> Node3D:
	return Modelle.laden(datei) if fremd else Look.werkzeug_laden(datei)

static func _stoffen(n: Node3D, stoff: String) -> void:
	(n as MeshInstance3D).material_override = Look.stoff(stoff, true)
	n.set_meta("stoff", stoff)

static func _fremd(w: Node3D) -> Node3D:
	for m: MeshInstance3D in w.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("stoff"):
			m.material_override = Look.stoff(str(m.get_meta("stoff")))
			m.layers = 1
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return w

## Was ein Mitspieler in der Hand hat, wenn es dafür noch kein Modell gibt. null = kein Nachbau bekannt
static func fuer_mitspieler(name: String) -> Node3D:
	match name:
		"discokugel":
			return werkzeug(name, true)
		"basskanone", "donnerwolke":
			return GrabenPlatzhalter.in_haenden(name, true)
	return null

static func _hand(eltern: Node3D, netz: Mesh, stoff: String, ort := Vector3.ZERO, dreh := Vector3.ZERO, name := "") -> MeshInstance3D:
	var m := teil(eltern, netz, "Creme", ort, dreh, Vector3.ONE, name)
	m.material_override = Look.stoff(stoff, true)
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## Macht aus einem fertigen Modell ein Teil des Werkzeugs vor der Kamera: eigener Blickwinkel, kein Schatten.
static func in_die_hand(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("stoff"):
			m.material_override = Look.stoff(str(m.get_meta("stoff")), true)
		m.layers = 3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------- Schicht 12 ----------

## Kugel aus lauter kleinen Spiegelplättchen, jedes ein wenig anders gekippt
static func spiegelkugel(r: float, ringe: int) -> ArrayMesh:
	var name := "spiegel%.2f_%d" % [r, ringe]
	if _netze.has(name):
		return _netze[name]
	var z := RandomNumberGenerator.new()
	z.seed = ringe
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ort := func(b: float, l: float, w: float) -> Vector3: return Vector3(sin(b) * sin(l), cos(b), sin(b) * cos(l)) * w
	for i in ringe:
		var b0 := PI * i / ringe
		var b1 := PI * (i + 1) / ringe
		var n := maxi(5, roundi(2.0 * ringe * sin((b0 + b1) * 0.5)))
		for k in n:
			var l0 := TAU * k / n
			var l1 := TAU * (k + 0.93) / n
			var mitte := (ort.call((b0 + b1) * 0.5, (l0 + l1) * 0.5, 1.0) as Vector3 + Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)) * 0.10).normalized()
			var e := [ort.call(b0 + 0.02, l0, r), ort.call(b0 + 0.02, l1, r), ort.call(b1 - 0.02, l1, r), ort.call(b1 - 0.02, l0, r)]
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(mitte)
				st.set_uv(Vector2(q & 1, q >> 1))
				st.add_vertex(e[q])
	_netze[name] = st.commit()
	return _netze[name]

func _discokugel_welt() -> Node3D:
	var n := Node3D.new()
	teil(n, spiegelkugel(1.2, 18), "Spiegel")
	teil(n, kugel(1.16), "Kohle")
	teil(n, rolle(0.22, 0.16, 0.26), "Messing", Vector3(0, 1.25, 0))
	teil(n, reif(0.14, 0.035), "Messing", Vector3(0, 1.48, 0), Vector3(PI * 0.5, 0, 0))
	return n

func _discolaser_welt() -> Node3D:
	var n := _discokugel_welt()
	teil(n, reif(1.55, 0.09), "Petrol")
	for k in 8:
		var a := k * TAU / 8.0
		teil(n, rolle(0.09, 0.13, 0.4), "BKoralle" if k % 2 else "BSenf", Vector3(sin(a), 0, cos(a)) * 1.6, Vector3(PI * 0.5, a, 0))
	return n

func _glitzerbombe() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(0.17, 0.17, 0.36), "LampionRosa")
	teil(n, rolle(0.15, 0.15, 0.09), "Gold", Vector3(0, 0.22, 0))
	return n

func _gummihandschuh() -> Node3D:
	var n := Node3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.16
	c.height = 0.85
	teil(n, rolle(0.36, 0.30, 0.8), "Gelb", Vector3(0, 0.0, 0))
	teil(n, kugel(0.46), "Gelb", Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 1.1, 0.6))
	for k in 4:
		teil(n, c, "Gelb", Vector3(-0.33 + 0.22 * k, 1.22 - 0.05 * absf(k - 1.4), 0), Vector3(0, 0, 0.18 - 0.12 * k))
	teil(n, c, "Gelb", Vector3(0.52, 0.72, 0), Vector3(0, 0, -0.8), Vector3(1, 0.8, 1))
	teil(n, reif(0.36, 0.05), "Gelb", Vector3(0, -0.4, 0))
	return n

## Rockos verlorene Bühnenkugel, 8 m, unten noch voller Schlamm
func _buehnenkugel() -> Node3D:
	var n := Node3D.new()
	teil(n, spiegelkugel(4.0, 34), "Spiegel")
	teil(n, kugel(3.93), "Kohle")
	teil(n, rolle(0.7, 0.5, 0.8), "Messing", Vector3(0, 4.2, 0))
	var kr := Node3D.new()
	kr.name = "Kruste"
	n.add_child(kr)
	var z := RandomNumberGenerator.new()
	z.seed = 8
	for k in 46:
		var d := Vector3(z.randf_range(-1, 1), z.randf_range(-1.0, 0.45), z.randf_range(-1, 1)).normalized()
		var g := z.randf_range(0.9, 1.7)
		var m := eigen(kr, kugel(1.0), moorschlamm(), d * 3.8, Vector3.ZERO, Vector3(g, g, 0.45))
		m.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).scaled_local(Vector3(g, g, 0.45))
	return n

func _funde_12() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("plateauschuh")
	teil(f, kasten(0.42, 0.26, 1.1), "BSenf", Vector3(0, -0.36, 0))
	teil(f, kugel(0.3), "Koralle", Vector3(0, -0.08, 0.26), Vector3.ZERO, Vector3(0.7, 0.62, 1.1))
	teil(f, rolle(0.2, 0.25, 0.62), "Koralle", Vector3(0, 0.12, -0.3))
	f = neu.call("mikrofon")
	teil(f, rolle(0.08, 0.13, 0.8), "Kohle", Vector3(0, -0.22, 0))
	teil(f, kugel(0.24), "Stahl", Vector3(0, 0.34, 0))
	teil(f, reif(0.2, 0.03), "Gold", Vector3(0, 0.22, 0))
	f = neu.call("discobrille")
	for s: float in [-0.32, 0.32]:
		teil(f, reif(0.25, 0.06), "LampionRosa", Vector3(s, 0, 0), Vector3(PI * 0.5, 0, 0))
		teil(f, rolle(0.23, 0.23, 0.03, 26), "Petrol", Vector3(s, 0, 0), Vector3(PI * 0.5, 0, 0))
		teil(f, kasten(0.05, 0.05, 0.6), "LampionRosa", Vector3(s * 1.8, 0, -0.3))
	teil(f, kasten(0.16, 0.06, 0.06), "LampionRosa")
	f = neu.call("stirnband")
	teil(f, reif(0.45, 0.10), "Koralle", Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(1, 1.6, 1))
	teil(f, reif(0.46, 0.05), "Creme", Vector3.ZERO, Vector3(0.3, 0, 0), Vector3(1, 1.5, 1))
	f = neu.call("rollschuh")
	teil(f, kasten(0.32, 0.12, 0.95), "Creme", Vector3(0, -0.24, 0))
	teil(f, kugel(0.26), "Creme", Vector3(0, -0.02, 0.24), Vector3.ZERO, Vector3(0.7, 0.75, 1.1))
	teil(f, rolle(0.18, 0.22, 0.7), "Creme", Vector3(0, 0.2, -0.26))
	for k in 4:
		teil(f, rolle(0.13, 0.13, 0.1), "Koralle", Vector3(-0.16 if k % 2 else 0.16, -0.42, -0.32 if k < 2 else 0.32), Vector3(0, 0, PI * 0.5))
	f = neu.call("gaesteliste")
	teil(f, kasten(0.8, 1.1, 0.05), "HolzDunkel")
	teil(f, kasten(0.68, 0.92, 0.06), "Papier", Vector3(0, -0.05, 0))
	teil(f, kasten(0.3, 0.12, 0.1), "Stahl", Vector3(0, 0.5, 0))
	for k in 6:
		teil(f, kasten(0.5, 0.025, 0.065), "Koralle" if k == 3 else "Kohle", Vector3(0, 0.26 - 0.12 * k, 0))
	return n

func _funde_18() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("ortsschild")
	teil(f, rolle(0.04, 0.04, 1.2), "Stahl", Vector3(0, -0.1, 0))
	teil(f, kasten(1.1, 0.5, 0.05), "Senf", Vector3(0, 0.35, 0.03))
	teil(f, kasten(0.7, 0.05, 0.06), "Kohle", Vector3(0, 0.42, 0.04))
	teil(f, kasten(0.45, 0.04, 0.06), "Kohle", Vector3(0, 0.28, 0.04))
	f = neu.call("postkasten")
	teil(f, kasten(0.7, 0.8, 0.4), "Senf")
	teil(f, rolle(0.2, 0.2, 0.7), "Senf", Vector3(0, 0.4, 0), Vector3(0, 0, PI * 0.5))
	teil(f, kasten(0.5, 0.05, 0.42), "Kohle", Vector3(0, 0.25, 0.01))
	f = neu.call("huetchen")
	teil(f, kasten(0.8, 0.08, 0.8), "Koralle", Vector3(0, -0.45, 0))
	teil(f, rolle(0.32, 0.05, 0.9, 28), "Koralle")
	teil(f, rolle(0.235, 0.165, 0.22, 28), "Creme", Vector3(0, 0.02, 0))
	f = neu.call("ranzen")
	teil(f, kasten(0.85, 0.75, 0.4), "Leder")
	teil(f, kasten(0.88, 0.4, 0.44), "Koralle", Vector3(0, 0.2, 0.01))
	for s: float in [-0.25, 0.25]:
		teil(f, kasten(0.1, 0.14, 0.05), "Messing", Vector3(s, 0.0, 0.24))
	f = neu.call("kette")
	for k in 14:
		var a := k * TAU / 14.0
		teil(f, kugel(0.08), "Messing", Vector3(sin(a) * 0.45, cos(a) * 0.55 + 0.1, 0))
	teil(f, rolle(0.2, 0.2, 0.05, 24), "Gold", Vector3(0, -0.62, 0.02), Vector3(PI * 0.5, 0, 0))
	f = neu.call("schirm")
	teil(f, rolle(0.02, 0.02, 1.2, 8), "HolzDunkel")
	teil(f, rolle(0.62, 0.02, 0.34, 8), "Petrol", Vector3(0, 0.45, 0))
	teil(f, reif(0.09, 0.02), "HolzDunkel", Vector3(0.09, -0.6, 0), Vector3(PI * 0.5, 0, 0))
	return n

## Flacher Hügel aus Pailletten mit einem Schimmer darüber (Schatzglanz)
static func glitzerhuegel() -> Node3D:
	var n := Node3D.new()
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = rolle(0.13, 0.13, 0.02, 7)
	mm.instance_count = 130
	for k in mm.instance_count:
		var r := 1.7 * sqrt(z.randf())
		var o := Vector3.RIGHT.rotated(Vector3.UP, z.randf() * TAU) * r + Vector3.UP * (0.55 * (1.0 - r / 1.7) * z.randf_range(0.4, 1.0) + 0.05)
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(z.randf_range(-0.7, 0.7), z.randf() * TAU, z.randf_range(-0.7, 0.7))), o))
		mm.set_instance_color(k, Discokugeln.BUNT[z.randi() % Discokugeln.BUNT.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var s := StandardMaterial3D.new()
	s.vertex_color_use_as_albedo = true
	s.metallic = 0.6
	s.roughness = 0.22
	s.emission_enabled = true
	s.emission = Color(0.35, 0.28, 0.4)
	mi.material_override = s
	n.add_child(mi)
	var p := Discokugeln.wolkenbild(1.0, 26)
	p.position.y = 1.6
	n.add_child(p)
	var schein := MeshInstance3D.new()
	schein.mesh = rolle(0.5, 0.05, 9.0, 16)
	schein.position.y = 5.0
	var q := StandardMaterial3D.new()
	q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	q.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.albedo_color = Color(1.0, 0.8, 0.95, 0.10)
	schein.material_override = q
	schein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(schein)
	return n

static func moorschlamm() -> StandardMaterial3D:
	if not _stoffe.has("moorschlamm"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("4a2a72")
		m.roughness = 0.35
		m.clearcoat_enabled = true
		_stoffe["moorschlamm"] = m
	return _stoffe["moorschlamm"]

# ---------- Schicht 17 ----------

func _funde_17() -> Node3D:
	var alle := Node3D.new()
	var f := {}
	for n: String in ["zahnbuerste", "pantoffel", "schluessel", "ringschachtel", "tasse", "fernbedienung"]:
		f[n] = Node3D.new()
		f[n].name = "Fund_" + n
		alle.add_child(f[n])
	teil(f["zahnbuerste"], kasten(0.12, 1.3, 0.07), "Petrol", Vector3.ZERO, Vector3(0, 0, 0.5))
	teil(f["zahnbuerste"], kasten(0.12, 0.34, 0.2), "Weiss", Vector3(-0.27, 0.48, 0.11), Vector3(0, 0, 0.5))
	teil(f["pantoffel"], kugel(0.5), "Filz", Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(0.62, 0.22, 1.2))
	teil(f["pantoffel"], kugel(0.5), "Koralle", Vector3(0, 0.04, 0.24), Vector3.ZERO, Vector3(0.64, 0.48, 0.72))
	teil(f["pantoffel"], kugel(0.13), "Daune", Vector3(0, 0.3, 0.3))
	teil(f["schluessel"], reif(0.22, 0.05), "Messing", Vector3(0, 0.36, 0), Vector3(PI * 0.5, 0, 0))
	teil(f["schluessel"], rolle(0.05, 0.05, 0.85, 12), "Messing", Vector3(0, -0.25, 0))
	for k in 2:
		teil(f["schluessel"], kasten(0.22, 0.1, 0.07), "Messing", Vector3(0.13, -0.45 - 0.17 * k, 0))
	teil(f["ringschachtel"], kasten(0.62, 0.3, 0.62), "Weinrot", Vector3(0, -0.15, 0))
	teil(f["ringschachtel"], kasten(0.52, 0.04, 0.52), "Creme", Vector3(0, 0.01, 0))
	teil(f["ringschachtel"], kasten(0.62, 0.22, 0.62), "Weinrot", Vector3(0, 0.27, -0.33), Vector3(-1.35, 0, 0))
	teil(f["tasse"], rolle(0.36, 0.40, 0.8, 28), "Creme")
	teil(f["tasse"], rolle(0.34, 0.34, 0.02, 28), "Schokolade", Vector3(0, 0.395, 0))
	teil(f["tasse"], reif(0.2, 0.05), "Creme", Vector3(0.44, 0, 0), Vector3(PI * 0.5, 0, 0))
	teil(f["tasse"], rolle(0.385, 0.40, 0.22, 28), "Koralle", Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1.01, 1, 1.01))
	teil(f["fernbedienung"], kasten(0.36, 1.1, 0.14), "Kohle", Vector3.ZERO, Vector3(-0.3, 0, 0))
	for k in 12:
		teil(f["fernbedienung"], kugel(0.045), "GummiRot" if k == 0 else "Weiss", Vector3((k % 3 - 1) * 0.1, 0.36 - 0.17 * (k / 3), 0.09 + 0.05 * (k / 3) - 0.10), Vector3.ZERO, Vector3.ONE)
	return alle
