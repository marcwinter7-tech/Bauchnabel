class_name Hand
extends Node3D
## Die rechte Hand eines Riesen, Bruno oder Rocko (Hand.new(true)), mit gestrecktem Zeigefinger. Die Gelenke beugt der Shader (hand.gdshader),
## hier stehen dieselben Drehpunkte noch einmal für alles, was an der Hand klebt: Nägel, Pflaster, Büroklammer.
## Im Modell zeigt der Finger nach -Y, der Nagel nach -Z, der Daumen nach -X.

const ENDE := Vector3(0, 9.3, 0)
const MITTE := Vector3(0, 18.2, 0.2)
const GRUND := Vector3(0, 31.0, -0.2)
const HANDGELENK := Vector3(8.2, 67.0, 0.6)
const KNOECHEL := [Vector3(7.7, 32.6, -1.0), Vector3(18.0, 30.6, 0.0), Vector3(18.0, 30.6, 0.0), Vector3(-1.5, 60.0, 2.6)]
const DAUMENACHSE := Vector3(-0.5, 0.3, 0.8)
const KUPPE := Vector3(0, 0.2, 0.9)    # Punkt der Fingerbeere, der aufsetzt

const NAGEL := {"platte": Color("#c58a78"), "mond": Color("#d6a898"), "kante": Color("#d2b89c")}
const LACK := {"platte": Color("#15101a"), "mond": Color("#15101a"), "kante": Color("#cfc6b8"), "schmutz": Color("#0d0a10")} # Rocko: schwarz lackiert

var beuge := Vector3.ZERO              # Zeigefinger: Grund-, Mittel-, Endgelenk
var faust := 0.0                       # die übrigen Finger, 0 = Ruhe
var daumen := 0.0
var gelenk := 0.0                      # Handgelenk
var druck := 0.0                       # wie tief die Kuppe platt gedrückt ist, in Metern
var _haut: Array[ShaderMaterial] = []
var _modell: Node3D
var _ruhe := {}                        # Knoten -> Lage in Ruhe

func _init(rocko := false) -> void:
	_modell = Modelle.laden("hand")
	add_child(_modell)
	var vorbild := Look.material("finger") as ShaderMaterial
	var stoff := ShaderMaterial.new()
	stoff.shader = load("res://src/welt/hand.gdshader")
	for p in vorbild.shader.get_shader_uniform_list():
		var wert: Variant = vorbild.get_shader_parameter(p["name"])
		if wert != null:
			stoff.set_shader_parameter(p["name"], wert)
	_haut.append(stoff)
	if rocko:
		var haut: Dictionary = Look.RIESEN["rocko"]["haut"]
		for f: String in haut:
			stoff.set_shader_parameter(f, Color(haut[f]))
		for f: String in ["dunkel", "mitte"]: # glatt und hell wie sein Bauch
			stoff.set_shader_parameter(f, Color(haut[f]).lerp(Color(haut["hell"]), 0.6))
		stoff.set_shader_parameter("fleck", Color(haut["fleck"]).lerp(Color(haut["hell"]), 0.6))
		stoff.set_shader_parameter("sprossen", 0.47)
		stoff.set_shader_parameter("hell", Color(haut["hell"]).lightened(0.12))
		stoff.set_shader_parameter("schein_tief", Vector3(0.40, 0.26, 0.29))
		stoff.set_shader_parameter("schein_oben", Vector3(0.98, 0.66, 0.62))
	for n: MeshInstance3D in _modell.find_children("*", "MeshInstance3D", true, false):
		n.extra_cull_margin = 60.0 # gebeugt ragt sie aus ihrem Ruhekasten
		if n.name.begins_with("Finger") or n.name.begins_with("Hand"):
			n.set_surface_override_material(0, stoff)
		else:
			_ruhe[n] = n.transform
			if n.name.begins_with("Nagel"):
				_naegel_toenen(n, LACK if rocko else NAGEL)
			elif rocko: # das Pflaster ist Brunos
				n.visible = false
	if rocko:
		var schmuck := Modelle.laden("rocko_schmuck")
		add_child(schmuck)
		for n: MeshInstance3D in schmuck.find_children("*", "MeshInstance3D", true, false):
			n.extra_cull_margin = 60.0
			_ruhe[n] = n.transform

## Die Nägel sind für das helle Licht am Bauch gemischt, im Dämmerlicht beim Kratzen leuchteten sie fast weiß.
func _naegel_toenen(n: MeshInstance3D, farben: Dictionary) -> void:
	for s in n.mesh.get_surface_count():
		var alt := n.get_active_material(s) as ShaderMaterial
		if alt == null or not alt.shader.resource_path.ends_with("nagel.gdshader"):
			continue
		var neu := alt.duplicate() as ShaderMaterial
		for f: String in farben:
			neu.set_shader_parameter(f, farben[f])
		n.set_surface_override_material(s, neu)

static func _um(m: Vector3, achse: Vector3, w: float) -> Transform3D:
	return Transform3D(Basis(achse, w), m) * Transform3D(Basis(), -m)

## Lage des Fingerglieds: 0 Grundglied, 1 Mittelglied, 2 Kuppe
func glied(nr: int) -> Transform3D:
	var t := _um(GRUND, Vector3.LEFT, beuge.x)
	if nr > 0:
		t = t * _um(MITTE, Vector3.LEFT, beuge.y)
	if nr > 1:
		t = t * _um(ENDE, Vector3.LEFT, beuge.z)
	return t

func nagel() -> Node3D:
	return _modell.find_child("Nagel", true, false)

## Spitze des Daumens, dort schnipst er
func daumenspitze() -> Vector3:
	return transform * (_um(KNOECHEL[3], DAUMENACHSE.normalized(), daumen) * Vector3(-2.4, 31.0, 18.5))

## Stellt die Hand so, dass die Kuppe genau auf ziel liegt und das Handgelenk waagerecht über gelenk_ort.
## arm = waagerechte Richtung von der Hand zur Schulter.
func greifen(ziel: Vector3, gelenk_ort: Vector2, arm: Vector2) -> void:
	var a := Vector3(arm.x, 0, arm.y)
	var x := Vector3.UP.cross(a)
	var kuppe := glied(2) * KUPPE
	var v := (kuppe - HANDGELENK) * scale
	var weg := Vector3(ziel.x - gelenk_ort.x, 0, ziel.z - gelenk_ort.y)
	var r := Vector2(v.y, v.z)
	var t := r.angle() - acos(clampf(a.dot(weg) / r.length(), -0.95, 0.95))
	var t2 := r.angle() + acos(clampf(a.dot(weg) / r.length(), -0.95, 0.95))
	if absf(angle_difference(t2, 1.4)) < absf(angle_difference(t, 1.4)):
		t = t2
	var u := a * cos(t) + Vector3.UP * sin(t)
	var z := a * sin(t) - Vector3.UP * cos(t)
	var b := Basis(x, u, z)
	var quer := x.dot(weg) - v.x
	b = Basis(a, asin(clampf(quer / r.length(), -0.6, 0.6))) * b
	var s := scale
	basis = b.scaled_local(s)
	position = ziel - basis * kuppe
	setzen()

## Der Unterarm neigt sich zur Schulter, sobald das Handgelenk über dem Nabelrand ist.
func arm_zur(schulter: Vector3, dt: float) -> void:
	var h := basis * HANDGELENK + position
	var r := basis.inverse() * (schulter - h)
	var soll := clampf(atan2(-r.z, r.y), -1.0, 1.0) * smoothstep(-8.0, 22.0, h.y)
	gelenk = lerpf(gelenk, soll, 1.0 - exp(-dt * 7.0))

func setzen() -> void:
	var oben := (basis.inverse() * Vector3.UP).normalized()
	var tief := oben.dot(glied(2) * KUPPE)
	for m in _haut:
		m.set_shader_parameter("beuge", beuge)
		m.set_shader_parameter("rest", Vector4(faust, faust * 1.15, daumen, gelenk))
		m.set_shader_parameter("grund", Vector4(oben.x, oben.y, oben.z, tief + druck - 0.9 if druck > 0.01 else -1000.0))
	for n: MeshInstance3D in _ruhe:
		var t := Transform3D()
		match str(n.name):
			"Nagel": t = glied(2)
			"Pflaster": t = glied(1)
			"Ring": t = glied(0)
			"Arm": t = _um(HANDGELENK, Vector3.LEFT, gelenk)
			"Nagel_1": t = _um(KNOECHEL[0], Vector3.LEFT, faust)
			"Nagel_2", "Nagel_3": t = _um(KNOECHEL[1], Vector3.LEFT, faust * 1.15)
			"Nagel_4": t = _um(KNOECHEL[3], DAUMENACHSE.normalized(), daumen)
		n.transform = t * (_ruhe[n] as Transform3D)
