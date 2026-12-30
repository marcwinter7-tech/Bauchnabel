class_name SternPlatzhalter
extends WolkenPlatzhalter
## Netze und Stoffe des Sternstaubs (Schicht 20). Liegt eine Datei aus ALLE_20 in assets/modelle, nimmt das Spiel von selbst sie.

const ALLE_20 := ["haargummi_lasso", "ereignishorizont", "hustensaftrakete", "sonnenofen", "sternschnuppennetz", "mondfahne", "riesenbrief", "funde_20", "startrampe", "mobile", "himmelsschlitz"]

## Je Planetensorte: welches Bild, welche Farben und was ihn besonders macht. Die Bilder sind die Böden der alten Schichten.
const HAEUTE := {
	"haar": {"bild": "fussel", "ton": "#8a5a3c", "ton2": "#4d2c1c", "kachel": 0.30, "beule": 0.10, "flaum": 0.8, "tiefe": 1.5, "riss": "#ffc27a"},
	"keks": {"bild": "keks", "ton": "#ffd9a0", "ton2": "#d9985a", "kachel": 0.26, "beule": 0.15, "berge": 1.0, "tiefe": 1.6, "riss": "#ffb454"},
	"schlamm": {"bild": "schlamm", "ton": "#e0a878", "ton2": "#a8764e", "kachel": 0.24, "beule": 0.13, "teich": 1.0, "rauh": 0.55, "glanz": 0.4, "riss": "#ff9d5c"},
	"kaugummi": {"bild": "kaugummi", "ton": "#ff9cc0", "ton2": "#e56a9a", "kachel": 0.20, "beule": 0.12, "rauh": 0.30, "glanz": 0.55, "riss": "#ffd0e6"},
	"muenzen": {"bild": "fundgrube", "ton": "#ffe0a0", "ton2": "#d09a4a", "kachel": 0.34, "beule": 0.07, "rauh": 0.34, "metall": 0.55, "glanz": 0.6, "tiefe": 1.8, "riss": "#fff0b0", "ring": "#e8b84a"},
	"laternen": {"bild": "schlot", "ton": "#c89a86", "ton2": "#8a6a70", "kachel": 0.24, "beule": 0.09, "fenster": 1.0, "riss": "#ffcf7a"},
	"kohle": {"bild": "schlot", "ton": "#8c8088", "ton2": "#3c343a", "kachel": 0.26, "beule": 0.16, "facette": 0.4, "glutriss": 1.0, "riss": "#ff6a24"},
	"salz": {"bild": "schlot", "ton": "#f4e8f0", "ton2": "#d8b8c8", "farbig": 0.0, "hell": 3.0, "kachel": 0.16, "beule": 0.24, "facette": 1.0, "rauh": 0.22, "glanz": 0.7, "riss": "#bfe6ff"},
	"watte": {"bild": "fussel", "ton": "#ffc0d4", "ton2": "#f08cb0", "kachel": 0.22, "beule": 0.16, "flaum": 0.6, "tiefe": 1.2, "riss": "#ffe6f0"},
	"haarspray": {"bild": "kaugummi", "ton": "#c4ecff", "ton2": "#7cbce0", "farbig": 0.0, "hell": 1.25, "kachel": 0.18, "beule": 0.13, "facette": 0.6, "rauh": 0.10, "glanz": 0.8, "riss": "#e6fbff"},
	"glitzer": {"bild": "fundgrube", "ton": "#c09cff", "ton2": "#6a48b8", "farbig": 0.1, "hell": 1.2, "kachel": 0.30, "beule": 0.08, "rauh": 0.35, "metall": 0.35, "glanz": 0.6, "glitzer": 1.0, "riss": "#f0c8ff", "ring": "#b48cff"},
	"tapete": {"bild": "fussel", "ton": "#f0e2c0", "ton2": "#dcc8a0", "kachel": 0.22, "beule": 0.03, "muster": 1.0, "tiefe": 0.6, "riss": "#fff0c4"},
	"kern": {"bild": "schlot", "ton": "#ffd890", "ton2": "#ff8c40", "farbig": 0.0, "hell": 2.2, "kachel": 0.4, "beule": 0.10, "glutriss": 0.8, "riss": "#ffdf9a"},
	"bruno": {"bild": "fussel", "ton": "#7a4a2c", "ton2": "#4a2a18", "kachel": 0.26, "beule": 0.08, "flaum": 0.9, "tiefe": 1.7, "riss": "#ffd090"},
}
## Damit beginnt der Kern zu glühen: immer eine andere Farbe als die Schale
const KERNFARBEN := ["#7fe0ff", "#ff7ab8", "#ffd45a", "#8cffb0", "#ff8a4a", "#b99cff"]
const T := "res://assets/texturen/"

static func anmelden() -> void:
	WolkenPlatzhalter.anmelden()
	staubstoff("sternstaub")
	staubstoff("mondstein")
	rasenstoff("rasenstueck")

static func staubstoff(name: String) -> ShaderMaterial:
	if not Look._mat.has(name):
		var m := _neu("sternstaub", {"rausch": load(T + "rausch3d.res"), "bild": load(T + "boden_schlot_farbe.png"), "leuchtet": 1.0 if name == "sternstaub" else 0.0})
		Look._mat[name] = m
	return Look._mat[name]

static func _neu(shader: String, werte: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/welt/%s.gdshader" % shader)
	for q: String in werte:
		m.set_shader_parameter(q, werte[q])
	return m

## rasenstueck = Oberseite, rasenklumpen = Erde darunter, rasenhalm = einzelne Büschel
static func rasenstoff(name: String) -> ShaderMaterial:
	if not Look._mat.has(name):
		Look._mat[name] = _neu("rasenstueck", {"rausch": load(T + "rausch3d.res"), "faser": load(T + "faser_hoehe.png"), "erde": load(T + "boden_schlamm_farbe.png"), "rund": name == "rasenklumpen", "halm": name == "rasenhalm"})
	return Look._mat[name]

static func hautstoff(sorte: String) -> ShaderMaterial:
	var k := "planet_" + sorte
	if not Look._mat.has(k):
		var h: Dictionary = HAEUTE[sorte]
		var hell := float(h.get("hell", 1.0))
		var m := _neu("planetenhaut", {"rausch": load(T + "rausch3d.res"), "bild": load(T + "boden_%s_farbe.png" % h["bild"]), "relief": load(T + "boden_%s_relief.png" % h["bild"]), "rissfarbe": Color(str(h["riss"]))})
		m.set_shader_parameter("ton", _heller(str(h["ton"]), hell))
		m.set_shader_parameter("ton2", _heller(str(h["ton2"]), hell))
		for q: String in ["farbig", "kachel", "beule", "rauh", "glanz", "metall", "tiefe", "flaum", "teich", "fenster", "glutriss", "facette", "glitzer", "muster", "berge"]:
			if h.has(q):
				m.set_shader_parameter(q, h[q])
		Look._mat[k] = m
	return Look._mat[k]

static func _heller(farbe: String, mal: float) -> Color:
	var c := Color(farbe).srgb_to_linear() * mal
	c.a = 1.0
	return c.linear_to_srgb()

static func himmelsstoff() -> ShaderMaterial:
	if not _stoffe.has("sternhimmel"):
		_stoffe["sternhimmel"] = _neu("sternhimmel", {"rausch": load(T + "rausch3d.res"), "mitte": Gelaende.ALL_MITTE})
	return _stoffe["sternhimmel"]

static func sternenstoff() -> ShaderMaterial:
	if not _stoffe.has("sterne"):
		_stoffe["sterne"] = _neu("sterne", {})
	return _stoffe["sterne"]

static func seilstoff(farbe := Color(0.62, 0.13, 0.16)) -> ShaderMaterial:
	return _neu("seil", {"faser": load(T + "faser_hoehe.png"), "farbe": farbe})

## Leuchtet von selbst: Ringe, Schienen, Funken
static func leuchtstoff(farbe: Color, kraft := 1.0, durchsichtig := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(farbe.r * kraft, farbe.g * kraft, farbe.b * kraft, farbe.a)
	if durchsichtig:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

# ---------- Netze ----------

## "Staub0Nah" bis "Staub2Fern" und "Mond0Nah" bis "Mond1Fern", ungefähr 1 m groß
static func netz(name: String) -> ArrayMesh:
	var k := "stern_" + name
	if _netze.has(k):
		return _netze[k]
	var nr := int(name.substr(4 if name.begins_with("Mond") else 5, 1))
	var fein := 2 if name.ends_with("Nah") else 1 if name.ends_with("Mittel") else 0
	var z := RandomNumberGenerator.new()
	z.seed = 2000 + nr * 7 + int(name.begins_with("Mond")) * 100
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	if name.begins_with("Staub"):
		_ikosaeder(fein if nr == 0 else mini(fein, 1), v, ix)
		var spitz := []
		for q in [5, 7, 4][nr]:
			spitz.append(Vector3(z.randfn(), z.randfn(), z.randfn()).normalized())
		for i in v.size():
			var r := 0.26 + 0.05 * sin(v[i].x * 9.0 + nr) * cos(v[i].z * 8.0)
			for s: Vector3 in spitz: # kleine stumpfe Zacken: ein Korn, das ein Stern werden wollte
				r += [0.20, 0.13, 0.26][nr] * pow(maxf(0.0, v[i].dot(s)), 9.0)
			v[i] *= r
	else:
		_ikosaeder(1 + fein, v, ix)
		var krater := []
		for q in 7:
			krater.append([Vector3(z.randfn(), z.randfn(), z.randfn()).normalized(), z.randf_range(0.22, 0.52)])
		for i in v.size():
			var d := v[i]
			var r := 0.46 + 0.05 * sin(d.x * 3.1 + nr * 2.0) * cos(d.y * 2.7) + 0.04 * sin(d.z * 4.0 + nr)
			for q: Array in krater:
				var w: float = d.angle_to(q[0]) / q[1]
				if w < 1.3:
					r += -0.055 * (1.0 - w * w) if w < 1.0 else 0.0
					r += 0.022 * exp(-pow((w - 1.0) * 6.0, 2.0))
			v[i] = d * r * Vector3(1, 0.9, 1.05)
	_netze[k] = _glatt(v, ix)
	return _netze[k]

static func _glatt(v: PackedVector3Array, ix: PackedInt32Array) -> ArrayMesh:
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in range(0, ix.size(), 3):
		var fl := (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]])
		for e in 3:
			n[ix[t + e]] += fl
	for i in n.size():
		n[i] = n[i].normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Glatte Kugel mit Radius 1, die der Shader verbeult. stufe 5 = 20.000 Dreiecke, 3 = 1.300
static func kugelnetz(stufe: int) -> ArrayMesh:
	var k := "kugelnetz%d" % stufe
	if not _netze.has(k):
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		_ikosaeder(stufe, v, ix)
		_netze[k] = _glatt(v, ix)
	return _netze[k]

## Rohr entlang Z von 0 bis 1 für seil.gdshader
static func seilnetz() -> ArrayMesh:
	if not _netze.has("seilnetz"):
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		const RUND := 8
		const LANG := 72
		for i in LANG + 1:
			for q in RUND + 1:
				var a := TAU * q / RUND
				v.append(Vector3(sin(a), cos(a), float(i) / LANG))
		for i in LANG:
			for q in RUND:
				var a := i * (RUND + 1) + q
				ix.append_array([a, a + 1, a + RUND + 1, a + 1, a + RUND + 2, a + RUND + 1])
		_netze["seilnetz"] = _glatt(v, ix)
	return _netze["seilnetz"]

static func seil(farbe := Color(0.62, 0.13, 0.16)) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = seilnetz()
	m.material_override = seilstoff(farbe)
	m.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	return m

## Die 300 Sterne mit ihren Fäden, siehe sterne.gdshader
static func sternennetz(anzahl: int) -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = 300
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var u2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in anzahl:
		var d := Vector3(z.randfn(), z.randfn(), z.randfn()).normalized()
		var f: Color = (Thema.STERNFARBEN[z.randi() % 6] as Color).lerp(Color.WHITE, 0.4)
		f.a = (k + 0.5) / anzahl
		var a := v.size()
		for e in 4:
			v.append(d * 76.0)
			n.append(d)
			c.append(f)
			u.append(Vector2(e % 2 * 2 - 1, e / 2 * 2 - 1))
			u2.append(Vector2.ZERO)
		ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
		a = v.size()
		for q in 13:
			for s in 2:
				v.append(d * 76.0)
				n.append(d)
				c.append(f)
				u.append(Vector2(s * 2 - 1, q / 12.0))
				u2.append(Vector2(q / 12.0, 1.0))
		for q in 12:
			var b := a + q * 2
			ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_NORMAL] = n
	l[Mesh.ARRAY_COLOR] = c
	l[Mesh.ARRAY_TEX_UV] = u
	l[Mesh.ARRAY_TEX_UV2] = u2
	l[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	return m

## Flacher Ring um einen Planeten aus vielen kleinen Stücken: [innen, außen] in Planetenradien
static func ringfeld(farbe: Color, saat: int) -> MultiMeshInstance3D:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = netz("Staub1Fern")
	mm.instance_count = 420
	for i in mm.instance_count:
		var a := z.randf() * TAU
		var r := lerpf(1.45, 2.15, z.randf())
		if absf(r - 1.78) < 0.05: # die Lücke, wie beim echten
			r += 0.1
		var g := z.randf_range(0.05, 0.12)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU).scaled(Vector3(g, g, g)), Vector3(sin(a) * r, z.randf_range(-0.02, 0.02), cos(a) * r)))
		mm.set_instance_color(i, farbe * z.randf_range(0.6, 1.2))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = staubstoff("sternstaub")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

# ---------- Werkzeuge ----------

## Der Griff aus der Lasche einer alten Hose, daran ein aufgerolltes Haargummi mit Metallverschluss.
static func lasso_in_haenden(urknall := false) -> Node3D:
	if gibt_es("urknall" if urknall else "haargummi_lasso"):
		return Look.werkzeug_laden("urknall" if urknall else "haargummi_lasso")
	var w := Look.werkzeug_laden("wirbelglas")
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	var g := w.find_child("Glas", true, false) as Node3D
	for n: Node3D in g.get_children():
		n.visible = false
	(g as MeshInstance3D).mesh = null
	_hand(g, rolle(0.030, 0.034, 0.23, 18), "HolzHell", Vector3(0, -0.02, 0))
	for k in 4:
		_hand(g, reif(0.034, 0.006), "LederDunkel", Vector3(0, -0.09 + 0.028 * k, 0))
	for k in 5: # aufgerollt, jede Lage ein wenig anders
		_hand(g, reif(0.082 + 0.004 * (k % 3), 0.0095), "Koralle" if k != 2 else "Weinrot", Vector3(0.004 * sin(k * 2.0), 0.075 + 0.017 * k, 0.004 * cos(k * 3.0)), Vector3(0.07 * sin(k * 1.7), 0, 0.07 * cos(k * 2.3)))
	_hand(g, rolle(0.0135, 0.0135, 0.034, 14), "Stahl", Vector3(0.086, 0.110, 0), Vector3(PI * 0.5, 0, 0))
	for s: float in [-0.013, 0.013]:
		_hand(g, reif(0.0125, 0.0025), "Messing", Vector3(0.086, 0.110, s), Vector3(PI * 0.5, 0, 0))
	var bahn := Node3D.new()
	bahn.name = "kauf_bahn"
	g.add_child(bahn)
	for k in 3:
		var a := TAU * k / 3.0
		_hand(bahn, reif(0.017, 0.0035), ["Messing", "Kupfer", "Stahl"][k], Vector3(sin(a) * 0.05, -0.125, cos(a) * 0.05), Vector3(0.5, a, 0.3))
		_hand(bahn, kugel(0.0085), ["Petrol", "Senf", "Koralle"][k], Vector3(sin(a) * 0.05, -0.125, cos(a) * 0.05))
	var wurf := Node3D.new()
	wurf.name = "kauf_schleuder"
	g.add_child(wurf)
	_hand(wurf, kasten(0.066, 0.008, 0.040), "Leder", Vector3(0, 0.185, 0), Vector3(0, 0, 0))
	for s: float in [-1.0, 1.0]:
		_hand(wurf, kasten(0.034, 0.007, 0.034), "Leder", Vector3(0.045 * s, 0.193, 0), Vector3(0, 0, 0.55 * s))
		_hand(wurf, rolle(0.003, 0.003, 0.09, 6), "Seil", Vector3(0.066 * s, 0.155, 0), Vector3(0, 0, 0.25 * s))
	if urknall:
		_hand(g, kasten(0.052, 0.036, 0.040), "Kupfer", Vector3(0, 0.030, -0.040))
		_hand(g, rolle(0.0095, 0.0095, 0.030, 12), "Rot" if Look.STOFFE.has("Rot") else "Koralle", Vector3(0, 0.060, -0.040))
		_hand(g, rolle(0.0025, 0.0025, 0.075, 6), "Seil", Vector3(0.024, 0.070, -0.030), Vector3(0.3, 0, -0.45))
	var sp := Node3D.new()
	sp.name = "Muendung_lasso"
	sp.position = Vector3(0, 0.12, -0.10)
	g.add_child(sp)
	return w

# ---------- Leute und Sachen ----------

## Hustensaftrakete, 3 m, steht auf y = 0. Die Kappe ist die Spitze, unten sitzt der Marker Flamme.
static func rakete() -> Node3D:
	if gibt_es("hustensaftrakete"):
		return Modelle.laden("hustensaftrakete")
	var n := Node3D.new()
	teil(n, rolle(0.46, 0.50, 1.65, 28), "Visier", Vector3(0, 1.15, 0))
	teil(n, rolle(0.40, 0.44, 1.50, 24), "Weinrot", Vector3(0, 1.10, 0))
	teil(n, rolle(0.50, 0.40, 0.18, 28), "Creme", Vector3(0, 2.05, 0))
	teil(n, rolle(0.42, 0.33, 0.58, 28), "Weiss", Vector3(0, 2.40, 0))
	for k in 12:
		teil(n, kasten(0.05, 0.5, 0.05), "Weiss", Vector3(sin(TAU * k / 12) * 0.385, 2.40, cos(TAU * k / 12) * 0.385), Vector3(0, TAU * k / 12, 0))
	teil(n, kugel(0.33), "Weiss", Vector3(0, 2.68, 0), Vector3.ZERO, Vector3(1, 0.45, 1))
	teil(n, rolle(0.505, 0.525, 0.72, 28), "Creme", Vector3(0, 1.02, 0)) # Etikett
	teil(n, reif(0.52, 0.02), "Petrol", Vector3(0, 1.36, 0))
	teil(n, reif(0.51, 0.02), "Petrol", Vector3(0, 0.68, 0))
	teil(n, reif(0.19, 0.045), "Messing", Vector3(0, 1.68, 0.47), Vector3(PI * 0.5, 0, 0))
	teil(n, rolle(0.17, 0.17, 0.04, 24), "Visier", Vector3(0, 1.68, 0.48), Vector3(PI * 0.5, 0, 0))
	for k in 3:
		var a := TAU * k / 3.0 + PI
		teil(n, kasten(0.06, 0.85, 0.52), "Koralle", Vector3(sin(a) * 0.62, 0.42, cos(a) * 0.62), Vector3(0.38, a, 0))
	teil(n, rolle(0.30, 0.20, 0.24, 20), "Kupfer", Vector3(0, 0.22, 0))
	var f := MeshInstance3D.new()
	f.name = "Flamme"
	f.mesh = rolle(0.03, 0.22, 1.2, 14)
	f.material_override = leuchtstoff(Color(1.0, 0.72, 0.35, 0.8), 1.3, true)
	f.position = Vector3(0, -0.45, 0)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)
	return n

## Milbe mit Glaskugel auf dem Kopf und Rucksack
static func raumfahrerin() -> Node3D:
	var m := Moorereignisse.tanzmilbe(false)
	if gibt_es("raumhelm_milbe"):
		m.add_child(Modelle.laden("raumhelm_milbe"))
	else:
		teil(m, kugel(0.52), "Visier", Vector3(0, 0.80, 0.08))
		teil(m, reif(0.36, 0.05), "Creme", Vector3(0, 0.44, 0.04))
		teil(m, kasten(0.42, 0.42, 0.22), "Creme", Vector3(0, 0.45, -0.42))
		for s: float in [-0.11, 0.11]:
			teil(m, rolle(0.08, 0.08, 0.40, 14), "Koralle", Vector3(s, 0.47, -0.56))
	return m

static func klappstuhl() -> Node3D:
	var n := Node3D.new()
	for s: float in [-0.45, 0.45]:
		teil(n, kasten(0.05, 1.05, 0.06), "Holz", Vector3(s, 0.45, 0), Vector3(0.62, 0, 0))
		teil(n, kasten(0.05, 1.45, 0.06), "Holz", Vector3(s * 0.88, 0.62, -0.06), Vector3(-0.50, 0, 0))
	teil(n, rolle(0.03, 0.03, 0.95, 10), "Holz", Vector3(0, 0.80, 0.32), Vector3(0, 0, PI * 0.5))
	for k in 5: # Stoff mit Streifen, hängt durch
		var x := -0.32 + 0.16 * k
		var ton: String = "Koralle" if k % 2 else "Creme"
		teil(n, kasten(0.155, 0.02, 0.36), ton, Vector3(x, 0.62, 0.17), Vector3(-0.42, 0, 0))
		teil(n, kasten(0.155, 0.02, 0.36), ton, Vector3(x, 0.62, -0.17), Vector3(0.40, 0, 0))
		teil(n, kasten(0.155, 0.02, 0.62), ton, Vector3(x, 0.98, -0.42), Vector3(1.18, 0, 0))
	return n

static func schrift(eltern: Node3D, text: String, ort: Vector3, gross: float, farbe: Color, dreh := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/schriften/DynaPuff.ttf")
	l.font_size = 96
	l.pixel_size = gross / 96.0
	l.outline_size = 0
	l.modulate = farbe
	l.position = ort
	l.rotation = dreh
	l.double_sided = false
	l.shaded = false
	eltern.add_child(l)
	return l

## Winziger Mond mit Fahne, Fußabdruck, Klappstuhl und Schild. Der Boden der Sachen liegt bei y = 2
static func mondfahne() -> Node3D:
	if gibt_es("mondfahne"):
		return Modelle.laden("mondfahne")
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = netz("Mond0Nah")
	m.material_override = hautstoff("tapete")
	m.set_instance_shader_parameter("zufall", 0.4)
	m.set_instance_shader_parameter("gross", 2.0)
	m.scale = Vector3.ONE * 4.1
	n.add_child(m)
	teil(n, rolle(0.03, 0.03, 1.9, 10), "Stahl", Vector3(-0.5, 2.75, -0.3), Vector3(0, 0, 0.06))
	for k in 4: # sie steht steif im Nichts, mit einer Falte vom Auspacken
		teil(n, kasten(0.24, 0.56, 0.015), "Koralle" if k % 2 else "Creme", Vector3(-0.42 + 0.23 * k, 3.38 - 0.012 * k, -0.3 + 0.025 * sin(k * 2.0)), Vector3(0, 0.12 * cos(k * 2.0), 0.03))
	var stuhl := klappstuhl()
	stuhl.name = "Klappstuhl"
	stuhl.position = Vector3(0.75, 1.78, 0.1)
	stuhl.rotation = Vector3(0, -0.5, -0.22)
	stuhl.scale = Vector3.ONE * 0.8
	n.add_child(stuhl)
	for z: float in [0.0, 0.17]: # ein Fuß mit vielen Zehen
		teil(n, kugel(0.09), "Kohle", Vector3(0.0, 1.985, 0.55 + z), Vector3(0.28, 0, 0), Vector3(1.0, 0.10, 1.2))
	for k in 4:
		teil(n, kugel(0.035), "Kohle", Vector3(-0.09 + 0.06 * k, 1.93, 0.86), Vector3.ZERO, Vector3(1, 0.2, 1))
	var schild := Node3D.new()
	schild.position = Vector3(-0.95, 1.72, 0.55)
	schild.rotation = Vector3(0.1, 0.3, 0.32)
	n.add_child(schild)
	teil(schild, rolle(0.03, 0.03, 0.9, 8), "Holz", Vector3(0, 0.35, 0))
	teil(schild, kasten(1.15, 0.62, 0.05), "HolzHell", Vector3(0, 0.95, 0.03))
	schrift(schild, "Ich war hier.\nWar schön.\nHab die Aussicht\nmitgenommen.", Vector3(0, 0.95, 0.062), 0.115, Color("3a2416"))
	return n

## Umschlag, 6 m breit. Vorn (+Z) die Anschrift, hinten schimmern gegen das Licht drei Wörter durch (Knoten "Durch").
static func riesenbrief() -> Node3D:
	if gibt_es("riesenbrief"):
		return Modelle.laden("riesenbrief")
	var n := Node3D.new()
	var papier := StandardMaterial3D.new()
	papier.albedo_color = Color("f3e6cb")
	papier.roughness = 0.95
	papier.backlight_enabled = true
	papier.backlight = Color(0.75, 0.62, 0.42)
	papier.emission_enabled = true
	papier.emission = Color(0.16, 0.14, 0.11)
	eigen(n, kasten(6.0, 3.9, 0.10), papier)
	for s: float in [-1.0, 1.0]: # Klappe hinten
		eigen(n, kasten(3.55, 0.035, 0.03), Look.stoff("HolzHell"), Vector3(1.48 * s, 0.98, -0.06), Vector3(0, 0, -0.56 * s))
		eigen(n, kasten(3.55, 0.025, 0.03), Look.stoff("HolzHell"), Vector3(1.48 * s, -1.0, -0.06), Vector3(0, 0, 0.56 * s))
	teil(n, rolle(0.30, 0.34, 0.09, 22), "Weinrot", Vector3(0, 0.12, -0.09), Vector3(PI * 0.5, 0, 0))
	teil(n, kasten(0.80, 0.95, 0.02), "Senf", Vector3(2.35, 1.25, 0.06), Vector3(0, 0, -0.05))
	teil(n, kugel(0.26), "Koralle", Vector3(2.35, 1.25, 0.065), Vector3.ZERO, Vector3(1, 1.1, 0.05))
	schrift(n, "An den,\nder mich trägt", Vector3(-0.35, -0.25, 0.056), 1.0, Color("2b2a4a"), Vector3(0, 0, 0.05))
	var durch := schrift(n, "… kitzelt manchmal. Danke.", Vector3(0, 0.15, 0.062), 0.62, Color(0.36, 0.16, 0.06, 0.0), Vector3(0, 0, -0.04))
	durch.name = "Durch"
	return n

## Kleine Sonne in einem Ofen aus Knöpfen. Knoten Glut, zwei Milben schaufeln.
static func sonnenofen() -> Node3D:
	if gibt_es("sonnenofen"):
		return Modelle.laden("sonnenofen")
	var n := Node3D.new()
	for k in 11:
		var a := TAU * k / 11.0
		for h in 2:
			teil(n, kasten(0.36, 0.26, 0.20), ["Kupfer", "Messing", "Ziegel" if Look.STOFFE.has("Ziegel") else "Weinrot"][(k + h) % 3], Vector3(sin(a + 0.28 * h) * 0.68, 0.14 + 0.27 * h, cos(a + 0.28 * h) * 0.68), Vector3(0, a + 0.28 * h, 0))
	teil(n, reif(0.70, 0.05), "Messing", Vector3(0, 0.56, 0))
	var g := MeshInstance3D.new()
	g.name = "Glut"
	g.mesh = kugelnetz(3)
	g.material_override = hautstoff("kern")
	g.set_instance_shader_parameter("riss", 0.8)
	g.set_instance_shader_parameter("gluht", 1.0)
	g.scale = Vector3.ONE * 0.52
	g.position.y = 0.72
	n.add_child(g)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb35c")
	l.light_energy = 1.3
	l.omni_range = 6.0
	l.position.y = 1.0
	n.add_child(l)
	return n

## Netz über der Mühle, 4 m, mit Rahmen aus einem Schlüsselring
static func schnuppennetz() -> Node3D:
	if gibt_es("sternschnuppennetz"):
		return Modelle.laden("sternschnuppennetz")
	var n := Node3D.new()
	teil(n, reif(2.0, 0.05), "Messing")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in range(1, 5):
		var r := 0.48 * ring
		var p := PackedVector3Array()
		for k in 25:
			p.append(Vector3(sin(TAU * k / 24.0) * r, _sack(r) - 0.05 * absf(sin(PI * k / 2.0)), cos(TAU * k / 24.0) * r))
		_band_dazu(st, p, 0.022, 0.0, 1.0, false)
	for k in 12:
		var p := PackedVector3Array()
		for q in 9:
			var r := 2.0 * q / 8.0
			p.append(Vector3(sin(TAU * k / 12.0) * r, _sack(r), cos(TAU * k / 12.0) * r))
		_band_dazu(st, p, 0.022, 0.0, 1.0, false)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = leuchtstoff(Color(0.80, 0.88, 1.0, 0.55), 1.0, true)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	for k in 3:
		var a := TAU * k / 3.0
		teil(n, rolle(0.04, 0.04, 3.0, 8), "Stahl", Vector3(sin(a) * 2.0, -1.5, cos(a) * 2.0))
	return n

static func _sack(r: float) -> float:
	return -0.7 * (1.0 - r * r / 4.0)

## Garnrolle als Startplatz, 1,3 m hoch, 2,6 m breit
static func startrampe() -> Node3D:
	if gibt_es("startrampe"):
		return Modelle.laden("startrampe")
	var n := Node3D.new()
	teil(n, rolle(1.30, 1.22, 0.20, 36), "HolzHell", Vector3(0, 0.10, 0))
	teil(n, rolle(0.86, 0.86, 0.76, 32), "Petrol", Vector3(0, 0.56, 0))
	for k in 9: # aufgewickelter Faden
		teil(n, reif(0.88, 0.05), "Petrol", Vector3(0, 0.24 + 0.08 * k, 0), Vector3(0.02 * sin(k * 2.0), 0, 0.02 * cos(k * 3.0)))
	teil(n, rolle(1.22, 1.30, 0.20, 36), "HolzHell", Vector3(0, 1.05, 0))
	teil(n, rolle(0.22, 0.22, 0.03, 18), "Kohle", Vector3(0, 1.16, 0))
	for k in 3: # Stufen aus Streichhölzern
		teil(n, kasten(0.7, 0.08, 0.22), "Holz", Vector3(0, 0.26 + 0.30 * k, 1.62 - 0.17 * k))
	return n

## Mobile: Kreuz aus zwei Essstäbchen, daran zwölf kleine Planeten. Jeder hängt an einem Knoten "P0" bis "P11".
static func mobile() -> Node3D:
	if gibt_es("mobile"):
		return Modelle.laden("mobile")
	var n := Node3D.new()
	for k in 3:
		teil(n, rolle(0.022, 0.030, 3.4, 10), "HolzHell", Vector3(0, 0, 0), Vector3(PI * 0.5, PI * k / 3.0, 0))
	teil(n, reif(1.0, 0.018), "HolzHell")
	teil(n, kugel(0.09), "Koralle")
	for k in 12:
		var p := Node3D.new()
		p.name = "P%d" % k
		var a := TAU * k / 12.0
		var r := 1.0 if k % 2 else 1.62
		p.position = Vector3(sin(a) * r, 0, cos(a) * r)
		n.add_child(p)
		var lang := 0.55 + 0.35 * (k * 5 % 4) / 3.0
		teil(p, rolle(0.007, 0.007, lang, 5), "Seil", Vector3(0, -lang * 0.5, 0))
		var h := Planeten._haut(Sternstaub.SORTEN[k], 3, k * 0.3)
		h.set_instance_shader_parameter("gross", 1.2)
		h.scale = Vector3.ONE * (0.17 + 0.02 * (k % 3))
		h.position.y = -lang - 0.15
		p.add_child(h)
	return n

static func fundstuecke() -> Node3D:
	return Modelle.laden("funde_20") if gibt_es("funde_20") else _funde_20()

static func _funde_20() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("brot") # gefriergetrocknet, in Folie
	teil(f, kasten(0.80, 0.80, 0.26), "Pappe")
	teil(f, kugel(0.41), "Pappe", Vector3(0, 0.40, 0), Vector3.ZERO, Vector3(1.05, 0.5, 0.31))
	teil(f, kasten(0.68, 0.70, 0.28), "Creme", Vector3(0, 0.02, 0))
	for k in 6:
		teil(f, kugel(0.05), "Pappe", Vector3(-0.22 + 0.16 * (k % 3), -0.18 + 0.32 * (k / 3), 0.14), Vector3.ZERO, Vector3(1, 1, 0.3))
	teil(f, kasten(0.95, 0.34, 0.32), "Stahl", Vector3(0, -0.36, 0), Vector3(0, 0, 0.04))
	f = neu.call("spange")
	teil(f, kugel(0.26), "Rosa", Vector3.ZERO, Vector3.ZERO, Vector3(1.2, 0.8, 1))
	teil(f, reif(0.50, 0.03), "Stahl", Vector3.ZERO, Vector3(0.35, 0, 0.25))
	teil(f, reif(0.42, 0.015), "Messing", Vector3.ZERO, Vector3(0.35, 0, 0.25))
	for k in 5:
		teil(f, kasten(0.05, 0.05, 0.03), "Stahl", Vector3(-0.2 + 0.1 * k, 0, 0.25 - 0.035 * absf(k - 2.0)))
	f = neu.call("fernrohr")
	teil(f, rolle(0.20, 0.20, 0.75, 28), "Pappe", Vector3(0, 0, -0.1), Vector3(PI * 0.5, 0, 0))
	teil(f, rolle(0.17, 0.17, 0.55, 28), "PappeBlau", Vector3(0, 0, 0.40), Vector3(PI * 0.5, 0, 0))
	for z: float in [-0.46, 0.25, 0.66]:
		teil(f, reif(0.19, 0.025), "Klebeband", Vector3(0, 0, z), Vector3(PI * 0.5, 0, 0))
	f = neu.call("leuchtstern")
	for k in 5:
		var a := TAU * k / 5.0
		var z := MeshInstance3D.new()
		z.mesh = rolle(0.20, 0.02, 0.46, 4)
		z.material_override = leuchtstoff(Color("b8f5a0"), 0.95)
		z.position = Vector3(sin(a) * 0.30, cos(a) * 0.30, 0)
		z.rotation = Vector3(0, 0, -a)
		z.scale = Vector3(1, 1, 0.35)
		f.add_child(z)
	f = neu.call("klappstuhl")
	var s := klappstuhl()
	s.position.y = -0.5
	s.scale = Vector3.ONE * 0.85
	f.add_child(s)
	f = neu.call("milchzahn")
	teil(f, kugel(0.34), "Zahn", Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(1, 0.85, 0.85))
	for q: float in [-1.0, 1.0]:
		teil(f, kugel(0.15), "Zahn", Vector3(0.15 * q, 0.35, 0), Vector3.ZERO, Vector3(1, 0.8, 1.2))
		teil(f, rolle(0.05, 0.15, 0.42, 16), "Zahn", Vector3(0.16 * q, -0.25, 0), Vector3(0, 0, 0.12 * q))
	return n
