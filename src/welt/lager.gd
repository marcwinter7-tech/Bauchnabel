class_name Lager
extends Node3D
## Das Basislager am Nabelrand: Hütte aus einer Streichholzschachtel, Lagerfeuer, Upgrade-Tafel.

const HUETTE := Vector2(11.0, 29.0)
const TAFEL := Vector2(6.5, 30.0)
const FEUER := Vector2(7.0, 34.0)

var welt: Welt
var _dinge: Array = []          # [Node3D, Ruheort]
var _licht: OmniLight3D
var _flammen: GPUParticles3D
var _uhr := 0.0
var _klingel := Feder.new(200.0, 6.0)
var _tafel: Node3D
var ausbau := Ausbau.new()

func aufbauen() -> void:
	add_child(ausbau)
	_stellen("huette", HUETTE)
	_tafel = _stellen("tafel", TAFEL)
	var feuer := _stellen("lagerfeuer", FEUER)
	_stellen("lager_kleinkram", Vector2(9.0, 32.0))
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ff9a45")
	_licht.omni_range = 9.0
	_licht.position = Vector3(0, 1.1, 0)
	_licht.shadow_enabled = false
	feuer.add_child(_licht)
	_flammen = _feuer_bauen()
	feuer.add_child(_flammen)
	ausbau.aufnehmen(welt.muehle)
	Spiel.kaufbar_geworden.connect(func(_id: String) -> void:
		_klingel.stoss(Vector3(0, 0, 1.6))
		Klang.spiele("klingel", _tafel.global_position))

func _stellen(name: String, wo: Vector2) -> Node3D:
	var pfad := "res://assets/modelle/%s.glb" % name
	var n: Node3D
	if ResourceLoader.exists(pfad):
		n = (load(pfad) as PackedScene).instantiate()
	else:
		n = _platzhalter(name)
	var ort := Vector3(wo.x, welt.gelaende.hoehe(wo.x, wo.y), wo.y)
	n.rotation.y = atan2(Gelaende.START.x - wo.x, Gelaende.START.y - wo.y)
	add_child(n)
	ausbau.aufnehmen(n)
	_dinge.append([n, ort])
	n.position = ort
	return n

func _platzhalter(name: String) -> Node3D:
	var n := Node3D.new()
	match name:
		"huette":
			Platzhalter.teil(n, Platzhalter.kiste(6, 3.2, 3.6), Platzhalter.mat(Color("e2502f"), 0, 0.8), Vector3(0, 1.6, 0))
			Platzhalter.teil(n, Platzhalter.kiste(6.6, 0.3, 4.4), Platzhalter.mat(Color("efe3cc"), 0, 0.8), Vector3(0, 3.6, 0), Vector3(0.18, 0, 0))
		"tafel":
			Platzhalter.teil(n, Platzhalter.kiste(3.0, 2.0, 0.15), Platzhalter.mat(Color("0f5c63"), 0, 0.9), Vector3(0, 1.8, 0))
			for s: float in [-1.3, 1.3]:
				Platzhalter.teil(n, Platzhalter.kiste(0.15, 2.8, 0.15), Platzhalter.mat(Color("b0632c"), 0, 0.8), Vector3(s, 1.4, 0))
		"lagerfeuer":
			for i in 5:
				Platzhalter.teil(n, Platzhalter.zylinder(0.09, 0.12, 1.3, 6), Platzhalter.mat(Color("8a4a1e"), 0, 0.9), Vector3(0, 0.3, 0), Vector3(1.1, i * TAU / 5, 0))
	return n

func _feuer_bauen() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 34
	p.lifetime = 0.85
	p.position = Vector3(0, 0.35, 0)
	p.local_coords = true
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 9.0
	m.initial_velocity_min = 1.3
	m.initial_velocity_max = 2.5
	m.gravity = Vector3(0, 1.4, 0)
	m.scale_min = 0.55
	m.scale_max = 1.25
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.24
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.8
	m.turbulence_noise_scale = 2.4
	m.turbulence_influence_min = 0.05
	m.turbulence_influence_max = 0.14
	var k := Curve.new()
	k.add_point(Vector2(0, 0.45)); k.add_point(Vector2(0.2, 1.0)); k.add_point(Vector2(1, 0.0))
	var kt := CurveTexture.new(); kt.curve = k
	m.scale_curve = kt
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.86, 0.42, 0.95))
	g.add_point(0.35, Color(1.0, 0.5, 0.12, 0.8))
	g.set_color(g.get_point_count() - 1, Color(0.65, 0.12, 0.04, 0.0))
	var gt := GradientTexture1D.new(); gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.75, 0.95)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Effekte._weich()
	q.material = mat
	p.draw_pass_1 = q
	return p

func hindernisse() -> Array[Vector3]:
	return [Vector3(HUETTE.x, 3.0, HUETTE.y), Vector3(TAFEL.x, 0.9, TAFEL.y), Vector3(FEUER.x, 0.8, FEUER.y)]

func an_tafel(ort: Vector3, blick: Vector3) -> bool:
	var d := Vector3(TAFEL.x, ort.y, TAFEL.y) - ort
	return d.length() < 4.2 and d.normalized().dot(Vector3(blick.x, 0, blick.z).normalized()) > 0.55

func _process(dt: float) -> void:
	_uhr += dt
	for d: Array in _dinge:
		var o: Vector3 = d[1]
		(d[0] as Node3D).position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)
	_licht.light_energy = 2.2 + 0.5 * sin(_uhr * 11.0) + 0.4 * sin(_uhr * 17.3 + 1.0) + 0.25 * sin(_uhr * 31.0)
	_tafel.rotation.z = _klingel.schritt(dt).z * 0.09
	Klang.schleife("feuer", clampf(1.0 - welt.ich.position.distance_to(_licht.global_position) / 14.0, 0.0, 1.0) * 0.8)
