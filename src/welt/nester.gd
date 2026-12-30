class_name Nester
extends Node3D
## Fusselnester: Klumpen aus je 40 sichtbaren Fusseln, verfilzt mit Haar.

const RADIUS := 1.25

class Nest:
	var ort := Vector3.ZERO
	var rest := 40
	var voll := 40
	var mm: MultiMesh
	var bild: MultiMeshInstance3D
	var plaetze: PackedVector3Array
	var farben: PackedColorArray
	var zittern := 0.0

var gelaende: Gelaende
var liste: Array[Nest] = []
var _netz: Mesh
var _uhr := 0.0

func aufbauen(orte: Array[Vector3], voll: int, reste: PackedFloat32Array, netz: Mesh) -> void:
	leeren()
	_netz = netz
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 31
	for k in orte.size():
		var n := Nest.new()
		n.ort = orte[k]
		n.voll = voll
		n.rest = int(reste[k])
		n.mm = MultiMesh.new()
		n.mm.transform_format = MultiMesh.TRANSFORM_3D
		n.mm.use_colors = true
		n.mm.use_custom_data = true
		n.mm.mesh = netz
		n.mm.instance_count = voll
		for i in voll:
			# dichte Kugelpackung: innen zuerst, damit außen zuerst gezupft wird
			var r := RADIUS * pow((i + 0.5) / voll, 0.36)
			var y := 1.0 - 2.0 * fposmod(i * 0.618034, 1.0)
			var w := i * 2.399963 + zufall.randf() * 0.4
			var q := sqrt(1.0 - y * y)
			var p := Vector3(cos(w) * q, y * 0.72, sin(w) * q) * r
			n.plaetze.append(p)
			n.farben.append(Fusselfeld.FARBEN[zufall.randi() % 8])
			n.mm.set_instance_color(i, n.farben[i])
			n.mm.set_instance_custom_data(i, Color(1, 1, 1, 1) * lerpf(0.35, 1.0, r / RADIUS))
			_setzen(n, i, i < n.rest, 1.0, Vector3.ZERO)
		n.bild = MultiMeshInstance3D.new()
		n.bild.multimesh = n.mm
		n.bild.position = n.ort + Vector3.UP * RADIUS * 0.55
		n.bild.custom_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6))
		n.bild.visible = n.rest > 0
		add_child(n.bild)
		liste.append(n)

func leeren() -> void:
	for n in liste:
		n.bild.queue_free()
	liste.clear()

func _setzen(n: Nest, i: int, da: bool, gross: float, versatz: Vector3) -> void:
	var g := (0.62 + 0.2 * fposmod(i * 0.37, 1.0)) * gross if da else 0.0
	var b := Basis.from_euler(Vector3(i * 1.7, i * 2.3, i * 0.9)).scaled(Vector3.ONE * g)
	n.mm.set_instance_transform(i, Transform3D(b, n.plaetze[i] + versatz))

func ort(nr: int) -> Vector3:
	return liste[nr].ort + Vector3.UP * RADIUS * 0.55

func menge(nr: int) -> int:
	return liste[nr].rest

func im_kegel(von: Vector3, richtung: Vector3, weite: float, cos_winkel: float) -> int:
	var bestes := -1
	var beste := weite
	for k in liste.size():
		if liste[k].rest <= 0:
			continue
		var d := ort(k) - von
		var l := d.length() - RADIUS * 0.6
		if l < beste and (l < 1.0 or d.normalized().dot(richtung) > cos_winkel):
			beste = l
			bestes = k
	return bestes

## Nimmt Fusseln von außen ab und sagt, wo sie waren.
func abnehmen(nr: int, anzahl: int) -> Array:
	var n := liste[nr]
	var aus := []
	for k in mini(anzahl, n.rest):
		n.rest -= 1
		_setzen(n, n.rest, false, 1.0, Vector3.ZERO)
		aus.append([ort(nr) + n.plaetze[n.rest], n.farben[n.rest]])
	n.zittern = 0.35
	if n.rest <= 0:
		n.bild.visible = false
	return aus

func zittern(nr: int, anteil: float) -> void:
	if nr < liste.size():
		liste[nr].zittern = anteil

func _process(dt: float) -> void:
	_uhr += dt
	for n in liste:
		if n.zittern <= 0.0 or n.rest <= 0:
			continue
		var z := minf(n.zittern, 1.0)
		var s := z * z * 0.13
		n.bild.position = n.ort + Vector3.UP * RADIUS * 0.55 + Vector3(sin(_uhr * 71.0), sin(_uhr * 57.0), sin(_uhr * 63.0)) * s
		n.bild.scale = Vector3.ONE * (1.0 - 0.12 * z) + Vector3(sin(_uhr * 40.0), 0.0, cos(_uhr * 40.0)) * 0.05 * z
		n.zittern -= dt * 0.8
		if n.zittern <= 0.0:
			n.bild.scale = Vector3.ONE
			n.bild.position = n.ort + Vector3.UP * RADIUS * 0.55
