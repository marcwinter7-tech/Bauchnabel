class_name Kulisse
extends Node3D
## Haut, Licht, Haarwald ringsum, Schlafzimmer und Bruno. Das Aussehen steht in assets/look.gd, hier läuft nur der Wind.

const WIND_NORMAL := 0.35

var welt: Welt
var _wind_zeit := 0.0
var _wind := 1.0
var _landschaft: Node3D

func aufbauen() -> void:
	Look.licht_aufbauen(self)
	_landschaft = Look.landschaft_bauen(self, true)
	tal_zeigen(Spiel.stand.durchbruch)
	_haarwald_sparen()

## Der Haarwald ist mit Abstand das Teuerste im Bild. Nahe Haare werfen ihren Schatten über ein einfaches
## Ersatznetz, und je nach Qualität gibt es weniger Haare und die feinen Netze nur dichter am Spieler.
func _haarwald_sparen() -> void:
	var q := clampi(int(Einstellungen.hole("qualitaet")), 0, 2)
	var dichte: float = [0.4, 0.7, 1.0][q]
	var nah: float = [12.0, 18.0, 24.0][q]
	for m: MultiMeshInstance3D in _landschaft.find_children("*", "MultiMeshInstance3D", true, false):
		if not (m.material_override in [Look.material("haar"), Look.material("flaum")]):
			continue
		m.multimesh.visible_instance_count = int(m.multimesh.instance_count * dichte)
		if m.visibility_range_begin > 0.0:
			m.visibility_range_begin = nah
			var schatten := m.duplicate() as MultiMeshInstance3D
			schatten.visibility_range_begin = 0.0
			schatten.visibility_range_end = nah
			schatten.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			m.get_parent().add_child(schatten)
		elif m.visibility_range_end > 0.0:
			m.visibility_range_end = nah
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Was unter dem Haarpfropf liegt, wird erst nach dem Durchbruch gebraucht und kostet vorher nichts.
func tal_zeigen(ja: bool) -> void:
	for muster: String in ["Tal*", "Berg*", "Grund*", "Honig*", "Kruemel*"]:
		for n in _landschaft.find_children(muster, "Node3D", true, false):
			(n as Node3D).visible = ja

## staerke 1 = normale Brise, 6 = Bruno schnarcht.
func wind(dt: float, staerke: float) -> void:
	_wind = lerpf(_wind, staerke, 1.0 - exp(-dt * 2.0))
	_wind_zeit += dt * (0.7 + 0.3 * _wind)
	RenderingServer.global_shader_parameter_set("wind_zeit", _wind_zeit)
	RenderingServer.global_shader_parameter_set("wind_staerke", WIND_NORMAL * _wind)
