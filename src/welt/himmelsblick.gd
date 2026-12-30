class_name Himmelsblick
extends Node3D
## Was man in Schicht 19 ringsum sieht: Wolkendecke mit Lücke, ferne Wolken, der Saum der Insel, Sonnenstrahl. Läuft vom Mittag
## zum Abend und wird dunkel, wenn der Amboss kommt. Sobald man unter der Decke ist, verschwindet der Bauch darüber.

const FERN := 120
const SAUM := 40
## Kleine Wolkenbänke zum Landen: x, y, z, Halbmesser
const BAENKE: Array[Vector4] = [Vector4(24, -74, 12, 5.5), Vector4(-27, -71, -8, 6.0), Vector4(6, -66, -31, 6.5), Vector4(-14, -61, 27, 5.5), Vector4(36, -62, -14, 7.0), Vector4(-41, -77, 14, 7.0), Vector4(21, -80, 33, 6.0), Vector4(-25, -82, -33, 6.5)]

var welt: Welt
var tag := 0.0
var dunkel := 0.0                     # stellt der Amboss
var unten := 0.0                      # 0 im Schacht, 1 unter der Decke
var _saum: MultiMeshInstance3D
var _saumhoehe := PackedFloat32Array()
var _strahl: MeshInstance3D
var _dichter: MeshInstance3D          # Einstellung "Dichter Boden"
var _war := [-1.0, -1.0]
var _uhr := 0.0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Himmelsblick"
	var decke := MeshInstance3D.new()
	decke.mesh = _ring(15.0, 420.0)
	decke.material_override = WolkenPlatzhalter.deckenstoff()
	decke.position.y = Gelaende.DECKE
	decke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(decke)
	var z := RandomNumberGenerator.new()
	z.seed = 1919
	var nah := []
	var fern := []
	for k in FERN:
		var a := z.randf() * TAU
		var r := lerpf(75.0, 320.0, pow(z.randf(), 0.8))
		var g := z.randf_range(10.0, 26.0) * lerpf(0.8, 2.2, r / 320.0)
		var y := z.randf_range(-112.0, -56.0) - r * 0.08
		var t := Transform3D(Basis(Vector3.UP, z.randf() * TAU).scaled(Vector3(g * z.randf_range(1.0, 1.7), g * z.randf_range(0.7, 1.1), g)), Vector3(sin(a) * r, y, cos(a) * r))
		(nah if k % 3 else fern).append([t, 0.94, 0.0])
	for q in 6: # in Tortenstücken, damit wegfällt, was hinter einem liegt
		for f: Array in [["BankFern2", nah], ["GewitterFern1", fern]]:
			var stueck: Array = f[1].filter(func(e: Array) -> bool: return int(fposmod(atan2(e[0].origin.x, e[0].origin.z), TAU) / TAU * 6.0) == q)
			if not stueck.is_empty():
				add_child(WolkenPlatzhalter.feld(f[0], stueck))
	var feste := []
	for b in BAENKE:
		feste.append([Transform3D(Basis(Vector3.UP, b.x).scaled(Vector3(b.w * 2.1, b.w * 1.5, b.w * 2.8)), Vector3(b.x, b.y - b.w * 0.22, b.z)), 1.0, 0.0])
	for k in 9: # der Bauch der Insel
		var a := k * 2.4
		var r := 11.0 * sqrt(k / 9.0)
		feste.append([Transform3D(Basis(Vector3.UP, a).scaled(Vector3(17, 32 - r, 17)), Vector3(sin(a) * r, -95.4 + r * 0.20, cos(a) * r)), 0.93, 0.0])
	add_child(WolkenPlatzhalter.feld("BankNah1", feste))
	var rand := []
	for k in SAUM:
		rand.append([Transform3D.IDENTITY, 1.0, 0.0])
		_saumhoehe.append(NAN)
	_saum = WolkenPlatzhalter.feld("WatteNah1", rand)
	_saum.custom_aabb = AABB(Vector3(-24, -110, -24), Vector3(48, 50, 48))
	add_child(_saum)
	_strahl = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 13.0
	c.bottom_radius = 17.0
	c.height = 74.0
	c.radial_segments = 48
	c.cap_top = false
	c.cap_bottom = false
	_strahl.mesh = c
	_strahl.material_override = Look.material("lichtstrahl")
	_strahl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strahl)
	_dichter = MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * 700.0
	_dichter.mesh = p
	_dichter.position.y = -100.5
	_dichter.material_override = WolkenPlatzhalter.dunststoff()
	_dichter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dichter)
	_saum_legen(1.0)

static func _ring(innen: float, aussen: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radien := [innen, 22.0, 40.0, 90.0, aussen]
	for q in radien.size() - 1:
		for i in 72:
			var e := []
			for s in 4:
				var a := TAU * (i + s % 2) / 72.0
				e.append(Vector3(sin(a), 0, cos(a)) * radien[q + s / 2])
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.set_normal(Vector3.DOWN)
				st.add_vertex(e[k])
	return st.commit()

## Oberkante einer Bank an dieser Stelle, -INF daneben
static func bank_hoehe(x: float, z: float) -> float:
	var h := -INF
	for b in BAENKE:
		var d := Vector2(x - b.x, z - b.z).length() / b.w
		if d < 0.95:
			h = maxf(h, b.y + b.w * 0.07 - b.w * 0.22 * d * d)
	return h

func _saum_legen(anteil: float) -> void:
	for k in SAUM:
		var a := k * TAU / SAUM
		var hin := Vector3(sin(a), 0, cos(a))
		var h := welt.schichtwelt.masse.hoehe(hin.x * 16.2, hin.z * 16.2)
		if absf(h - _saumhoehe[k]) < 0.02:
			continue
		_saumhoehe[k] = h if is_nan(_saumhoehe[k]) else lerpf(_saumhoehe[k], h, anteil)
		var g := 4.6 + 1.3 * sin(k * 2.7)
		_saum.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.9).scaled(Vector3(g * 1.15, g * 0.95, g)), hin * (18.0 + 0.7 * sin(k * 4.1)) + Vector3.UP * (_saumhoehe[k] - g * 0.24)))

func _process(dt: float) -> void:
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.2
		_saum_legen(0.4)
	var k := get_viewport().get_camera_3d()
	if k == null:
		return
	var y := k.global_position.y
	unten = clampf((-14.0 - y) / (-14.0 - Gelaende.DECKE - 1.0), 0.0, 1.0)
	var soll := smoothstep(0.04, 0.52, Spiel.stand.anteil(Spiel.bal)) if not Spiel.stand.unten_offen() else 1.0
	tag = move_toward(tag, soll, dt * 0.05) if _war[0] >= 0.0 else soll
	var himmel := welt.kulisse.stoff._himmel if welt.kulisse.stoff else null
	if himmel:
		himmel.set_shader_parameter("weite", unten)
	if absf(tag - _war[0]) + absf(dunkel - _war[1]) > 0.001:
		_war = [tag, dunkel]
		WolkenPlatzhalter.wetter(tag, dunkel, himmel)
	welt.kulisse.landschaft_zeigen(y > Gelaende.DECKE)
	_strahl.visible = y < Gelaende.DECKE
	if _strahl.visible:
		var hin: Vector3 = Look.RIESEN["groesster"]["richtung"]
		_strahl.basis = Basis(Quaternion(Vector3.DOWN, hin.normalized()))
		_strahl.position = Vector3(0, Gelaende.DECKE + 4.0, 0) + hin.normalized() * 37.0
		Look.material("lichtstrahl").set_shader_parameter("farbe", Color("#fff2d8").lerp(Color("#ffb27a"), tag))
		Look.material("lichtstrahl").set_shader_parameter("kraft", 0.10 * (1.0 - dunkel))
	_dichter.visible = Einstellungen.hole("dichter_boden") and y < Gelaende.DECKE

func _exit_tree() -> void:
	if welt and is_instance_valid(welt.kulisse):
		welt.kulisse.landschaft_zeigen(true)
		if welt.kulisse.stoff:
			welt.kulisse.stoff._himmel.set_shader_parameter("weite", 0.0)
