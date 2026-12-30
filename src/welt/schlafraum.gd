class_name Schlafraum
extends Node3D
## Die Hülle von Brunos Schlafzimmer, aufgeklappt wie ein Puppenhaus: drei Wände, Fenster, Türen, Dielen, Lampe. Bleibt stehen,
## bis alles weg ist, dann faltet sie sich zusammen (siehe auszug.gd). Alle Teile kommen aus brunos_haus.glb (schicht_17_haus.py).
## Wer hier Maße von Tür oder Fenster ändert, muss sie dort genauso ändern.

const HOCH := 11.0
const DICK := 0.34
const H := Hausplan.HALB
const FENSTER := Rect2(2.4, 3.5, 4.0, 4.6)   # x links, unten, breit, hoch, in der hinteren Wand
const FENSTERBANK := Vector3(4.4, 3.62, -7.55)
const SCHALTER := Vector3(-9.78, 1.45, 3.0)
const LAMPE := Vector3(0.0, 8.0, 0.0)
const TUERHOCH := 6.6
const BILDER := [ # helle Rechtecke an der Tapete, je Wand bis zu vier: Mitte entlang der Wand, Höhe, halbe Größe
	[Vector4(-8.3, 6.6, 0.8, 1.0), Vector4(-0.7, 6.4, 1.1, 0.8), Vector4(-5.0, 7.4, 1.5, 0.95), Vector4(8.6, 6.0, 0.7, 1.1)],
	[Vector4(3.4, 6.2, 1.0, 1.3), Vector4(-0.8, 6.0, 0.8, 0.8)],
	[Vector4(-4.2, 4.0, 2.2, 3.4), Vector4(0.9, 6.0, 1.0, 1.2)],
]

var welt: Welt
var waende: Array[Node3D] = []           # hinten, links, rechts: klappen um ihre Unterkante
var dielen: Node3D
var lampe: Node3D
var licht: OmniLight3D
var an := true
var hell := 1.0                          # 0 = das Licht ist aus
var schalter: Node3D
var _haus: Node
var _blank: ShaderMaterial
var _stoffe: Array[ShaderMaterial] = []
var _uhr := 0.0
var _boden := 0.0
var _leer := -1.0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Schlafraum"
	_boden = -w.schichtwelt.thema.tiefe
	_hinten()
	_seite(-1.0, Hausplan.TUER.y)
	_seite(1.0, Hausplan.DURCHGANG.y)
	_dielen()
	_lampe_bauen()
	schalter = Node3D.new()
	waende[1].add_child(schalter)
	schalter.position = Vector3(-SCHALTER.z, SCHALTER.y, DICK * 0.5 + 0.03)
	schalter.add_child(_teil("Schalter"))
	var wippe := _teil("Wippe")
	schalter.add_child(wippe)
	wippe.position.z = 0.07
	_haus.free()

## Ein Teil aus dem Modell. stoff leer = der feste Möbelstoff ohne Staub
func _teil(teil: String, stoff: Material = null) -> MeshInstance3D:
	if _haus == null:
		_haus = (load("res://assets/modelle/brunos_haus.glb") as PackedScene).instantiate()
	var m := MeshInstance3D.new()
	m.name = teil
	m.mesh = (_haus.find_child(teil, true, false) as MeshInstance3D).mesh
	if stoff == null:
		if _blank == null:
			_blank = Look.material("hauswand").duplicate()
			_blank.set_shader_parameter("verstaubt", 0.35)
		stoff = _blank
	m.material_override = stoff
	return m

func _wand(teil: String, bilder: Array) -> Node3D:
	var s := Look.material("hauswand").duplicate() as ShaderMaterial
	s.set_shader_parameter("tapete", 1.0)
	s.set_shader_parameter("tapetenbild", load("res://assets/texturen/tapete.webp"))
	s.set_shader_parameter("je_punkt", true)
	s.set_shader_parameter("verstaubt", 0.7)
	var e: Array = bilder.duplicate()
	while e.size() < 6:
		e.append(Vector4.ZERO)
	s.set_shader_parameter("bilder", e)
	var halter := Node3D.new()
	var m := _teil(teil, s)
	m.custom_aabb = AABB(Vector3(-12, -2, -4), Vector3(24, 16, 8))
	_stoffe.append(s)
	halter.add_child(m)
	add_child(halter)
	waende.append(halter)
	return halter

func _hinten() -> void:
	var w := _wand("Wand_hinten", BILDER[0])
	w.position = Vector3(0, _boden, -H.y - DICK * 0.5)

func _seite(s: float, tuer: float) -> void:
	# Die Wand steht quer: Ihr eigenes x läuft an der Wand entlang, vorne zeigt ins Zimmer
	var w := _wand("Wand_links" if s < 0.0 else "Wand_rechts", BILDER[1 if s < 0.0 else 2])
	w.position = Vector3(s * (H.x + DICK * 0.5), _boden, 0)
	w.rotation.y = -s * PI * 0.5
	if s < 0.0: # das Türblatt steht offen
		var t := _teil("Tuerblatt")
		w.add_child(t)
		t.position = Vector3(s * tuer + Hausplan.TUER_BREIT * 0.5, 0, -DICK)
		t.rotation.y = 1.9

func _dielen() -> void:
	dielen = Node3D.new()
	add_child(dielen)
	dielen.position.y = _boden
	var s := Look.material("hauswand").duplicate() as ShaderMaterial
	s.set_shader_parameter("je_punkt", true)
	s.set_shader_parameter("verstaubt", 0.35)
	var m := _teil("Dielen", s)
	m.custom_aabb = AABB(Vector3(-12, -2, -10), Vector3(24, 4, 20))
	_stoffe.append(s)
	dielen.add_child(m)

func _lampe_bauen() -> void:
	lampe = Node3D.new()
	add_child(lampe)
	lampe.position = LAMPE + Vector3(0, _boden + 3.0, 0) # gedreht wird um die Aufhängung
	var holz := Look.stoff("Moebel")
	lampe.add_child(_teil("Balken", holz))
	var h := _teil("Pendel", holz)
	lampe.add_child(h)
	var glas := Look.stoff("Lampe")
	var birne := _teil("Birne", glas)
	h.add_child(birne)
	licht = OmniLight3D.new()
	licht.light_color = Color("ffd9a0")
	licht.omni_range = 19.0
	licht.omni_attenuation = 1.1
	licht.light_energy = 3.0
	licht.position.y = -3.6
	h.add_child(licht)

func _process(dt: float) -> void:
	_uhr += dt
	hell = move_toward(hell, 1.0 if an else 0.0, dt * 8.0)
	licht.light_energy = 3.0 * hell
	(lampe.get_node("Pendel/Birne") as Node3D).visible = hell > 0.5
	(lampe.get_node("Pendel") as Node3D).rotation = Vector3(0.03 * sin(_uhr * 0.9), 0, 0.025 * sin(_uhr * 0.7 + 1.0))
	(schalter.get_node("Wippe") as Node3D).rotation.x = 0.22 if an else -0.22
	var v := welt.gelaende.versatz(0, 0)
	lampe.position.y = LAMPE.y + _boden + 3.0 + v
	var soll := clampf(Spiel.stand.anteil(Spiel.bal), 0.0, 1.0)
	if absf(soll - _leer) > 0.01:
		_leer = soll
		for s in _stoffe:
			s.set_shader_parameter("leer", smoothstep(0.35, 1.0, soll))

## Löcher ziehen auch an Tapete und Gardinen
func loecher(l: PackedVector4Array) -> void:
	for s in _stoffe:
		s.set_shader_parameter("loecher", l)

# ---------- Körper ----------

## Die drei Wände als flache Kästen, Türen bleiben frei: [Mitte x, Mitte z, halbe Breite, halbe Tiefe]
static func kaesten() -> Array[Vector4]:
	var d := DICK * 0.5
	var t := Hausplan.TUER_BREIT * 0.5
	var l: Array[Vector4] = [Vector4(0, -H.y - d, H.x + DICK, d)]
	for e: Array in [[-1.0, Hausplan.TUER.y], [1.0, Hausplan.DURCHGANG.y]]:
		var x: float = e[0] * (H.x + d)
		var ab: float = e[1] - t
		var bis: float = e[1] + t
		l.append(Vector4(x, (-H.y + ab) * 0.5, d, (ab + H.y) * 0.5))
		l.append(Vector4(x, (bis + H.y) * 0.5, d, (H.y - bis) * 0.5))
	return l

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not visible or p.y > _boden + HOCH - 0.3 or waende[0].rotation.x != 0.0:
		return p
	for k in kaesten():
		p = welt.aus_kasten(p, Vector3(k.x, 0, k.y), Vector2(k.z + r, k.w + r), 0.0)
	return p
