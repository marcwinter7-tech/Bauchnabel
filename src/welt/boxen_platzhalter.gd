class_name BoxenPlatzhalter
extends RockoPlatzhalter
## Bausteine für die Platzhalter in Schicht 14, siehe graben_platzhalter.gd. Alle Netze tragen ihre Farbe in den Eckpunkten,
## gezeichnet werden sie von boxkram.gdshader.

## Sammelt viele kleine Körper zu einem einzigen Netz.
class Bauer:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()

	## membran 0 bis 1: schwingt mit. leuchtet 0 bis 1: glimmt, sobald die Box spielt
	func dazu(netz: PrimitiveMesh, lage: Transform3D, farbe: Color, membran := 0.0, leuchtet := 0.0) -> Bauer:
		var a := netz.get_mesh_arrays()
		var ab := v.size()
		var f := farbe.srgb_to_linear()
		f.a = 1.0 - membran
		var nb := lage.basis.inverse().transposed()
		for p: Vector3 in a[Mesh.ARRAY_VERTEX]:
			v.append(lage * p)
			c.append(f)
			u.append(Vector2(leuchtet, 0))
		for p: Vector3 in a[Mesh.ARRAY_NORMAL]:
			n.append((nb * p).normalized())
		for i: int in a[Mesh.ARRAY_INDEX]:
			ix.append(ab + i)
		return self

	func bei(netz: PrimitiveMesh, ort: Vector3, farbe: Color, dreh := Vector3.ZERO, membran := 0.0, leuchtet := 0.0) -> Bauer:
		return dazu(netz, Transform3D(Basis.from_euler(dreh), ort), farbe, membran, leuchtet)

	## Schlauch entlang einer Linie
	func schlauch(punkte: PackedVector3Array, dick: float, farbe: Color, ecken := 6, zu := true) -> Bauer:
		var f := farbe.srgb_to_linear()
		var ab := v.size()
		var m := punkte.size()
		for i in m:
			var weg := (punkte[(i + 1) % m if zu else mini(i + 1, m - 1)] - punkte[(i - 1 + m) % m if zu else maxi(i - 1, 0)]).normalized()
			var seite := weg.cross(Vector3.UP if absf(weg.y) < 0.95 else Vector3.RIGHT).normalized()
			var hoch := seite.cross(weg)
			for e in ecken:
				var w := e * TAU / ecken
				var q := seite * cos(w) + hoch * sin(w)
				v.append(punkte[i] + q * dick)
				n.append(q)
				c.append(f)
				u.append(Vector2.ZERO)
		for i in (m if zu else m - 1):
			for e in ecken:
				var a := ab + i * ecken + e
				var b := ab + i * ecken + (e + 1) % ecken
				var d := ab + (i + 1) % m * ecken + e
				var g := ab + (i + 1) % m * ecken + (e + 1) % ecken
				ix.append_array([a, d, b, b, d, g])
		return self

	## Alles bisherige ist Filz und bekommt Fasern.
	func filzig() -> Bauer:
		for i in u.size():
			u[i].y = 1.0
		return self

	func fertig(stoff: Material = null) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV2] = u
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if stoff:
			m.surface_set_material(0, stoff)
		return m

# ---------- Stoffe ----------

static func boxstoff() -> ShaderMaterial:
	if not Look._mat.has("boxkram"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/boxkram.gdshader")
		m.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		for q: String in ["faser_hoehe", "faser_normal"]:
			m.set_shader_parameter(q, load("res://assets/texturen/%s.png" % q))
		for q: String in Look._licht_werte():
			m.set_shader_parameter(q, Look._licht_werte()[q])
		for q: String in Look._tiefe:
			m.set_shader_parameter(q, Look._tiefe[q])
		Look._mat["boxkram"] = m
	return Look._mat["boxkram"]

## Der Staub zwischen den Türmen: dieselbe Fusselfläche wie im Fusseltal, nur grau
static func staubboden() -> String:
	if not Look._mat.has("graben_boden"):
		var m := Look.material("fussel_boden").duplicate() as ShaderMaterial
		m.set_shader_parameter("farben", PackedVector3Array(["#8b8387", "#9d9596", "#777076", "#a59a96", "#6a6470", "#8f7f7c"].map(Look._v3)))
		Look._mat["graben_boden"] = m
	return "graben_boden"

# ---------- Teile ----------

static func _membran(b: Bauer, ort: Vector3, r: float, ring: Color, tuch := Color("2a2730")) -> void:
	var vor := Vector3(PI * 0.5, 0, 0)
	b.bei(reif(r, 0.035), ort, ring, vor)
	b.bei(rolle(r * 0.98, r * 0.98, 0.02, 28), ort + Vector3(0, 0, -0.01), Color("17151a"), vor)
	b.bei(rolle(r * 0.88, r * 0.42, 0.10, 28), ort + Vector3(0, 0, -0.02), tuch, Vector3(-PI * 0.5, 0, 0), 1.0)
	b.bei(kugel(r * 0.34), ort + Vector3(0, 0, -0.01), tuch.lightened(0.35), Vector3.ZERO, 1.0)

static func bauwerk(eltern: Node3D, b: Bauer, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.fertig(boxstoff())
	mi.name = name
	eltern.add_child(mi)
	return mi
