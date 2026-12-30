class_name Plektren
extends Node3D
## Plektrumwurf: Mit jedem Schuss der Basskanone fliegen drei mit, schneiden vorn eine Kurve und landen nacheinander im Handschuh.
## Nur zu sehen und zu hören, die Kraft steckt schon im Wert.

const FLUG_S := 0.95
const GLEICHZEITIG := 24

class Wurf:
	var wer: Spieler
	var von: Vector3
	var hin: Vector3
	var seite := 0.0
	var uhr := 0.0
	var zack := false

var welt: Welt
var _fliegt: Array[Wurf] = []
var _mm := MultiMesh.new()

func _ready() -> void:
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = Look.netz("gestein_kabelkram", "KleinkramNah0")
	_mm.instance_count = GLEICHZEITIG
	(Look.material("kabelkram") as ShaderMaterial).set_shader_parameter("kram", true)
	for k in GLEICHZEITIG:
		_mm.set_instance_color(k, Color.WHITE)
		_mm.set_instance_custom_data(k, Color(0, 0.5, 0, fmod(k * 0.618, 1.0)))
	_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = Look.material("kabelkram")
	mi.custom_aabb = AABB(Vector3(-40, -140, -40), Vector3(80, 160, 80))
	add_child(mi)

func werfen(wer: Spieler, hin: Vector3) -> void:
	if wer == null:
		return
	for k in int(Boxengraben.zahlen(Spiel.bal)["plektrum"]["anzahl"]):
		if _fliegt.size() >= GLEICHZEITIG:
			return
		var f := Wurf.new()
		f.wer = wer
		f.von = _hand(wer)
		f.hin = hin
		f.seite = [-1.0, 1.0, 0.35][k % 3]
		f.uhr = -0.10 * k
		_fliegt.append(f)

func _hand(s: Spieler) -> Vector3:
	return s.ort + Vector3.UP * (1.15 + s.hub()) + s.blick() * 0.7

## Hinaus, vorn herum und zurück zur Hand, auch wenn die inzwischen woanders ist
func _ort(f: Wurf, t: float) -> Vector3:
	var weit := float(Boxengraben.zahlen(Spiel.bal)["plektrum"]["reichweite_m"])
	var quer := f.hin.cross(Vector3.UP)
	var vor := sin(PI * t) * weit * 0.72
	var p := f.von.lerp(_hand(f.wer), t) + f.hin * vor + quer * f.seite * sin(TAU * t) * 3.4 * (1.0 if t < 0.5 else 0.8)
	p.y = maxf(p.y + 0.4 * sin(PI * t), welt.gelaende.hoehe(p.x, p.z) + 0.5)
	return welt.gelaende.wand_weg(p, 0.4)

func _process(dt: float) -> void:
	var n := 0
	for f: Wurf in _fliegt.duplicate():
		f.uhr += dt
		if f.uhr < 0.0:
			continue
		if not is_instance_valid(f.wer) or f.uhr > FLUG_S:
			_fliegt.erase(f)
			if is_instance_valid(f.wer):
				if f.wer == welt.ich:
					Klang.spiele_flach("plektrum_faengt", 1.0 + 0.12 * f.seite, 0.5)
					welt.ich.ansicht.rueckstoss(Vector3(0, 0, 0.25))
				else:
					Klang.spiele("plektrum_faengt", f.wer.ort, 1.0, 0.4)
			continue
		var t := f.uhr / FLUG_S
		var p := _ort(f, t)
		if not f.zack and t > 0.28:
			f.zack = true
			Klang.spiele("plektrum_%d" % (n % 3), p, 1.0, 0.6)
			welt.effekte.zeigen("flusen", p, Color("a39b9b"))
		var weg := (_ort(f, minf(1.0, t + 0.02)) - p).normalized()
		var b := Basis(Vector3.UP, f.uhr * 26.0).rotated(weg if weg.length_squared() > 0.5 else Vector3.RIGHT, 0.5 * f.seite)
		_mm.set_instance_transform(n, Transform3D(b.scaled(Vector3.ONE * 0.55), p))
		n += 1
	_mm.visible_instance_count = n
