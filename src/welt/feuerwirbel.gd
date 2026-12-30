class_name Feuerwirbel
extends Node3D
## Was den Haarhurrikan vom Wirbelsturm unterscheidet: brennende Stachelhaare kreisen darin, er glüht von innen und tanzt im Dreivierteltakt.
## Kraft, Größe und Lebensdauer stehen in balancing.json (haarspraywald, umbau). Bewegt und gerechnet wird er in stuerme.gd.

const HAARE := 16
const LANG := Vector2(1.5, 2.9)
const SCHRITT_S := 0.62               # ohne Musik, sonst zählt der Takt der Schicht
const UMLAUF := 2.5                   # so schnell kreisen sie, im Bogenmaß je Sekunde

var _haare: MultiMesh
var _flammen: MultiMesh
var _schein := OmniLight3D.new()
var _r := 5.0
var _hoch := 8.5
var _dreh := 1.0

func aufbauen(r: float, hoch: float, dreh: float) -> void:
	_r = r
	_hoch = hoch
	_dreh = dreh
	_haare = _bild(Look.netz("gestein_stachelhaar", "StachelhaarMittel0"), Look.material("stachelhaar"), true)
	_flammen = _bild(_zunge(), Look.stoff("Flamme"), false)
	for k in HAARE:
		_haare.set_instance_custom_data(k, Color(0.0, 0.95, [0.0, 0.33, 0.66][k % 3], fmod(k * 0.618, 1.0)))
		_haare.set_instance_color(k, Color(2.6, 1.0, 1.0))
	_schein.light_color = Color("ff8a4a")
	_schein.omni_range = r * 3.0
	_schein.position.y = 2.4
	add_child(_schein)
	zeigen(0.0, 0.0)

func _bild(netz: Mesh, stoff: Material, farben: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = farben
	mm.use_custom_data = farben
	mm.mesh = netz
	mm.instance_count = HAARE
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-12, -1, -12), Vector3(24, 40, 24))
	add_child(mi)
	return mm

## Eine Feuerzunge: unten rund, oben spitz, so hoch wie der Flammenstoff es erwartet
static func _zunge() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var h := 10
	for i in h + 1:
		var u := float(i) / h
		var r := 0.42 * sqrt(sin(PI * minf(0.999, pow(u, 0.55)))) * (1.0 - 0.55 * u)
		for j in n:
			var a := TAU * j / n
			st.set_normal(Vector3(cos(a), 0.35, sin(a)).normalized())
			st.add_vertex(Vector3(cos(a) * r, u * 1.75, sin(a) * r))
	for i in h:
		for j in n:
			var a := i * n + j
			var b := i * n + (j + 1) % n
			for x: int in [a, b, a + n, b, b + n, a + n]:
				st.add_index(x)
	return st.commit()

## uhr = Alter des Sturms, kraft = 0 bis 1
func zeigen(uhr: float, kraft: float) -> void:
	for k in HAARE:
		var z := fmod(k * 0.618 + 0.21, 1.0)
		var u := 0.10 + 0.68 * fmod(k * 0.377, 1.0)
		var a := _dreh * uhr * UMLAUF * (1.35 - 0.6 * u) + TAU * k / HAARE
		var r := _r * (0.20 + 0.42 * u + 0.52 * u * u * u) * (0.80 + 0.35 * z) # so weit wie die Wand des Trichters in wirbel.gdshader
		var o := Vector3(sin(a) * r, _hoch * u * (0.4 + 0.6 * kraft) + 0.35 * sin(uhr * 2.7 + k), cos(a) * r)
		var lang := lerpf(LANG.x, LANG.y, z) * maxf(0.001, kraft)
		var tangente := Vector3(cos(a), 0, -sin(a)) * _dreh
		# Die Spitze fliegt voraus und zeigt etwas nach oben, dazu taumelt jedes ein wenig
		var hoch := (tangente + Vector3.UP * (0.45 + 0.35 * sin(uhr * 1.9 + k * 2.1)) + o * Vector3(1, 0, 1) / r * 0.3).normalized()
		var quer := hoch.cross(Vector3.UP).normalized()
		var b := Basis(quer, hoch, quer.cross(hoch))
		_haare.set_instance_transform(k, Transform3D(b.scaled_local(Vector3(0.34, lang, 0.34) * Vector3(maxf(0.001, kraft), 1, maxf(0.001, kraft))), o))
		var gross := (0.55 + 0.35 * z + 0.08 * sin(uhr * 11.0 + k * 3.0)) * maxf(0.001, kraft)
		_flammen.set_instance_transform(k, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(gross, gross * 1.25, gross)), o + hoch * lang * 0.62 - Vector3.UP * 0.12))
	_schein.light_energy = 3.2 * kraft * (0.9 + 0.1 * sin(uhr * 17.0) * sin(uhr * 7.3))

## Eins, zwei, drei: ein weiter Schritt nach vorn, dann zwei kleine zur Seite. Liefert die Richtung dieses Augenblicks, hin = wohin er will.
static func walzer(uhr: float, schritt_s: float, hin: Vector3, tempo: float, dreh: float) -> Vector3:
	var t := uhr / schritt_s
	var i := int(t) % 6
	var schwung := 0.25 + 1.5 * pow(sin(PI * fmod(t, 1.0)), 2.0) # kurz stehen, dann weit schwingen
	var quer := Vector3(-hin.z, 0, hin.x).normalized() * dreh
	if i % 3 == 0:
		return hin * tempo * 1.5 * schwung + quer * tempo * 0.2
	return (hin * 0.55 + quer * (0.75 if (i == 1 or i == 5) else -0.75)) * tempo * schwung
