class_name Kulisse
extends Node3D
## Haut, Licht, Haarwald ringsum, Schlafzimmer und Bruno. Das Aussehen steht in assets/look.gd, hier läuft nur der Wind.

const WIND_NORMAL := 0.35
const SCHACHT := 19.4             # so weit wird die Schüssel ausgeschnitten

var welt: Welt
var _wind_zeit := 0.0
var _wind := 1.0
var zug := 0.0                    # beim Großen Nieser: unter 0 saugt Bruno Luft ein, über 0 bläst er
var _brise := Vector2(0.86, 0.5)
var _landschaft: Node3D
var _nabel_offen := false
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

## Ab Schicht 3 fehlt der Boden der Hautschüssel: Darunter geht der Schacht weiter, nur die Lippe am Rand bleibt.
func nabel_oeffnen(offen: bool) -> void:
	if offen == _nabel_offen:
		return
	_nabel_offen = offen
	for n: MeshInstance3D in _landschaft.find_children("*", "MeshInstance3D", true, false):
		if n.material_override != Look.material("haut"):
			continue
		if not offen:
			n.mesh = n.get_meta("ganz", n.mesh)
			continue
		n.set_meta("ganz", n.mesh)
		var neu := ArrayMesh.new()
		for f in n.mesh.get_surface_count():
			var a := n.mesh.surface_get_arrays(f)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var bleibt := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				var innen := true
				for e in 3:
					var p := n.transform * v[ix[t + e]]
					innen = innen and p.x * p.x + p.z * p.z < SCHACHT * SCHACHT and p.y < 0.0
				if not innen:
					bleibt.append_array([ix[t], ix[t + 1], ix[t + 2]])
			a[Mesh.ARRAY_INDEX] = bleibt
			neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, n.mesh.surface_get_format(f) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		n.mesh = neu

func umgebung() -> Environment:
	return _licht["umgebung"]

func sonne() -> DirectionalLight3D:
	return get_node("Sonne")

## staerke 1 = normale Brise, 6 = Bruno schnarcht.
func wind(dt: float, staerke: float) -> void:
	_wind = lerpf(_wind, staerke, 1.0 - exp(-dt * 2.0))
	_wind_zeit += dt * (0.7 + 0.3 * _wind)
	RenderingServer.global_shader_parameter_set("wind_zeit", _wind_zeit)
	var w := _brise * WIND_NORMAL * _wind / (1.0 + absf(zug) * 3.0) + Vector2(0, zug)
	RenderingServer.global_shader_parameter_set("wind_staerke", w.length())
	RenderingServer.global_shader_parameter_set("wind_richtung", w.normalized())
