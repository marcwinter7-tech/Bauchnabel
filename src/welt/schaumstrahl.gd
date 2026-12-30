class_name Schaumstrahl
extends GPUParticles3D
## Der Strahl der Schaumkanone. Hängt an der Welt und wird jeden Frame an die Düse gesetzt.

const TEMPO := 15.0

func _init() -> void:
	amount = 110
	lifetime = 0.72
	emitting = false
	local_coords = false
	visibility_aabb = AABB(Vector3(-14, -14, -14), Vector3(28, 28, 28))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 0, -1)
	m.spread = 4.5
	m.initial_velocity_min = TEMPO * 0.85
	m.initial_velocity_max = TEMPO * 1.1
	m.gravity = Vector3(0, -7.0, 0)
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.angle_max = 360.0
	var k := Curve.new()
	k.add_point(Vector2(0.0, 0.25))
	k.add_point(Vector2(0.35, 0.8))
	k.add_point(Vector2(0.85, 1.0))
	k.add_point(Vector2(1.0, 0.04))
	var kt := CurveTexture.new()
	kt.curve = k
	m.scale_curve = kt
	process_material = m
	var s := SphereMesh.new()
	s.radius = 0.13
	s.height = 0.24
	s.radial_segments = 10
	s.rings = 5
	s.material = stoff()
	draw_pass_1 = s

static var _stoff: StandardMaterial3D

static func stoff() -> StandardMaterial3D:
	if _stoff == null:
		_stoff = StandardMaterial3D.new()
		_stoff.albedo_color = Color("f3ece0")
		_stoff.roughness = 0.75
		_stoff.emission_enabled = true
		_stoff.emission = Color("8d8a84")
		_stoff.emission_energy_multiplier = 0.35
		_stoff.rim_enabled = true
		_stoff.rim = 0.5
	return _stoff

func zeigen(an: bool, ort: Vector3, richtung: Vector3) -> void:
	emitting = an
	if an:
		var hoch := Vector3.UP if absf(richtung.y) < 0.95 else Vector3.RIGHT
		global_transform = Transform3D(Basis.looking_at(richtung + Vector3.UP * 0.10, hoch), ort)
