class_name Schlauch
extends MeshInstance3D
## Ein dicker Gummischlauch zwischen zwei Punkten: hängt durch, liegt auf, schleift nach. Beim Pumpen wandern Schlucke hindurch.

const PUNKTE := 26
const SEITEN := 10
const RADIUS := 0.085

static var _form: ArrayMesh

var _p := PackedVector3Array()
var _alt := PackedVector3Array()
var straff := 1.12                    # so viel länger als der Abstand
var _lauf := 0.0
var _radius := RADIUS

func _init(dick := RADIUS, farbe := Color.TRANSPARENT) -> void:
	if _form == null:
		_form = _bauen()
	mesh = _form
	top_level = true
	custom_aabb = AABB(Vector3(-60, -80, -60), Vector3(120, 120, 120))
	material_override = stoff()
	_radius = dick
	material_override.set_shader_parameter("dick", dick)
	if farbe.a > 0.0:
		material_override.set_shader_parameter("schmutz", 0.0)
		faerben(farbe)

## einfarbig, für Schnüre
func faerben(f: Color) -> void:
	material_override.set_shader_parameter("gummi", f)
	material_override.set_shader_parameter("streifen", f)

static func stoff() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/welt/schlauch.gdshader")
	return m

static func _bauen() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var laenge := (PUNKTE - 1) * 4                  # feiner als die Punkte, dazwischen rundet der Shader
	for i in laenge + 1:
		for k in SEITEN + 1:
			st.set_uv(Vector2(float(k) / SEITEN, float(i) / laenge))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(float(k), float(i), 0.0) * 0.001)
	for i in laenge:
		for k in SEITEN:
			var q := i * (SEITEN + 1) + k
			for e: int in [q, q + 1, q + SEITEN + 1, q + 1, q + SEITEN + 2, q + SEITEN + 1]:
				st.add_index(e)
	return st.commit()

func legen(a: Vector3, b: Vector3) -> void:
	_p.resize(PUNKTE)
	for i in PUNKTE:
		_p[i] = a.lerp(b, float(i) / (PUNKTE - 1))
	_alt = _p.duplicate()

## a und b in echter Höhe. zug = 0 bis 1
func schritt(a: Vector3, b: Vector3, g: Gelaende, zug: float, dt: float) -> void:
	dt = minf(dt, 0.04)
	var n := PUNKTE - 1
	var glied := maxf(a.distance_to(b) * straff, 0.6) / n   # der Rest steckt aufgerollt am Gürtel
	for i in range(1, n):
		var o := _p[i]
		var v := (o - _alt[i]) * 0.94
		_alt[i] = o
		_p[i] = o + v.limit_length(0.8) + Vector3.DOWN * 14.0 * dt * dt
	_p[0] = a
	_p[n] = b
	for runde in 6:
		for i in n:
			var d := _p[i + 1] - _p[i]
			var l := d.length()
			if l < 0.0001:
				continue
			var weg := d * ((l - glied) / l)
			if i == 0:
				_p[1] -= weg
			elif i == n - 1:
				_p[i] += weg
			else:
				_p[i] += weg * 0.5
				_p[i + 1] -= weg * 0.5
	for i in range(1, n):
		var o := _p[i]
		var boden := g.hoehe(o.x, o.z) + g.versatz(o.x, o.z) + _radius * 0.6
		if o.y < boden:
			_p[i].y = boden
			_alt[i] = _alt[i].lerp(_p[i], 0.4) # klebt ein wenig am Schlamm
	_lauf = fmod(_lauf + dt * (0.4 + 1.6 * zug) * float(zug > 0.01), 1000.0)
	material_override.set_shader_parameter("punkte", _p)
	material_override.set_shader_parameter("lauf", _lauf)
	material_override.set_shader_parameter("zug", zug)
