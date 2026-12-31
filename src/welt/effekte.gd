class_name Effekte
extends Node3D
## Kurze Partikel: Staub, Haarschnipsel, Münzen, Funken. Aus einem Vorrat, damit nichts ruckelt.

var gelaende: Gelaende
var _vorrat: Dictionary = {}
var _dran: Dictionary = {}

const ARTEN := {
	"staub": {"n": 14, "zeit": 0.9, "tempo": 2.2, "streu": 80.0, "schwere": -0.6, "gross": 0.5, "farbe": Color(0.93, 0.78, 0.64, 0.5), "vorrat": 8, "form": "wolke"},
	"daunen": {"n": 30, "zeit": 2.8, "tempo": 5.0, "streu": 85.0, "schwere": 0.9, "gross": 0.2, "farbe": Color(1.0, 0.98, 0.94), "vorrat": 8, "form": "span"},
	"schnipsel": {"n": 16, "zeit": 0.8, "tempo": 4.5, "streu": 55.0, "schwere": 11.0, "gross": 0.16, "farbe": Color("a5441a"), "vorrat": 8, "form": "span"},
	"muenzen": {"n": 5, "zeit": 0.75, "tempo": 5.0, "streu": 32.0, "schwere": 13.0, "gross": 0.2, "farbe": Color("f7b84a"), "vorrat": 10, "form": "muenze"},
	"flusen": {"n": 10, "zeit": 1.2, "tempo": 2.6, "streu": 90.0, "schwere": 1.6, "gross": 0.12, "farbe": Color("6fa09a"), "vorrat": 8, "form": "span"},
	"meisselkruemel": {"n": 3, "zeit": 0.5, "tempo": 2.6, "streu": 65.0, "schwere": 12.0, "gross": 0.05, "farbe": Color("dcae72"), "vorrat": 6, "form": "broesel", "herkunft": 0.04},
	"meisselstaub": {"n": 2, "zeit": 0.6, "tempo": 0.7, "streu": 60.0, "schwere": -0.4, "gross": 0.3, "farbe": Color(0.96, 0.87, 0.74, 0.22), "vorrat": 4, "form": "wolke", "herkunft": 0.04},
	"kruemel": {"n": 10, "zeit": 0.8, "tempo": 5.0, "streu": 70.0, "schwere": 14.0, "gross": 0.13, "farbe": Color("dcae72"), "vorrat": 10, "form": "broesel"},
	"schlammspritzer": {"n": 16, "zeit": 0.9, "tempo": 5.5, "streu": 60.0, "schwere": 13.0, "gross": 0.3, "farbe": Color("4a2f1c"), "vorrat": 12, "form": "klecks"},
	"fontaene": {"n": 34, "zeit": 1.6, "tempo": 12.0, "streu": 14.0, "schwere": 15.0, "gross": 0.42, "farbe": Color("4a2f1c"), "vorrat": 6, "form": "klecks"},
	"seife": {"n": 14, "zeit": 0.7, "tempo": 3.4, "streu": 180.0, "schwere": 5.0, "gross": 0.12, "farbe": Color("d8f0f5"), "vorrat": 10, "form": "klecks"},
	"schweiss": {"n": 7, "zeit": 0.45, "tempo": 3.6, "streu": 55.0, "schwere": 12.0, "gross": 0.11, "farbe": Color("cfe6ea"), "vorrat": 24, "form": "klecks"},
	"schaumwolke": {"n": 12, "zeit": 0.9, "tempo": 2.4, "streu": 70.0, "schwere": 1.5, "gross": 0.5, "farbe": Color("f3ece0"), "vorrat": 10, "form": "schaum"},
	"wellenschaum": {"n": 24, "zeit": 0.8, "tempo": 3.6, "streu": 40.0, "schwere": 7.0, "gross": 0.26, "farbe": Color("f3ece0"), "vorrat": 60, "form": "flocke", "herkunft": 0.55, "hin": Vector3(1.0, 0.75, 0.0)}, # fliegt mit dem Lichtstreifen nach rechts
	"kaugummi": {"n": 12, "zeit": 0.8, "tempo": 4.0, "streu": 110.0, "schwere": 9.0, "gross": 0.26, "farbe": Color("ef7fb8"), "vorrat": 10, "form": "klecks"},
	"frost": {"n": 18, "zeit": 0.9, "tempo": 3.0, "streu": 180.0, "schwere": 0.4, "gross": 0.7, "farbe": Color(0.86, 0.95, 1.0, 0.5), "vorrat": 12, "form": "wolke"},
	"eisstaub": {"n": 26, "zeit": 1.1, "tempo": 6.5, "streu": 180.0, "schwere": 8.0, "gross": 0.09, "farbe": Color("dff4ff"), "vorrat": 12, "form": "funke"},
	"bluete": {"n": 9, "zeit": 1.3, "tempo": 2.2, "streu": 60.0, "schwere": 0.8, "gross": 0.15, "farbe": Color("ffbfd8"), "vorrat": 16, "form": "span"},
	"konfetti": {"n": 30, "zeit": 2.6, "tempo": 5.5, "streu": 70.0, "schwere": 3.2, "gross": 0.13, "farbe": Color("e8563a"), "vorrat": 8, "form": "span", "bunt": true},
	"russ": {"n": 16, "zeit": 1.5, "tempo": 3.4, "streu": 80.0, "schwere": 2.2, "gross": 0.62, "farbe": Color(0.13, 0.11, 0.12, 0.55), "vorrat": 14, "form": "wolke"},
	"gaswoelkchen": {"n": 5, "zeit": 1.8, "tempo": 0.9, "streu": 70.0, "schwere": -0.5, "gross": 0.7, "farbe": Color(0.55, 0.86, 0.42, 0.28), "vorrat": 10, "form": "wolke"},
	"glutregen": {"n": 34, "zeit": 1.7, "tempo": 9.0, "streu": 70.0, "schwere": 9.0, "gross": 0.09, "farbe": Color("ffa23e"), "vorrat": 12, "form": "funke"},
	"qualm": {"n": 4, "zeit": 1.4, "tempo": 0.8, "streu": 25.0, "schwere": -1.2, "gross": 0.26, "farbe": Color(0.42, 0.40, 0.42, 0.3), "vorrat": 8, "form": "wolke"},
	"feuerball": {"n": 24, "zeit": 0.5, "tempo": 8.5, "streu": 90.0, "schwere": -4.0, "gross": 1.7, "farbe": Color(1.0, 0.90, 0.80, 0.95), "vorrat": 10, "form": "glut"},
	"feuerball_gross": {"n": 40, "zeit": 0.75, "tempo": 14.0, "streu": 90.0, "schwere": -5.0, "gross": 2.7, "farbe": Color(1.0, 0.90, 0.80, 0.95), "vorrat": 2, "form": "glut"},
	"knallring": {"n": 30, "zeit": 0.8, "tempo": 13.0, "streu": 6.0, "schwere": -0.4, "gross": 1.5, "farbe": Color(0.80, 0.70, 0.60, 0.6), "vorrat": 8, "form": "wolke", "flach": true},
	"glitzer": {"n": 26, "zeit": 1.6, "tempo": 5.5, "streu": 85.0, "schwere": 4.5, "gross": 0.11, "farbe": Color("ffffff"), "vorrat": 14, "form": "span", "bunt": true},
	"funken": {"n": 26, "zeit": 1.0, "tempo": 7.0, "streu": 75.0, "schwere": 9.0, "gross": 0.13, "farbe": Color("ffd57a"), "vorrat": 4, "form": "funke"},
}

func _ready() -> void:
	for name: String in ARTEN:
		var a: Dictionary = ARTEN[name]
		var liste: Array[GPUParticles3D] = []
		for i in int(a["vorrat"]):
			liste.append(_bauen(a))
		_vorrat[name] = liste
		_dran[name] = 0

func _bauen(a: Dictionary) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = a["n"]
	p.lifetime = a["zeit"]
	p.one_shot = true
	p.explosiveness = 0.92
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-6, -4, -6), Vector3(12, 12, 12))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = a["streu"]
	m.initial_velocity_min = float(a["tempo"]) * 0.45
	m.initial_velocity_max = a["tempo"]
	m.gravity = Vector3(0, -float(a["schwere"]), 0)
	if a.has("flach"): # ein Ring, der über den Boden wegläuft
		m.direction = Vector3.RIGHT
		m.spread = 180.0
		m.flatness = 0.94
		m.initial_velocity_min = float(a["tempo"]) * 0.8
	if a.has("hin"):
		m.direction = a["hin"]
		m.initial_velocity_min = float(a["tempo"]) * 0.35
	m.damping_min = 0.8
	m.damping_max = 1.8
	m.scale_min = 0.6
	m.scale_max = 1.4
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = a.get("herkunft", 0.22)
	m.particle_flag_rotate_y = false
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -500.0
	m.angular_velocity_max = 500.0
	var kurve := Curve.new()
	kurve.add_point(Vector2(0.0, 0.5))
	kurve.add_point(Vector2(0.15, 1.0))
	kurve.add_point(Vector2(1.0, 0.04)) # nie ganz auf null: Ein Teilchen ohne Größe leuchtet als weißer Ball auf
	var kt := CurveTexture.new()
	kt.curve = kurve
	m.scale_curve = kt
	p.process_material = m
	var g := float(a["gross"])
	var netz: Mesh
	var fertig: Material = null # schon fertige Oberfläche aus look.gd
	var mat := StandardMaterial3D.new()
	mat.albedo_color = a["farbe"]
	match a["form"]:
		"glut": # Feuerball: leuchtet von selbst, wird im Vergehen dunkler
			netz = QuadMesh.new()
			(netz as QuadMesh).size = Vector2(g, g)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.albedo_texture = _feuer()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = Color(1.35, 1.35, 1.35) # etwas heller als Weiß; ab 1,5 bleicht die Farbkurve das Orange zu Rosa aus
			mat.proximity_fade_enabled = true
			mat.proximity_fade_distance = 0.6
			mat.render_priority = 6 # vor dem grünen Nebel, sonst sieht man das Feuer nicht
			var f: Color = a["farbe"]
			var verlauf := Gradient.new()
			verlauf.offsets = PackedFloat32Array([0.0, 0.18, 0.5, 1.0])
			verlauf.colors = PackedColorArray([Color(1.0, 1.0, 1.0, f.a), f, Color(0.42, 0.26, 0.20, f.a * 0.7), Color(0.07, 0.06, 0.05, 0.0)])
			var vt := GradientTexture1D.new()
			vt.gradient = verlauf
			m.color_ramp = vt
		"wolke":
			if a.has("flach"):
				mat.render_priority = 5
			netz = QuadMesh.new()
			(netz as QuadMesh).size = Vector2(g, g)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.albedo_texture = _weich()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
			mat.proximity_fade_enabled = true
			mat.proximity_fade_distance = 0.4
		"muenze":
			netz = Look.netz("muenze", "Muenze")
			fertig = Look.stoff("Gold")
			m.particle_flag_align_y = true
		"broesel":
			# hell wie eine frische Bruchstelle; der Stoff der großen Felsen wird auf so kleinen Teilen fast schwarz
			netz = Thema._netz("gestein_keks", "KeksFern1", 1.0)
			var masse := netz.get_aabb().get_longest_axis_size()
			mat.roughness = 0.95
			m.scale_min = g * 0.6 / masse
			m.scale_max = g * 1.5 / masse
		"klecks":
			var k := SphereMesh.new()
			k.radius = g * 0.3; k.height = g * 0.75; k.radial_segments = 16; k.rings = 7 # gröber sah man dicht vor dem Auge die Ecken
			netz = k
			mat.roughness = 0.25
			m.particle_flag_align_y = true
		"schaum":
			var k := SphereMesh.new()
			k.radius = g * 0.4; k.height = g * 0.75; k.radial_segments = 10; k.rings = 5
			netz = k
			fertig = Schaumstrahl.stoff()
		"flocke": # Schaum in Klümpchen aus mehreren Blasen, einzelne Kugeln sähen aus wie Perlen
			netz = _flocke(g)
			fertig = _flockenstoff()
			m.scale_min = 0.3
			m.scale_max = 1.5
			m.angular_velocity_min = -160.0
			m.angular_velocity_max = 160.0
		"funke":
			var k := SphereMesh.new()
			k.radius = g * 0.4; k.height = g * 0.8; k.radial_segments = 6; k.rings = 3
			netz = k
			mat.emission_enabled = true
			mat.emission = a["farbe"]
			mat.emission_energy_multiplier = 1.4 if Riese.bei_rocko() else 3.0 # vor dunklem Lack würden sie sonst reinweiß
		_:
			var s := BoxMesh.new()
			s.size = Vector3(g * 0.14, g, g * 0.14)
			if a.has("bunt"): # flache Schnipsel in sechs Farben
				s.size = Vector3(g * 0.7, g, g * 0.06)
				mat.albedo_color = Color.WHITE
				mat.vertex_color_use_as_albedo = true
				m.color_initial_ramp = _bunt()
			netz = s
			m.particle_flag_align_y = true
	p.material_override = fertig if fertig else mat
	p.draw_pass_1 = netz
	add_child(p)
	return p

static var _flocken: Mesh
static func _flocke(g: float) -> Mesh:
	if _flocken == null:
		var st := SurfaceTool.new()
		for b: Array in [[Vector3.ZERO, 0.42], [Vector3(0.36, 0.06, 0.1), 0.3], [Vector3(-0.27, 0.13, 0.2), 0.32], [Vector3(-0.1, 0.22, -0.28), 0.27], [Vector3(0.1, -0.1, 0.36), 0.22]]:
			var k := SphereMesh.new()
			k.radius = float(b[1]) * g; k.height = k.radius * 1.8; k.radial_segments = 7; k.rings = 3
			st.append_from(k, 0, Transform3D(Basis(), (b[0] as Vector3) * g))
		_flocken = st.commit()
	return _flocken

static var _flockenstoff_da: StandardMaterial3D
static func _flockenstoff() -> StandardMaterial3D:
	if _flockenstoff_da == null: # so weiß wie der Schaum, der auf der Haut liegt
		_flockenstoff_da = Schaumstrahl.stoff().duplicate()
		_flockenstoff_da.albedo_color = Color("fbf9f6")
		_flockenstoff_da.emission = Color("b9bcc4")
		_flockenstoff_da.emission_energy_multiplier = 0.45
	return _flockenstoff_da

static func _bunt() -> Texture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.17, 0.33, 0.5, 0.67, 0.83])
	g.colors = PackedColorArray([Color("e8563a"), Color("f5b83c"), Color("4fa3a5"), Color("e88fa8"), Color("7fb05a"), Color("f7ecd2")])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

## Feuerklecks: gelber Kern, orange, dunkler Rand. Viele davon übereinander ergeben Ballen statt Nebel
var _feuerbild: GradientTexture2D
func _feuer() -> Texture2D:
	if _feuerbild == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
		g.colors = PackedColorArray([Color(1.0, 0.92, 0.35), Color(1.0, 0.76, 0.05), Color(1.0, 0.55, 0.0, 0.85), Color(0.75, 0.25, 0.0, 0.0)])
		_feuerbild = GradientTexture2D.new()
		_feuerbild.gradient = g
		_feuerbild.fill = GradientTexture2D.FILL_RADIAL
		_feuerbild.fill_from = Vector2(0.5, 0.5)
		_feuerbild.fill_to = Vector2(1.0, 0.5)
		_feuerbild.width = 128
		_feuerbild.height = 128
	return _feuerbild

static func _weich() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 64
	t.height = 64
	return t

## ort in Ruhehöhe
func zeigen(art: String, ort: Vector3, farbe := Color.TRANSPARENT) -> void:
	var liste: Array = _vorrat[art]
	var p: GPUParticles3D = liste[_dran[art]]
	_dran[art] = (int(_dran[art]) + 1) % liste.size()
	p.position = ort + Vector3.UP * gelaende.versatz(ort.x, ort.z)
	if farbe.a > 0.0:
		var m := (p.material_override if p.material_override else (p.draw_pass_1 as PrimitiveMesh).material) as StandardMaterial3D
		if m:
			m.albedo_color = farbe
			m.emission = farbe
			m.emission_energy_multiplier = 1.3 # sonst überstrahlt es, und jede Farbe wird weiß
	p.restart()

## Eine Säule aus Luft oder Wasser, die senkrecht aus dem Boden schießt. Läuft, bis man sie wegnimmt.
static func saeule(wo: Vector3, kern: Color, oben: Color, breite: float, wucht: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 2.2
	p.position = wo
	p.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 30, 16))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = breite
	m.direction = Vector3.UP
	m.spread = 12.0
	m.initial_velocity_min = wucht * 0.6
	m.initial_velocity_max = wucht
	m.gravity = Vector3(0, -2.0, 0)
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.scale_min = 0.8 * breite
	m.scale_max = 1.87 * breite
	var g := Gradient.new()
	g.set_color(0, Color(kern, 0.0))
	g.add_point(0.1, kern)
	g.set_color(g.get_point_count() - 1, oben)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.5)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = _weich()
	q.material = s
	p.draw_pass_1 = q
	return p
