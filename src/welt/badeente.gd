class_name Badeente
extends Node3D
## Das Wrack im Schlammsee: eine neun Meter lange Badeente. Man kann auf ihr herumlaufen,
## wer ihr auf den Kopf springt, wird hochgequietscht, und im Rumpf liegt ein kleiner Schatz.

const LAGE := Vector3(-6.0, 0.0, -4.6)
const DREHUNG := Vector3(0.10, 1.95, 0.17)
const SITZT := 0.55                   # so tief steckt sie im Grund
const STUFE := 0.75                   # höher als das ist sie im Weg
const HUEPFER := 10.5
const NAH := 7.5

var see: Schlammsee
var geleert := false
var gesehen := false                  # schon einmal erkannt
var _oben := PackedFloat32Array()     # Oberkante der Ente je Rasterpunkt
var _modell: Node3D
var _ap: AnimationPlayer
var _schatz: Array[Node3D] = []
var _y := 0.0
var _uhr := 0.0
var _zieht := Vector3.ZERO            # am Ende der Schicht: Strudel

func _ready() -> void:
	name = "Badeente"
	_y = see.masse.grund(LAGE.x, LAGE.z) - SITZT
	_modell = Modelle.laden("badeente")
	_modell.rotation = DREHUNG
	add_child(_modell)
	_ap = _modell.find_child("AnimationPlayer", true, false)
	position = Vector3(LAGE.x, _y, LAGE.z)
	_oben.resize(Masse.N * Masse.N)
	_oben.fill(-1000.0)
	for n: MeshInstance3D in _modell.find_children("Kollision*", "MeshInstance3D", true, false):
		n.visible = false
		var lage := Transform3D(Basis.from_euler(DREHUNG), Vector3(LAGE.x, _y, LAGE.z)) * _lage_in(n)
		for f in n.mesh.get_surface_count():
			var a := n.mesh.surface_get_arrays(f)
			Chipboden._eintragen(_oben, lage * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array), a[Mesh.ARRAY_INDEX], Vector3.ZERO)
	for k in 5:
		var platz := _modell.find_child("Schatz_%d" % k, true, false) as Node3D
		var kugel := MeshInstance3D.new()
		kugel.mesh = Look.netz("fussel", "FusselNah%d" % k)
		kugel.material_override = Look.stoff("Gold")
		kugel.scale = Vector3.ONE * 0.55
		kugel.visible = not geleert
		platz.add_child(kugel)
		_schatz.append(kugel)
	_horchen.call_deferred()

## Beim Laden entsteht der See vor den Spielern.
func _horchen() -> void:
	see.welt.ich.gelandet.connect(_gelandet)

func _lage_in(n: Node3D) -> Transform3D:
	var t := Transform3D()
	var k: Node = n
	while k != _modell:
		if k is Node3D:
			t = (k as Node3D).transform * t
		k = k.get_parent()
	return t

func oberkante(x: float, z: float) -> float:
	if Vector2(x - LAGE.x, z - LAGE.z).length() > NAH or _zieht != Vector3.ZERO:
		return -1000.0
	return _oben[see.masse._punkt(x, z)]

func im_weg(p: Vector3) -> bool:
	return oberkante(p.x, p.z) > p.y + 0.3

## Worauf man steht: die Ente, wenn man oben ankommt, sonst der Boden daneben.
func standhoehe(x: float, z: float, h: float, fuss: float) -> float:
	var o := oberkante(x, z)
	return maxf(h, o) if o < fuss + STUFE + 0.3 else h

func hindernis_weg(p: Vector3) -> Vector3:
	for k in 5:
		if oberkante(p.x, p.z) <= p.y + STUFE:
			return p
		var weg := Vector2(p.x - LAGE.x, p.z - LAGE.z)
		weg = weg.normalized() if weg.length() > 0.1 else Vector2.RIGHT
		p += Vector3(weg.x, 0, weg.y) * 0.25
	return p

func kopf() -> Vector3:
	return Vector3(LAGE.x, _y, LAGE.z) + Basis.from_euler(DREHUNG) * Vector3(0, 8.17, 1.7)

func loch() -> Vector3:
	return Vector3(LAGE.x, _y, LAGE.z) + Basis.from_euler(DREHUNG) * Vector3(2.9, 1.83, 0.68)

## Wer auf der Ente landet, hört sie. Auf dem Kopf wirft sie einen hoch.
func _gelandet(wucht: float) -> void:
	var sp := see.welt.ich
	if oberkante(sp.ort.x, sp.ort.z) < sp.ort.y - 0.4 or wucht < 3.0:
		return
	see.welt.schichtwelt.ente_quietscht.rpc()
	if Vector2(sp.ort.x - kopf().x, sp.ort.z - kopf().z).length() < 2.6:
		sp.schleudern(Vector3(sp.tempo.x, HUEPFER, sp.tempo.z))

func leer_zeigen(leer: bool) -> void:
	geleert = leer
	for s in _schatz:
		s.visible = not leer

func quietschen() -> void:
	_ap.stop()
	_ap.play("quietschen")
	Klang.spiele("ente_quietscht", kopf(), randf_range(0.95, 1.05))

func schatz_nah(ort: Vector3) -> bool:
	return not geleert and see.masse.spiegel < loch().y + 0.6 and ort.distance_to(loch()) < 3.4

## Bei allen: Die fünf Goldfusseln fallen heraus.
func ausraeumen(kennung: int) -> void:
	if geleert:
		return
	geleert = true
	quietschen()
	for k in 5:
		_schatz[k].visible = false
		var s := see.welt.schichtwelt
		var menge := Spiel.bal.flocke(4) * 6.0
		var wert := menge * float(Spiel.bal.schicht(4)["wert"]) * float(Spiel.bal.roh["goldfussel"]["wert_mal"])
		var aus := (loch() - Vector3(LAGE.x, loch().y, LAGE.z)).normalized()
		see.welt.fusselfeld.anlegen(loch() + aus * 0.6, aus.rotated(Vector3.UP, (k - 2) * 0.35) * 4.0 + Vector3.UP * 4.0, menge, wert, Color(1.0, 0.62, 0.1), Tank.art_fuer(4, 4), kennung + k)
		s.welt.effekte.zeigen("funken", loch())

func _process(dt: float) -> void:
	_uhr += dt
	if _zieht != Vector3.ZERO:
		position = position.lerp(_zieht, 1.0 - exp(-dt * 1.4))
		rotate_y(dt * 2.6)
		return
	position.y = _y + see.welt.gelaende.versatz(LAGE.x, LAGE.z) - see.welt.gelaende.luft
	if not gesehen and see.masse.spiegel < kopf().y - 1.2 and see.welt.ich.im_nabel():
		gesehen = true
		see.welt.einblendung.emit("Da liegt eine ENTE!", "Neun Meter Badewannenglück, mitten im Schlamm.")
		quietschen()

## Am Ende dreht sie sich mit in den Abfluss.
func hinunter(ziel: Vector3) -> void:
	_zieht = ziel
