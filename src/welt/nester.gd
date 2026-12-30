class_name Nester
extends Node3D
## Fusselnester: verfilzte Klumpen aus je 40 Fusseln. Beim Zupfen schrumpft das Nest sichtbar.

const RADIUS := 1.25

class Nest:
	var ort := Vector3.ZERO
	var rest := 40
	var voll := 40
	var nah: MeshInstance3D
	var fern: MeshInstance3D
	var bild: Node3D
	var drehung := 0.0
	var groesse := Feder.new(260.0, 10.0)
	var zittern := 0.0

var gelaende: Gelaende
var liste: Array[Nest] = []
var _uhr := 0.0
var _wuerfel := RandomNumberGenerator.new()

func aufbauen(orte: Array[Vector3], voll: int, reste: PackedFloat32Array) -> void:
	leeren()
	var mat := Look.material("nest").duplicate() as ShaderMaterial
	mat.set_shader_parameter("boden_folgen", true)
	for k in orte.size():
		var n := Nest.new()
		n.ort = orte[k]
		n.voll = voll
		n.rest = int(reste[k])
		n.drehung = k * 2.4
		n.bild = Node3D.new()
		n.nah = _netz("Nest%dNah" % (k % 2), mat, 0.0, 16.0)
		n.fern = _netz("Nest%dFern" % (k % 2), mat, 16.0, 0.0)
		n.bild.add_child(n.nah)
		n.bild.add_child(n.fern)
		n.bild.position = n.ort
		n.bild.rotation.y = n.drehung
		n.groesse.x = Vector3.ONE * _soll(n)
		n.groesse.ziel = n.groesse.x
		n.bild.scale = n.groesse.x
		n.bild.visible = n.rest > 0
		add_child(n.bild)
		liste.append(n)

func _netz(name: String, mat: Material, von: float, bis: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Look.netz("nest", name)
	mi.material_override = mat
	mi.visibility_range_begin = von
	mi.visibility_range_end = bis
	return mi

func _soll(n: Nest) -> float:
	return pow(maxf(n.rest, 3.0) / n.voll, 0.33)

func leeren() -> void:
	for n in liste:
		n.bild.queue_free()
	liste.clear()

func ort(nr: int) -> Vector3:
	return liste[nr].ort + Vector3.UP * RADIUS * 0.45 * _soll(liste[nr])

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

## Nimmt Fusseln von der Oberfläche ab und sagt, wo sie waren.
func abnehmen(nr: int, anzahl: int) -> Array:
	var n := liste[nr]
	var aus := []
	for k in mini(anzahl, n.rest):
		n.rest -= 1
		# rundum verteilt, bei jedem Mitspieler gleich
		var y := fposmod(n.rest * 0.618034, 1.0) * 0.9
		var w := n.rest * 2.399963 + n.drehung
		var q := sqrt(1.0 - y * y)
		_wuerfel.seed = nr * 1000 + n.rest
		aus.append([n.ort + Vector3(cos(w) * q, y * 0.8, sin(w) * q) * RADIUS * _soll(n), Look.fussel_farbe(_wuerfel)])
	n.zittern = 0.5
	n.groesse.ziel = Vector3.ONE * _soll(n)
	if n.rest <= 0:
		n.bild.visible = false
	return aus

func zittern(nr: int, anteil: float) -> void:
	if nr < liste.size():
		liste[nr].zittern = anteil

func _process(dt: float) -> void:
	_uhr += dt
	for n in liste:
		if n.rest <= 0 or (n.zittern <= 0.0 and n.groesse.v.length_squared() < 0.0001 and n.groesse.x.distance_squared_to(n.groesse.ziel) < 0.0001):
			continue
		var z := clampf(n.zittern, 0.0, 1.0)
		n.bild.position = n.ort + Vector3(sin(_uhr * 71.0), absf(sin(_uhr * 57.0)), sin(_uhr * 63.0)) * z * z * 0.13
		n.bild.scale = n.groesse.schritt(dt) * (1.0 - 0.12 * z) + Vector3(sin(_uhr * 40.0), 0.5 * sin(_uhr * 33.0), cos(_uhr * 40.0)) * 0.05 * z
		n.zittern -= dt * 0.8
