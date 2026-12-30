class_name RockoPlatzhalter
extends RefCounted
## Einfache Formen für Rockos Gesicht, Sofa und kleine Teile. Sobald sein echtes Gesicht da ist, bleibt nur, was der Lagertisch braucht.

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
