class_name Formen
extends RefCounted
## Kleine Helfer für einfache Grundformen (Brunos Finger, Fundstücke).

static func mat(farbe: Color, metall := 0.0, rau := 0.4, leucht := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.metallic = metall
	m.roughness = rau
	if leucht > 0.0:
		m.emission_enabled = true
		m.emission = farbe
		m.emission_energy_multiplier = leucht
	return m

static func teil(wo: Node3D, netz: Mesh, m: Material, ort: Vector3, dreh := Vector3.ZERO, name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = netz
	mi.material_override = m
	mi.position = ort
	mi.rotation = dreh
	if name != "":
		mi.name = name
	wo.add_child(mi)
	return mi

static func zylinder(oben: float, unten: float, hoehe: float, seiten := 12) -> CylinderMesh:
	var z := CylinderMesh.new()
	z.top_radius = oben
	z.bottom_radius = unten
	z.height = hoehe
	z.radial_segments = seiten
	return z

static func kiste(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func kugel(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s
