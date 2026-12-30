class_name Platzhalter
extends RefCounted
## Einfache Formen in den richtigen Maßen, solange ein Blender-Modell noch fehlt.
## Vor der Abgabe darf nichts mehr von hier zu sehen sein (Test: tests/modelle_da.gd).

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

static func werkzeug(name: String) -> Node3D:
	var n := Node3D.new()
	var creme := mat(Color("efe3cc"))
	var petrol := mat(Color("0f5c63"))
	var messing := mat(Color("c8913f"), 1.0, 0.3)
	var gummi := mat(Color("23262b"), 0.0, 0.7)
	var r90 := Vector3(-PI / 2, 0, 0)
	match name:
		"sauger":
			var g := Node3D.new()
			g.position = Vector3(0.2, -0.2, -0.35)
			g.rotation = Vector3(0.05, 0.12, 0)
			n.add_child(g)
			teil(g, zylinder(0.055, 0.075, 0.34), creme, Vector3(0, 0, 0), r90)
			teil(g, zylinder(0.1, 0.045, 0.16), messing, Vector3(0, 0, -0.26), r90)
			teil(g, zylinder(0.106, 0.106, 0.015), gummi, Vector3(0, 0, -0.34), r90)
			teil(g, zylinder(0.04, 0.04, 0.09), mat(Color(0.6, 0.85, 0.85, 0.5)), Vector3(0, 0.1, 0.03))
			teil(g, zylinder(0.045, 0.045, 0.015), petrol, Vector3(0, 0.15, 0.03))
			var m := Node3D.new()
			m.name = "Muendung"
			m.position = Vector3(0, 0, -0.35)
			g.add_child(m)
		"harke":
			var g := Node3D.new(); g.name = "A"; g.position = Vector3(0.2, -0.24, -0.4); n.add_child(g)
			teil(g, zylinder(0.016, 0.02, 1.1), Look.stoff("HolzHell"), Vector3(0, 0, -0.2), r90)
			teil(g, zylinder(0.024, 0.024, 0.1), Look.stoff("Messing"), Vector3(0, 0, -0.72), r90)
			teil(g, kiste(0.34, 0.025, 0.03), Look.stoff("Messing"), Vector3(0, 0, -0.78))
			for k in 7:
				teil(g, zylinder(0.009, 0.004, 0.16, 8), Look.stoff("Stahl"), Vector3(-0.15 + 0.05 * k, -0.07, -0.8), Vector3(0.35, 0, 0))
		"schere", "rasierer":
			var a := Node3D.new(); a.name = "A"; a.position = Vector3(0.12, -0.2, -0.4); n.add_child(a)
			var b := Node3D.new(); b.name = "B"; b.position = a.position; n.add_child(b)
			if name == "schere":
				var stahl := mat(Color("9aa3a8"), 1.0, 0.25)
				teil(a, kiste(0.03, 0.01, 0.4), stahl, Vector3(0, 0, -0.16))
				teil(b, kiste(0.03, 0.01, 0.4), stahl, Vector3(0, 0.01, -0.16))
			else:
				teil(a, kiste(0.1, 0.07, 0.3), petrol, Vector3(0, 0, 0))
				teil(a, kiste(0.26, 0.05, 0.08), messing, Vector3(0, 0, -0.19))
		"hand":
			var handschuh := mat(Color("0f5c63"), 0.0, 0.8)
			for s: float in [-1.0, 1.0]:
				teil(n, kugel(0.055), handschuh, Vector3(0.2 * s, -0.24, -0.42))
				teil(n, zylinder(0.05, 0.06, 0.3), mat(Color("e2502f"), 0.0, 0.8), Vector3(0.24 * s, -0.3, -0.27), Vector3(-1.1, 0, 0.15 * s))
	return n
