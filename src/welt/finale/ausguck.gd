class_name Ausguck
extends Node3D
## Rockos Finale: Man schaut vom Nabelrand durch die offene Lederjacke hinaus in die Nacht. Draußen steht ein Rundbild oder die Straße.
## Bleibt über alle Bilder stehen, jedes stellt nur Jacke, Licht und Ausblick neu ein.

const MITTE := Vector3(-1.0, 8.0, 11.0)  # dorthin schauen alle, draußen ist -Z
const WEIT := 170.0
const BREIT_GRAD := 110.0              # so breit ist das gemalte Bild, daneben läuft es gespiegelt und unscharf weiter
const RUND_GRAD := 230.0
const HOCH := Vector2(-1.5, 2.0)      # von oben nach unten, in Bildhöhen

var welt: Welt
var offen := 1.0
var an := 0.0
var _bild: MeshInstance3D             # was gerade zu sehen ist
var _alt: MeshInstance3D              # was gerade verschwindet
var _wechsel := 1.0
var _spot := SpotLight3D.new()
var _vorher := Vector3.ZERO           # Sonne, Himmel, Umgebungslicht bei Tag
var _hell := 1.0
var _leder: Array[ShaderMaterial] = [] # Jacke, sonst liegt das bunte Bühnenlicht darauf

func _ready() -> void:
	name = "Ausguck"
	_spot.position = MITTE + Vector3(0, 9, -9)
	_spot.basis = Basis.looking_at(Vector3(0, -0.52, 1.0).normalized())
	_spot.spot_range = 70.0
	_spot.spot_angle = 40.0
	_spot.spot_attenuation = 0.6
	_spot.light_energy = 0.0
	add_child(_spot)
	var k := welt.kulisse
	_vorher = Vector3(k.sonne().light_energy, k.umgebung().background_energy_multiplier, k.umgebung().ambient_light_energy)
	k.buehne.gesicht.visible = false
	for m: MeshInstance3D in Look.netze(k.buehne):
		for i in m.get_surface_override_material_count():
			var s := m.get_active_material(i) as ShaderMaterial
			if s and s.shader.resource_path.ends_with("jackenleder.gdshader") and not s in _leder:
				_leder.append(s)
	jacke(0.0)
	licht(0.0)

## 0 = zu bis zum Kinn, 1 = ganz offen
func jacke(auf: float) -> void:
	offen = auf
	welt.kulisse.buehne.jacke(auf)

## Wie viel Licht von draußen hereinfällt, und in welcher Farbe
func licht(kraft: float, farbe := Color("ffd9a6")) -> void:
	an = kraft
	_spot.light_color = farbe
	_spot.light_energy = 6.0 * kraft
	for s in _leder:
		s.set_shader_parameter("licht_a", farbe * 0.28 * kraft)
		s.set_shader_parameter("licht_b", farbe * 0.18 * kraft)
	var k := welt.kulisse
	k.sonne().light_energy = _vorher.x * (0.05 + 0.16 * kraft)
	k.umgebung().background_energy_multiplier = _vorher.y * 0.12
	var e := k.umgebung() # der Himmel ist hier dunkel, darum kommt das Streulicht aus dem Raum
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = farbe.lerp(Color("8f96d0"), 0.35)
	e.ambient_light_energy = 0.10 + 0.55 * kraft

## Ein gemaltes Rundbild hinstellen. ueber = Sekunden, in denen es das alte ablöst
func rundbild(was: String, ueber := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = "Rundbild"
	n.mesh = _netz()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ebenen := {"rausch": load(Look.T + "rausch3d.res")}
	for e: String in ["hinten", "mitte", "vorn"]:
		ebenen[e] = load(Look.T + "%s_%s.webp" % [was, e])
	n.material_override = Look.shader_material("rundbild", ebenen)
	return hinstellen(n, ueber)

## Ein Stück Zylinder ringsum, hinter der Jacke, damit nirgends ein Bildrand zu sehen ist
func _netz() -> ArrayMesh:
	const N := 72
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hoch := WEIT * deg_to_rad(BREIT_GRAD) * 9.0 / 16.0
	for j in 2:
		for i in N + 1:
			var w := deg_to_rad(RUND_GRAD) * (float(i) / N - 0.5)
			var v := HOCH.x if j == 1 else HOCH.y
			st.set_uv(Vector2(w / deg_to_rad(BREIT_GRAD) + 0.5, v))
			st.add_vertex(Vector3(sin(w) * WEIT, (0.5 - v) * hoch, -cos(w) * WEIT))
	for i in N:
		for q: int in [i, i + N + 1, i + 1, i + 1, i + N + 1, i + N + 2]:
			st.add_index(q)
	return st.commit()

func hinstellen(n: MeshInstance3D, ueber := 0.0) -> MeshInstance3D:
	if _alt:
		_alt.queue_free()
	_alt = _bild
	_bild = n
	n.position = MITTE
	add_child(n)
	_wechsel = 0.0 if ueber > 0.0 else 1.0
	if ueber > 0.0:
		create_tween().tween_property(self, "_wechsel", 1.0, ueber)
	return n

func helligkeit(h: float) -> void:
	_hell = h

func stoff() -> ShaderMaterial:
	return _bild.material_override as ShaderMaterial if _bild else null

func _exit_tree() -> void:
	for s in _leder:
		s.set_shader_parameter("licht_a", null)
		s.set_shader_parameter("licht_b", null)

func _process(_dt: float) -> void:
	if _bild:
		stoff().set_shader_parameter("hell", _hell * smoothstep(0.5, 1.0, _wechsel))
		_bild.visible = _wechsel > 0.5
	if _alt:
		(_alt.material_override as ShaderMaterial).set_shader_parameter("hell", _hell * (1.0 - smoothstep(0.0, 0.5, _wechsel)))
		_alt.visible = _wechsel <= 0.5
		if _wechsel >= 1.0:
			_alt.queue_free()
			_alt = null

## Alles wieder wie am Tag. Nur nötig, wenn die Welt danach nicht neu gebaut wird.
func abbauen() -> void:
	var k := welt.kulisse
	k.sonne().light_energy = _vorher.x
	k.umgebung().background_energy_multiplier = _vorher.y
	k.umgebung().ambient_light_energy = _vorher.z
	k.umgebung().ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	jacke(1.0)
	queue_free()
