class_name Lichtshow
extends Node3D
## Lichtshow: Vier Scheinwerfer wandern durch die Falten. Ist der nächste Fund fällig, kreuzen sich zwei davon, und genau dort wühlt er
## sich aus dem Boden. Kein zusätzlicher Fund, er kommt nur mit Auftritt. Im Boxengraben sind es die Lampen der Bühne.

const KREUZT_S := 4.0
const FUND_NACH_S := 2.6
const HOCH := 15.0                    # so hoch über dem Boden hängen die Lampen
const RING_M := 11.0

var welt: Welt
var gekreuzt := 0                     # nur zum Messen
var _uhr := 0.0
var _ziel := Vector3.INF
var _seit := 0.0
var _art := ""
var _lampen: Array = []               # [Knoten, SpotLight3D, Stoff]

func _ready() -> void:
	name = "Lichtshow"

## Wo sich gerade zwei kreuzen. INF = nirgends
func ziel_im_graben() -> Vector3:
	return _ziel

func faellig() -> bool:
	return Spiel.frei("lichtshow") and _ziel == Vector3.INF

## Der Gastgeber ruft das anstelle von fund_legen.
func ankuendigen(id: String, x: float, z: float) -> void:
	_kreuzen.rpc(id, x, z)

@rpc("authority", "call_local", "reliable")
func _kreuzen(id: String, x: float, z: float) -> void:
	_ziel = Vector3(x, welt.gelaende.hoehe(x, z), z)
	_seit = 0.0
	_art = id
	gekreuzt += 1
	Klang.spiele("lampe_an", _ziel, 0.7)

func _bauen() -> void:
	for k in 4:
		var farbe := Color(Look.GRABEN_FARBEN[k])
		var kopf := Node3D.new() # leuchtet nach -Z
		var lampe := MeshInstance3D.new()
		lampe.mesh = Look.netz("boxengraben", "Kopf_%d" % k)
		lampe.rotation.x = PI * 0.5
		kopf.add_child(lampe)
		Look.einkleiden(kopf)
		var s: SpotLight3D
		if k < 2: # nur die beiden, die sich kreuzen, werfen wirklich Licht
			s = SpotLight3D.new()
			s.light_color = farbe
			s.spot_range = 24.0
			s.spot_angle = 13.0
			s.spot_attenuation = 0.7
			s.light_energy = 6.0
			kopf.add_child(s)
		var stoff := Look.material("lichtstrahl").duplicate() as ShaderMaterial
		stoff.set_shader_parameter("farbe", farbe)
		var kegel := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.height = 17.0
		c.top_radius = 0.42
		c.bottom_radius = 2.9
		c.radial_segments = 28
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		kegel.mesh = c
		kegel.material_override = stoff
		kegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kegel.position = Vector3(0, 0, -8.9)
		kegel.rotation.x = PI * 0.5
		kopf.add_child(kegel)
		add_child(kopf)
		_lampen.append([kopf, s, stoff])

func _process(dt: float) -> void:
	var sw := welt.schichtwelt
	var an := Spiel.frei("lichtshow") and sw != null
	visible = an and sw.graben == null and welt.ich.im_nabel()
	if not an:
		_ziel = Vector3.INF
		return
	_uhr += dt
	if _ziel != Vector3.INF:
		var vor := _seit
		_seit += dt
		if vor < FUND_NACH_S and _seit >= FUND_NACH_S:
			welt.effekte.zeigen("staub", _ziel)
			if Spiel.bin_gastgeber() and sw.funde.liegt == "" and not Spiel.stand.unten_offen():
				sw.fund_legen.rpc(_art, _ziel.x, _ziel.z)
		if _seit > KREUZT_S + FUND_NACH_S:
			_ziel = Vector3.INF
	if not visible:
		return
	if _lampen.is_empty():
		_bauen()
	var boden := welt.gelaende.hoehe(0.0, 0.0)
	for k in 4:
		var kopf: Node3D = _lampen[k][0]
		var a := k * TAU / 4.0 + 0.5
		kopf.position = Vector3(sin(a) * RING_M, boden + HOCH, cos(a) * RING_M)
		var ziel := Vector3(9.0 * sin(_uhr * (0.13 + 0.021 * k) + k * 1.9), boden, 9.0 * sin(_uhr * (0.097 + 0.019 * k) + k * 2.6))
		var kreuzt := _ziel != Vector3.INF and k < 2
		if kreuzt:
			ziel = _ziel
		kopf.basis = kopf.basis.slerp(Basis.looking_at((ziel - kopf.position).normalized(), Vector3.UP), minf(1.0, dt * (2.2 if kreuzt else 0.8))).orthonormalized()
		(_lampen[k][2] as ShaderMaterial).set_shader_parameter("kraft", 0.085 if kreuzt else 0.05)
