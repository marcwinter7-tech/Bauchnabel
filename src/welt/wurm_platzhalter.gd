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

static func wurmteil(eltern: Node3D, netz: Mesh, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "") -> MeshInstance3D:
	return eigen(eltern, netz, Look.material("wurmhaut"), ort, dreh, mass, name)

## 16 Glieder als Kette, vorn (+Z) der Kopf mit Stielaugen, Grinsen und Stummelarmen, hinten ein Kranz aus Borsten. Glied 0 ist der Kopf.
func _ohrwurm() -> Node3D:
	var n := Node3D.new()
	var fein := kugel(1.0)
	fein.radial_segments = 40
	fein.rings = 22
	for k in 16:
		var g := Node3D.new()
		g.name = "Glied_%02d" % k
		n.add_child(g)
		var r := glied_radius(k)
		wurmteil(g, fein, Vector3.ZERO, Vector3.ZERO, Vector3(r, r, r * 1.02), "Haut")
		if k > 0 and k < 15: # weiche Ringfalten
			wurmteil(g, reif(0.955, 0.085), Vector3(0, 0, 0.55 * r), Vector3(PI * 0.5, 0, 0), Vector3.ONE * r * 0.93, "Falte")
	_kopf(n.get_node("Glied_00"))
	var hinten := n.get_node("Glied_15")
	hinten.add_child(_borstenkranz())
	return n

## Dichter Kranz wie an einer Flaschenbürste, in einem Netz je Farbton
func _borstenkranz() -> Node3D:
	var kranz := Node3D.new()
	kranz.name = "Borsten"
	var z := RandomNumberGenerator.new()
	z.seed = 3
	var netze := []
	for k in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		netze.append(st)
	var r := glied_radius(15)
	for ring in 9:
		for k in 38:
			var a := TAU * (k + 0.5 * (ring % 2) + z.randf_range(-0.2, 0.2)) / 38.0
			var hin := Vector3(sin(a), cos(a), 0.12 - 0.17 * ring + z.randf_range(-0.05, 0.05)).normalized()
			var l := z.randf_range(0.72, 1.0)
			var neig := (hin + Vector3(z.randfn() * 0.07, z.randfn() * 0.07, -0.1)).normalized()
			(netze[z.randi() % 3] as SurfaceTool).append_from(rolle(0.040, 0.022, l, 5), 0, Transform3D(Basis(Quaternion(Vector3.UP, neig)), hin * (r + l * 0.40)))
	for k in 3:
		farbteil(kranz, (netze[k] as SurfaceTool).commit(), [Color("fbeccb"), Color("e9c88f"), Color("c9955a")][k], Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "", 0.75)
	return kranz

static func glied_radius(k: int) -> float:
	return Wurmgang.dicke(k)

func _kopf(g: Node3D) -> void:
	var kopf := Node3D.new()
	kopf.name = "Kopf"
	g.add_child(kopf)
	wurmteil(kopf, kugel(1.0), Vector3(0, 0.25, 0.55), Vector3.ZERO, Vector3(2.35, 2.2, 2.1), "Schnauze")
	for s: float in [-1.0, 1.0]:
		var stiel := Node3D.new()
		stiel.name = "StielL" if s < 0.0 else "StielR"
		stiel.position = Vector3(s * 0.85, 2.0, 0.7)
		stiel.rotation = Vector3(0.22, 0, -0.2 * s)
		kopf.add_child(stiel)
		wurmteil(stiel, rolle(0.36, 0.26, 1.5), Vector3(0, 0.6, 0))
		wurmteil(stiel, kugel(0.68), Vector3(0, 1.60, -0.26))
		var auge := Node3D.new()
		auge.name = "Auge"
		auge.position = Vector3(0, 1.66, 0.06)
		stiel.add_child(auge)
		farbteil(auge, kugel(0.66), Color("fdfaf2"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "", 0.12, 0.25)
		var pupille := Node3D.new()
		pupille.name = "Pupille"
		auge.add_child(pupille)
		farbteil(pupille, kugel(0.36), Color("2a1420"), Vector3(0, 0, 0.47), Vector3.ZERO, Vector3(1, 1, 0.62), "", 0.08)
		farbteil(pupille, kugel(0.10), Color.WHITE, Vector3(0.12, 0.14, 0.65), Vector3.ZERO, Vector3.ONE, "", 0.1, 1.0)
		var lid := wurmteil(stiel, _halbkugel(0.72), Vector3(0, 1.66, 0.06), Vector3(-0.75, 0, 0), Vector3.ONE, "Lid")
		lid.set_instance_shader_parameter("bauch", 0.4)
		farbteil(kopf, kugel(0.42), Color("ff7d92"), Vector3(s * 1.52, 0.02, 1.92), Vector3(0, s * 0.6, 0), Vector3(1.05, 0.75, 0.4), "Backe" + ("L" if s < 0.0 else "R"), 0.7)
		var arm := Node3D.new()
		arm.name = "ArmL" if s < 0.0 else "ArmR"
		arm.position = Vector3(s * 1.95, -0.55, 0.4)
		arm.rotation = Vector3(0, 0, s * 0.8)
		kopf.add_child(arm)
		wurmteil(arm, rolle(0.42, 0.34, 1.1), Vector3(0, 0.42, 0))
		wurmteil(arm, kugel(0.48), Vector3(0, 1.05, 0))
	# Mund: ein breites Grinsen, das sich beim Singen öffnet
	var mund := Node3D.new()
	mund.name = "Mund"
	mund.position = Vector3(0, -0.42, 2.58)
	kopf.add_child(mund)
	var hoehle := farbteil(mund, _grinsen(1.32, 0.62), Color("6b1228"), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, "Rachen", 0.6)
	farbteil(hoehle, _grinsen(0.8, 0.30), Color("ff8c94"), Vector3(0, -0.36, 0.10), Vector3.ZERO, Vector3.ONE, "Zunge", 0.4)
	farbteil(hoehle, kasten(0.42, 0.26, 0.12), Color("fff6e2"), Vector3(-0.23, -0.12, 0.06), Vector3.ZERO, Vector3.ONE, "", 0.2)
	farbteil(hoehle, kasten(0.42, 0.26, 0.12), Color("fff6e2"), Vector3(0.23, -0.12, 0.06), Vector3.ZERO, Vector3.ONE, "", 0.2)

## Halbe Schale fürs Augenlid
static func _halbkugel(r: float) -> SphereMesh:
	var k := kugel(r)
	k.is_hemisphere = true
	k.height = r
	k.radial_segments = 24
	return k

## Halbmond, oben fast gerade, gewölbt wie die Schnauze. Mitte der Oberkante liegt im Nullpunkt.
static func _grinsen(breit: float, hoch: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 18
	var ort := func(t: float, unten: float) -> Vector3:
		var x := t * breit
		var y := 0.26 * t * t - unten * hoch * 2.0 * sqrt(maxf(0.0, 1.0 - t * t))
		return Vector3(x, y, -0.36 * t * t + 0.62 * unten * (1.0 - unten) * (1.0 - t * t))
	for k in n:
		var t0 := lerpf(-1.0, 1.0, float(k) / n)
		var t1 := lerpf(-1.0, 1.0, float(k + 1) / n)
		for q in 4:
			var a: Vector3 = ort.call(t0, q / 4.0)
			var b: Vector3 = ort.call(t1, q / 4.0)
			var c: Vector3 = ort.call(t1, (q + 1) / 4.0)
			var d: Vector3 = ort.call(t0, (q + 1) / 4.0)
			for p: Vector3 in [a, b, c, a, c, d]:
				st.set_normal(Vector3(p.x * 0.4, 0.1, 1.0).normalized())
				st.add_vertex(p)
	return st.commit()

## Was er in den vier Phasen dazubekommt. Der Code hängt die Teile an Kopf und Glieder.
func _ohrwurm_schmuck() -> Node3D:
	var n := Node3D.new()
	var t := Node3D.new()
	t.name = "Tamburin"
	n.add_child(t)
	teil(t, reif(1.95, 0.16), "BKoralle", Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(1, 2.0, 1))
	for k in 10:
		var a := TAU * k / 10.0
		teil(t, rolle(0.36, 0.36, 0.07), "Gold", Vector3(sin(a), cos(a), 0) * 2.02 + Vector3(0, 0, 0.10 * (1 - 2 * (k % 2))), Vector3(PI * 0.5, 0, 0))
	var tr := Node3D.new()
	tr.name = "Trompete"
	n.add_child(tr)
	teil(tr, rolle(0.13, 0.13, 2.6), "Gold", Vector3(0, 0, 1.3), Vector3(PI * 0.5, 0, 0))
	teil(tr, rolle(0.16, 1.0, 1.1, 32), "Gold", Vector3(0, 0, 3.1), Vector3(PI * 0.5, 0, 0))
	teil(tr, reif(1.0, 0.07), "Gold", Vector3(0, 0, 3.65), Vector3(PI * 0.5, 0, 0))
	teil(tr, reif(0.42, 0.11), "Gold", Vector3(0, -0.30, 1.3), Vector3(0, 0, PI * 0.5), Vector3(1, 1, 1.7))
	for k in 3:
		teil(tr, rolle(0.11, 0.11, 0.75), "Gold", Vector3(0, 0.10, 0.9 + 0.32 * k))
		teil(tr, rolle(0.14, 0.14, 0.08), "Creme", Vector3(0, 0.52, 0.9 + 0.32 * k))
	return n

func _spieluhr_welt() -> Node3D:
	var n := Node3D.new()
	farbteil(n, kasten(0.62, 0.40, 0.44), Color("ef7d95"), Vector3(0, 0.20, 0), Vector3.ZERO, Vector3.ONE, "", 0.55)
	teil(n, kasten(0.66, 0.05, 0.48), "Creme", Vector3(0, 0.42, 0))
	teil(n, kasten(0.66, 0.05, 0.48), "Creme", Vector3(0, 0.02, 0))
	var mond := Node3D.new()
	mond.name = "Mond"
	mond.position = Vector3(0, 0.62, 0)
	n.add_child(mond)
	eigen(mond, _mondsichel(0.17), farbstoff(Color("ffe08a"), 0.35, 0.35), Vector3.ZERO)
	teil(n, rolle(0.02, 0.02, 0.14), "Messing", Vector3(0, 0.48, 0))
	var walze := teil(n, rolle(0.10, 0.10, 0.40), "Messing", Vector3(0, 0.23, 0.20), Vector3(0, 0, PI * 0.5), Vector3.ONE, "Walze")
	for k in 26:
		var a := k * 2.4
		teil(walze, kugel(0.012), "Creme", Vector3(sin(a) * 0.10, -0.18 + 0.36 * fmod(k * 0.618, 1.0), cos(a) * 0.10))
	var kurbel := Node3D.new()
	kurbel.name = "Kurbel"
	kurbel.position = Vector3(0.33, 0.23, 0)
	n.add_child(kurbel)
	teil(kurbel, rolle(0.022, 0.022, 0.12), "Messing", Vector3(0.05, 0, 0), Vector3(0, 0, PI * 0.5))
	teil(kurbel, kasten(0.025, 0.24, 0.035), "Messing", Vector3(0.11, 0.10, 0))
	teil(kurbel, kugel(0.045), "Koralle", Vector3(0.17, 0.20, 0))
	teil(kurbel, rolle(0.02, 0.02, 0.10), "Messing", Vector3(0.14, 0.20, 0), Vector3(0, 0, PI * 0.5))
	var solo := Node3D.new()
	solo.name = "kauf_solo"
	n.add_child(solo)
	teil(solo, rolle(0.05, 0.075, 0.15), "Kohle", Vector3(-0.24, 0.52, 0.05), Vector3(PI * 0.42, 0, 0))
	farbteil(solo, rolle(0.068, 0.068, 0.01), Color("fff2c0"), Vector3(-0.24, 0.54, 0.125), Vector3(PI * 0.42, 0, 0), Vector3.ONE, "Schein", 0.2, 2.0)
	var duett := Node3D.new()
	duett.name = "kauf_duett"
	n.add_child(duett)
	teil(duett, rolle(0.065, 0.065, 0.40), "Kupfer", Vector3(0, 0.36, 0.23), Vector3(0, 0, PI * 0.5))
	return n

## In beiden Händen: Haltung und Bewegungen kommen vom Wirbelglas, bis es das richtige Modell gibt.
## eigene: vor der eigenen Kamera, sonst vor der Brust eines Mitspielers
static func spieluhr_in_der_hand(eigene := true) -> Node3D:
	if gibt_es("spieluhr"):
		return Look.werkzeug_laden("spieluhr") if eigene else Modelle.laden("spieluhr")
	var w := Look.werkzeug_laden("wirbelglas") if eigene else Modelle.laden("wirbelglas")
	var weg := w.find_child("Glas", true, false) as MeshInstance3D
	for n: Node3D in weg.get_children():
		n.visible = false
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	weg.mesh = null
	var uhr := (new() as WurmPlatzhalter)._spieluhr_welt()
	uhr.scale = Vector3.ONE * 0.36
	uhr.position = Vector3(0, -0.05, 0)
	uhr.rotation.y = 0.5
	weg.add_child(uhr)
	if eigene:
		in_die_hand(uhr)
	return w

static func spieluhr_zeigen(w: Node3D, umdrehungen: float, wahl: String) -> void:
	(w.find_child("Kurbel", true, false) as Node3D).rotation.x = -umdrehungen * TAU
	(w.find_child("Walze", true, false) as Node3D).rotation = Vector3(-umdrehungen * 2.0, 0, PI * 0.5)
	for n: String in ["solo", "duett"]:
		(w.find_child("kauf_" + n, true, false) as Node3D).visible = wahl == n

static func _mondsichel(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for seite: float in [-1.0, 1.0]:
		for k in n:
			var p := []
			for q in 2:
				var t := float(k + q) / n
				var a := lerpf(-1.25, 1.25, t) + PI
				var dick := 0.42 * r * sin(t * PI) + 0.004
				p.append(Vector3(sin(a + PI * 0.5) * r, cos(a + PI * 0.5) * r, 0))
				p.append(p[-1] * (1.0 - dick / r) + Vector3(0, 0, 0))
				p.append(p[-1].lerp(p[-2], 0.5) + Vector3(0, 0, seite * dick * 0.45))
			var liste := [p[0], p[3], p[5], p[0], p[5], p[2], p[2], p[5], p[4], p[2], p[4], p[1]]
			if seite < 0.0:
				liste.reverse()
			for v: Vector3 in liste:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _kassette_mutti() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(1.2, 0.76, 0.18), "Creme")
	teil(n, kasten(1.0, 0.34, 0.20), "Papier", Vector3(0, 0.12, 0))
	for s: float in [-0.25, 0.25]:
		teil(n, rolle(0.11, 0.11, 0.21), "Kohle", Vector3(s, 0.02, 0), Vector3(PI * 0.5, 0, 0))
		teil(n, rolle(0.05, 0.05, 0.22, 6), "Creme", Vector3(s, 0.02, 0), Vector3(PI * 0.5, 0, 0))
	var t := Label3D.new()
	t.text = "Mutti, abens"
	t.font = Stil.text()
	t.font_size = 56
	t.pixel_size = 0.0028
	t.modulate = Color("3a5fb0")
	t.outline_size = 0
	t.position = Vector3(0, 0.21, 0.105)
	t.rotation.z = 0.04
	n.add_child(t)
	return n

func _einmachglas() -> Node3D:
	var n := Node3D.new()
	var glas := StandardMaterial3D.new()
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glas.albedo_color = Color(0.82, 0.95, 1.0, 0.16)
	glas.roughness = 0.05
	glas.metallic_specular = 0.9
	glas.rim_enabled = true
	glas.rim = 0.8
	glas.cull_mode = BaseMaterial3D.CULL_DISABLED
	eigen(n, rolle(0.36, 0.36, 0.72, 32), glas, Vector3(0, 0.36, 0))
	teil(n, reif(0.31, 0.03), "Creme", Vector3(0, 0.74, 0))
	farbteil(n, kugel(0.3), Color("fbf7ef"), Vector3(0, 0.10, 0), Vector3.ZERO, Vector3(1.05, 0.38, 1.05), "Watte", 1.0)
	var d := Node3D.new()
	d.name = "Deckel"
	d.position = Vector3(0, 0.78, 0)
	n.add_child(d)
	teil(d, reif(0.22, 0.12), "Koralle", Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(1, 0.45, 1))
	var w := Node3D.new()
	w.name = "Wurm"
	w.position = Vector3(0, 0.2, 0)
	n.add_child(w)
	return n

func _winkerkellen() -> Node3D:
	var n := Node3D.new()
	for s: float in [-1.0, 1.0]:
		var k := Node3D.new()
		k.name = "KelleL" if s < 0.0 else "KelleR"
		n.add_child(k)
		teil(k, rolle(0.03, 0.03, 0.5), "Holz", Vector3(0, 0.25, 0))
		teil(k, rolle(0.20, 0.20, 0.04, 24), "BKoralle" if s < 0.0 else "Petrol", Vector3(0, 0.62, 0), Vector3(PI * 0.5, 0, 0))
		teil(k, reif(0.19, 0.02), "Creme", Vector3(0, 0.62, 0), Vector3(PI * 0.5, 0, 0))
	return n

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

func _funde_16() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("taktstock")
	teil(f, rolle(0.045, 0.02, 1.15), "Creme", Vector3(0, 0.12, 0))
	teil(f, kugel(0.12), "Holz", Vector3(0, -0.50, 0), Vector3.ZERO, Vector3(1, 1.5, 1))
	f = neu.call("stimmpfeife")
	teil(f, rolle(0.44, 0.44, 0.16, 28), "Stahl", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	teil(f, rolle(0.32, 0.32, 0.18, 28), "Petrol", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	for k in 8:
		var a := TAU * k / 8.0
		teil(f, kasten(0.09, 0.14, 0.19), "Kohle", Vector3(sin(a), cos(a), 0) * 0.39, Vector3(0, 0, -a))
	f = neu.call("milchzahn")
	teil(f, rolle(0.42, 0.42, 0.24, 28), "LampionRosa", Vector3(0, -0.25, 0))
	teil(f, rolle(0.43, 0.43, 0.07, 28), "Gold", Vector3(-0.12, 0.10, -0.40), Vector3(-1.2, 0, 0))
	teil(f, kugel(0.17), "Creme", Vector3(0, 0.0, 0.05), Vector3.ZERO, Vector3(1, 1.05, 0.9))
	for s: float in [-0.07, 0.07]:
		teil(f, rolle(0.02, 0.07, 0.18), "Creme", Vector3(s, -0.14, 0.05))
	f = neu.call("hausschuh")
	teil(f, kugel(0.4), "Himmel", Vector3(0, -0.10, 0.22), Vector3.ZERO, Vector3(0.72, 0.62, 1.0))
	teil(f, kasten(0.5, 0.10, 1.05), "Creme", Vector3(0, -0.32, 0))
	teil(f, reif(0.25, 0.09), "Koralle", Vector3(0, 0.02, -0.22), Vector3(0.25, 0, 0), Vector3(1, 1.2, 1.1))
	teil(f, kugel(0.12), "Koralle", Vector3(0, 0.18, 0.40))
	f = neu.call("schlaflicht")
	eigen(f, _mondsichel(0.52), farbstoff(Color("ffe9a0"), 0.4, 0.8), Vector3(0, 0.08, 0))
	teil(f, rolle(0.22, 0.18, 0.14), "Creme", Vector3(0, -0.52, 0))
	f = neu.call("notenblatt")
	teil(f, kasten(1.05, 0.80, 0.06), "Gold")
	teil(f, kasten(0.90, 0.65, 0.08), "Papier")
	for k in 5:
		teil(f, kasten(0.80, 0.012, 0.09), "Kohle", Vector3(0, 0.12 - 0.06 * k, 0))
	for k in 8: # falsch herum gerahmt: Die Köpfe hängen oben
		teil(f, kugel(0.035), "Kohle", Vector3(-0.35 + 0.1 * k, [0.12, 0.09, 0.06, 0.0, -0.03, 0.0, 0.06, 0.0][k], 0.045), Vector3.ZERO, Vector3(1.25, 1, 0.5))
		teil(f, kasten(0.012, 0.15, 0.09), "Kohle", Vector3(-0.31 + 0.1 * k, [0.12, 0.09, 0.06, 0.0, -0.03, 0.0, 0.06, 0.0][k] - 0.08, 0))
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
