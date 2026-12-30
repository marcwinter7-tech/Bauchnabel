class_name Kulisse
extends Node3D
## Haut, Licht, Haarwald ringsum, Schlafzimmer und Bruno. Das Aussehen steht in assets/look.gd, hier läuft nur der Wind.

const WIND_NORMAL := 0.35

var welt: Welt
var _wind_zeit := 0.0
var _wind := 1.0
var _landschaft: Node3D
var _licht: Dictionary
var _wald: Array[MultiMeshInstance3D] = []

func aufbauen() -> void:
	Look.tiefe_setzen(1)
	_licht = Look.licht_aufbauen(self)
	_landschaft = Look.landschaft_bauen(self, false)
	_haarwald_sparen()

## Der Haarwald ist mit Abstand das Teuerste im Bild. Nahe Haare werfen ihren Schatten über ein einfaches
## Ersatznetz, und je nach Grafikstufe gibt es weniger Haare und die feinen Netze nur dichter am Spieler.
func _haarwald_sparen() -> void:
	for m: MultiMeshInstance3D in _landschaft.find_children("*", "MultiMeshInstance3D", true, false):
		if not (m.material_override in [Look.material("haar"), Look.material("flaum")]):
			continue
		_wald.append(m)
		if m.visibility_range_begin > 0.0:
			var schatten := m.duplicate() as MultiMeshInstance3D
			schatten.visibility_range_begin = 0.0
			schatten.visibility_range_end = m.visibility_range_begin
			schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			m.get_parent().add_child(schatten)
			_wald.append(schatten)
		elif m.visibility_range_end > 0.0:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grafik()
	Einstellungen.geaendert.connect(_grafik)

func _grafik() -> void:
	Grafik.umgebung_anpassen(_licht["umgebung"])
	var nah: float = Grafik.wert("haar_nah")
	for m in _wald:
		m.multimesh.visible_instance_count = int(m.multimesh.instance_count * float(Grafik.wert("haarwald")))
		if m.visibility_range_begin > 0.0:
			m.visibility_range_begin = nah
		if m.visibility_range_end > 0.0:
			m.visibility_range_end = nah

func sonne() -> DirectionalLight3D:
	return get_node("Sonne")

## staerke 1 = normale Brise, 6 = Bruno schnarcht.
func wind(dt: float, staerke: float) -> void:
	_wind = lerpf(_wind, staerke, 1.0 - exp(-dt * 2.0))
	_wind_zeit += dt * (0.7 + 0.3 * _wind)
	RenderingServer.global_shader_parameter_set("wind_zeit", _wind_zeit)
	RenderingServer.global_shader_parameter_set("wind_staerke", WIND_NORMAL * _wind)
