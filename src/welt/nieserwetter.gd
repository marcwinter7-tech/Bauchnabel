class_name Nieserwetter
extends Node3D
## Alles, was beim Großen Nieser durch die Luft fliegt: der Sog zur Nase, der Sturm und danach der rieselnde Staub.
## Hängt an der Kamera, dreht sich aber nicht mit.

var sog: GPUParticles3D
var fetzen: GPUParticles3D       # Fusselfetzen im Sturm
var tropfen: GPUParticles3D
var dunst: GPUParticles3D
var riesel: GPUParticles3D
var ballen: GPUParticles3D       # ganze Fusselballen

func _init() -> void:
	sog = _regen(150, 2.4, Vector3(22, 9, 6), Vector3(0, 0, 14), Vector3(0, 0.12, -1), Vector2(9, 16), _span(Vector3(0.018, 0.018, 0.34), Color("e9cfae")))
	fetzen = _regen(420, 1.5, Vector3(26, 13, 4), Vector3(0, 3, -34), Vector3(0, 0.03, 1), Vector2(38, 62), _span(Vector3(0.05, 0.05, 0.9), Color("b9744a")))
	fetzen.process_material.set("hue_variation_min", -0.5)
	fetzen.process_material.set("hue_variation_max", 0.5)
	var kugel := SphereMesh.new()
	kugel.radius = 0.11; kugel.height = 0.3; kugel.radial_segments = 10; kugel.rings = 6
	kugel.material = Look.stoff("Hatschi")
	tropfen = _regen(150, 1.5, Vector3(22, 11, 4), Vector3(0, 3, -34), Vector3(0, 0.02, 1), Vector2(34, 56), kugel)
	dunst = _regen(60, 1.3, Vector3(24, 9, 4), Vector3(0, 2, -30), Vector3(0, 0.02, 1), Vector2(34, 48), _flocke(11.0, Color(1.0, 0.95, 0.88, 0.20), true))
	ballen = _regen(130, 1.4, Vector3(24, 10, 4), Vector3(0, 2, -36), Vector3(0, 0.05, 1), Vector2(30, 52), _ballen())
	var bm := ballen.process_material as ParticleProcessMaterial
	bm.angular_velocity_min = -720.0
	bm.angular_velocity_max = 720.0
	bm.angle_max = 360.0
	bm.scale_min = 0.5
	bm.scale_max = 1.9
	bm.color_ramp = null
	var bunt := Gradient.new()
	bunt.colors = PackedColorArray([Color("2f6fb0"), Color("e9e2d4")])
	bunt.add_point(0.35, Color("d8492c"))
	bunt.add_point(0.7, Color("5fa6c9"))
	var bt := GradientTexture1D.new()
	bt.gradient = bunt
	bm.color_initial_ramp = bt
	riesel = _regen(520, 11.0, Vector3(20, 1.5, 20), Vector3(0, 10, -8), Vector3(0.12, -1, 0.05), Vector2(0.7, 1.5), _flocke(0.085, Color(1.0, 0.90, 0.72, 0.85)))
	var pm := riesel.process_material as ParticleProcessMaterial
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.5
	pm.turbulence_noise_scale = 3.0
	riesel.preprocess = 5.0

func _process(_dt: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k:
		global_position = k.global_position

func _regen(n: int, zeit: float, kasten: Vector3, wo: Vector3, richtung: Vector3, tempo: Vector2, netz: Mesh) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = zeit
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = wo
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = kasten
	m.direction = richtung
	m.spread = 6.0
	m.initial_velocity_min = tempo.x
	m.initial_velocity_max = tempo.y
	m.gravity = Vector3.ZERO
	m.scale_min = 0.5
	m.scale_max = 1.5
	m.color_ramp = _auf_ab()
	p.process_material = m
	p.draw_pass_1 = netz
	add_child(p)
	return p

static func _auf_ab() -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.12, 0.8, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

static func _span(gross: Vector3, farbe: Color) -> Mesh:
	var b := CapsuleMesh.new()
	b.radius = gross.x
	b.height = gross.z
	b.radial_segments = 6
	b.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b.material = m
	# Kapseln stehen aufrecht, der Sturm legt sie flach
	var st := SurfaceTool.new()
	st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	st.set_material(m)
	return st.commit()

static func _ballen() -> Mesh:
	var so := Thema.fuer(1).sorten[0]
	var netz: Mesh = so.netz(2)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	var st := SurfaceTool.new()
	st.append_from(netz, 0, Transform3D(Basis().scaled(Vector3.ONE * 0.55), Vector3.ZERO))
	st.set_material(m)
	return st.commit()

static func _flocke(gross: float, farbe: Color, hell := false) -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2(gross, gross)
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.albedo_texture = Effekte._weich()
	if hell:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	q.material = m
	return q

## Runde Wolke aus weichen Flocken, einmalig oder als Spur
static func wolke(n: int, zeit: float, tempo: float, farbe: Color, gross: float, einmal: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = zeit
	p.one_shot = einmal
	p.explosiveness = 0.85 if einmal else 0.0
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = gross * 0.35
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = tempo * 0.3
	m.initial_velocity_max = tempo
	m.damping_min = tempo * 0.35
	m.damping_max = tempo * 0.6
	m.gravity = Vector3(0, -0.3 * tempo * 0.1, 0)
	m.scale_min = 0.6
	m.scale_max = 1.5
	m.color_ramp = _auf_ab()
	p.process_material = m
	p.draw_pass_1 = _flocke(gross, farbe)
	return p
