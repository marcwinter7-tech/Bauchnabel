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
	var n: Node3D = (RingPlatzhalter.new() if name in RingPlatzhalter.ALLE else new() as RockoPlatzhalter).call("_" + name)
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

# ---------- Stachelhaare ----------

const FORMEN := 4                     # gerade, gebogen, doppelspitzig, gedreht

static func haarstoff() -> ShaderMaterial:
	if not _stoffe.has("haar"):
		var m := ShaderMaterial.new()
		m.shader = preload("res://src/welt/stachelhaar.gdshader")
		m.set_shader_parameter("rausch", load(Look.T + "rausch3d.res"))
		for q: String in Look._tiefe:
			m.set_shader_parameter(q, Look._tiefe[q])
		m.set_shader_parameter("licht_oben", Vector3(Look.LICHT_OBEN.r, Look.LICHT_OBEN.g, Look.LICHT_OBEN.b))
		m.set_shader_parameter("licht_unten", Vector3(Look.LICHT_UNTEN.r, Look.LICHT_UNTEN.g, Look.LICHT_UNTEN.b))
		Look._mat["stachelhaar"] = m  # so bekommt es Tiefe und Licht wie alle anderen Oberflächen
		_stoffe["haar"] = m
	return _stoffe["haar"]

## Ein Haar, 1 m hoch, Mitte unten im Ursprung. Der Radius ist in Metern und wird nicht mit gestreckt.
static func haar(form: int) -> ArrayMesh:
	if _netze.has(form):
		return _netze[form]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ast in (2 if form == 2 else 1):
		_ast(st, form, ast)
	st.generate_normals()
	_netze[form] = st.commit()
	return _netze[form]

static func mitte(form: int, t: float, ast := 0) -> Vector2:
	match form:
		1: return Vector2(0.9 * t * t, 0.15 * sin(t * 3.0))
		2: return Vector2((0.75 if ast == 1 else -0.45) * smoothstep(0.55, 1.0, t), 0.0)
		3: return Vector2(cos(t * 9.0) - 1.0, sin(t * 9.0)) * 0.16 * t
	return Vector2(0.12 * sin(t * 4.0), 0.1 * t)

static func radius(t: float) -> float:
	return 0.46 * pow(1.0 - t, 0.62) * (1.0 + 0.35 * exp(-t * 30.0)) + 0.012

static var _basis := 0

static func _ast(st: SurfaceTool, form: int, ast: int) -> void:
	const SEITEN := 14
	const STUFEN := 40
	if ast == 0:
		_basis = 0
	var ab := _basis
	var unten := 0 if ast == 0 else 21
	for j in range(unten, STUFEN + 1):
		var t := float(j) / STUFEN
		var m := mitte(form, t, ast)
		for i in SEITEN + 1:
			var a := i * TAU / SEITEN
			var r := radius(t) * (1.0 + 0.10 * cos(a * 5.0 + t * (6.0 if form == 3 else 3.0))) * (0.75 if form == 2 and t > 0.55 else 1.0)
			st.add_vertex(Vector3(m.x + cos(a) * r, t, m.y + sin(a) * r))
	for j in STUFEN - unten:
		for i in SEITEN:
			var q := ab + j * (SEITEN + 1) + i
			var o := q + SEITEN + 1
			for e: int in [q, q + 1, o, q + 1, o + 1, o]:
				st.add_index(e)
	_basis = ab + (STUFEN + 1 - unten) * (SEITEN + 1)

# ---------- Scherben und Lack ----------

const BUNT: Array[Color] = [Color("ff5fae"), Color("2fc4c8"), Color("ffb52e")]

static func lack(k: int) -> StandardMaterial3D:
	var name := "lack%d" % k
	if not _stoffe.has(name):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("16121c").lerp(BUNT[k % 3], 0.18)
		m.roughness = 0.14
		m.clearcoat_enabled = true
		m.clearcoat_roughness = 0.05
		m.rim_enabled = true
		m.rim = 0.7
		m.emission_enabled = true
		m.emission = BUNT[k % 3] * 0.10
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_stoffe[name] = m
	return _stoffe[name]

## Eine flache, spitze Scherbe, etwa 1 m lang
static func scherbe(form: int) -> ArrayMesh:
	var name := "scherbe%d" % form
	if _netze.has(name):
		return _netze[name]
	var z := RandomNumberGenerator.new()
	z.seed = 70 + form
	var ecken := PackedVector2Array()
	for k in 5 + form % 3:
		var a := (k + z.randf_range(-0.3, 0.3)) * TAU / (5 + form % 3)
		ecken.append(Vector2(cos(a) * 0.5, sin(a) * 0.28) * z.randf_range(0.7, 1.1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in ecken.size():
		var a := ecken[k]
		var b := ecken[(k + 1) % ecken.size()]
		var oben := 0.05
		for p: Vector3 in [Vector3(0, oben, 0), Vector3(b.x, oben, b.y) * Vector3(0.9, 1, 0.9), Vector3(a.x, oben, a.y) * Vector3(0.9, 1, 0.9), Vector3(0, -oben, 0), Vector3(a.x, -oben, a.y), Vector3(b.x, -oben, b.y), Vector3(a.x * 0.9, oben, a.y * 0.9), Vector3(b.x * 0.9, oben, b.y * 0.9), Vector3(a.x, -oben, a.y), Vector3(b.x * 0.9, oben, b.y * 0.9), Vector3(b.x, -oben, b.y), Vector3(a.x, -oben, a.y)]:
			st.add_vertex(p)
	st.generate_normals()
	_netze[name] = st.commit()
	return _netze[name]

static func eigen(eltern: Node3D, netz: Mesh, stoff: Material, ort := Vector3.ZERO, dreh := Vector3.ZERO, mass := Vector3.ONE, name := "") -> MeshInstance3D:
	var m := teil(eltern, netz, "Creme", ort, dreh, mass, name)
	m.material_override = stoff
	return m

# ---------- Werkzeuge in der Hand ----------

## Solange das Modell fehlt, halten die Hände eines ähnlichen Werkzeugs einen einfachen Nachbau.
static func werkzeug(datei: String) -> Node3D:
	if gibt_es(datei):
		return Look.werkzeug_laden(datei)
	var w := Look.werkzeug_laden({"stielkamm": "fusselharke", "haarsprayfackel": "schaumkanone", "haarhurrikan": "wirbelglas", "discokugel": "wirbelglas"}[datei])
	var weg: Node3D
	match datei:
		"stielkamm":
			weg = w.find_child("Stiel", true, false)
			for n: String in ["Kamm", "Baumel"]:
				(w.find_child(n, true, false) as Node3D).visible = false
			(weg as MeshInstance3D).mesh = rolle(0.030, 0.034, 0.9)
			var kopf := Node3D.new()
			weg.add_child(kopf)
			# aus der Rolle wird ein liegender Stiel
			(weg as MeshInstance3D).mesh = _liegend(0.032, 1.05, 0.12)
			(weg as MeshInstance3D).material_override = Look.stoff("LederDunkel", true)
			_hand(kopf, kasten(0.05, 0.16, 0.74), "Stahl", Vector3(0, 0.03, -0.80))
			for k in 17:
				_hand(kopf, kasten(0.022, 0.24, 0.016), "Stahl", Vector3(0, -0.16, -0.47 - k * 0.041))
			_hand(kopf, kugel(0.05), "Koralle", Vector3(0, 0, 0.52))
		"discokugel": # hängt am kurzen Seil zwischen den Händen
			weg = w.find_child("Glas", true, false)
			for n: Node3D in weg.get_children():
				n.visible = false
			for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
				(w.find_child(n, true, false) as Node3D).visible = false
			(weg as MeshInstance3D).mesh = spiegelkugel(0.105, 11)
			(weg as MeshInstance3D).position.y += 0.05
			(weg as MeshInstance3D).material_override = Look.stoff("Spiegel", true)
			_hand(weg, reif(0.022, 0.006), "Messing", Vector3(0, 0.12, 0), Vector3(PI * 0.5, 0, 0))
		"haarsprayfackel":
			weg = w.find_child("Koerper", true, false)
			for n: Node3D in weg.get_children():
				if not n.name.begins_with("Pumpe") and n.name != "Muendung":
					n.visible = false
			(weg as MeshInstance3D).mesh = _liegend(0.085, 0.50, 0.02)
			(weg as MeshInstance3D).material_override = Look.stoff("KapselRosa", true)
			_hand(weg, _liegend(0.07, 0.08, -0.27), "Stahl", Vector3.ZERO)
			_hand(weg, _liegend(0.087, 0.08, 0.10), "Petrol", Vector3.ZERO)
			_hand(weg, _liegend(0.022, 0.05, -0.33), "Creme", Vector3.ZERO)
			var rad := _hand(weg, reif(0.07, 0.009), "Messing", Vector3(0, 0.015, -0.42), Vector3(PI * 0.5, 0, 0), "Rad")
			for k in 8:
				var a := k * TAU / 8.0
				_hand(rad, kasten(0.010, 0.010, 0.055), "HolzHell", Vector3(cos(a), 0, sin(a)) * 0.07, Vector3(0, -a + PI * 0.5, 0))
				_hand(rad, kugel(0.014), "Koralle", Vector3(cos(a), 0, sin(a)) * 0.10)
	return w

## Macht aus einem fertigen Modell ein Teil des Werkzeugs vor der Kamera: eigener Blickwinkel, kein Schatten.
static func in_die_hand(n: Node3D) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("stoff"):
			m.material_override = Look.stoff(str(m.get_meta("stoff")), true)
		m.layers = 3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _hand(eltern: Node3D, netz: Mesh, stoff: String, ort := Vector3.ZERO, dreh := Vector3.ZERO, name := "") -> MeshInstance3D:
	var m := teil(eltern, netz, "Creme", ort, dreh, Vector3.ONE, name)
	m.material_override = Look.stoff(stoff, true)
	m.layers = 3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## Rolle, die entlang der Blickrichtung liegt. mitte = Verschiebung nach hinten
static func _liegend(r: float, lang: float, mitte: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(rolle(r, r, lang, 24), 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, mitte)))
	return st.commit()

# ---------- Große Teile ----------

## Rockos Tolle: 24 Stücke entlang eines nach vorn geschwungenen Bogens, 14 m hoch.
func _tolle() -> Node3D:
	var n := Node3D.new()
	var mitte := func(t: float) -> Vector3: return Vector3(0.5 * sin(t * 5.0) * t, 14.0 * sin(t * PI * 0.62) * 1.02, 2.2 * sin(t * PI * 1.6) - 0.6 * t + 3.4 * pow(t, 3.0))
	for k in 24:
		var a := k / 24.0
		var b := (k + 1) / 24.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in 6:
			for i in 56:
				for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					var t := lerpf(a, b, (s + e.y) / 6.0)
					var w := (i + e.x) * TAU / 56.0
					var o: Vector3 = mitte.call(t)
					var hin: Vector3 = ((mitte.call(minf(1.0, t + 0.01)) as Vector3) - (mitte.call(maxf(0.0, t - 0.01)) as Vector3)).normalized()
					var seite := Vector3.RIGHT
					var vorn := seite.cross(hin).normalized()
					var r := 2.6 * pow(1.0 - t, 0.55) * (1.0 + 0.25 * sin(t * 6.0)) * (1.0 + 0.07 * cos(w * 14.0 + t * 9.0) + 0.04 * cos(w * 5.0))
					st.set_uv(Vector2(w / TAU, t))
					st.set_normal((seite * cos(w) / 1.15 + vorn * sin(w)).normalized())
					st.add_vertex(o + (seite * cos(w) * 1.15 + vorn * sin(w)) * (r + 0.05))
		st.index()
		var stueck := Node3D.new()
		stueck.name = "Stueck_%02d" % k
		n.add_child(stueck)
		eigen(stueck, st.commit(), _lockenstoff())
	return n

static func _lockenstoff() -> ShaderMaterial:
	if not _stoffe.has("locke"):
		var m: ShaderMaterial = haarstoff().duplicate()
		m.set_shader_parameter("locke", true)
		Look._mat["stachellocke"] = m
		_stoffe["locke"] = m
	return _stoffe["locke"]

func _lackscherbe() -> Node3D:
	var n := Node3D.new()
	eigen(n, scherbe(2), lack(0), Vector3(0, -0.08, 0), Vector3(0, PI * 0.5, 0), Vector3(2.2, 1.4, 2.6))
	return n

## Hand mit Spraydose, so groß wie ein Silo
func _rocko_hand() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(3.4, 3.4, 15.0, 40), "KapselRosa", Vector3(0, 4, 0))
	teil(n, rolle(3.5, 3.5, 1.6, 40), "Stahl", Vector3(0, -2.6, 0))
	teil(n, rolle(1.5, 2.6, 1.8, 30), "Creme", Vector3(0, -4.2, 0))
	for k in 4:
		var f := CapsuleMesh.new()
		f.radius = 1.35
		f.height = 10.5
		eigen(n, f, Look.material("finger"), Vector3(0.6, -0.4 + k * 2.9, 3.6), Vector3(0, 0, PI * 0.5 + 0.06))
	var daumen := CapsuleMesh.new()
	daumen.radius = 1.6
	daumen.height = 9.0
	eigen(n, daumen, Look.material("finger"), Vector3(-1.5, 3.0, -3.8), Vector3(0, 0, PI * 0.5))
	var arm := CapsuleMesh.new()
	arm.radius = 5.2
	arm.height = 40.0
	eigen(n, arm, Look.material("finger"), Vector3(18.0, 16.0, 0), Vector3(0, 0, -0.9))
	n.rotation.x = 0.0
	return n

func _umschlag() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(0.8, 0.05, 0.54), "Papier")
	var lasche := Node3D.new()
	lasche.name = "Lasche"
	lasche.position = Vector3(0, 0.03, -0.26)
	n.add_child(lasche)
	var p := PrismMesh.new()
	p.size = Vector3(0.78, 0.36, 0.012)
	teil(lasche, p, "Weiss", Vector3(0, 0.004, 0.18), Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		teil(n, kugel(0.062), "Koralle", Vector3(0.042 * s, 0.045, 0.02), Vector3.ZERO, Vector3(1, 0.5, 1))
	teil(n, kasten(0.088, 0.05, 0.088), "Koralle", Vector3(0, 0.045, 0.06), Vector3(0, PI * 0.25, 0), Vector3(1, 0.6, 1))
	return n

func _verstaerkerbox() -> Node3D:
	var n := Node3D.new()
	teil(n, kasten(1.5, 1.6, 0.9), "LederDunkel", Vector3(0, 0.8, 0))
	teil(n, kasten(1.36, 1.0, 0.04), "Filz", Vector3(0, 0.62, 0.45))
	teil(n, kasten(1.36, 0.28, 0.04), "Messing", Vector3(0, 1.34, 0.45))
	var m := Node3D.new()
	m.name = "Membran"
	m.position = Vector3(0, 0.62, 0.48)
	n.add_child(m)
	teil(m, reif(0.40, 0.04), "Gummi", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	teil(m, rolle(0.36, 0.12, 0.10), "Kohle", Vector3(0, 0, -0.03), Vector3(-PI * 0.5, 0, 0))
	teil(m, kugel(0.12), "Stahl", Vector3(0, 0, 0.0), Vector3.ZERO, Vector3(1, 1, 0.5))
	teil(n, kasten(0.62, 0.22, 0.02), "Papier", Vector3(0, 1.34, 0.475))
	var z := Node3D.new()
	z.name = "Zeiger"
	z.position = Vector3(0, 1.25, 0.49)
	n.add_child(z)
	teil(z, kasten(0.014, 0.18, 0.008), "Koralle", Vector3(0, 0.09, 0))
	for k in 3:
		teil(n, rolle(0.045, 0.045, 0.05), "Stahl", Vector3(0.42 + 0.11 * k, 1.34, 0.48), Vector3(PI * 0.5, 0, 0))
	teil(n, reif(0.16, 0.03), "Leder", Vector3(0, 1.62, 0), Vector3(PI * 0.5, 0, 0), Vector3(2.0, 1, 1))
	return n

func _lockenwickler() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(0.26, 0.26, 0.8), "Rosa", Vector3.ZERO, Vector3(0, 0, PI * 0.5))
	for s in 5:
		teil(n, reif(0.30, 0.055), "Kohle", Vector3(-0.26 + s * 0.13, 0, 0), Vector3(0, 0, PI * 0.5))
	for s: float in [-0.4, 0.4]:
		teil(n, reif(0.26, 0.035), "Petrol", Vector3(s, 0, 0), Vector3(0, 0, PI * 0.5))
	return n

## Der Stachelschlucker sitzt vorn an der Düse: ein weit offener Lockenwickler mit Borsten.
func _stachelschlucker() -> Node3D:
	var n := Node3D.new()
	teil(n, reif(0.20, 0.018), "KapselRosa", Vector3(0, 0, 0.12), Vector3(PI * 0.5, 0, 0))
	teil(n, reif(0.13, 0.018), "Petrol", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		teil(n, kasten(0.012, 0.012, 0.16), "Creme", Vector3(cos(a), sin(a), 0) * 0.165 + Vector3(0, 0, 0.06), Vector3(0, 0, a), Vector3.ONE)
	return n

## Haarspraydose als Haus: Tür im Etikett, Drehstuhl aus einem Kronkorken, Spiegel
func _friseursalon() -> Node3D:
	var n := Node3D.new()
	teil(n, rolle(1.7, 1.7, 3.6, 48), "KapselRosa", Vector3(0, 1.8, 0))
	teil(n, rolle(1.75, 1.75, 0.18, 48), "Stahl", Vector3(0, 0.09, 0))
	teil(n, rolle(1.75, 1.2, 0.55, 48), "Stahl", Vector3(0, 3.85, 0))
	teil(n, rolle(0.72, 0.62, 0.8, 32), "Creme", Vector3(0, 4.5, 0))
	teil(n, rolle(1.72, 1.72, 1.1, 48), "Creme", Vector3(0, 2.7, 0))
	teil(n, kasten(1.0, 1.9, 0.12), "Petrol", Vector3(0, 0.98, 1.68))
	teil(n, kugel(0.06), "Messing", Vector3(0.36, 1.0, 1.77))
	for k in 3: # die gestreifte Säule eines Friseurs
		teil(n, rolle(0.13, 0.13, 0.4), ["Koralle", "Weiss", "Petrol"][k], Vector3(-1.05, 1.1 + 0.4 * k, 1.55))
	teil(n, rolle(0.42, 0.5, 0.12, 28), "Koralle", Vector3(1.75, 0.55, 1.5))
	teil(n, rolle(0.07, 0.07, 0.5), "Stahl", Vector3(1.75, 0.27, 1.5))
	teil(n, kasten(0.9, 1.2, 0.06), "Messing", Vector3(2.25, 1.35, 0.6), Vector3(0, -0.7, 0))
	eigen(n, kasten(0.78, 1.08, 0.08), Look.stoff("Stahl"), Vector3(2.23, 1.35, 0.62), Vector3(0, -0.7, 0))
	var platz := Node3D.new()
	platz.name = "Stuhl"
	platz.position = Vector3(1.75, 0.62, 1.5)
	n.add_child(platz)
	var schild := Label3D.new()
	schild.text = "FRISEUR"
	schild.font = Stil.anzeige()
	schild.font_size = 96
	schild.pixel_size = 0.0055
	schild.modulate = Color("b9341c")
	schild.outline_size = 0
	schild.position = Vector3(0, 2.7, 1.76)
	n.add_child(schild)
	return n

# ---------- Frisuren für den Helm. Ursprung: Mitte des Helms ----------

static func frisur(nr: int) -> Node3D:
	var n := Node3D.new()
	if gibt_es("frisuren"):
		var alle := Modelle.laden("frisuren")
		var f := alle.find_child("Frisur_" + ["igel", "tolle", "iro", "locken", "zopf", "grau"][nr], true, false) as Node3D
		f.owner = null
		f.get_parent().remove_child(f)
		alle.free()
		n.add_child(f)
		return n
	var spitz := func(o: Vector3, hin: Vector3, lang: float, dick: float, stoff: String) -> void:
		var h := hin.normalized()
		var m := teil(n, rolle(dick, 0.004, lang, 10), stoff)
		m.basis = Basis(Quaternion(Vector3.UP, h))
		m.position = o + h * lang * 0.5
	match nr:
		0: # Igel
			for k in 34:
				var a := k * 2.399
				var y := lerpf(0.95, 0.15, k / 34.0)
				var r := sqrt(1.0 - y * y)
				var d := Vector3(cos(a) * r, y, sin(a) * r)
				if d.z < -0.35 and d.y < 0.55: # vorn bleibt das Visier frei
					continue
				spitz.call(d * 0.28, d, 0.30, 0.055, "Kohle" if k % 3 else "Rosa")
		1: # Tolle
			for k in 7:
				teil(n, kugel(0.12 + 0.01 * k), "Kohle", Vector3(0, 0.26 + 0.05 * sin(k * 0.5), 0.12 - k * 0.075), Vector3.ZERO, Vector3(1.35, 0.8, 1.0))
			teil(n, kugel(0.13), "Rosa", Vector3(0, 0.40, -0.38), Vector3.ZERO, Vector3(1.2, 0.8, 0.9))
		2: # Irokese
			for k in 9:
				var a := lerpf(-0.9, 1.5, k / 8.0)
				spitz.call(Vector3(0, cos(a), sin(a)) * 0.28, Vector3(0, cos(a), sin(a)), 0.36, 0.07, ["Rosa", "Petrol", "Gelb"][k % 3])
		3: # Locken
			for k in 40:
				var a := k * 2.399
				var y := lerpf(0.98, 0.05, k / 40.0)
				var r := sqrt(1.0 - y * y)
				var d := Vector3(cos(a) * r, y, sin(a) * r)
				if d.z < -0.35 and d.y < 0.5:
					continue
				teil(n, reif(0.07, 0.032), "LederDunkel", d * 0.34, Vector3(a, y * 3.0, a * 0.7))
		4: # Zopf
			teil(n, kugel(0.355), "Gelb", Vector3(0, 0.02, 0.03), Vector3.ZERO, Vector3(1.0, 1.0, 0.98))
			for k in 6:
				teil(n, kugel(0.10 - 0.008 * k), "Gelb", Vector3(0, 0.10 - 0.13 * k, 0.40 + 0.03 * sin(k * 1.0)), Vector3.ZERO, Vector3(1.1, 1.0, 0.8))
			teil(n, reif(0.06, 0.02), "Koralle", Vector3(0, -0.60, 0.40))
		5: # Ein einziges graues Haar
			for k in 5:
				teil(n, rolle(0.010, 0.010, 0.10, 8), "Stahl", Vector3(0.02 * sin(k * 1.4), 0.36 + 0.09 * k, 0.012 * k), Vector3(0, 0, 0.3 * cos(k * 1.4)))
	return n

# ---------- Funde und Autogramme: je etwa 1,2 m, Mitte im Ursprung ----------

func _funde_11() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("blockfloete")
	teil(f, rolle(0.09, 0.07, 1.0), "HolzDunkel", Vector3(0, 0, 0))
	teil(f, rolle(0.10, 0.10, 0.10), "Creme", Vector3(0, -0.46, 0))
	teil(f, kasten(0.11, 0.2, 0.06), "Creme", Vector3(0, 0.56, 0))
	for k in 6:
		teil(f, rolle(0.022, 0.022, 0.02), "Gummi", Vector3(0, -0.28 + 0.11 * k, 0.082), Vector3(PI * 0.5, 0, 0))
	f = neu.call("kassette")
	teil(f, kasten(1.1, 0.7, 0.13), "Kohle")
	teil(f, kasten(0.92, 0.42, 0.14), "Papier", Vector3(0, 0.06, 0))
	teil(f, kasten(0.92, 0.07, 0.145), "Koralle", Vector3(0, 0.20, 0))
	for s: float in [-0.2, 0.2]:
		teil(f, rolle(0.09, 0.09, 0.15), "Kohle", Vector3(s, 0.0, 0), Vector3(PI * 0.5, 0, 0))
	f = neu.call("plektrum")
	eigen(f, scherbe(1), Look.stoff("Koralle"), Vector3(-0.12, 0.05, 0), Vector3(PI * 0.5, 0, 0.3), Vector3(1.0, 1.0, 1.6))
	eigen(f, scherbe(3), Look.stoff("Koralle"), Vector3(0.34, -0.22, 0), Vector3(PI * 0.5, 0, -0.5), Vector3(0.6, 1.0, 1.0))
	f = neu.call("spraydeckel")
	teil(f, rolle(0.42, 0.38, 0.62, 30), "KapselRosa")
	teil(f, rolle(0.44, 0.44, 0.08, 30), "Creme", Vector3(0, -0.28, 0))
	f = neu.call("ohrstoepsel")
	var k1 := CapsuleMesh.new()
	k1.radius = 0.22
	k1.height = 0.9
	teil(f, k1, "Gelb", Vector3(-0.2, 0, 0), Vector3(0, 0, 0.3))
	teil(f, k1, "Gelb", Vector3(0.28, -0.1, 0.1), Vector3(0, 0, -0.5))
	f = neu.call("buehnenpass")
	teil(f, kasten(0.62, 0.9, 0.04), "Papier")
	teil(f, kasten(0.62, 0.26, 0.05), "Koralle", Vector3(0, 0.26, 0))
	teil(f, reif(0.18, 0.02), "OverallPetrol", Vector3(0, 0.62, 0), Vector3(PI * 0.5, 0, 0), Vector3(1, 1, 1.4))
	return n

## Alles, was Rocko signiert hat. Die Nummern gehören zu Haarspray.AUTOGRAMME.
func _autogramme() -> Node3D:
	var n := Node3D.new()
	for k in Haarspray.AUTOGRAMME.size():
		var f := Node3D.new()
		f.name = "Autogramm_%d" % k
		n.add_child(f)
		match k:
			6: # leere Dose
				teil(f, rolle(0.26, 0.26, 0.9, 30), "KapselRosa")
				teil(f, rolle(0.20, 0.12, 0.16, 24), "Stahl", Vector3(0, 0.52, 0))
			7: # Sonnenbrille
				for s: float in [-0.3, 0.3]:
					teil(f, rolle(0.24, 0.24, 0.05, 28), "Gummi", Vector3(s, 0, 0), Vector3(PI * 0.5, 0, 0))
				teil(f, kasten(0.2, 0.05, 0.05), "Gold")
			8: # Schallplatte
				teil(f, rolle(0.56, 0.56, 0.04, 48), "Gold", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
				teil(f, rolle(0.18, 0.18, 0.06, 30), "Koralle", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
			10: # Hotelschlüssel
				teil(f, kasten(0.34, 0.7, 0.07), "Holz", Vector3(0, -0.2, 0))
				teil(f, reif(0.14, 0.025), "Messing", Vector3(0, 0.3, 0), Vector3(PI * 0.5, 0, 0))
				teil(f, kasten(0.06, 0.4, 0.04), "Messing", Vector3(0.2, 0.42, 0), Vector3(0, 0, 0.5))
			_: # alles aus Papier
				var g: Vector2 = {2: Vector2(0.9, 0.7), 3: Vector2(0.8, 1.1), 4: Vector2(1.0, 0.46), 9: Vector2(0.6, 1.0), 11: Vector2(1.05, 0.7)}.get(k, Vector2(0.8, 0.8))
				teil(f, kasten(g.x, g.y, 0.03), "Papier")
				teil(f, kasten(g.x * 0.86, g.y * 0.3, 0.034), ["Koralle", "Petrol", "Gelb"][k % 3], Vector3(0, g.y * 0.24, 0))
		var name := Label3D.new()
		name.text = "Rocko"
		name.font = Stil.anzeige()
		name.font_size = 64
		name.pixel_size = 0.005
		name.modulate = Color("1a1030")
		name.outline_size = 0
		name.rotation.z = 0.25
		name.position = Vector3(0, -0.08, 0.10 if k in [7, 8, 10] else 0.03 if k != 6 else 0.27)
		f.add_child(name)
	return n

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
