class_name Stylisten
extends Node3D
## Stylisten-Milben mit Kamm und Nietenband: Sie laufen von Haar zu Haar und kämmen. Nur fürs Auge, die Wirkung steht in den Käufen.
## Jeder Rechner lässt seine eigenen laufen.

const ANZAHL := 10
const TEMPO := 2.6
const ABSTAND := 0.95                 # so weit vor dem Haar bleiben sie stehen
const KAEMMT_S := Vector2(4.0, 9.0)

class Milbe:
	var bild: Node3D
	var ap: AnimationPlayer
	var ort := Vector2.ZERO
	var ziel := Vector2.ZERO
	var haar := -1
	var rest := 0.0

var welt: Welt
var wald: Stachelwald
var _liste: Array[Milbe] = []

func aufbauen() -> void:
	name = "Stylisten"
	if Spiel.frei("stylisten"):
		kommen()

func kommen() -> void:
	if not _liste.is_empty():
		return
	for k in ANZAHL:
		var m := Milbe.new()
		m.bild = Modelle.laden("milbe_mittel")
		m.ap = m.bild.find_child("AnimationPlayer", true, false)
		for a: String in ["laufen", "klopfen", "tanzen"]:
			m.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		for weg: String in ["Koffer", "Klammer", "Zunge"]:
			(m.bild.find_child(weg, true, false) as Node3D).visible = false
		for hut: Node3D in m.bild.find_children("Hut_*", "Node3D", true, false):
			hut.visible = false
		for t: MeshInstance3D in m.bild.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[(k * 3 + 2) % 8])
		_anziehen(m.bild, "Kopf", "nietenband", "Band_milbe")
		_anziehen(m.bild, "Arm_R", "stylistenkamm", "Kamm").position = Vector3(0.03, -0.1, 0.09)
		add_child(m.bild)
		_liste.append(m)
		m.haar = _haar_suchen(randi() % maxi(1, wald.liste.size()))
		_hinstellen(m)
		m.ort = m.ziel

func _anziehen(milbe: Node3D, wohin: String, datei: String, knoten: String) -> Node3D:
	var alle := Modelle.laden(datei)
	var n := alle.find_child(knoten, true, false) as Node3D
	n.owner = null
	n.get_parent().remove_child(n)
	alle.free()
	n.position = Vector3.ZERO
	(milbe.find_child(wohin, true, false) as Node3D).add_child(n)
	return n

## Das nächste noch stehende Haar ab dieser Nummer, -1 = keins mehr
func _haar_suchen(ab: int) -> int:
	for k in wald.liste.size():
		var q := (ab + k) % wald.liste.size()
		if wald.steht(q):
			return q
	return -1

func _hinstellen(m: Milbe) -> void:
	if m.haar >= 0:
		var h := wald.liste[m.haar]
		m.ziel = Vector2(h.x, h.z) + Vector2.from_angle(randf() * TAU) * ABSTAND
	m.rest = randf_range(KAEMMT_S.x, KAEMMT_S.y)

func _process(dt: float) -> void:
	for m in _liste:
		var weg := m.ziel - m.ort
		if weg.length() > 0.12:
			m.ort += weg.limit_length(TEMPO * dt)
			m.bild.rotation.y = lerp_angle(m.bild.rotation.y, atan2(weg.x, weg.y), 1.0 - exp(-dt * 10.0))
			_spielen(m, "laufen")
		elif m.haar < 0:
			_spielen(m, "tanzen")
		else:
			var h := wald.liste[m.haar]
			m.bild.rotation.y = lerp_angle(m.bild.rotation.y, atan2(h.x - m.ort.x, h.z - m.ort.y), 1.0 - exp(-dt * 8.0))
			_spielen(m, "klopfen")
			m.rest -= dt
			if m.rest <= 0.0 or not wald.steht(m.haar):
				m.haar = _haar_suchen(m.haar + 1 + randi() % 6)
				_hinstellen(m)
		m.bild.position = Vector3(m.ort.x, welt.standhoehe(m.ort.x, m.ort.y) + welt.gelaende.versatz(m.ort.x, m.ort.y), m.ort.y)

func _spielen(m: Milbe, was: String) -> void:
	if m.ap.current_animation != was:
		Nachlauf.spiele(m.ap, was, 0.15)
