class_name Stoffbuehne
extends Node3D
## Was man beim dritten Riesen vom Bauch aus sieht: eine Stoffbahn als Himmel mit einer runden Lücke, dahinter Tageslicht.
## Platzhalter, bis der Look-Thread das Rundbild "stoffhimmel" liefert (docs/SCHICHT-17, Abschnitt 15).

const BESCHLAEGT_S := 540.0           # etwa so oft beschlägt es weit oben kurz
const BESCHLAG_DAUER_S := 11.0

static var bebt := 0.0                 # nach dem Nieser wackelt der Himmel eine halbe Minute, auch in der neuen Runde

var _himmel: ShaderMaterial
var _umgebung: Environment
var _uhr := 0.0
var _naechster := BESCHLAEGT_S * 0.4

func aufbauen(umgebung: Environment) -> void:
	name = "Stoffbuehne"
	_umgebung = umgebung
	_himmel = ShaderMaterial.new()
	_himmel.shader = load("res://src/welt/stoffhimmel.gdshader")
	umgebung.sky.sky_material = _himmel
	umgebung.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

## Farbstimmung eines Traums über den ganzen Himmel, 0 bis 1
func traum(farbe: Color, staerke: float) -> void:
	_himmel.set_shader_parameter("traumfarbe", farbe)
	_himmel.set_shader_parameter("traum", staerke)

func nacht(n: float) -> void:
	_himmel.set_shader_parameter("nacht", n)

## Der Nieser des Größten: Die Hand hebt sich davor, weit oben beschlägt etwas Rundes und wird langsam wieder klar.
func niesen(t: float) -> void:
	var her := t - float(Niesanfall.NORMAL["tschi"])
	_himmel.set_shader_parameter("hebt", smoothstep(-4.6, -1.4, her) * (1.0 - smoothstep(1.3, 2.9, her)))
	_himmel.set_shader_parameter("rund", smoothstep(0.1, 0.9, her) * (1.0 - 0.75 * smoothstep(1.4, 3.2, her)))
	if her > 0.0 and her < 0.2:
		bebt = 1.0

func _process(dt: float) -> void:
	_uhr += dt
	bebt = move_toward(bebt, 0.0, dt / 30.0)
	_himmel.set_shader_parameter("bebt", bebt * bebt)
	_himmel.set_shader_parameter("zeit", _uhr)
	if _uhr > _naechster + BESCHLAG_DAUER_S:
		_naechster = _uhr + BESCHLAEGT_S * randf_range(0.8, 1.4)
	var b := clampf((_uhr - _naechster) / BESCHLAG_DAUER_S, 0.0, 1.0)
	_himmel.set_shader_parameter("beschlag", sin(b * PI))
