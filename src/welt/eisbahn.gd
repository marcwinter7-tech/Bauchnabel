class_name Eisbahn
extends Node3D
## Die Spuren der Eislawine: Schaum rauscht eine Bahn hinunter, gefriert und bleibt 20 Sekunden als Rutsche liegen.

const TEILE := 16                     # Stücke der Bahn in der Länge
const FLOCKEN := 90
const LAEUFT_S := 1.25                # so lange braucht der Schaum bis ans Ende
const HOECHSTENS := 6

class Bahn:
	var von := Vector3.ZERO
	var gier := 0.0
	var alter := 0.0
	var rest := 20.0
	var eis: MeshInstance3D
	var schaum: MultiMeshInstance3D
	var streu := PackedVector3Array()  # quer, Verspätung, Größe

var welt: Welt
var liste: Array[Bahn] = []

func legen(von: Vector3, gier: float) -> void:
	for b in liste: # auf derselben Spur: nur auffrischen
		if b.von.distance_to(von) < 1.2 and absf(wrapf(b.gier - gier, -PI, PI)) < 0.12:
			b.rest = _bleibt()
			b.alter = 0.0
			return
	if liste.size() >= HOECHSTENS:
		_weg(liste[0])
	var b := Bahn.new()
	b.von = von
	b.gier = gier
	b.rest = _bleibt()
	b.eis = MeshInstance3D.new()
	b.eis.mesh = _netz(b)
	b.eis.material_override = stoff().duplicate()
	b.eis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b.eis)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.5; s.height = 0.84; s.radial_segments = 12; s.rings = 6
	mm.mesh = s
	mm.instance_count = FLOCKEN
	b.schaum = MultiMeshInstance3D.new()
	b.schaum.multimesh = mm
	b.schaum.material_override = Schaumstrahl.stoff()
	b.schaum.custom_aabb = AABB(von - Vector3(20, 14, 20), Vector3(40, 28, 40))
	add_child(b.schaum)
	for k in FLOCKEN:
		var x := randf_range(-1.0, 1.0)
		b.streu.append(Vector3(x * _breit() * 0.5, absf(x) * 0.16 + randf() * 0.34, randf_range(0.55, 1.5) * (1.1 - 0.4 * absf(x))))
	liste.append(b)
	Klang.spiele("eislawine_start", von)

func _bleibt() -> float:
	return float(Kaugummi.zahlen(Spiel.bal)["umbau"]["eisbahn_bleibt_s"])

func _lang() -> float:
	return float(Kaugummi.zahlen(Spiel.bal)["umbau"]["bahn_laenge_m"])

func _breit() -> float:
	return float(Kaugummi.zahlen(Spiel.bal)["umbau"]["bahn_breite_m"])

static func _hin(b: Bahn) -> Vector3:
	return Vector3(-sin(b.gier), 0, -cos(b.gier))

## Punkt auf der Bahn: t längs 0 bis 1, quer in Metern
func _punkt(b: Bahn, t: float, quer: float) -> Vector3:
	var h := _hin(b)
	var p := b.von + h * (0.6 + t * _lang()) + h.cross(Vector3.UP) * quer
	var r := Vector2(p.x, p.z).length()
	if r > Gelaende.WAND - 0.4: # an der Wand läuft sie auf
		p *= Vector3((Gelaende.WAND - 0.4) / r, 1.0, (Gelaende.WAND - 0.4) / r)
	p.y = welt.gelaende.hoehe(p.x, p.z)
	return p

func _netz(b: Bahn) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quer := 6
	for i in TEILE + 1:
		for q in quer + 1:
			var t := float(i) / TEILE
			var x := (float(q) / quer - 0.5) * 2.0
			var p := _punkt(b, t, x * _breit() * 0.5 * (0.7 + 0.3 * sin(t * PI) + 0.06 * sin(t * 21.0 + x * 2.0)))
			p.y += 0.10 * (1.0 - x * x) + 0.03 # leicht gewölbt, an den Rändern läuft sie aus
			st.set_uv(Vector2(x, t))
			st.add_vertex(p)
	for i in TEILE:
		for q in quer:
			var a := i * (quer + 1) + q
			for e: int in [a, a + 1, a + quer + 1, a + 1, a + quer + 2, a + quer + 1]:
				st.add_index(e)
	st.generate_normals()
	return st.commit()

static var _eis: ShaderMaterial

static func stoff() -> ShaderMaterial:
	if _eis == null:
		_eis = ShaderMaterial.new()
		_eis.shader = load("res://src/welt/eisbahn.gdshader")
	return _eis

func _weg(b: Bahn) -> void:
	liste.erase(b)
	b.eis.queue_free()
	b.schaum.queue_free()

func _process(dt: float) -> void:
	for b: Bahn in liste.duplicate():
		b.alter += dt
		b.rest -= dt
		if b.rest <= 0.0:
			_weg(b)
			continue
		var m := b.eis.material_override as ShaderMaterial
		m.set_shader_parameter("bis", clampf((b.alter - 0.15) / LAEUFT_S, 0.0, 1.0) * 1.15)
		m.set_shader_parameter("da", clampf(b.rest / 2.5, 0.0, 1.0))
		_schaum_zeigen(b)

## Der Schaum rollt als Front voran, plustert sich auf und fällt zu Eis zusammen.
func _schaum_zeigen(b: Bahn) -> void:
	b.schaum.visible = b.alter < LAEUFT_S + 1.0
	if not b.schaum.visible:
		return
	for k in FLOCKEN:
		var s := b.streu[k]
		var t := clampf((b.alter - s.y) / LAEUFT_S, 0.0, 1.0)
		t = t * (2.0 - t) * 0.6 + t * 0.4
		var bleibt := t * (0.35 + 0.65 * fposmod(k * 0.618, 1.0)) # die Hälfte bleibt unterwegs liegen
		var p := _punkt(b, bleibt, s.x)
		var gr := s.z * smoothstep(0.0, 0.16, b.alter - s.y) * (1.0 - smoothstep(LAEUFT_S * 0.65, LAEUFT_S + 0.9, b.alter - s.y * 0.4))
		var rollt := Basis(_hin(b).cross(Vector3.UP), -b.alter * 6.0 - k)
		b.schaum.multimesh.set_instance_transform(k, Transform3D(rollt.scaled(Vector3(1.0, 0.8, 1.0) * maxf(gr, 0.001)), p + Vector3.UP * gr * 0.28))

## Steht man auf dem Eis, rutscht man. Liefert die Richtung der Bahn oder ZERO.
func unter(p: Vector3) -> Vector3:
	for b in liste:
		if b.alter < 0.5:
			continue
		var d := p - b.von
		var vorn := d.dot(_hin(b))
		if vorn > 0.4 and vorn < _lang() and absf(d.dot(_hin(b).cross(Vector3.UP))) < _breit() * 0.42:
			return _hin(b)
	return Vector3.ZERO
