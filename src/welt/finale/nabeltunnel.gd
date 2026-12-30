class_name Nabeltunnel
extends Node3D
## Rockos Nabel, wenn er steht: ein liegender Gang, durch den man an allen sechs Schichten vorbei hinauspurzelt.
## Nur Kulisse. x läuft im Gang nach vorn, 0 ist tief unten bei den Waben, LANG ist der Nabelrand.

const JE := 25.0                      # Meter je Schicht
const LANG := 6 * JE
const WEITE := 7.5
const RINGE := 150
const SEITEN := 56
const LICHT := [Color("ffc863"), Color("ff9ed0"), Color("ff7d4a"), Color("cfe4ff"), Color("b57bff"), Color("ffb08a")]

var _lichter: Array[OmniLight3D] = []
var _strahler: Array[SpotLight3D] = []
var _boxen: Array[Node3D] = []
var _ring: Node3D
var _kugel: Node3D
var _uhr := 0.0
var _klang_ring := false

func _ready() -> void:
	name = "Nabeltunnel"
	_haut()
	for k in 6:
		var l := OmniLight3D.new()
		l.light_color = LICHT[k]
		l.light_energy = 3.4
		l.omni_range = 19.0
		l.position = ort((k + 0.5) * JE, PI, 2.6)
		add_child(l)
		_lichter.append(l)
	_waben()
	_festival()
	_boxengraben()
	_piercingring()
	_glitzermoor()
	_haarwald()

## Die Mitte des Gangs: Er schlängelt sich, damit man nie bis zum Ende sieht.
static func mitte(x: float) -> Vector3:
	return Vector3(sin(x * 0.052) * 7.0, sin(x * 0.037 + 1.0) * 4.0 + x * 0.05, -x)

static func weite(x: float) -> float:
	return WEITE + 0.8 * sin(x * 0.33) + 0.5 * sin(x * 0.81 + 2.0) - 1.3 * exp(-pow(fposmod(x + JE * 0.5, JE) - JE * 0.5, 2.0) / 5.0)

## Ein Platz im Gang. winkel 0 = unten, hoch = Meter von der Wand nach innen
static func ort(x: float, winkel: float, hoch := 0.0) -> Vector3:
	var r := weite(x) - hoch
	return mitte(x) + Vector3(sin(winkel) * r, -cos(winkel) * r, 0)

## Lage für etwas, das an der Wand steht und nach innen zeigt
static func lage(x: float, winkel: float, gross := 1.0, dreh := 0.0, versenkt := 0.0) -> Transform3D:
	var auf := Vector3(-sin(winkel), cos(winkel), 0)
	var b := Basis(Vector3(cos(winkel), sin(winkel), 0), auf, Vector3.BACK) * Basis(Vector3.UP, dreh)
	return Transform3D(b.scaled_local(Vector3.ONE * gross), ort(x, winkel, -versenkt))

func _haut() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for i in RINGE + 1:
		var x := -6.0 + (LANG + 12.0) * i / RINGE
		for j in SEITEN + 1:
			var w := TAU * j / SEITEN
			var falte := 0.35 * sin(x * 1.1 + 2.0 * sin(w * 2.0)) + 0.16 * sin(x * 2.7 + w * 3.0)
			st.set_uv(Vector2(w / TAU, x * 0.05))
			st.add_vertex(ort(x, w, falte))
	for i in RINGE:
		for j in SEITEN:
			var a := i * (SEITEN + 1) + j
			for q: int in [a, a + SEITEN + 1, a + 1, a + 1, a + SEITEN + 1, a + SEITEN + 2]: # von innen zu sehen
				st.add_index(q)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.name = "Haut"
	m.mesh = st.commit()
	m.material_override = Look.material("saeule")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	_deckel()

## Hinten glüht der Honig, vorn sieht man durch die offene Jacke in die Nacht. Beides verschließt den Gang, dahinter liegt nichts.
func _deckel() -> void:
	var g := Gradient.new()
	g.colors = [Color("ffb84a"), Color("9a5520"), Color("3a1606")]
	g.offsets = [0.0, 0.42, 1.0]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.disable_fog = true
	s.albedo_texture = t
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 22.0
	RockoPlatzhalter.eigen(self, q, s, mitte(-5.5))
	var nacht := ShaderMaterial.new()
	nacht.shader = preload("res://src/welt/finale/nabelausgang.gdshader")
	var weit := QuadMesh.new()
	weit.size = Vector2.ONE * 170.0
	RockoPlatzhalter.eigen(self, weit, nacht, mitte(LANG) + Vector3(0, -2.0, -34.0))

func _z(saat: int) -> RandomNumberGenerator:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	return z

func _viele(netz: Mesh, stoff: Material, lagen: Array[Transform3D], daten := Callable()) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz
	mm.instance_count = lagen.size()
	for k in lagen.size():
		mm.set_instance_transform(k, lagen[k])
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, daten.call(k) if daten.is_valid() else Color(0, 0, randf(), randf()))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

# ---------- Die sechs Schichten, von innen nach außen ----------

func _waben() -> void:
	var z := _z(16)
	for form in WurmPlatzhalter.FORMEN:
		var l: Array[Transform3D] = []
		for k in 16:
			l.append(lage(z.randf_range(1.0, JE - 1.5), z.randf_range(0.7, TAU - 0.7), z.randf_range(1.6, 2.8), z.randf() * TAU, 0.2))
		_viele(WurmPlatzhalter.wabe(form), Look.material("klangwabe"), l)

func _festival() -> void:
	var z := _z(15)
	for k in 5:
		var n := Modelle.laden("lampions")
		add_child(n)
		n.transform = Transform3D(Basis(Vector3.UP, z.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * 1.5), mitte(JE + 3.0 + k * 4.6) + Vector3(0, 2.4 - weite(JE + 3.0 + k * 4.6), 0)) # die Stangen stecken links und rechts in der Wand
	for k in 6:
		var zelt := Modelle.laden("zelt")
		add_child(zelt)
		zelt.transform = lage(JE + 2.5 + k * 4.0, (1.15 if k % 2 else -1.15) + z.randf_range(-0.2, 0.2), 0.8, z.randf() * TAU, 0.3)
	for k in 4:
		var s := SpotLight3D.new()
		s.light_color = [Color("ff5fa8"), Color("5fd0ff"), Color("ffd45f"), Color("8fff9a")][k]
		s.light_energy = 14.0
		s.spot_range = 22.0
		s.spot_angle = 15.0
		s.position = mitte(JE + 4.0 + k * 5.5) + Vector3(0, 4.4, 0)
		add_child(s)
		_strahler.append(s)

func _boxengraben() -> void:
	var z := _z(14)
	for k in 12:
		var b := Modelle.laden("verstaerkerbox")
		add_child(b)
		var w := PI * 0.32 + PI * 1.36 * fposmod(k * 0.618, 1.0)
		b.transform = lage(2.0 * JE + 2.0 + k * 1.85, w, z.randf_range(1.0, 1.5), z.randf_range(-0.3, 0.3), 0.3)
		b.set_meta("lage", b.transform)
		_boxen.append(b)

func _piercingring() -> void:
	_ring = Node3D.new()
	_ring.position = mitte(3.5 * JE)
	add_child(_ring)
	var stahl := Look.stoff("Stahl")
	RockoPlatzhalter.eigen(_ring, RockoPlatzhalter.reif(5.6, 0.85), stahl, Vector3.ZERO, Vector3(PI / 2, 0, 0))
	RockoPlatzhalter.eigen(_ring, RockoPlatzhalter.kugel(1.25), stahl, Vector3(0, 5.6, 0))
	var z := _z(13)
	for k in 26:
		var kugel := RockoPlatzhalter.eigen(self, RockoPlatzhalter.kugel(z.randf_range(0.18, 0.5)), stahl)
		kugel.transform = lage(3.0 * JE + z.randf_range(1.5, JE - 1.5), z.randf_range(0.8, TAU - 0.8), 1.0, 0.0, -0.1)

func _glitzermoor() -> void:
	_kugel = RockoPlatzhalter.eigen(self, RockoPlatzhalter.spiegelkugel(1.7, 16), Look.stoff("Stahl"), mitte(4.5 * JE) + Vector3(0, 2.6, 0))
	var z := _z(12)
	var netz := RockoPlatzhalter.kugel(0.09)
	for f: Color in [Color("ff6ad5"), Color("8a5cff"), Color("5ce1ff"), Color("ffd76a")]:
		var l: Array[Transform3D] = []
		for k in 70:
			l.append(lage(4.0 * JE + z.randf_range(0.5, JE - 0.5), z.randf() * TAU, z.randf_range(0.6, 2.2), 0.0, -0.02))
		_viele(netz, WurmPlatzhalter.farbstoff(f, 0.2, 1.6), l)

func _haarwald() -> void:
	var z := _z(11)
	for k in 4:
		var l: Array[Transform3D] = []
		for i in 11:
			l.append(lage(5.0 * JE + z.randf_range(1.0, JE + 3.0), z.randf_range(0.75, TAU - 0.75), z.randf_range(2.2, 4.2), z.randf() * TAU, 0.15))
		_viele(Look.netz("gestein_stachelhaar", "StachelhaarNah%d" % k), Look.material("stachelhaar"), l)
	for k in 7:
		var w := Modelle.laden("lockenwickler")
		for n in 3:
			(w.find_child("Wickler_%d" % n, true, false) as Node3D).visible = n == k % 3
		add_child(w)
		w.transform = lage(5.0 * JE + 2.0 + k * 3.3, 1.0 + k * 0.75, 2.4, z.randf() * TAU, -0.6)

# ---------- Bewegung ----------

## x = wo der eigene Spieler gerade ist
func bewegen(dt: float, x: float) -> void:
	_uhr += dt
	for k in _strahler.size():
		var s := _strahler[k]
		s.basis = Basis.from_euler(Vector3(-PI / 2 + 0.7 * sin(_uhr * 1.1 + k * 1.7), 0, 0.8 * sin(_uhr * 0.8 + k)))
	for b in _boxen:
		b.transform = (b.get_meta("lage") as Transform3D).scaled_local(Vector3.ONE * (1.0 + 0.05 * sin(_uhr * 18.0) * exp(-fposmod(_uhr, 0.54) * 7.0)))
	_kugel.rotation.y = _uhr * 0.8
	_ring.rotation.z = 0.05 * sin(_uhr * 1.6)
	if x > 3.5 * JE and not _klang_ring: # beim Durchlaufen schlägt er einmal ganz leise an
		_klang_ring = true
		Klang.spiele("ring_brummt_2", _ring.global_position, 1.0, 0.45)
		create_tween().tween_property(_ring, "scale", Vector3.ONE, 1.2).from(Vector3.ONE * 1.06).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Klang.schleife("wabe_summt", 0.5 * (1.0 - smoothstep(0.5 * JE, 1.3 * JE, x)))
	Klang.schleife("publikum", 0.4 * smoothstep(0.8 * JE, 1.4 * JE, x) * (1.0 - smoothstep(1.9 * JE, 2.4 * JE, x)))
	Klang.schleife("lampe_summt", 0.8 * smoothstep(1.8 * JE, 2.3 * JE, x) * (1.0 - smoothstep(2.9 * JE, 3.4 * JE, x)), 0.7)

func _exit_tree() -> void:
	for n: String in ["wabe_summt", "publikum", "lampe_summt"]:
		Klang.schleife(n, 0.0)
