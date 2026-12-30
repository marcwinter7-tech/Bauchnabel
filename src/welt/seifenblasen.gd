class_name Seifenblasen
extends Node3D
## Ein Teil von allem, was der Schaum löst, steigt in Seifenblasen auf, treibt zum nächsten Trichter und platzt darüber.
## Wieviel und wie lange steht hier, der Wert der Blasen zählt beim Gastgeber wie ein Treffer.

const ANTEIL := 0.15
const TREIBT_S := 6.0
const JE_BLASE := 9.0                  # Flocken
const HOECHSTENS := 48
const HOCH := 4.2                      # so hoch über dem Trichter platzen sie

class Blase:
	var von := Vector3.ZERO
	var nr := 0                        # Trichter
	var flocken := 0.0
	var uhr := 0.0
	var gross := 1.0
	var zufall := 0.0

var see: Schlammsee
var liste: Array[Blase] = []
var _huelle: MultiMesh
var _kern: MultiMesh

func _ready() -> void:
	name = "Seifenblasen"
	var kugel := SphereMesh.new()
	kugel.radius = 0.5
	kugel.height = 1.0
	kugel.radial_segments = 32
	kugel.rings = 16
	_kern = _netz(Thema._netz("gestein_batzen", "BatzenMittel0", 2.0), Look.material("batzen_fern"))
	_huelle = _netz(kugel, _blasenstoff())

func _blasenstoff() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/welt/blase.gdshader")
	return m

func _netz(form: Mesh, stoff: Material) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.use_custom_data = true
	m.mesh = form
	m.instance_count = HOECHSTENS
	m.visible_instance_count = 0
	for i in HOECHSTENS:
		m.set_instance_color(i, Color.WHITE)
		m.set_instance_custom_data(i, Color(0, 0, 0, fmod(i * 0.618, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30, -70, -30), Vector3(60, 60, 60))
	add_child(mi)
	return m

## Liefert, wie viele Flocken noch als Schlamm davonfließen.
func los(ort: Vector3, flocken: float) -> float:
	var tr := see.welt.schichtwelt.trichter.liste
	if tr.is_empty():
		return flocken
	var nah := 0
	for k in tr.size():
		if Vector2(tr[k].x - ort.x, tr[k].z - ort.z).length() < Vector2(tr[nah].x - ort.x, tr[nah].z - ort.z).length():
			nah = k
	var steigt := flocken * ANTEIL
	var n := clampi(roundi(steigt / JE_BLASE), 1, 5)
	for k in n:
		if liste.size() >= HOECHSTENS: # die älteste kommt etwas früher an
			_platzen(liste[0])
			liste.remove_at(0)
		var b := Blase.new()
		b.von = ort + Vector3(randf_range(-1.6, 1.6), randf_range(0.2, 1.0), randf_range(-1.6, 1.6))
		b.nr = nah
		b.flocken = steigt / n
		b.zufall = randf()
		b.uhr = -0.18 * k
		b.gross = clampf(0.95 + 0.16 * sqrt(b.flocken), 1.0, 2.3)
		liste.append(b)
	Klang.spiele("blase_steigt", ort)
	return flocken - steigt

func _ziel(b: Blase) -> Vector3:
	var t := see.welt.schichtwelt.trichter.liste[b.nr]
	return Vector3(t.x, t.y + HOCH, t.z)

func _process(dt: float) -> void:
	for i in range(liste.size() - 1, -1, -1):
		var b := liste[i]
		b.uhr += dt
		if b.uhr >= TREIBT_S:
			_platzen(b)
			liste.remove_at(i)
	_huelle.visible_instance_count = liste.size()
	_kern.visible_instance_count = liste.size()
	for i in liste.size():
		var b := liste[i]
		var t := clampf(b.uhr / TREIBT_S, 0.0, 1.0)
		var p := b.von.lerp(_ziel(b), smoothstep(0.1, 1.0, t))
		p.y = lerpf(b.von.y, _ziel(b).y, smoothstep(0.0, 0.9, t)) + 0.25 * sin(b.uhr * 2.3 + b.zufall * 6.0)
		var schaukel := (1.0 - t) * minf(1.0, maxf(b.uhr, 0.0))
		p += Vector3(sin(b.uhr * 1.7 + b.zufall * 9.0), 0, cos(b.uhr * 1.3 + b.zufall * 5.0)) * 0.7 * schaukel
		p.y += see.welt.gelaende.versatz(p.x, p.z)
		var g := b.gross * (1.0 - exp(-maxf(b.uhr, 0.0) * 5.0) * cos(b.uhr * 14.0)) if b.uhr > 0.0 else 0.001
		var w := 0.06 * sin(b.uhr * 5.0 + b.zufall * 7.0)
		_huelle.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(1.0 + w, 1.0 - w, 1.0 + w) * maxf(g, 0.001)), p))
		_kern.set_instance_transform(i, Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), b.uhr * 0.7 + b.zufall * 6.0).scaled(Vector3.ONE * maxf(g, 0.001) * 0.5), p - Vector3.UP * 0.12 * g))

func _platzen(b: Blase) -> void:
	var o := _ziel(b)
	see.welt.effekte.zeigen("seife", o)
	Klang.spiele("blase_platzt", o)
	see.welt.schichtwelt.trichter.getroffen(b.nr, b.flocken)
	if Spiel.bin_gastgeber():
		var fussel := b.flocken * Spiel.bal.flocke(4)
		Spiel.treffer_melden(fussel, fussel * float(Spiel.bal.schicht(4)["wert"]), 4)

## Flocken in der Luft. Beim Speichern zählen sie zum Brei, damit nichts verloren geht.
func unterwegs() -> float:
	var s := 0.0
	for b in liste:
		s += b.flocken
	return s
