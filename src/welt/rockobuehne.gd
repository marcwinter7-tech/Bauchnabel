class_name Rockobuehne
extends Node3D
## Was man bei Rocko vom Bauch aus sieht: glatte Haut, der Raum hinter der Bühne, Rocko auf dem Sofa und seine Lederjacke.
## Raum, Gesicht und Jacke sind Platzhalter, bis der Look-Thread die richtigen Modelle liefert (docs/SCHICHT-11, Abschnitt 14).

const HAUT := {"dunkel": "#7d5a49", "mitte": "#997262", "hell": "#b08a78"}
const JACKE_WEIT := 150.0             # so weit reicht jede Hälfte
const JACKE_HOCH := 0.42              # flach gewölbt
const JACKE_TIEF := -16.0             # hier liegt das Scharnier
const OFFEN := deg_to_rad(138.0)
const ZAEHNE := 90

var gesicht := RockosGesicht.new()
var _haelften: Array[Node3D] = []
var _himmel: ShaderMaterial
var _puls := 0.0

## Die Haut gehört allen Welten, darum setzt jeder Riese sie beim Aufbau neu.
static func haut_setzen(rocko: bool) -> void:
	var m: ShaderMaterial = Look.material("haut")
	for k: String in HAUT:
		m.set_shader_parameter(k, Color(HAUT[k] if rocko else Look.HAUT[k]))
	m.set_shader_parameter("struktur", 0.16 if rocko else Look.HAUT_STRUKTUR)
	m.set_shader_parameter("furchen", 0.05 if rocko else 0.30)
	m.set_shader_parameter("flecken", 0.15 if rocko else 0.5)

func aufbauen(umgebung: Environment) -> void:
	name = "Rockobuehne"
	_himmel = ShaderMaterial.new()
	_himmel.shader = load("res://src/welt/backstage.gdshader")
	umgebung.sky.sky_material = _himmel
	add_child(gesicht)
	for seite: float in [-1.0, 1.0]:
		_haelften.append(_haelfte(seite))
	jacke(1.0)

## 0 = zu, der Nabel liegt im Dunkeln. 1 = ganz offen, die Kanten liegen links und rechts am Horizont.
func jacke(offen: float) -> void:
	for k in 2:
		_haelften[k].rotation.z = OFFEN * offen * (1.0 if k == 0 else -1.0)

func _process(dt: float) -> void:
	_puls = move_toward(_puls, 0.0, dt * 1.6)
	if Klang.takt.laeuft() and Klang.takt.phase() < 0.12:
		_puls = 1.0
	_himmel.set_shader_parameter("takt", _puls)

func _haelfte(seite: float) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(seite * JACKE_WEIT, JACKE_TIEF, 0)
	add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NA := 20
	const NB := 28
	for a in NA + 1:
		for b in NB + 1:
			st.set_uv(Vector2(float(a) / NA, float(b) / NB) * Vector2(9, 18))
			st.add_vertex(_punkt(seite, float(a) / NA, float(b) / NB) - n.position)
	for a in NA:
		for b in NB:
			var q := a * (NB + 1) + b
			for e: int in [q, q + 1, q + NB + 1, q + 1, q + NB + 2, q + NB + 1]:
				st.add_index(e)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _leder()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RockoPlatzhalter.kasten(1.7, 0.8, 1.3)
	mm.instance_count = ZAEHNE
	for k in ZAEHNE:
		mm.set_instance_transform(k, Transform3D(Basis(), _punkt(seite, 1.0, (k + (0.25 if seite > 0.0 else 0.75)) / ZAEHNE) - n.position))
	var z := MultiMeshInstance3D.new()
	z.multimesh = mm
	z.material_override = Look.stoff("Messing")
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(z)
	return n

## quer 0 = am Scharnier, 1 = am Reißverschluss in der Mitte. laengs von der Brust (hinten) bis zum Gürtel (vorn)
func _punkt(seite: float, quer: float, laengs: float) -> Vector3:
	var x := cos(quer * PI * 0.5)
	var h := sin(quer * PI * 0.5)
	var l := lerpf(-1.0, 1.0, laengs)
	var schmal := sqrt(maxf(0.0, 1.0 - l * l * 0.98))
	return Vector3(seite * JACKE_WEIT * x, JACKE_TIEF + JACKE_WEIT * JACKE_HOCH * h * schmal, l * JACKE_WEIT)

static func _leder() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#5a3d39")
	m.roughness = 0.5
	m.emission_enabled = true # im Gegenlicht soll man das Leder noch erkennen
	m.emission = Color("#1a0f10")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
