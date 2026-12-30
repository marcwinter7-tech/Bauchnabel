class_name RockosGesicht
extends MeshInstance3D
## Bewegt Rockos Gesicht im Rundbild "backstage". Wie bei Bruno: ein Stück Kuppel folgt der Kamera und liegt genau vor dem gemalten Kopf.
## Von aussen: pose(name), zucken(staerke), schlag(staerke) auf jeden Takt, takt (0 bis 1) für das Bühnenlicht.

const WEIT := 820.0
## grinst, singt, nase: Bilder aus Blender. schnarch: Lippen flattern. atem: wie tief er atmet. nicken: wie stark er im Takt wippt
const POSEN := {
	"schlaeft": {"schnarch": 1.0, "atem": 1.0},
	"zuckt": {"nase": 0.35, "brauen": 0.45, "atem": 0.5},
	"grinst": {"grinst": 1.0, "brauen": 0.3, "atem": 0.6, "nicken": 0.5},
	"singt": {"singt": 1.0, "brauen": 0.8, "atem": 0.2, "nicken": 1.0, "neigen": 3.0},
	"nase_auf": {"nase": 1.0, "brauen": 0.6, "atem": 0.3},
	"greift_gitarre": {"nase": 0.8, "brauen": 0.6, "atem": 0.4, "gitarre": 1.0},
	"haa": {"singt": 0.75, "brauen": 0.8, "gitarre": 1.0, "heben": 0.6},
	"haaa": {"singt": 1.0, "brauen": 1.0, "gitarre": 1.0, "heben": 1.3},
	"niest": {"niest": 1.0, "ohne": 1.0, "gitarre": 1.0, "heben": -0.7},
	"schlaeft_ohne": {"ohne": 1.0, "schnarch": 1.0, "atem": 1.0},
}
## Dieselben Namen wie bei Bruno, damit der Große Nieser (niesanfall.gd) bei beiden gleich läuft
const WIE_BRUNO := {"ruhe": "schlaeft", "kitzel": "zuckt", "ha": "greift_gitarre", "tschi": "niest", "danach": "schlaeft_ohne", "laecheln": "grinst"}
const NASE_HOEHE := deg_to_rad(19.3)

## Für die Klänge: teil 1 "Haaa...", 2 "HAAAA...", 3 "TSCHIIII!", 4 schläft wieder
signal nieser(teil: int)

var takt := 0.0
var _gitarre: MeshInstance3D
var _saiten := 0.0
var _brille: Node3D
var _flug := -1.0
var _ablauf := -1.0
var _soll: Dictionary = POSEN["schlaeft"]
var _werte := {"grinst": 0.0, "singt": 0.0, "nase": 0.0, "brauen": 0.0, "schnarch": 0.0, "atem": 0.0, "nicken": 0.0, "neigen": 0.0, "niest": 0.0, "ohne": 0.0, "gitarre": 0.0, "heben": 0.0}
var _tempo := {}
var _haerte := 60.0
var _uhr := 0.0
var _stoss := 0.0
var _wipp := 0.0
var _wipptempo := 0.0

static func richtung() -> Vector3:
	return Vector3(0.0, sin(NASE_HOEHE), -cos(NASE_HOEHE))

func _ready() -> void:
	mesh = _kuppel()
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/welt/rockos_gesicht.gdshader")
	m.set_shader_parameter("zimmer", load("res://assets/texturen/backstage.webp"))
	for n: String in ["grinst", "singt", "nase", "niest", "ohne"]:
		m.set_shader_parameter(n + "_bild", load("res://assets/texturen/rocko_%s.webp" % n))
	material_override = m
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 400.0
	_gitarre = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 3.0) * 250.0
	_gitarre.mesh = q
	var g := ShaderMaterial.new()
	g.shader = preload("res://src/welt/rockos_gitarre.gdshader")
	g.set_shader_parameter("bild", load("res://assets/texturen/rocko_gitarre.webp"))
	_gitarre.material_override = g
	_gitarre.cast_shadow = SHADOW_CASTING_SETTING_OFF
	_gitarre.visible = false
	add_child(_gitarre)

func _kuppel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 32
	const NY := 32
	for j in NY + 1:
		for i in NX + 1:
			var a := deg_to_rad(lerpf(-22.0, 22.0, float(i) / NX))
			var h := deg_to_rad(lerpf(-1.0, 44.0, float(j) / NY))
			st.add_vertex(Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h)) * WEIT)
	for j in NY:
		for i in NX:
			var q := j * (NX + 1) + i
			for e: int in [q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1]:
				st.add_index(e)
	return st.commit()

## haerte: wie schnell das Gesicht dorthin schnappt (Bruno nutzt dieselben Werte)
func pose(name: String, haerte := 60.0, zittern := 0.0) -> void:
	if name in ["haa", "haaa"] and zittern > 0.0: # beim Ausholen fährt er in die Saiten
		_saiten = 1.0 + 0.5 * zittern
	if name == "tschi":
		_wipptempo = -11.0
		_saiten = 2.0
		brille_fliegt()
	_soll = POSEN[WIE_BRUNO.get(name, name)]
	_haerte = minf(haerte, 520.0)

## Kurzes Zucken der Nase nach links oder rechts
func zucken(staerke: float) -> void:
	_stoss = staerke

## Auf jeden Schlag rufen: der Kopf wippt, die Stachelhaare federn nach
func schlag(staerke := 1.0) -> void:
	_wipptempo += staerke * 7.0

## Sofort in der Pose stehen, ohne Übergang (für Bilder und nach dem Laden)
func setzen(name: String) -> void:
	pose(name)
	for w: String in _werte:
		_werte[w] = float(_soll.get(w, 0.0))
		_tempo[w] = 0.0

## Der ganze Große Nieser: Nase kräuselt sich, er greift im Schlaf zur Gitarre, zwei Akkorde, dann fliegt die Sonnenbrille davon. Dauert etwa 9 s, meldet sich über das Signal nieser
func niesen() -> void:
	_ablauf = 0.0
	pose("greift_gitarre", 22.0)
	zucken(1.4)

func _nieser_ablauf(dt: float) -> void:
	if _ablauf < 0.0:
		return
	var vor := _ablauf
	_ablauf += dt
	var um := func(t: float) -> bool: return vor < t and _ablauf >= t
	if um.call(0.9): zucken(1.8)
	if um.call(2.0):
		pose("haa", 26.0)
		_saiten = 1.0
		nieser.emit(1)
	if um.call(3.7):
		pose("haaa", 34.0)
		_saiten = 1.5
		nieser.emit(2)
	if um.call(5.4):
		pose("niest", 520.0)
		_wipptempo = -11.0
		_saiten = 2.0
		brille_fliegt()
		nieser.emit(3)
	if um.call(6.5): pose("schlaeft_ohne", 14.0)
	if um.call(9.0):
		_ablauf = -1.0
		nieser.emit(4)

## Die Sonnenbrille löst sich genau dort, wo sie gemalt ist, und trudelt über uns hinweg
func brille_fliegt() -> void:
	if _brille:
		_brille.queue_free()
	_brille = (load("res://assets/modelle/rocko_brille.glb") as PackedScene).instantiate()
	Look.einkleiden(_brille)
	add_child(_brille)
	_flug = 0.0
	_brille_setzen()

func _brille_setzen() -> void:
	const FERN := 62.0
	var h := deg_to_rad(23.0)
	var t := _flug
	var weg := 1.0 - exp(-t * 2.2)
	_brille.position = Vector3(26.0 * t * t * 0.55 + 7.0 * weg, sin(h) * FERN + 30.0 * t - 5.0 * t * t, -cos(h) * FERN + 34.0 * t)
	_brille.basis = Basis.from_euler(Vector3(-h * exp(-t * 6.0) - 3.6 * t, 0.9 * t, 2.3 * t)).scaled(Vector3.ONE * 27.2)
	if t > 3.2:
		_brille.queue_free()
		_brille = null
		_flug = -1.0

func _process(dt: float) -> void:
	if not visible:
		return
	_nieser_ablauf(dt)
	if _flug >= 0.0:
		_flug += dt
		_brille_setzen()
	var k := get_viewport().get_camera_3d()
	if k:
		global_position = k.global_position
	_uhr += dt
	_stoss = move_toward(_stoss, 0.0, dt * 5.0 * maxf(0.4, absf(_stoss)))
	var rest := minf(dt, 0.1)
	while rest > 0.0:
		var t := minf(rest, 0.01)
		rest -= t
		for w: String in _werte:
			var v: float = _tempo.get(w, 0.0)
			v += ((float(_soll.get(w, 0.0)) - float(_werte[w])) * _haerte - v * 1.5 * sqrt(_haerte)) * t
			_tempo[w] = v
			_werte[w] = float(_werte[w]) + v * t
		_wipptempo += (-_wipp * 130.0 - _wipptempo * 9.0) * t
		_wipp += _wipptempo * t
	# Atmen: ruhig ein, etwas schneller aus, beim Ausatmen flattern die Lippen
	var p := fposmod(_uhr / 4.6, 1.0)
	var atem := -cos(p / 0.55 * PI) if p < 0.55 else cos((p - 0.55) / 0.45 * PI)
	var aus := smoothstep(0.58, 0.66, p) * (1.0 - smoothstep(0.84, 0.96, p))
	var m := material_override as ShaderMaterial
	for w: String in ["grinst", "singt", "nase", "niest", "ohne"]:
		m.set_shader_parameter(w, clampf(float(_werte[w]), 0.0, 1.0))
	m.set_shader_parameter("brauen", float(_werte["brauen"]))
	m.set_shader_parameter("atem", atem * float(_werte["atem"]))
	m.set_shader_parameter("schnarch", aus * float(_werte["schnarch"]))
	m.set_shader_parameter("zucken", sin(_uhr * 26.0) * _stoss)
	m.set_shader_parameter("nicken", _wipp * 2.2 * maxf(float(_werte["nicken"]), float(_werte["niest"])) + float(_werte["heben"]))
	m.set_shader_parameter("neigen", sin(_uhr * 0.9) * float(_werte["neigen"]))
	m.set_shader_parameter("stachel", _wipptempo * 0.10 * float(_werte["nicken"]))
	m.set_shader_parameter("takt", takt)
	_saiten = move_toward(_saiten, 0.0, dt * 0.7)
	var gi := float(_werte["gitarre"])
	_gitarre.visible = gi > 0.004
	if _gitarre.visible:
		var a := deg_to_rad(lerpf(-29.0, -24.5, gi))
		var hoch := deg_to_rad(lerpf(-34.0, 9.0, gi) + 0.35 * sin(_uhr * 1.7) + 1.4 * _saiten * sin(_uhr * 9.0) * exp(-3.0 * (1.5 - minf(_saiten, 1.5))))
		var ri := Vector3(sin(a) * cos(hoch), sin(hoch), -cos(a) * cos(hoch))
		_gitarre.position = ri * 640.0
		_gitarre.basis = Basis.looking_at(ri, Vector3.UP) * Basis(Vector3.BACK, deg_to_rad(lerpf(26.0, 0.0, gi)))
		(_gitarre.material_override as ShaderMaterial).set_shader_parameter("anschlag", clampf(_saiten, 0.0, 1.0))
