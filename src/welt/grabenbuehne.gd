class_name Grabenbuehne
extends Node3D
## Alles, was im Boxengraben fest steht oder leuchtet: Bühne, Gitter, Rampe, Traverse mit vier wandernden Scheinwerfern, die Anzeige
## von 1 bis 10 und die Fans am Gitter. Je mehr Boxen spielen, desto satter das Licht. Nichts blitzt, das Licht atmet nur.

const FARBEN := [Color("ff5a3a"), Color("2fc6c0"), Color("ff4fa8"), Color("ffc24a")]
const TRAVERSE := -61.5
const FANS := [40, 300]
const GRUPPEN := 4                    # jede hüpft etwas anders
const VORN := 0.55                    # Anteil der Fans, die ganz vorn am Gitter stehen

var welt: Welt
var graben: Graben
var _uhr := 0.0
var _pegel := 0.0
var _an := 1.0                        # 0 = Stromausfall
var _lampen: Array = []               # [Kopf, SpotLight3D, Kegel]
var _kegelstoffe: Array[ShaderMaterial] = []
var _anzeige: Label3D
var _balken: Array[MeshInstance3D] = []
var _aus: StandardMaterial3D
var _ein: StandardMaterial3D
var _fans: Array[MultiMeshInstance3D] = []
var _hoch := PackedFloat32Array([0, 0, 0, 0])
var _jubelt := 0.0

func aufbauen(w: Welt, g: Graben) -> void:
	welt = w
	graben = g
	name = "Buehne"
	BoxenPlatzhalter.schlucht(self)
	BoxenPlatzhalter.traverse(self, TRAVERSE)
	for k in 4:
		var kopf := BoxenPlatzhalter.scheinwerfer(FARBEN[k])
		kopf.position = Vector3(-7.4, TRAVERSE - 0.9, -10.5 + k * 7.0)
		add_child(kopf)
		var s := SpotLight3D.new()
		s.light_color = FARBEN[k]
		s.spot_range = 26.0
		s.spot_angle = 19.0
		s.spot_attenuation = 0.7
		s.light_energy = 0.0
		kopf.add_child(s)
		var stoff := Look.material("lichtstrahl").duplicate() as ShaderMaterial
		stoff.set_shader_parameter("farbe", FARBEN[k])
		_kegelstoffe.append(stoff)
		var kegel := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.height = 15.0
		c.top_radius = 0.42
		c.bottom_radius = 3.8
		c.radial_segments = 32
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		kegel.mesh = c
		kegel.material_override = stoff
		kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kegel.position = Vector3(0, 0, -7.9)
		kegel.rotation.x = PI * 0.5
		kopf.add_child(kegel)
		_lampen.append([kopf, s, kegel])
	_anzeige_bauen()
	fans_setzen(FANS[0])

func _leuchtstoff(farbe: Color, kraft: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = farbe
	m.emission_enabled = kraft > 0.0
	m.emission = farbe
	m.emission_energy_multiplier = kraft
	m.roughness = 0.4
	return m

## Zehn Lampen an der Bühnenkante, darüber die Zahl. Wer wenig hört, sieht hier, wie laut es ist.
func _anzeige_bauen() -> void:
	_aus = _leuchtstoff(Color("2a2430"), 0.0)
	_ein = _leuchtstoff(Color("ffb648"), 1.5)
	for k in 10:
		var m := MeshInstance3D.new()
		m.mesh = BoxenPlatzhalter.kasten(0.12, 0.5 + 0.12 * k, 0.62)
		m.position = Vector3(-10.9, Boxengraben.BUEHNE + 6.2 + 0.06 * k, 3.6 - k * 0.8)
		add_child(m)
		_balken.append(m)
	var tafel := MeshInstance3D.new()
	tafel.mesh = BoxenPlatzhalter.kasten(0.2, 3.4, 10.6)
	tafel.material_override = _leuchtstoff(Color("17141c"), 0.0)
	tafel.position = Vector3(-11.1, Boxengraben.BUEHNE + 6.8, -0.9)
	add_child(tafel)
	for z: float in [-5.4, 3.6]:
		var pfosten := MeshInstance3D.new()
		pfosten.mesh = BoxenPlatzhalter.rolle(0.09, 0.09, 5.4, 10)
		pfosten.material_override = Look.stoff("Stahl")
		pfosten.position = Vector3(-11.1, Boxengraben.BUEHNE + 2.6, z)
		add_child(pfosten)
	_anzeige = Label3D.new()
	_anzeige.font_size = 160
	_anzeige.pixel_size = 0.011
	_anzeige.modulate = Color("ffc861")
	_anzeige.outline_size = 0
	_anzeige.shaded = false
	_anzeige.position = Vector3(-10.95, Boxengraben.BUEHNE + 7.75, 2.9)
	_anzeige.rotation.y = PI * 0.5
	add_child(_anzeige)
	stufe_zeigen(1)

func stufe_zeigen(n: int) -> void:
	_anzeige.text = str(n)
	for k in 10:
		_balken[k].material_override = _ein if k < n else _aus

## Der Strom ist weg: keine Lampe, keine Anzeige
func strom(da: bool) -> void:
	_an = 1.0 if da else 0.0
	_anzeige.visible = da
	for k in 10:
		_balken[k].material_override = _ein if da and k < graben.stufe else _aus

# ---------- Fans ----------

func fans_setzen(n: int) -> void:
	for mi in _fans:
		mi.queue_free()
	_fans.clear()
	var z := RandomNumberGenerator.new()
	z.seed = 40
	for g in GRUPPEN:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Look.netz("milbe_fern", "Fern_nuss")
		mm.instance_count = n / GRUPPEN
		for k in mm.instance_count:
			var vorn := z.randf() < (VORN if n > 100 else 0.8)
			var x := 7.75 + (z.randf_range(0.0, 0.5) if vorn else pow(z.randf(), 1.3) * 4.4)
			var l := sqrt(maxf(1.0, 16.6 * 16.6 - x * x))
			var p := Vector3(x, Boxengraben.TRIBUENE, z.randf_range(-l, l) if n > 100 else z.randf_range(-6.5, 6.5) + 1.0)
			if Vector2(p.x - Grabenereignisse.STECKER.x, p.z - Grabenereignisse.STECKER.z + 2.0).length() < 4.0: # da steht der Stecker
				p.z = z.randf_range(-6.0, 13.0)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -PI * 0.5 + z.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * z.randf_range(1.25, 1.65)), p))
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, Color(3.0, 0.001, z.randf(), z.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("milbe")
		mi.custom_aabb = AABB(Vector3(6, Boxengraben.TRIBUENE - 1.0, -17), Vector3(12, 4, 34))
		add_child(mi)
		_fans.append(mi)

func jubeln(s: float) -> void:
	_jubelt = maxf(_jubelt, s)

func geschlagen(nr: int) -> void:
	for g in GRUPPEN:
		if _jubelt > 0.0 or graben.stufe >= 3 and (nr + g) % maxi(1, 5 - graben.stufe / 2) == 0:
			_hoch[g] = 1.0

func _process(dt: float) -> void:
	_uhr += dt
	_jubelt = maxf(0.0, _jubelt - dt)
	_pegel = move_toward(_pegel, lerpf(0.22, 1.0, sqrt(graben.anteil())) * _an, dt * (0.5 if _an > 0.0 else 4.0))
	var atmet := 1.0 + 0.10 * sin(Klang.takt.schlag() * PI * 0.5) if Klang.takt.laeuft() else 1.0 # ein Atemzug in vier Schlägen
	var kreuz := graben.welt.lichtshow.ziel_im_graben() if graben.welt.lichtshow else Vector3.INF
	for k in 4:
		var kopf: Node3D = _lampen[k][0]
		var ziel := Vector3(1.2 + 4.0 * sin(_uhr * (0.11 + 0.023 * k) + k * 1.9), -73.0, kopf.position.z * 0.75 + 5.5 * sin(_uhr * (0.083 + 0.017 * k) + k * 2.6))
		if kreuz != Vector3.INF and k in [1, 2]:
			ziel = kreuz
		var hin := (ziel - kopf.position).normalized()
		kopf.basis = kopf.basis.slerp(Basis.looking_at(hin, Vector3.UP), minf(1.0, dt * 0.8)).orthonormalized()
		(_lampen[k][1] as SpotLight3D).light_energy = 11.0 * _pegel * atmet
		_kegelstoffe[k].set_shader_parameter("kraft", 0.13 * _pegel * atmet)
		(_lampen[k][2] as Node3D).visible = _pegel > 0.01
	for g in GRUPPEN:
		_hoch[g] = maxf(0.0, _hoch[g] - dt * 2.6)
		var t := 1.0 - _hoch[g]
		_fans[g].position.y = 0.42 * 4.0 * t * (1.0 - t)
