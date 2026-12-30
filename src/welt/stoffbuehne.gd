class_name Stoffbuehne
extends Node3D
## Was man beim dritten Riesen vom Bauch aus sieht: eine Stoffbahn als Himmel mit einer runden Lücke, dahinter Tageslicht.
## Platzhalter, bis der Look-Thread das Rundbild "stoffhimmel" liefert (docs/SCHICHT-17, Abschnitt 15).

const BESCHLAEGT_S := 540.0           # etwa so oft beschlägt es weit oben kurz
const BESCHLAG_DAUER_S := 11.0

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

func _process(dt: float) -> void:
	_uhr += dt
	if _uhr > _naechster + BESCHLAG_DAUER_S:
		_naechster = _uhr + BESCHLAEGT_S * randf_range(0.8, 1.4)
	var b := clampf((_uhr - _naechster) / BESCHLAG_DAUER_S, 0.0, 1.0)
	_himmel.set_shader_parameter("beschlag", sin(b * PI))
