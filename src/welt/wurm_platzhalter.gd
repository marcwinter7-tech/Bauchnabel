class_name WurmPlatzhalter
extends RockoPlatzhalter
## Einfache Netze für die Höhle des Ohrwurms und Rockos Finale, bis es die Blender-Modelle gibt. Knotennamen wie in der Bauvorlage 16,
## Abschnitt 14. Liegt die richtige Datei im Projekt, nimmt das Spiel automatisch sie. Ist alles gebaut, kann diese Datei weg.

const FORMEN := 4                     # verschiedene Klangwaben

static func holen(name: String) -> Node3D:
	if gibt_es(name):
		return Modelle.laden(name)
	var n: Node3D = (new() as WurmPlatzhalter).call("_" + name)
	n.name = name
	return n

static func farbstoff(farbe: Color, rau := 0.5, leuchtet := 0.0, metall := 0.0) -> StandardMaterial3D:
	var k := "%s %.2f %.2f %.2f" % [farbe.to_html(), rau, leuchtet, metall]
	if not _stoffe.has(k):
		var s := StandardMaterial3D.new()
		s.albedo_color = farbe
		s.roughness = rau
		s.metallic = metall
		if leuchtet > 0.0:
			s.emission_enabled = true
			s.emission = farbe
			s.emission_energy_multiplier = leuchtet
		_stoffe[k] = s
	return _stoffe[k]

static func farbteil(eltern: Node3D, netz: Mesh, farbe: Color, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "", rau := 0.5, leuchtet := 0.0) -> MeshInstance3D:
	return eigen(eltern, netz, farbstoff(farbe, rau, leuchtet), ort, dreh, mass, name)

# ---------- Klangwaben und Noten ----------

## Eine Platte aus sechseckigen Zellen, 1 m breit, die Unterseite liegt auf y = 0. Welche Zelle mit welchem Schub herausbricht,
## steht in der Eckfarbe (siehe klangwabe.gdshader).
static func wabe(form: int, fein := true) -> ArrayMesh:
	var name := "wabe%d%s" % [form, fein]
	if _netze.has(name):
		return _netze[name]
	var z := RandomNumberGenerator.new()
	z.seed = 160 + form
	var weite := 0.158
	var zellen: Array = []            # [Mitte, Höhe, Zufall]
	for j in range(-4, 5):
		for i in range(-4, 5):
			var m := Vector2(i + 0.5 * absf(j % 2), j * 0.866) * weite
			var w := atan2(m.y, m.x)
			if m.length() < 0.42 + 0.075 * sin(w * 3.0 + form * 1.7) + 0.05 * sin(w * 5.0 + form):
				zellen.append([m, lerpf(0.24, 0.11, m.length() / 0.5) + z.randf_range(-0.02, 0.05), z.randf()])
	var von := Vector2.from_angle(form * 2.3) * 0.5 # von dieser Seite her bricht sie weg
	zellen.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector2).distance_to(von) < (b[0] as Vector2).distance_to(von))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in zellen.size():
		var schub := floorf(k * 4.0 / zellen.size()) * 0.25
		_zelle(st, zellen[k][0], weite * 0.5, zellen[k][1], schub, zellen[k][2], fein)
	_netze[name] = st.commit()
	return _netze[name]

static func _zelle(st: SurfaceTool, m: Vector2, r: float, hoch: float, schub: float, zufall: float, fein: bool) -> void:
	var aussen := r * 1.12
	var ecke := func(k: int, weit: float, h: float) -> Vector3:
		var a := (k + 0.5) * PI / 3.0
		return Vector3(m.x + sin(a) * weit, h, m.y + cos(a) * weit)
	var oben := Vector3(m.x, hoch - 0.016, m.y)
	for k in 6:
		var u0: Vector3 = ecke.call(k, aussen, 0.0)
		var u1: Vector3 = ecke.call(k + 1, aussen, 0.0)
		var s0: Vector3 = ecke.call(k, aussen, hoch - 0.022)
		var s1: Vector3 = ecke.call(k + 1, aussen, hoch - 0.022)
		var d0: Vector3 = ecke.call(k, aussen * 0.84, hoch)
		var d1: Vector3 = ecke.call(k + 1, aussen * 0.84, hoch)
		_viereck(st, u0, u1, s1, s0, Color(1, 0, schub, zufall), Color(1, 0, schub, zufall))
		if fein:
			_viereck(st, s0, s1, d1, d0, Color(1, 1, schub, zufall), Color(0.8, 1, schub, zufall))
			_dreieck(st, d0, d1, oben, Color(0.8, 1, schub, zufall), Color(0, 1, schub, zufall))
		else:
			_dreieck(st, s0, s1, oben, Color(1, 1, schub, zufall), Color(0, 1, schub, zufall))

static func _viereck(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, unten: Color, oben: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	for q: Array in [[a, unten], [c, oben], [b, unten], [a, unten], [d, oben], [c, oben]]:
		st.set_normal(n)
		st.set_color(q[1])
		st.add_vertex(q[0])

static func _dreieck(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, rand: Color, mitte: Color) -> void:
	var n := (b - a).cross(c - a).normalized()
	for q: Array in [[a, rand], [c, mitte], [b, rand]]:
		st.set_normal(n)
		st.set_color(q[1])
		st.add_vertex(q[0])

## 0 Viertelnote, 1 Achtelnote, 2 zwei Achtel am Balken, 3 und 4 Wachskrümel. Alle etwa 1 m groß.
static func note(form: int, grob := false) -> ArrayMesh:
	var name := "note%d%s" % [form, grob]
	if _netze.has(name):
		return _netze[name]
	var st := SurfaceTool.new()
	var kopf := kugel(0.5)
	kopf.radial_segments = 7 if grob else 14
	kopf.rings = 3 if grob else 7
	var stiel := kasten(0.075, 0.74, 0.075)
	var teile := []
	match form:
		0:
			teile = [[kopf, Vector3(-0.08, -0.32, 0), Vector3(0, 0, 0.45), Vector3(0.52, 0.36, 0.40)], [stiel, Vector3(0.13, 0.08, 0), Vector3.ZERO, Vector3.ONE]]
		1:
			teile = [[kopf, Vector3(-0.14, -0.32, 0), Vector3(0, 0, 0.45), Vector3(0.50, 0.35, 0.40)], [stiel, Vector3(0.06, 0.08, 0), Vector3.ZERO, Vector3.ONE],
				[kasten(0.30, 0.13, 0.07), Vector3(0.19, 0.34, 0), Vector3(0, 0, -0.65), Vector3.ONE], [kasten(0.20, 0.08, 0.06), Vector3(0.30, 0.18, 0), Vector3(0, 0, -1.2), Vector3.ONE]]
		2:
			for s: float in [-0.27, 0.27]:
				teile.append([kopf, Vector3(s - 0.12, -0.32, 0), Vector3(0, 0, 0.45), Vector3(0.40, 0.29, 0.34)])
				teile.append([kasten(0.07, 0.66, 0.07), Vector3(s + 0.045, 0.04, 0), Vector3.ZERO, Vector3.ONE])
			teile.append([kasten(0.61, 0.16, 0.08), Vector3(0.045, 0.34, 0), Vector3.ZERO, Vector3.ONE])
		_:
			var sechseck := rolle(0.5, 0.42, 0.44 if form == 3 else 0.30, 6)
			teile = [[sechseck, Vector3.ZERO, Vector3(0.2 * form, 0.4, 0), Vector3.ONE]]
			if form == 4:
				teile.append([rolle(0.32, 0.25, 0.34, 6), Vector3(0.22, 0.20, 0.1), Vector3(0.5, 0, 0.4), Vector3.ONE])
	for t: Array in teile:
		st.append_from(t[0], 0, Transform3D(Basis.from_euler(t[2]).scaled_local(t[3]), t[1]))
	st.generate_normals()
	_netze[name] = st.commit()
	return _netze[name]

# ---------- Der Ohrwurm ----------

## Bude aus einer Singlehülle: die Hülle steht als Rückwand und Dach, davor eine Theke mit Plattenspieler und Kisten zum Stöbern
func _plattenladen() -> Node3D:
	var n := Node3D.new()
	var huelle := farbstoff(Color("e8637a"), 0.7)
	eigen(n, kasten(3.0, 2.9, 0.10), huelle, Vector3(0, 1.45, -0.95))
	eigen(n, kasten(3.0, 0.10, 1.9), huelle, Vector3(0, 2.92, -0.05), Vector3(0.14, 0, 0))
	teil(n, rolle(1.12, 1.12, 0.05, 48), "Kohle", Vector3(0, 1.62, -0.88), Vector3(PI * 0.5, 0, 0))
	for r: float in [0.96, 0.80, 0.64]:
		teil(n, reif(r, 0.008), "Metall", Vector3(0, 1.62, -0.85), Vector3(PI * 0.5, 0, 0))
	teil(n, rolle(0.42, 0.42, 0.07, 32), "Gold", Vector3(0, 1.62, -0.87), Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.38, 1.38]:
		teil(n, rolle(0.06, 0.06, 2.8), "HolzHell", Vector3(s, 1.4, 0.72))
	teil(n, kasten(2.7, 0.10, 0.95), "HolzHell", Vector3(0, 0.98, 0.15))
	teil(n, kasten(2.5, 0.92, 0.75), "Petrol", Vector3(0, 0.48, 0.12))
	for k in 5: # Fransen an der Dachkante
		teil(n, kasten(0.52, 0.22, 0.03), "Creme" if k % 2 == 0 else "Koralle", Vector3(-1.16 + 0.58 * k, 2.68, 0.88), Vector3(0.1, 0, 0))
	# Plattenspieler
	teil(n, kasten(0.98, 0.16, 0.76), "Holz", Vector3(-0.55, 1.10, 0.18))
	var teller := Node3D.new()
	teller.name = "Teller"
	teller.position = Vector3(-0.64, 1.20, 0.18)
	n.add_child(teller)
	teil(teller, rolle(0.33, 0.33, 0.035, 40), "Gold")
	for r: float in [0.28, 0.22, 0.16]:
		teil(teller, reif(r, 0.004), "Messing", Vector3(0, 0.019, 0))
	teil(teller, rolle(0.10, 0.10, 0.042, 24), "Koralle")
	teil(teller, kasten(0.10, 0.045, 0.02), "Creme", Vector3(0.03, 0.0, 0.03)) # damit man sieht, dass sie sich dreht
	var arm := Node3D.new()
	arm.name = "Arm"
	arm.position = Vector3(-0.16, 1.24, -0.08)
	n.add_child(arm)
	teil(arm, rolle(0.045, 0.045, 0.10), "Messing")
	teil(arm, rolle(0.014, 0.014, 0.44), "Creme", Vector3(-0.10, 0.03, 0.20), Vector3(PI * 0.5, -0.45, 0))
	teil(arm, kasten(0.06, 0.04, 0.10), "Kohle", Vector3(-0.20, 0.01, 0.40), Vector3(0, -0.45, 0))
	# zwei Kisten voller Platten
	for s: float in [-1.0, 1.0]:
		var kiste := Node3D.new()
		kiste.position = Vector3(s * 0.82, 0.0, 1.05)
		kiste.rotation.y = s * -0.2
		n.add_child(kiste)
		teil(kiste, kasten(0.78, 0.06, 0.62), "Holz", Vector3(0, 0.06, 0))
		for q: float in [-0.29, 0.29]:
			teil(kiste, kasten(0.78, 0.36, 0.05), "HolzHell", Vector3(0, 0.22, q))
		for q: float in [-0.37, 0.37]:
			teil(kiste, kasten(0.05, 0.36, 0.60), "HolzHell", Vector3(q, 0.22, 0))
		for k in 7:
			farbteil(kiste, kasten(0.62, 0.56, 0.045), [Color("e8637a"), Color("2c8a94"), Color("f2c14e"), Color("f7ead2"), Color("7b5bb5"), Color("ef8f4d"), Color("4c9a5b")][(k + (3 if s > 0.0 else 0)) % 7], Vector3(0.02 * sin(k * 2.0), 0.36, -0.22 + 0.072 * k), Vector3(-0.16 + 0.03 * k, 0, 0), Vector3.ONE, "", 0.75)
	var glas := Marker3D.new()
	glas.name = "Glas"
	glas.position = Vector3(0.72, 1.03, 0.18)
	n.add_child(glas)
	return n

func _scheinwerfermilbe() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(0.42, 0.62, 1.1, 24), "Kohle", Vector3(0, 0, 0), Vector3(PI * 0.5, 0, 0))
	teil(n, reif(0.6, 0.05), "Messing", Vector3(0, 0, 0.55), Vector3(PI * 0.5, 0, 0))
	farbteil(n, rolle(0.55, 0.55, 0.03), Color("fff0c4"), Vector3(0, 0, 0.56), Vector3(PI * 0.5, 0, 0), Vector3.ONE, "Schein", 0.2, 3.0)
	teil(n, kasten(0.5, 0.08, 0.5), "Koralle", Vector3(0, 0.62, -0.2))
	teil(n, kasten(0.5, 0.45, 0.08), "Koralle", Vector3(0, 0.82, -0.45))
	return n

func _kuchenkruemel() -> Node3D:
	var n := Node3D.new()
	var z := RandomNumberGenerator.new()
	z.seed = 12
	for k in 16:
		var d := Vector3(z.randf_range(-1, 1), z.randf_range(-0.2, 1), z.randf_range(-1, 1)).normalized()
		farbteil(n, kugel(1.0), Color("e8bd72") if k % 3 else Color("7a4526"), d * z.randf_range(0.6, 1.2) + Vector3.UP * 1.2, Vector3(z.randf(), z.randf(), 0) * 3.0, Vector3(z.randf_range(0.7, 1.2), z.randf_range(0.6, 0.9), z.randf_range(0.7, 1.2)), "", 0.95)
	for k in 9:
		var a := z.randf() * TAU
		farbteil(n, kugel(0.4), Color("fffaf2"), Vector3(sin(a) * z.randf() * 1.2, 2.45 + z.randf() * 0.2, cos(a) * z.randf() * 1.2), Vector3.ZERO, Vector3(1.6, 0.35, 1.6), "", 1.0)
	return n

## Kissen auf der karierten Decke, darauf Goldenes Plektrum, Ohrwurm im Glas und Tourplakat
func _andenken_2() -> Node3D:
	var n := Node3D.new()
	var tuch := StandardMaterial3D.new()
	var bild := Image.create(8, 8, false, Image.FORMAT_RGB8)
	for x in 8:
		for y in 8:
			bild.set_pixel(x, y, [Color("fbf1e2"), Color("e98a78"), Color("c93a35")][x % 2 + y % 2])
	tuch.albedo_texture = ImageTexture.create_from_image(bild)
	tuch.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	tuch.uv1_scale = Vector3(2, 2, 2)
	tuch.roughness = 0.9
	eigen(n, rolle(3.1, 3.1, 0.05, 48), tuch, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, "Decke")
	var alt := Modelle.laden("andenken_1")
	var kissen := alt.find_child("Kissen", true, false) as Node3D
	kissen.get_parent().remove_child(kissen)
	kissen.owner = null
	n.add_child(kissen)
	for k in 3:
		var p := Marker3D.new()
		p.name = "Platz_%d" % (k + 1)
		p.position = (alt.find_child("Platz_%d" % (k + 1), true, false) as Node3D).position
		n.add_child(p)
	alt.free()
	var plek := Node3D.new()
	plek.name = "Andenken_plektrum"
	n.add_child(plek)
	eigen(plek, _plektrum(0.52, 0.10), Look.stoff("Gold"), Vector3(0, 0.55, 0))
	var glas := holen("einmachglas")
	glas.name = "Andenken_glas"
	n.add_child(glas)
	var plakat := Node3D.new()
	plakat.name = "Andenken_plakat"
	n.add_child(plakat)
	farbteil(plakat, rolle(0.15, 0.15, 1.15, 24), Color("f3e3c4"), Vector3(0, 0.32, 0), Vector3(0, 0, PI / 2), Vector3.ONE, "", 0.9)
	for s: float in [-1.0, 1.0]:
		farbteil(plakat, rolle(0.155, 0.155, 0.16, 24), Color("d9502f"), Vector3(s * 0.36, 0.32, 0), Vector3(0, 0, PI / 2), Vector3.ONE, "", 0.9)
	teil(plakat, reif(0.16, 0.035), "Petrol", Vector3(0, 0.32, 0), Vector3(0, 0, PI / 2))
	return n

## Ein abgerundetes Dreieck, stehend, die Spitze unten
static func _plektrum(r: float, dick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const N := 60
	var rand := func(w: float) -> Vector2: return Vector2(sin(w), -cos(w)) * r * (0.86 + 0.14 * cos(3.0 * w)) * Vector2(0.95, 1.05)
	var ringe := [[0.0, 0.62], [0.55, 0.62], [0.88, 0.50], [1.0, 0.0], [0.88, -0.50], [0.55, -0.62], [0.0, -0.62]] # wie weit außen, wie dick
	for e: Array in ringe:
		for i in N + 1:
			var p: Vector2 = rand.call(TAU * i / N) * float(e[0])
			st.add_vertex(Vector3(p.x, p.y, float(e[1]) * dick))
	for j in ringe.size() - 1:
		for i in N:
			var a := j * (N + 1) + i
			for q: int in [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]:
				st.add_index(q)
	st.generate_normals()
	return st.commit()
