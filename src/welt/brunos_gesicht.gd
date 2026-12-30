class_name BrunosGesicht
extends MeshInstance3D
## Bewegt Brunos Gesicht im Rundbild. Ein Stück Kuppel folgt der Kamera und liegt genau vor dem gemalten Kopf.

const WEIT := 820.0
const RUHE := {"fluegel": 0.0, "zucken": 0.0, "braue_l": 0.0, "braue_r": 0.0, "kneifen": 0.0, "mund": 0.0, "nacken": 0.0, "vor": 0.0, "backen": 0.0}
const POSEN := {
	"ruhe": {},
	"kitzel": {"fluegel": 0.75, "braue_l": 0.9, "braue_r": 0.15, "kneifen": 0.25},
	"ha": {"fluegel": 0.7, "braue_l": 0.8, "braue_r": 0.8, "mund": 0.45, "nacken": 2.2, "kneifen": 0.3},
	"haa": {"fluegel": 0.9, "braue_l": 1.0, "braue_r": 1.0, "mund": 0.75, "nacken": 4.2, "kneifen": 0.6},
	"haaa": {"fluegel": 1.25, "braue_l": 1.0, "braue_r": 1.0, "mund": 1.15, "nacken": 6.5, "kneifen": 1.0},
	"tschi": {"fluegel": 0.5, "kneifen": 1.25, "mund": 0.8, "vor": 1.0, "nacken": -2.5, "backen": 0.9},
	"danach": {"braue_l": 0.5, "braue_r": 0.5, "backen": 0.15},
	"laecheln": {"laecheln": 1.0},
}
## Richtung zur Nase, wie das Rundbild sie zeigt
const NASE_HOEHE := deg_to_rad(15.4)

var _werte: Dictionary = RUHE.duplicate()
var _tempo: Dictionary = {}
var _soll: Dictionary = {}
var _haerte := 60.0
var _uhr := 0.0
var _zittern := 0.0
var _stoss := 0.0
## Lächeln im Schlaf läuft nicht über die Feder, sondern ruhig in 2 Sekunden hinein und hinaus
const LAECHELN_DAUER := 2.0
var _laecheln := 0.0

static func richtung() -> Vector3:
	return Vector3(0.0, sin(NASE_HOEHE), -cos(NASE_HOEHE))

func _ready() -> void:
	mesh = _kuppel()
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/welt/gesicht.gdshader")
	m.set_shader_parameter("zimmer", load("res://assets/texturen/zimmer.webp"))
	m.set_shader_parameter("nase_auf", load("res://assets/texturen/nase_auf.webp"))
	m.set_shader_parameter("laecheln_auf", load("res://assets/texturen/laecheln_auf.webp"))
	m.set_shader_parameter("laecheln_fluss", load("res://assets/texturen/laecheln_fluss.png"))
	material_override = m
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 400.0
	visible = false

func _kuppel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 32
	const NY := 24
	for j in NY + 1:
		for i in NX + 1:
			var a := deg_to_rad(lerpf(-34.0, 34.0, float(i) / NX))
			var h := deg_to_rad(lerpf(2.0, 46.0, float(j) / NY))
			st.add_vertex(Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h)) * WEIT)
	for j in NY:
		for i in NX:
			var q := j * (NX + 1) + i
			for e: int in [q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1]:
				st.add_index(e)
	return st.commit()

## haerte: wie schnell das Gesicht dorthin schnappt. zittern: feines Beben wie kurz vor dem Losplatzen.
func pose(name: String, haerte := 60.0, zittern := 0.0) -> void:
	_soll = POSEN[name]
	_haerte = haerte
	_zittern = zittern
	visible = true

## Kurzes Zucken der Nase nach links oder rechts
func zucken(staerke: float) -> void:
	_stoss = staerke
	visible = true

func _process(dt: float) -> void:
	if not visible:
		return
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
			v += ((float(_soll.get(w, 0.0)) - float(_werte[w])) * _haerte - v * 1.35 * sqrt(_haerte)) * t
			_tempo[w] = v
			_werte[w] = float(_werte[w]) + v * t
	var m := material_override as ShaderMaterial
	var z := _zittern * (sin(_uhr * 61.0) + sin(_uhr * 43.0 + 1.0)) * 0.5
	for w: String in ["fluegel", "kneifen", "mund", "vor", "backen"]:
		m.set_shader_parameter(w, float(_werte[w]) + z * 0.06)
	_laecheln = move_toward(_laecheln, float(_soll.get("laecheln", 0.0)), dt / LAECHELN_DAUER)
	m.set_shader_parameter("laecheln", smoothstep(0.0, 1.0, _laecheln))
	m.set_shader_parameter("nacken", float(_werte["nacken"]) + z * 0.22)
	m.set_shader_parameter("zucken", sin(_uhr * 26.0) * _stoss + z * 0.12)
	m.set_shader_parameter("brauen", Vector2(_werte["braue_l"], _werte["braue_r"]))
