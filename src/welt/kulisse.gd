class_name Kulisse
extends Node3D
## Haut, Licht, Schlafzimmer und Bruno. Benutzt assets/look.gd und die Blender-Modelle, sobald sie da sind.

var welt: Welt
var _wind_zeit := 0.0
var _wind := 1.0

func aufbauen() -> void:
	if ResourceLoader.exists("res://assets/look.gd"):
		(load("res://assets/look.gd") as GDScript).call("licht_aufbauen", self)
	else:
		_licht()
	var pfad := "res://assets/modelle/bauch.glb"
	if ResourceLoader.exists(pfad):
		add_child((load(pfad) as PackedScene).instantiate())
	else:
		_haut()

func _licht() -> void:
	var sonne := DirectionalLight3D.new()
	sonne.rotation_degrees = Vector3(-32, 118, 0)
	sonne.light_color = Color("ffdcae")
	sonne.light_energy = 2.4
	sonne.shadow_enabled = true
	sonne.directional_shadow_max_distance = 90.0
	add_child(sonne)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("4d6b68")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9b8a0")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	e.glow_enabled = true
	e.glow_intensity = 0.4
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)

func _haut() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 150
	var halb := 75.0
	for j in n + 1:
		for i in n + 1:
			var x := lerpf(-halb, halb, i / float(n))
			var z := lerpf(-halb, halb, j / float(n))
			st.set_normal(welt.gelaende.normale(x, z))
			st.add_vertex(Vector3(x, welt.gelaende.hoehe(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			st.add_index(a); st.add_index(a + 1); st.add_index(a + n + 1)
			st.add_index(a + 1); st.add_index(a + n + 2); st.add_index(a + n + 1)
	var s := Shader.new()
	s.code = "shader_type spatial;\n#include \"res://src/welt/boden_welle.gdshaderinc\"\nvoid vertex() { VERTEX.y += boden_versatz(VERTEX.xz); }\nvoid fragment() { ALBEDO = vec3(0.72, 0.36, 0.24); ROUGHNESS = 0.55; }"
	var m := ShaderMaterial.new()
	m.shader = s
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)

func wind(dt: float, staerke: float) -> void:
	_wind = lerpf(_wind, staerke, 1.0 - exp(-dt * 2.0))
	_wind_zeit += dt * (0.7 + 0.3 * _wind)
	RenderingServer.global_shader_parameter_set("wind_zeit", _wind_zeit)
	RenderingServer.global_shader_parameter_set("wind_staerke", _wind)
