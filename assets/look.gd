class_name Look
# ZENTRALE STELLE FÜR DAS AUSSEHEN: Farben, Licht, Oberflächen. Nur hier ändern.
const SONNE_FARBE := "#ffd49c"
const SONNE_STAERKE := 3.18
const SONNE_RICHTUNG := Vector3(0.74, -0.62, 0.42)
const BELICHTUNG := 1.0
const KONTRAST := 1.25
const UMGEBUNG := 1.0
const LICHT_OBEN := Color(0.74, 0.76, 0.78)
const LICHT_UNTEN := Color(0.52, 0.33, 0.26)
const HAUT := {"dunkel": "#c98563", "mitte": "#dfa17f", "hell": "#eebf9f", "tief": "#8c3c38", "fleck": "#a9552f", "ader": "#a9788c"}
const HAUT_STRUKTUR := 0.75        # wie stark man Hautlinien und Poren sieht
const HAAR := {"wurzel": "#3a140a", "mitte": "#a5441a", "spitze": "#eb9a4c"}
const HAAR_DICHTE := 1.0           # 0..1, dichtes Haar ringsum; kleiner = schneller
const WIND_STAERKE := 0.35
const FUSSEL := [["#2b7fb5", 5.0], ["#4fa3c9", 4.0], ["#2a5a94", 3.0], ["#8fc7cf", 2.4], ["#f0e4cd", 2.0], ["#f0683f", 1.1], ["#f5b93e", 0.8]]
const KEKS := ["#8a4a1e", "#c98a45", "#e2b06c", "#f1d6a0"]
const SCHLAMM := {"hell": "#7a4a22", "dunkel": "#33200f"}
const HONIG := {"farbe": "#f08a12", "leuchten": 0.5}
# Name: [Farbe, Rauheit, Metall, Klarlack, Abriebfarbe, Abriebstärke, Zusatz]
const STOFFE := {
	"Creme": ["#efe3cc", 0.30, 0.0, 0.7, "#8d8378", 0.8, {}], "Petrol": ["#0f5c63", 0.30, 0.0, 0.7, "#c9b48a", 0.8, {}], "Koralle": ["#e2502f", 0.34, 0.0, 0.6, "#f2c9a5", 0.8, {}],
	"Weiss": ["#f4efe6", 0.45, 0.0, 0.2, "#b9ab98", 0.5, {}], "Gelb": ["#f0ab3c", 0.34, 0.0, 0.6, "#fbe3ae", 0.8, {}],
	"Messing": ["#c8913f", 0.26, 1.0, 0.0, "#f3cf86", 0.7, {}], "Stahl": ["#8f979c", 0.30, 1.0, 0.0, "#dfe5e8", 0.7, {}], "Gold": ["#f7b84a", 0.16, 1.0, 0.0, "#ffe3a0", 0.4, {}],
	"Gummi": ["#23262b", 0.62, 0.0, 0.0, "#5a5d62", 0.4, {}], "Leder": ["#a9592a", 0.58, 0.0, 0.0, "#dba067", 0.75, {"narbung": 0.45}], "LederDunkel": ["#5c3420", 0.6, 0.0, 0.0, "#a06a3e", 0.75, {"narbung": 0.45}],
	"Overall": ["#d9502f", 0.86, 0.0, 0.0, "#f08a62", 0.35, {"weben": 1.0}], "OverallPetrol": ["#17616a", 0.86, 0.0, 0.0, "#5aa0a2", 0.35, {"weben": 1.0}],
	"Holz": ["#b9804a", 0.62, 0.0, 0.0, "#e2bb84", 0.6, {"maser": 1.0}], "HolzHell": ["#dcbd8a", 0.66, 0.0, 0.0, "#f6e3bd", 0.5, {"maser": 0.55}], "HolzDunkel": ["#6d4226", 0.6, 0.0, 0.0, "#a87647", 0.6, {"maser": 1.0}], "Papier": ["#efe6d2", 0.9, 0.0, 0.0, "#fffaf0", 0.4, {"durchschein": 0.3}],
	"Kork": ["#b98a58", 0.95, 0.0, 0.0, "#d9b285", 0.5, {"poren": 1.0}], "Pappe": ["#c9a273", 0.92, 0.0, 0.0, "#ead1ac", 0.6, {"weben": 0.3}], "Kohle": ["#2a2220", 0.95, 0.0, 0.0, "#5b4a42", 0.4, {"poren": 0.6}], "Kupfer": ["#b8633a", 0.26, 1.0, 0.0, "#f0ab80", 0.7, {}],
	"Visier": ["#0b1c26", 0.08, 0.0, 1.0, "#26414d", 0.2, {}], "Seil": ["#e9d3a2", 0.8, 0.0, 0.0, "#fff0cc", 0.4, {"weben": 1.0}], "Diamant": ["#f4fbff", 0.02, 0.6, 1.0, "#ffffff", 0.0, {}],
}
const WERKZEUG_SICHTFELD := 55.0
const SCHLEIFEN := ["ruhe", "benutzen", "halten", "laufen", "drehen", "winken", "haengen"]
const M := "res://assets/modelle/"
const T := "res://assets/texturen/"
const S := "res://assets/shader/"
static var _mat := {}

static func shader_material(name: String, werte := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load(S + name + ".gdshader")
	for k in werte: m.set_shader_parameter(k, werte[k])
	return m

static func _licht_werte() -> Dictionary: return {"licht_oben": Vector3(LICHT_OBEN.r, LICHT_OBEN.g, LICHT_OBEN.b), "licht_unten": Vector3(LICHT_UNTEN.r, LICHT_UNTEN.g, LICHT_UNTEN.b)}

# Fertige Materialien: haut, tal, fussel, nest, haar, haar_dick, flaum
static func material(name: String) -> Material:
	if _mat.has(name): return _mat[name]
	var m: Material
	var faser := {"fnormal": load(T + "faser_normal.png"), "fhoehe": load(T + "faser_hoehe.png")}
	match name:
		"haut":
			m = shader_material("haut", {"fein": load(T + "haut_normal.png"), "daten": load(T + "haut_hfr.png"), "rausch": load(T + "rausch3d.res"), "struktur": HAUT_STRUKTUR})
			for k in HAUT: m.set_shader_parameter(k, Color(HAUT[k]))
		"fussel": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"boden_folgen": true}))
		"nest": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"boden_folgen": true, "kachel": 1.0}))
		"tal": m = shader_material("fussel", faser.merged(_licht_werte()).merged({"tal": true, "kachel": 0.5, "dicke": 0.2}))
		"schlamm": m = shader_material("schlamm", {"rausch": load(T + "rausch3d.res"), "hell": Color(SCHLAMM.hell), "dunkel": Color(SCHLAMM.dunkel)})
		"honig": m = shader_material("honig", {"rausch": load(T + "rausch3d.res"), "farbe": Color(HONIG.farbe), "leuchten": HONIG.leuchten})
		"kruemel": m = shader_material("kruemel", _licht_werte().merged({"rausch": load(T + "rausch3d.res")}))
		"haar": m = shader_material("haar", _licht_werte())
		"haar_dick": m = shader_material("haar", _licht_werte().merged({"steif": 0.45}))
		"flaum": m = shader_material("flaum", _licht_werte())
	_mat[name] = m; return m

static func netze(n: Node, erg: Array = []) -> Array:
	if n is MeshInstance3D: erg.append(n)
	for c in n.get_children(): netze(c, erg)
	return erg

# Ein Netz aus einer GLB nach Namen, z. B. Look.netz("fussel", "FusselNah0")
static func netz(datei: String, name: String) -> Mesh:
	var s: Node = load(M + datei + ".glb").instantiate(); var erg: Mesh = null
	for n in netze(s): if String(n.name) == name: erg = n.mesh
	s.free(); return erg

static func fussel_farbe(z: RandomNumberGenerator) -> Color:
	var g := 0.0
	for f in FUSSEL: g += f[1]
	var w := z.randf() * g; var c := Color.WHITE
	for f in FUSSEL:
		w -= f[1]
		if w <= 0.0: c = Color(f[0]); break
	c = c.srgb_to_linear() * z.randf_range(0.85, 1.15); c.a = 1.0; return c

# Bauch, Nabel und dichtes Haar ringsum. tal = Blick ins Fusseltal zeigen
static func landschaft_bauen(eltern: Node, tal := true) -> Node3D:
	var w := Node3D.new(); w.name = "Landschaft"; eltern.add_child(w)
	for d in (["bauch", "tal"] if tal else ["bauch"]):
		var t: Node = load(M + d + ".glb").instantiate(); w.add_child(t)
		for n in netze(t):
			if d == "bauch": n.material_override = material("haut")
			else: _schalen(n)
	if tal: _schlamm_bauen(w)
	haarwald_bauen(w); return w

static func keks_farbe(x: float) -> Color:
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0]); g.colors = PackedColorArray(KEKS.map(func(c): return Color(c).srgb_to_linear())); return g.sample(x)

# Der Fusselberg im Nabel: echte Fussel in vielen Größen auf dunklem Grund
static func _berg_bauen(w: Node3D) -> void:
	var d := FileAccess.get_file_as_bytes(M + "berg.bin").to_float32_array(); var l := [[], [], [], [], []]
	for i in range(0, d.size(), 11): l[int(d[i + 10] * 4.99)].append(i)
	for s in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("fussel", "FusselMittel%d" % s); mm.instance_count = l[s].size()
		for k in l[s].size(): var i: int = l[s][k]; mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(d[i + 7], d[i + 8], d[i + 9]) * TAU).scaled(Vector3.ONE * d[i + 3]), Vector3(d[i], d[i + 1], d[i + 2]))); mm.set_instance_color(k, Color(d[i + 4], d[i + 5], d[i + 6])); mm.set_instance_custom_data(k, Color(1, 1, 1, 1))
		var x := MultiMeshInstance3D.new(); x.name = "Berg%d" % s; x.multimesh = mm; x.material_override = material("fussel"); w.add_child(x)

static func _schlamm_bauen(w: Node3D) -> void:
	_berg_bauen(w)
	var t: Node = load(M + "schlamm.glb").instantiate(); w.add_child(t)
	for n in netze(t): n.material_override = material("honig" if String(n.name).begins_with("Honig") else "schlamm")
	var d := FileAccess.get_file_as_bytes(M + "kruemel.bin").to_float32_array(); var l := [[], [], [], [], []]
	for i in range(0, d.size(), 8): l[int(d[i + 7])].append(i)
	for s in 5:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = netz("kruemel", "Kruemel%d" % s); mm.instance_count = l[s].size()
		for k in l[s].size(): var i: int = l[s][k]; mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(d[i + 4], d[i + 5], d[i + 6]) * TAU).scaled(Vector3.ONE * d[i + 3]), Vector3(d[i], d[i + 1], d[i + 2]))); mm.set_instance_color(k, keks_farbe(d[i + 5])); mm.set_instance_custom_data(k, Color(1, 1, 1, d[i + 6]))
		var x := MultiMeshInstance3D.new(); x.name = "Kruemel%d" % s; x.multimesh = mm; x.material_override = material("kruemel"); w.add_child(x)

static func _schalen(n: MeshInstance3D) -> void: # Faserschalen für das Tal
	var a: Array = n.mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var am := ArrayMesh.new()
	for i in 6:
		var u := PackedVector2Array(); u.resize(v.size()); u.fill(Vector2(i / 5.0, 0)); a[Mesh.ARRAY_TEX_UV2] = u; am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	n.mesh = am; n.material_override = material("tal")

static func haarwald_bauen(eltern: Node) -> void:
	var d := FileAccess.get_file_as_bytes(M + "haarwald.bin").to_float32_array(); var n := d.size() / 10
	var nah := netz("haar", "HaarNah"); var mittel := netz("haar", "HaarFern"); var band := netz("haar", "HaarBand"); var sektoren := {}
	for i in n:
		var o := i * 10; var r := Vector2(d[o], d[o + 2]).length(); var ring := 0 if r < 52.0 else (1 if r < 80.0 else 2)
		var k := "%d_%d" % [ring, int((atan2(d[o + 2], d[o]) + PI) / TAU * (16 if ring < 2 else 8))]
		if not sektoren.has(k): sektoren[k] = []
		sektoren[k].append(o)
	for k in sektoren:
		var l: Array = sektoren[k]; var ring := int(k[0]); var mitte := Vector3.ZERO
		for o in l: mitte += Vector3(d[o], d[o + 1], d[o + 2])
		mitte /= l.size(); var puffer := PackedFloat32Array(); puffer.resize(l.size() * 20); var kasten := AABB(); var j := 0
		for o in l:
			var g := d[o + 3]; var nv := Vector3(d[o + 8], sqrt(maxf(0.0, 1.0 - d[o + 8] * d[o + 8] - d[o + 9] * d[o + 9])), d[o + 9]); var b := Basis(Quaternion(Vector3.UP, nv)) * g; var p := Vector3(d[o], d[o + 1] - 0.05, d[o + 2]) - mitte
			var w := [b.x.x, b.y.x, b.z.x, p.x, b.x.y, b.y.y, b.z.y, p.y, b.x.z, b.y.z, b.z.z, p.z, 1.0, 1.0, 1.0, d[o + 6], d[o + 4], d[o + 5], d[o + 7], 1.0]
			for q in 20: puffer[j + q] = w[q]
			j += 20; kasten = AABB(p, Vector3.ZERO).grow(g) if j == 20 else kasten.merge(AABB(p, Vector3.ZERO).grow(g))
		for stufe in 2:
			if ring > 0 and stufe == 1: break
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = [nah if stufe == 0 else mittel, mittel, band][ring]; mm.instance_count = l.size(); mm.buffer = puffer; mm.visible_instance_count = int(l.size() * HAAR_DICHTE)
			var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.position = mitte; x.custom_aabb = kasten; x.material_override = material("flaum" if ring == 2 else "haar"); x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ring < 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if ring == 0: if stufe == 0: x.visibility_range_end = 32.0
			if ring == 0: if stufe == 1: x.visibility_range_begin = 32.0
			eltern.add_child(x)

# Farbkurve aus Blender (33 Lagen nebeneinander), damit Kontrast und Sättigung den Bildern entsprechen
static func farbkurve() -> Texture3D:
	var im: Image = load(T + "farbkurve.png").get_image(); im.decompress(); im.convert(Image.FORMAT_RGB8); var n := im.get_height(); var l: Array[Image] = []
	for i in n: l.append(im.get_region(Rect2i(i * n, 0, n, n)))
	var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGB8, n, n, n, false, l); return t

# Sonne, Umgebung, Nachbearbeitung und Schlafzimmer im Hintergrund
static func licht_aufbauen(eltern: Node) -> Dictionary:
	for k in HAAR: RenderingServer.global_shader_parameter_set("haar_" + k, Color(HAAR[k]).srgb_to_linear())
	RenderingServer.global_shader_parameter_set("wind_staerke", WIND_STAERKE)
	var so := DirectionalLight3D.new(); so.name = "Sonne"; so.light_color = Color(SONNE_FARBE); so.light_energy = SONNE_STAERKE; so.shadow_enabled = true; so.light_angular_distance = 0.0; so.shadow_blur = 1.6
	so.directional_shadow_max_distance = 110.0; so.directional_shadow_split_1 = 0.09; so.directional_shadow_split_2 = 0.24; so.directional_shadow_split_3 = 0.5; so.directional_shadow_blend_splits = true; so.shadow_normal_bias = 1.4; so.shadow_bias = 0.05; so.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	eltern.add_child(so); so.look_at_from_position(Vector3.ZERO, SONNE_RICHTUNG)
	var u := Environment.new(); var sky := Sky.new(); var hw := {}
	if ResourceLoader.exists(T + "zimmer.webp"): hw = {"zimmer": load(T + "zimmer.webp"), "bild": true, "bereich": Vector4(0, -15, 360, 90)}
	sky.sky_material = shader_material("himmel", hw); sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	u.background_mode = Environment.BG_SKY; u.sky = sky; u.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; u.ambient_light_energy = UMGEBUNG; u.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	u.tonemap_mode = Environment.TONE_MAPPER_AGX; u.tonemap_exposure = BELICHTUNG; u.tonemap_agx_contrast = KONTRAST
	u.adjustment_enabled = true; u.adjustment_color_correction = farbkurve()
	u.ssao_enabled = true; u.ssao_radius = 1.2; u.ssao_intensity = 2.0; u.ssao_light_affect = 0.1; u.ssao_ao_channel_affect = 0.0
	u.glow_enabled = true; u.glow_intensity = 0.35; u.glow_bloom = 0.03; u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN; u.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.name = "Umgebung"; we.environment = u; eltern.add_child(we)
	var cl := CanvasLayer.new(); cl.name = "Schliff"; cl.layer = -1; eltern.add_child(cl); var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE; cr.material = shader_material("ende"); cl.add_child(cr)
	return {"sonne": so, "umgebung": u, "schliff": cr}

# Gibt importierten Modellen ihre Oberflächen nach Materialnamen. werkzeug = vor der Kamera, sticht nicht in Wände und Haare
static func einkleiden(t: Node, werkzeug := false) -> void:
	for n in netze(t):
		for i in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i); var na := m.resource_name if m else "Creme"; n.set_surface_override_material(i, stoff(na, werkzeug))
			if na.begins_with("Glas"): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func stoff(name: String, werkzeug := false) -> Material:
	name = name.trim_prefix("X_").split(".")[0]; var k := "stoff_" + name + ("_w" if werkzeug else "")
	if _mat.has(k): return _mat[k]
	if name.begins_with("Fussel"):
		if not werkzeug: return material("fussel")
		var fm := material("fussel").duplicate() as ShaderMaterial; fm.set_shader_parameter("boden_folgen", false); fm.set_shader_parameter("werkzeug", true); fm.set_shader_parameter("dicke", 0.0026); fm.set_shader_parameter("kachel", 26.0); fm.set_shader_parameter("satt", 0.55); fm.set_shader_parameter("sichtfeld", WERKZEUG_SICHTFELD); _mat[k] = fm; return fm
	if name == "Glas" or name == "Lampe":
		var g := StandardMaterial3D.new(); g.resource_name = name
		if name == "Glas": g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.albedo_color = Color(0.85, 0.97, 0.97, 0.12); g.roughness = 0.04; g.metallic_specular = 0.9; g.rim_enabled = true; g.rim = 0.6; g.cull_mode = BaseMaterial3D.CULL_DISABLED
		else: g.emission_enabled = true; g.emission = Color("#ffdf9a"); g.emission_energy_multiplier = 9.0
		if werkzeug: g.use_z_clip_scale = true; g.z_clip_scale = 0.12; g.use_fov_override = true; g.fov_override = WERKZEUG_SICHTFELD
		_mat[k] = g; return g
	var s: Array = STOFFE.get(name, ["#ff00ff", 0.5, 0.0, 0.0, "#ffffff", 0.0, {}])
	var m := shader_material("stoff", {"rausch": load(T + "rausch3d.res"), "narbe": load(T + "haut_normal.png"), "farbe": Color(s[0]), "rau": s[1], "metall": s[2], "lack": s[3], "abrieb": Color(s[4]), "abrieb_staerke": s[5], "skala": 2.5 if werkzeug else 0.5, "werkzeug": werkzeug, "sichtfeld": WERKZEUG_SICHTFELD})
	for z in s[6]: m.set_shader_parameter(z, s[6][z])
	m.resource_name = name; _mat[k] = m; return m

# Werkzeug für die Ich-Sicht: an die Kamera hängen, ohne Versatz. Schleifen werden gesetzt, Fussel im Glas eingekleidet.
static func werkzeug_laden(name: String) -> Node3D:
	var w: Node3D = load(M + name + ".glb").instantiate(); einkleiden(w, true)
	for n in netze(w): n.layers = 3; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = w.find_child("AnimationPlayer", true, false)
	if ap:
		for a in ap.get_animation_list(): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR if a in SCHLEIFEN else Animation.LOOP_NONE
	return w

# Fussel, den die leeren Hände tragen: unter Halt gehängt, sticht wie das Werkzeug nirgends hinein. sorte 0 bis 4.
static func fussel_in_hand(haende: Node3D, sorte: int, farbe: Color, groesse := 0.34) -> Node3D:
	if not _mat.has("fussel_hand"):
		var m := material("fussel").duplicate() as ShaderMaterial; m.set_shader_parameter("boden_folgen", false); m.set_shader_parameter("werkzeug", true); m.set_shader_parameter("sichtfeld", WERKZEUG_SICHTFELD); _mat["fussel_hand"] = m
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = netz("fussel", "FusselNah%d" % sorte); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * groesse))); mm.set_instance_color(0, farbe)
	var x := MultiMeshInstance3D.new(); x.name = "Getragen"; x.multimesh = mm; x.material_override = _mat["fussel_hand"]; x.layers = 3; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	haende.find_child("Halt", true, false).add_child(x); return x
