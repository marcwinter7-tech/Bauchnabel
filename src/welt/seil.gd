class_name Seil
extends MeshInstance3D
## Ein Seil zwischen zwei Punkten. Lose hängt es durch, unter Zug wird es gerade und zittert.

const TEILE := 12
const RUND := 7

var dicke := 0.075
var _netz := ArrayMesh.new()
var _zuletzt := [Vector3.INF, Vector3.INF, -1.0]
var _uhr := 0.0

func _init(stoff := "Strick") -> void:
	mesh = _netz
	material_override = Look.stoff(stoff)
	custom_aabb = AABB(Vector3(-200, -200, -200), Vector3(400, 400, 400))

## spannung 0 bis 1
func spannen(a: Vector3, b: Vector3, spannung: float, dt := 0.0) -> void:
	_uhr += dt
	if spannung < 0.5 and a.distance_to(_zuletzt[0]) + b.distance_to(_zuletzt[1]) < 0.01 and absf(spannung - _zuletzt[2]) < 0.02:
		return
	_zuletzt = [a, b, spannung]
	var bauch := lerpf(0.16, 0.0, spannung) * a.distance_to(b)
	var zittert := 0.03 * spannung * sin(_uhr * 70.0)
	var ecken := PackedVector3Array()
	var normalen := PackedVector3Array()
	var uv := PackedVector2Array()
	var stellen := PackedInt32Array()
	var lang := 0.0
	var vorher := a
	for i in TEILE + 1:
		var t := float(i) / TEILE
		var p := _punkt(a, b, t, bauch, zittert)
		var hin := (_punkt(a, b, minf(t + 0.02, 1.0), bauch, zittert) - _punkt(a, b, maxf(t - 0.02, 0.0), bauch, zittert)).normalized()
		var quer := hin.cross(Vector3.UP if absf(hin.y) < 0.95 else Vector3.RIGHT).normalized()
		var hoch := quer.cross(hin)
		lang += p.distance_to(vorher)
		vorher = p
		for k in RUND + 1:
			var w := k * TAU / RUND
			var n := quer * cos(w) + hoch * sin(w)
			ecken.append(p + n * dicke)
			normalen.append(n)
			uv.append(Vector2(float(k) / RUND, lang * 2.0))
	for i in TEILE:
		for k in RUND:
			var q := i * (RUND + 1) + k
			stellen.append_array([q, q + 1, q + RUND + 1, q + 1, q + RUND + 2, q + RUND + 1])
	var f := []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = ecken
	f[Mesh.ARRAY_NORMAL] = normalen
	f[Mesh.ARRAY_TEX_UV] = uv
	f[Mesh.ARRAY_INDEX] = stellen
	_netz.clear_surfaces()
	_netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f)

## Ein straffes Seil aus drei gedrehten Litzen, hängt vom Ursprung nach unten. Fertiges Netz für Seile, die nie durchhängen.
static func gedreht(lang: float, radius: float) -> ArrayMesh:
	const RINGS := 24
	var schlag := radius * 7.0 # so lang ist eine Windung
	var hoch := ceili(lang / schlag * 14.0)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in hoch + 1:
		var y := lang * i / hoch
		for k in RINGS + 1:
			var w := k * TAU / RINGS
			var neben := absf(wrapf(3.0 * (w - y / schlag * TAU), -PI, PI)) / 3.0 # Winkel zur Mitte der nächsten Litze
			var weit := 0.52 * cos(neben) + sqrt(maxf(0.0, 0.24 - pow(0.52 * sin(neben), 2.0)))
			s.set_color(Color(clampf(weit * 1.8 - 0.8, 0.2, 1.0), 0.5, 0.3)) # Schatten in den Rillen, siehe stoff.gdshader
			s.set_uv(Vector2(float(k) / RINGS, y * 2.0))
			s.add_vertex(Vector3(cos(w), 0, sin(w)) * radius * weit + Vector3.DOWN * y)
	for i in hoch:
		for k in RINGS:
			var q := i * (RINGS + 1) + k
			for e: int in [q, q + RINGS + 1, q + 1, q + 1, q + RINGS + 1, q + RINGS + 2]:
				s.add_index(e)
	s.generate_normals()
	return s.commit()

static func _punkt(a: Vector3, b: Vector3, t: float, bauch: float, zittert: float) -> Vector3:
	return a.lerp(b, t) + Vector3.DOWN * (bauch * 4.0 * t * (1.0 - t)) + Vector3.UP * zittert * sin(t * PI)
