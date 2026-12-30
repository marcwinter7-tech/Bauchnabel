class_name Froststrahl
extends GPUParticles3D
## Der kalte Atem des Frostsprühers: Nebel, der sich weitet. Eisnebel ist eine breite Wolke, Eislanze ein dünner Strahl.

const TEMPO := 13.0

var _art := "?"

func _init() -> void:
	amount = 120
	lifetime = 0.65
	emitting = false
	local_coords = false
	visibility_aabb = AABB(Vector3(-18, -18, -18), Vector3(36, 36, 36))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0, -1)
	m.angle_max = 360.0
	m.angular_velocity_min = -60.0
	m.angular_velocity_max = 60.0
	m.damping_min = 3.0
	m.damping_max = 7.0
	m.gravity = Vector3(0, -0.8, 0)
	var k := Curve.new()
	k.add_point(Vector2(0.0, 0.12))
	k.add_point(Vector2(0.5, 0.7))
	k.add_point(Vector2(1.0, 1.0))
	var kt := CurveTexture.new()
	kt.curve = k
	m.scale_curve = kt
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.add_point(0.08, Color(1, 1, 1, 0.55))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.9
	q.material = stoff()
	draw_pass_1 = q
	_stellen("")

static var _stoff: StandardMaterial3D

static func stoff() -> StandardMaterial3D:
	if _stoff == null:
		_stoff = StandardMaterial3D.new()
		_stoff.albedo_color = Color(0.80, 0.92, 1.0, 0.5)
		_stoff.albedo_texture = Effekte._weich()
		_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_stoff.vertex_color_use_as_albedo = true
		_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stoff.proximity_fade_enabled = true
		_stoff.proximity_fade_distance = 0.6
	return _stoff

func _stellen(art: String) -> void:
	if art == _art:
		return
	_art = art
	var m := process_material as ParticleProcessMaterial
	m.spread = {"eisnebel": 26.0, "eislanze": 1.6, "sprayflamme": 5.0}.get(art, 8.0)
	var t: float = {"eisnebel": 15.0, "eislanze": 27.0, "sprayflamme": 19.0}.get(art, TEMPO)
	m.initial_velocity_min = t * 0.8
	m.initial_velocity_max = t * 1.15
	m.scale_min = {"eisnebel": 1.6, "eislanze": 0.22, "sprayflamme": 0.6}.get(art, 0.7)
	m.scale_max = {"eisnebel": 3.0, "eislanze": 0.4, "sprayflamme": 1.5}.get(art, 1.3)

## Dieselbe Wolke als Feuer aus der Spraydose: innen pink, außen blau, weich und nicht wie echtes Feuer.
func zur_flamme() -> void:
	var m := process_material as ParticleProcessMaterial
	m.gravity = Vector3(0, 2.4, 0)
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 0.75, 1.0, 0.0))
	g.add_point(0.06, Color(1.0, 0.75, 0.9, 0.55))
	g.add_point(0.35, Color(1.0, 0.28, 0.66, 0.75))
	g.add_point(0.75, Color(0.35, 0.3, 1.0, 0.4))
	g.set_color(g.get_point_count() - 1, Color(0.2, 0.3, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	var s: StandardMaterial3D = stoff().duplicate()
	s.albedo_color = Color(1.2, 0.8, 1.1, 0.55)
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	(draw_pass_1 as QuadMesh).material = s

func zeigen(an: bool, ort: Vector3, richtung: Vector3, art: String) -> void:
	emitting = an
	if an:
		_stellen(art)
		var hoch := Vector3.UP if absf(richtung.y) < 0.95 else Vector3.RIGHT
		global_transform = Transform3D(Basis.looking_at(richtung, hoch), ort)
