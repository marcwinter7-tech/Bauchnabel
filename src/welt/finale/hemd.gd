class_name Hemd
extends Node3D
## Brunos weißes Hemd über dem Bauch, vorn ein Spalt zwischen zwei Knöpfen, dahinter die Hochzeit.
## Unter dem Stoff ist es dunkel, Licht fällt nur durch den Spalt und den Stoff herein.

const SPALT := Vector3(-1.0, 8.0, 11.0)  # Mitte des Spalts, draußen ist -Z
const AUSBLICK_M := 62.0
## Von wo man schaut (Augen, aber auf Höhe des Spalts), wie weit das Bild gedreht und gehoben ist. Von genau dort stehen die Leute
## in der Mitte des Spalts, von anderswo verschieben sich die vorderen Ebenen.
const AUSBLICK := {"hochzeit": [Vector3(-1.0, 3.2, 11.0), 0.0, 13.0], "rocko_band": [Vector3(-5.6, 3.2, 11.0), -0.29, 6.0]}
const FALLHOEHE := 95.0
const ZELT := Vector3(51.0, 56.0, 46.0)  # so weit wölbt sich der Stoff über Bauch und Lager

var welt: Welt
var _bild := Node3D.new()
var _ausblick := Node3D.new()
var _spot := SpotLight3D.new()
var _zelt_stoff: ShaderMaterial
var _vorher: Array = []               # Sonne, Himmel, Umgebungslicht, Hintergrund
var _u := 0.0

func _ready() -> void:
	add_child(_bild)
	var h := Modelle.laden("hemd")
	h.position = SPALT
	_bild.add_child(h)
	_bild.add_child(_zelt())
	_ausblick.position = SPALT
	add_child(_ausblick)
	_spot.position = SPALT + Vector3(0, 9, -9)
	_spot.basis = Basis.looking_at(Vector3(0, -0.52, 1.0).normalized())
	_spot.light_color = Color("ffdcae")
	_spot.spot_range = 60.0
	_spot.spot_angle = 34.0
	_spot.spot_attenuation = 0.6
	add_child(_spot)
	var k := welt.kulisse
	var e := k.umgebung()
	add_to_group("hemd")
	var andere := get_tree().get_nodes_in_group("hemd").filter(func(n: Node) -> bool: return n != self) # das vom Bild davor geht gerade erst
	_vorher = (andere[0] as Hemd)._vorher if not andere.is_empty() else [k.sonne().light_energy, e.background_energy_multiplier, e.ambient_light_energy]
	licht(0.0)
	senken(1.0)

## Der übrige Stoff: ein Zelt über dem ganzen Bauch, damit nirgends der Himmel durchscheint. Maße im Netz in Metern, wie beim Hemd selbst.
func _zelt() -> MeshInstance3D:
	const NX := 48
	const NY := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in NY + 1:
		for i in NX + 1:
			var w := lerpf(-PI / 2, PI / 2, float(i) / NX)
			var h := lerpf(-0.35, PI / 2, float(j) / NY)
			st.set_uv(Vector2(12.0 + (w + PI / 2) * ZELT.x, h * ZELT.y))
			st.set_color(Color(1, 0, 0))
			st.add_vertex(Vector3(sin(w) * cos(h) * ZELT.x, sin(h) * ZELT.y, cos(w) * cos(h) * ZELT.z))
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			for q: int in [a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Zelt"
	m.mesh = st.commit()
	_zelt_stoff = Look.material("hemdstoff").duplicate()
	m.material_override = _zelt_stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = Vector3(SPALT.x, 0, SPALT.z)
	return m

## 0 = hängt noch hoch über allem, 1 = liegt über dem Bauch
func senken(u: float) -> void:
	_u = u
	_bild.position.y = (1.0 - u) * FALLHOEHE
	_bild.visible = u > 0.0
	_abdunkeln()

## Was man durch den Spalt sieht: "hochzeit" oder "rocko_band"
func dahinter(was: String) -> void:
	for n in _ausblick.get_children():
		n.queue_free()
	var da := was if ResourceLoader.exists("res://assets/texturen/%s_hinten.webp" % was) else "hochzeit"
	_ausblick.position = AUSBLICK[da][0]
	_ausblick.rotation.y = AUSBLICK[da][1]
	var hoch: float = AUSBLICK[da][2]
	var breit := 88.0 if da == "hochzeit" else 110.0
	var rund := Look.rundbild_bauen(_ausblick, da, AUSBLICK_M, breit)
	var st := SurfaceTool.new() # nur das Netz heben, sein Ursprung bleibt auf Augenhöhe
	st.append_from(rund.mesh, 0, Transform3D(Basis(), Vector3.UP * hoch))
	rund.mesh = st.commit()
	var deckel := _deckel(da, breit)
	deckel.position.y += hoch
	_ausblick.add_child(deckel)
	if da == "rocko_band": # im Sprung schaut man über den Rand des Bildes hinaus, dort ist der Saal dunkel
		_ausblick.add_child(_saal())

## Über dem Rundbild geht die Decke weiter: am Rand genau wie das Bild dort aufhört, zur Mitte hin dunkel
func _deckel(name_: String, breit: float) -> MeshInstance3D:
	const HOCH := 1.15                 # in Bildhöhen über der Bildmitte
	var m := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * AUSBLICK_M * 2.6
	q.flip_faces = true
	m.mesh = q
	m.position.y = AUSBLICK_M * deg_to_rad(breit) * 9.0 / 16.0 * HOCH
	var s := ShaderMaterial.new()
	s.shader = preload("res://src/welt/finale/saaldecke.gdshader")
	s.set_shader_parameter("hinten", load("res://assets/texturen/%s_hinten.webp" % name_))
	s.set_shader_parameter("radius", AUSBLICK_M)
	s.set_shader_parameter("breit", deg_to_rad(breit))
	s.set_shader_parameter("ab", HOCH - 0.5)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func _saal() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := CylinderMesh.new()
	q.top_radius = AUSBLICK_M + 5.0
	q.bottom_radius = AUSBLICK_M + 5.0
	q.height = 160.0
	q.flip_faces = true
	m.mesh = q
	var s := ShaderMaterial.new()
	s.shader = preload("res://src/welt/finale/saaldecke.gdshader")
	s.set_shader_parameter("farbe", Vector3(0.07, 0.05, 0.08))
	s.set_shader_parameter("saal", 1.0)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func ausblick_nah(u: float) -> void:
	for n: MeshInstance3D in _ausblick.get_children():
		(n.material_override as ShaderMaterial).set_shader_parameter("nah", u)

func licht(an: float) -> void:
	(Look.material("hemdstoff") as ShaderMaterial).set_shader_parameter("licht", lerpf(0.10, 0.85, an))
	_zelt_stoff.set_shader_parameter("licht", lerpf(0.05, 0.30, an))
	_spot.light_energy = 7.0 * an
	for n: MeshInstance3D in _ausblick.get_children():
		(n.material_override as ShaderMaterial).set_shader_parameter("hell", lerpf(0.15, 1.0, an))

func _abdunkeln() -> void:
	var zu := smoothstep(0.55, 1.0, _u)
	var k := welt.kulisse
	var e := k.umgebung()
	k.sonne().light_energy = _vorher[0] * lerpf(1.0, 0.16, zu)
	e.background_energy_multiplier = _vorher[1] * lerpf(1.0, 0.42, zu)
	e.ambient_light_energy = _vorher[2] * lerpf(1.0, 0.65, zu)

func _exit_tree() -> void:
	if get_tree().get_nodes_in_group("hemd").all(func(n: Node) -> bool: return n == self):
		senken(0.0)
