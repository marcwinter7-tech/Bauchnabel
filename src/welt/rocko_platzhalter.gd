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

## Flacher Hügel aus Pailletten mit einem Schimmer darüber (Schatzglanz)
static func glitzerhuegel() -> Node3D:
	var n := Node3D.new()
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Look.netz("gestein_paillette", "PaillettehaufenNah%d" % k)
		mm.instance_count = 2
		for q in 2:
			var a := k * TAU / 3.0 + q * 1.3
			var g := z.randf_range(0.55, 0.85) if k + q > 0 else 1.25
			var o := Vector3(sin(a), 0, cos(a)) * (1.15 if k + q > 0 else 0.0)
			mm.set_instance_transform(q, Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3.ONE * g), o))
			mm.set_instance_color(q, Color.WHITE)
			mm.set_instance_custom_data(q, Color(0, 0, 0, z.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("paillette")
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
