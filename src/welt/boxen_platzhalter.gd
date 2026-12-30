class_name BoxenPlatzhalter
extends RockoPlatzhalter
## Einfache Netze für Schicht 14, solange es die Blender-Modelle nicht gibt: Boxen mit Staubmantel, Kabelsalat, Bühne, Gitter,
## Dinge und Werkzeuge: graben_platzhalter.gd. Alle Netze tragen ihre Farbe in den Eckpunkten, gezeichnet werden sie von boxkram.gdshader.

const FORMEN := 6                      # Ohrstöpsel, Kopfhörer, Taschenradio, Kassettenrekorder, Wecker, Handylautsprecher
const PLEKTREN := [Color("ff5a4a"), Color("ffc93c"), Color("1fb5bd"), Color("ff4fa0"), Color("f3ead8")]
const STAUBTON := [Color("8d8587"), Color("a39b9b"), Color("7b7478")]
const KABEL := [Color("2b2730"), Color("c8402c"), Color("1d6d78"), Color("e8dcc4")]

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

## Vier Fassungen: box (mit Zusatzwerten), mantel (Filz darum), kram (loses Zeug), ding (einzelne Sachen).
static func boxstoff(art: String) -> ShaderMaterial:
	var name := "boxkram_" + art
	if not Look._mat.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/boxkram.gdshader")
		m.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		m.set_shader_parameter("faser_hoehe", load("res://assets/texturen/faser_hoehe.png"))
		m.set_shader_parameter("faser_normal", load("res://assets/texturen/faser_normal.png"))
		m.set_shader_parameter("mantel", art == "mantel")
		m.set_shader_parameter("kram", art == "kram")
		m.set_shader_parameter("instanz", art != "ding")
		for q: String in Look._licht_werte():
			m.set_shader_parameter(q, Look._licht_werte()[q])
		for q: String in Look._tiefe:
			m.set_shader_parameter(q, Look._tiefe[q])
		Look._mat[name] = m
	return Look._mat[name]

static func takt_setzen(schlag: float, bebt := 0.0) -> void:
	for art: String in ["box", "mantel"]:
		boxstoff(art).set_shader_parameter("schlag", schlag)
		boxstoff(art).set_shader_parameter("bebt", bebt)

## Der Staub zwischen den Türmen: dieselbe Fusselfläche wie im Fusseltal, nur grau
static func staubboden() -> String:
	if not Look._mat.has("graben_boden"):
		var m := Look.material("fussel_boden").duplicate() as ShaderMaterial
		m.set_shader_parameter("farben", PackedVector3Array(["#8b8387", "#9d9596", "#777076", "#a59a96", "#6a6470", "#8f7f7c"].map(Look._v3)))
		Look._mat["graben_boden"] = m
	return "graben_boden"

# ---------- Boxen: 1 m breit und hoch, Ursprung unten in der Mitte, vorn ist +Z ----------

static func _membran(b: Bauer, ort: Vector3, r: float, ring: Color, tuch := Color("2a2730")) -> void:
	var vor := Vector3(PI * 0.5, 0, 0)
	b.bei(reif(r, 0.035), ort, ring, vor)
	b.bei(rolle(r * 0.98, r * 0.98, 0.02, 28), ort + Vector3(0, 0, -0.01), Color("17151a"), vor)
	b.bei(rolle(r * 0.88, r * 0.42, 0.10, 28), ort + Vector3(0, 0, -0.02), tuch, Vector3(-PI * 0.5, 0, 0), 1.0)
	b.bei(kugel(r * 0.34), ort + Vector3(0, 0, -0.01), tuch.lightened(0.35), Vector3.ZERO, 1.0)

static func box(form: int) -> ArrayMesh:
	var k := "box%d" % form
	if _netze.has(k):
		return _netze[k]
	var b := Bauer.new()
	match form:
		0: # Ohrstöpsel: ein Schaumpfropfen auf einem Sockel
			var schaum := Color("f08a2c")
			b.bei(kasten(0.94, 0.16, 0.84), Vector3(0, 0.08, 0), Color("3a3440"))
			b.bei(rolle(0.47, 0.47, 0.62, 32), Vector3(0, 0.53, -0.08), schaum, Vector3(PI * 0.5, 0, 0))
			b.bei(rolle(0.47, 0.40, 0.14, 32), Vector3(0, 0.53, 0.30), schaum.lightened(0.12), Vector3(PI * 0.5, 0, 0))
			b.bei(kasten(0.66, 0.07, 0.6), Vector3(0, 0.965, -0.06), Color("3a3440"))
			_membran(b, Vector3(0, 0.53, 0.40), 0.31, Color("fff0cf"))
		1: # Kopfhörermuschel: dickes Lederpolster, Bügelansatz
			b.bei(kasten(0.92, 0.94, 0.42), Vector3(0, 0.47, -0.2), Color("312d3a"))
			b.bei(rolle(0.46, 0.46, 0.4, 32), Vector3(0, 0.5, 0.08), Color("443e50"), Vector3(PI * 0.5, 0, 0))
			var pol := reif(0.37, 0.10)
			b.bei(pol, Vector3(0, 0.5, 0.32), Color("8a2f2a"), Vector3(PI * 0.5, 0, 0))
			b.bei(kasten(0.2, 0.06, 0.7), Vector3(0, 0.97, -0.08), Color("c9ced2"))
			for s: float in [-0.32, 0.32]:
				b.bei(kasten(0.1, 0.06, 0.7), Vector3(s, 0.97, -0.08), Color("443e50"))
			_membran(b, Vector3(0, 0.5, 0.33), 0.25, Color("d99c3a"))
		2: # Taschenradio
			b.bei(kasten(1.0, 0.94, 0.72), Vector3(0, 0.5, -0.04), Color("d2452f"))
			b.bei(kasten(1.02, 0.12, 0.74), Vector3(0, 0.94, -0.04), Color("f2e4c8"))
			b.bei(kasten(0.94, 0.06, 0.66), Vector3(0, 0.03, -0.04), Color("5b1f18"))
			b.bei(kasten(0.34, 0.20, 0.03), Vector3(0.28, 0.70, 0.33), Color("ffd48a"), Vector3.ZERO, 0.0, 1.0)
			b.bei(kasten(0.02, 0.18, 0.05), Vector3(0.22, 0.70, 0.33), Color("c8301c"))
			for s: float in [0.18, 0.38]:
				b.bei(rolle(0.075, 0.065, 0.08, 18), Vector3(s, 0.40, 0.35), Color("f2e4c8"), Vector3(PI * 0.5, 0, 0))
			for s in 4:
				b.bei(kasten(0.34, 0.018, 0.02), Vector3(0.28, 0.14 + s * 0.045, 0.325), Color("5b1f18"))
			_membran(b, Vector3(-0.20, 0.44, 0.33), 0.26, Color("f2e4c8"))
		3: # Kassettenrekorder
			b.bei(kasten(1.02, 0.86, 0.62), Vector3(0, 0.45, -0.06), Color("aeb4bd"))
			b.bei(kasten(1.04, 0.05, 0.64), Vector3(0, 0.62, -0.06), Color("2c2a33"))
			b.bei(kasten(0.90, 0.06, 0.5), Vector3(0, 0.97, -0.06), Color("2c2a33"))
			for s: float in [-0.42, 0.42]:
				b.bei(kasten(0.06, 0.12, 0.12), Vector3(s, 0.91, -0.06), Color("2c2a33"))
			b.bei(kasten(0.30, 0.20, 0.05), Vector3(0, 0.40, 0.25), Color("26242c"))
			for s: float in [-0.07, 0.07]:
				b.bei(rolle(0.035, 0.035, 0.06, 12), Vector3(s, 0.40, 0.27), Color("f2e4c8"), Vector3(PI * 0.5, 0, 0))
			for s in 6:
				b.bei(kasten(0.05, 0.04, 0.06), Vector3(-0.17 + s * 0.068, 0.20, 0.25), Color("e8dcc4") if s else Color("d2452f"))
			for s in 5:
				b.bei(kasten(0.10, 0.03, 0.02), Vector3(-0.28 + s * 0.14, 0.73, 0.255), [Color("6fd86a"), Color("6fd86a"), Color("ffd24a"), Color("ffd24a"), Color("ff5a3a")][s], Vector3.ZERO, 0.0, 1.0)
			for s: float in [-0.33, 0.33]:
				_membran(b, Vector3(s, 0.37, 0.25), 0.16, Color("e8ecf0"))
		4: # Weckerradio
			b.bei(kasten(1.0, 0.82, 0.74), Vector3(0, 0.47, -0.04), Color("7a4a28"))
			b.bei(kasten(0.94, 0.08, 0.7), Vector3(0, 0.93, -0.04), Color("d8b98a"))
			b.bei(kasten(0.30, 0.05, 0.22), Vector3(0, 0.985, 0.0), Color("c8402c"))
			for s: float in [-0.38, 0.38]:
				b.bei(kasten(0.12, 0.08, 0.5), Vector3(s, 0.03, -0.04), Color("2c2a33"))
			b.bei(kasten(0.86, 0.30, 0.02), Vector3(0, 0.68, 0.33), Color("151a18"))
			for s in 3: # 0:07, die Zeit steht seit zwei Jahren
				var x: float = [-0.24, 0.02, 0.24][s]
				for q in 6: # oben, unten, rechts oben, rechts unten, links oben, links unten
					if s == 2 and q in [1, 4, 5]: # die Sieben
						continue
					var p: Vector3 = [Vector3(x, 0.775, 0.345), Vector3(x, 0.585, 0.345), Vector3(x + 0.065, 0.73, 0.345), Vector3(x + 0.065, 0.63, 0.345), Vector3(x - 0.065, 0.73, 0.345), Vector3(x - 0.065, 0.63, 0.345)][q]
					b.bei(kasten(0.11 if q < 2 else 0.024, 0.024 if q < 2 else 0.085, 0.02), p, Color("7dff8a"), Vector3.ZERO, 0.0, 1.0)
			for y: float in [0.64, 0.72]:
				b.bei(kasten(0.026, 0.026, 0.02), Vector3(-0.11, y, 0.345), Color("7dff8a"), Vector3.ZERO, 0.0, 1.0)
			_membran(b, Vector3(-0.2, 0.30, 0.33), 0.17, Color("d8b98a"))
			_membran(b, Vector3(0.24, 0.30, 0.33), 0.13, Color("d8b98a"))
		_: # Handylautsprecher
			b.bei(kasten(0.98, 0.98, 0.66), Vector3(0, 0.49, -0.06), Color("23222c"))
			b.bei(kasten(1.0, 0.03, 0.68), Vector3(0, 0.03, -0.06), Color("1fb5bd"))
			b.bei(kasten(1.0, 0.03, 0.68), Vector3(0, 0.965, -0.06), Color("1fb5bd"))
			for i in 7:
				b.bei(kasten(0.07, 0.03, 0.02), Vector3(-0.33 + i * 0.11, 0.87, 0.275), Color("ff7ac0") if i % 2 else Color("6ae0ea"), Vector3.ZERO, 0.0, 1.0)
			_membran(b, Vector3(0, 0.44, 0.27), 0.34, Color("6ae0ea"), Color("3a3946"))
	_netze[k] = b.fertig(boxstoff("box"))
	return _netze[k]

## Dicker Filz um eine Box: ein weicher Quader, damit der Turm unter dem Staub nur noch zu ahnen ist
static func mantel(oberster: bool) -> ArrayMesh:
	var k := "mantel%d" % int(oberster)
	if _netze.has(k):
		return _netze[k]
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 28
	s.rings = 16
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i]
		var q := Vector3(signf(p.x) * pow(absf(p.x), 0.42), signf(p.y) * pow(absf(p.y), 0.42), signf(p.z) * pow(absf(p.z), 0.42))
		v[i] = Vector3(q.x * 0.53, 0.5 + q.y * (0.60 if oberster and q.y > 0.0 else 0.53), q.z * 0.47 - 0.02)
	a[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	var roh := ArrayMesh.new()
	roh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	st.create_from(roh, 0)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, boxstoff("mantel"))
	_netze[k] = m
	return m

# ---------- Loses: drei Formen Kleinkram, zwei Formen Kabelsalat, je drei Feinheiten ----------

static func kram(form: int, stufe: int) -> ArrayMesh:
	var k := "kram%d_%d" % [form, stufe]
	if _netze.has(k):
		return _netze[k]
	var b := Bauer.new()
	match form:
		0: # Plektrum, liegt flach
			var n := [9, 5, 3][stufe] as int
			var rund := PackedVector3Array()
			for ecke in 3:
				var a := ecke * TAU / 3.0
				var r := 0.13 if ecke == 0 else 0.22
				var m := Vector3(sin(a), 0, cos(a)) * (0.5 - r)
				for i in n:
					var w := a - PI / 3.0 + i * TAU / 3.0 / maxf(1.0, n - 1)
					rund.append(m + Vector3(sin(w), 0, cos(w)) * r)
			var f := Color.WHITE
			var hub := 0.055
			for seite: float in [1.0, -1.0]:
				var ab := b.v.size()
				b.v.append(Vector3.UP * hub * seite * 1.35)
				b.n.append(Vector3.UP * seite)
				b.c.append(Color(0.75, 0.75, 0.75))
				b.u.append(Vector2.ZERO)
				for p in rund:
					b.v.append(p + Vector3.UP * hub * seite * 0.5)
					b.n.append((Vector3.UP * seite * 1.4 + p * 1.2).normalized())
					b.c.append(f)
					b.u.append(Vector2.ZERO)
				for i in rund.size():
					var j := (i + 1) % rund.size()
					b.ix.append_array([ab, ab + 1 + j, ab + 1 + i] if seite > 0.0 else [ab, ab + 1 + i, ab + 1 + j])
			var ab2 := b.v.size()
			for i in rund.size():
				for s: float in [0.5, -0.5]:
					b.v.append(rund[i] + Vector3.UP * hub * s)
					b.n.append(rund[i].normalized())
					b.c.append(f)
					b.u.append(Vector2.ZERO)
			for i in rund.size():
				var j := (i + 1) % rund.size()
				b.ix.append_array([ab2 + i * 2, ab2 + j * 2, ab2 + i * 2 + 1, ab2 + i * 2 + 1, ab2 + j * 2, ab2 + j * 2 + 1])
		1: # Staubflocke: ein lockeres Büschel aus Kugeln
			var z := RandomNumberGenerator.new()
			z.seed = 3
			for i in ([7, 4, 2][stufe] as int):
				var s := SphereMesh.new()
				s.radius = z.randf_range(0.18, 0.30)
				s.height = s.radius * 1.5
				s.radial_segments = [12, 8, 6][stufe]
				s.rings = [6, 4, 3][stufe]
				b.bei(s, Vector3(z.randf_range(-0.26, 0.26), z.randf_range(-0.12, 0.14), z.randf_range(-0.26, 0.26)), Color.WHITE.darkened(z.randf_range(0.0, 0.18)), Vector3(z.randf(), z.randf(), z.randf()))
			b.filzig()
		2: # Kabelbinder: eine Schlaufe mit Kopf und einem abstehenden Ende
			var linie := PackedVector3Array()
			var m := [18, 11, 7][stufe] as int
			for i in m:
				var w := i * TAU / (m - 1.0)
				linie.append(Vector3(cos(w) * 0.34, sin(w * 2.0) * 0.04, sin(w) * 0.30))
			b.schlauch(linie, 0.05, Color.WHITE, 4, true)
			b.bei(kasten(0.17, 0.13, 0.14), Vector3(0.36, 0.0, 0.0), Color.WHITE.darkened(0.1))
			b.bei(kasten(0.06, 0.05, 0.34), Vector3(0.40, 0.02, -0.22), Color.WHITE, Vector3(0, -0.3, 0))
		_: # Kabelsalat
			var m := [54, 30, 16][stufe] as int
			for strang in (2 if stufe < 2 else 1):
				var linie := PackedVector3Array()
				for i in m:
					var w := i * TAU / m
					var p := 2.0 + form % 2
					var q := 3.0 + strang
					var r := 0.30 + 0.15 * cos(q * w + strang)
					linie.append(Vector3(cos(p * w + strang * 1.1) * r, 0.15 * sin(q * w + strang * 2.0), sin(p * w + strang * 1.1) * r))
				b.schlauch(linie, 0.042 if stufe < 2 else 0.055, Color.WHITE.darkened(0.12 * strang), [6, 4, 3][stufe], true)
			if form == 3: # Klinkenstecker
				b.bei(rolle(0.07, 0.06, 0.20, 10), Vector3(0.42, 0.05, 0.12), Color("d99c3a"), Vector3(PI * 0.5, 0.9, 0))
				b.bei(rolle(0.022, 0.03, 0.16, 8), Vector3(0.52, 0.05, 0.22), Color("e8ecf0"), Vector3(PI * 0.5, 0.9, 0))
			else: # Stecker mit zwei Stiften
				b.bei(kasten(0.17, 0.13, 0.15), Vector3(-0.42, 0.04, 0.05), Color("f3ead8"), Vector3(0, 0.5, 0))
				for s: float in [-0.04, 0.04]:
					b.bei(rolle(0.016, 0.016, 0.13, 6), Vector3(-0.54, 0.04, 0.10 + s), Color("e8ecf0"), Vector3(0, 0.5, PI * 0.5))
	_netze[k] = b.fertig()
	return _netze[k]

## Farbe eines losen Teils je nach Form, damit Staub grau und Kabel dunkel bleiben
static func kramton(form: int, i: int, farbe: Color) -> Color:
	if form == 1:
		return (STAUBTON[i / 5 % 3] as Color).srgb_to_linear()
	if form >= 3:
		return (KABEL[i / 5 % 4] as Color).srgb_to_linear()
	return farbe

# ---------- Die Schlucht ----------

static func bauwerk(eltern: Node3D, b: Bauer, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = b.fertig(boxstoff("ding"))
	mi.name = name
	eltern.add_child(mi)
	return mi

## Sehnenlänge des Schachts bei diesem x: So lang ist alles, was entlang der Schlucht läuft.
static func _halb(x: float, r := 17.6) -> float:
	return sqrt(maxf(0.0, r * r - x * x))

static func schlucht(eltern: Node3D) -> void:
	var g := Boxengraben
	var holz := [Color("2a262e"), Color("322d36"), Color("25222a")]
	var z := RandomNumberGenerator.new()
	z.seed = 77
	# Bühne: schwarze Bretter, zerkratzt, mit Kreuzen aus Klebeband
	var b := Bauer.new()
	var x := -Boxengraben.HALB
	while x > -17.5:
		var l := _halb(x)
		b.bei(kasten(0.60, 0.16, l * 2.0), Vector3(x - 0.31, g.BUEHNE - 0.08, 0), holz[z.randi() % 3])
		x -= 0.62
	for p: Array in [[-9.2, -3.0, "1fb5bd"], [-9.4, 4.2, "ff4fa0"], [-12.6, 0.4, "ffc93c"], [-8.9, 10.2, "f3ead8"]]:
		for s: float in [-0.785, 0.785]:
			b.bei(kasten(0.62, 0.012, 0.11), Vector3(p[0], g.BUEHNE + 0.006, p[1]), Color(p[2]), Vector3(0, s, 0))
	# Stirnwand der Bühne: dunkler Stoff in Falten, oben eine Kante aus Metall mit Lämpchen
	var hoch := g.BUEHNE + 76.4
	var lang := _halb(Boxengraben.HALB)
	var q := -lang
	while q < lang:
		b.bei(rolle(0.30, 0.24, hoch, 8), Vector3(-Boxengraben.HALB - 0.12, -76.2 + hoch * 0.5 - 0.1, q), Color("5e1c30") if int(q * 2.0) % 2 else Color("4c1628"))
		q += 0.42
	b.bei(kasten(0.34, 0.26, lang * 2.0), Vector3(-Boxengraben.HALB - 0.02, g.BUEHNE - 0.10, 0), Color("8b919b"))
	q = -lang + 1.0
	while q < lang - 0.8:
		b.bei(kugel(0.075), Vector3(-Boxengraben.HALB + 0.18, g.BUEHNE - 0.10, q), Color("ffd48a"), Vector3.ZERO, 0.0, 1.0)
		q += 1.6
	bauwerk(eltern, b, "Buehne")
	# Boden der Schlucht: derselbe Bühnenboden, viel zerkratzter
	b = Bauer.new()
	x = -Boxengraben.HALB + 0.35
	while x < Boxengraben.HALB:
		b.bei(kasten(0.68, 0.10, _halb(x) * 2.0), Vector3(x, -76.05, 0), (holz[z.randi() % 3] as Color).lightened(0.07))
		x += 0.7
	for p: Array in [[-1.5, -6.0, "ffc93c"], [2.2, 1.0, "1fb5bd"], [-2.4, 3.0, "ff4fa0"], [3.2, -11.0, "f3ead8"], [0.4, 11.5, "ffc93c"]]:
		for s: float in [-0.785, 0.785]:
			b.bei(kasten(0.9, 0.012, 0.14), Vector3(p[0], -75.994, p[1]), Color(p[2]), Vector3(0, s, 0))
	# Rampe hinauf zur Bühne
	var von := Vector3((Boxengraben.RAMPE_X - Boxengraben.HALB) * 0.5, -76.0, Boxengraben.RAMPE_Z.x)
	var bis := Vector3(von.x, g.BUEHNE, Boxengraben.RAMPE_Z.y)
	var steil := atan2(bis.y - von.y, bis.z - von.z)
	b.bei(kasten(absf(Boxengraben.RAMPE_X + Boxengraben.HALB), 0.14, von.distance_to(bis) + 0.1), (von + bis) * 0.5 - Vector3.UP * 0.07, Color("4a4450"), Vector3(-steil, 0, 0))
	for i in 17:
		var p := von.lerp(bis, (i + 0.5) / 17.0)
		b.bei(kasten(absf(Boxengraben.RAMPE_X + Boxengraben.HALB) - 0.2, 0.05, 0.09), p + Vector3.UP * 0.02, Color("ffc93c") if i % 2 else Color("26222a"), Vector3(-steil, 0, 0))
	bauwerk(eltern, b, "Boden")
	# Tribüne mit Absperrgitter
	b = Bauer.new()
	x = Boxengraben.HALB
	while x < 17.5:
		b.bei(kasten(0.60, 0.16, _halb(x) * 2.0), Vector3(x + 0.31, g.TRIBUENE - 0.08, 0), (holz[z.randi() % 3] as Color).lerp(Color("6b4a34"), 0.55))
		x += 0.62
	hoch = g.TRIBUENE + 76.2
	b.bei(kasten(0.3, hoch, lang * 2.0), Vector3(Boxengraben.HALB + 0.15, -76.1 + hoch * 0.5, 0), Color("4b4552"))
	q = -lang + 0.4
	while q < lang - 0.3:
		b.bei(rolle(0.05, 0.05, 1.0, 10), Vector3(Boxengraben.HALB + 0.12, g.TRIBUENE + 0.5, q), Color("aeb4bd"))
		q += 0.34
	for h: float in [0.12, 1.0]:
		b.bei(rolle(0.075, 0.075, lang * 2.0, 10), Vector3(Boxengraben.HALB + 0.12, g.TRIBUENE + h, 0), Color("c9ced2"), Vector3(PI * 0.5, 0, 0))
	bauwerk(eltern, b, "Tribuene")

## Traverse über der Bühne, an der die Scheinwerfer hängen
static func traverse(eltern: Node3D, hoehe: float) -> void:
	var b := Bauer.new()
	var stahl := Color("7d828c")
	for e: Vector2 in [Vector2(-0.35, -0.35), Vector2(0.35, -0.35), Vector2(0.0, 0.32)]:
		b.bei(rolle(0.07, 0.07, 31.0, 8), Vector3(-7.4 + e.x, hoehe + e.y, 0), stahl, Vector3(PI * 0.5, 0, 0))
	for i in 34:
		var z := -15.0 + i * 0.9
		var s := 1.0 if i % 2 else -1.0
		b.bei(rolle(0.03, 0.03, 1.05, 6), Vector3(-7.4 - 0.18, hoehe, z), stahl, Vector3(s * 0.75, 0, 0.45))
		b.bei(rolle(0.03, 0.03, 1.05, 6), Vector3(-7.4 + 0.18, hoehe, z), stahl, Vector3(-s * 0.75, 0, -0.45))
	bauwerk(eltern, b, "Traverse")

static func scheinwerfer(farbe: Color) -> Node3D: # leuchtet nach -Z
	var n := Node3D.new()
	var b := Bauer.new()
	b.bei(rolle(0.34, 0.46, 0.7, 20), Vector3(0, 0, -0.1), Color("26242c"), Vector3(-PI * 0.5, 0, 0))
	b.bei(rolle(0.40, 0.40, 0.03, 20), Vector3(0, 0, -0.45), farbe, Vector3(-PI * 0.5, 0, 0), 0.0, 1.0)
	b.bei(kasten(0.08, 0.9, 0.12), Vector3(0, 0.45, 0.1), Color("7d828c"))
	bauwerk(n, b, "Kopf")
	return n
