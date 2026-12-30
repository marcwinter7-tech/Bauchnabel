class_name Notenflug
extends Node3D
## Notenfänger: Die Töne des Ohrwurms fliegen als leuchtende Noten aus seinem Mund. Wer sie einsaugt, lädt den nächsten Schuss,
## der zieht dann eine Notenlinie hinter sich her. Nur Bild und Klang, jeder Rechner lässt seine eigenen fliegen.

const HOECHSTENS := 14
const LEBT_S := 9.0
const FAENGT_M := 1.1
const LADUNG := 8

class Note:
	var bild: MeshInstance3D
	var ort := Vector3.ZERO
	var tempo := Vector3.ZERO
	var ton := 0
	var alter := 0.0
	var gefangen := false

var welt: Welt
var hoehle: Wurmhoehle
var geladen := PackedInt32Array()     # Töne im Sauger, in der Reihenfolge, in der sie kamen
var _liste: Array[Note] = []
var _spur: Array = []                 # Noten hinter einem Schuss: [Bild, Ort, Tempo, Zeit, Ton]

func aufbauen(w: Welt, h: Wurmhoehle) -> void:
	welt = w
	hoehle = h
	name = "Notenflug"
	if w.ich:
		_verbinden(w.ich)
	else:
		w.ich_da.connect(_verbinden)

func _verbinden(s: Spieler) -> void:
	s.saugen.geschossen.connect(_geschossen)

static func stoff(ton: int) -> StandardMaterial3D:
	return WurmPlatzhalter.farbstoff(Ohrwurm.FARBEN[posmod(ton, Ohrwurm.TOENE)], 0.35, 1.3)

func _bild(ton: int, gross: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = WurmPlatzhalter.note(ton % 3)
	m.material_override = stoff(ton)
	m.scale = Vector3.ONE * gross
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

## Ein Ton verlässt den Mund.
func fliegt(ton: int) -> void:
	if not Spiel.frei("notenfaenger") or _liste.size() >= HOECHSTENS or not welt.ich.im_nabel():
		return
	var n := Note.new()
	n.ton = ton
	n.bild = _bild(ton, 0.7)
	n.ort = hoehle.figur.mund()
	var hin := (hoehle.orte[0] - hoehle.orte[2]).normalized()
	n.tempo = hin * randf_range(2.5, 4.0) + Vector3(randf_range(-1, 1), randf_range(1.4, 2.4), randf_range(-1, 1))
	_liste.append(n)

func _process(dt: float) -> void:
	var ich := welt.ich
	for q in range(_liste.size() - 1, -1, -1):
		var n := _liste[q]
		n.alter += dt
		n.tempo = n.tempo.lerp(Vector3(sin(n.alter * 1.3 + n.ton) * 0.8, 0.15, cos(n.alter * 1.1 + n.ton) * 0.8), dt * 0.9)
		if ich and ich.saugen.an and ich.im_nabel():
			var m: Vector3 = ich.muendung()["ort"]
			var zu := m - n.ort
			if zu.length() < Spiel.wert("saug_reichweite") + 5.0 and (-zu).normalized().dot(ich.blick()) > 0.72:
				n.gefangen = true
				n.tempo = n.tempo.lerp(zu.normalized() * 16.0, 1.0 - exp(-dt * 6.0))
			if n.gefangen and zu.length() < FAENGT_M:
				if geladen.size() < LADUNG:
					geladen.append(n.ton)
				Klang.spiele_flach("note_saug_%d" % n.ton)
				ich.ansicht.note_gefangen()
				n.alter = INF
		n.ort += n.tempo * dt
		if n.alter > LEBT_S:
			n.bild.queue_free()
			_liste.remove_at(q)
			continue
		n.bild.position = n.ort
		n.bild.rotation = Vector3(0, n.alter * 1.6, 0.25 * sin(n.alter * 3.0))
		n.bild.scale = Vector3.ONE * 0.7 * smoothstep(0.0, 0.3, n.alter) * (1.0 - smoothstep(LEBT_S - 1.0, LEBT_S, n.alter))
	for q in range(_spur.size() - 1, -1, -1):
		var s: Array = _spur[q]
		s[3] -= dt
		if s[3] > 0.0:
			continue
		s[2] += Vector3.DOWN * 5.0 * dt
		s[1] += s[2] * dt
		(s[0] as Node3D).visible = true
		(s[0] as Node3D).position = s[1]
		(s[0] as Node3D).rotation.y += dt * 5.0
		if s[3] < -1.6:
			s[0].queue_free()
			_spur.remove_at(q)

## Der geladene Schuss zieht eine Notenlinie hinter sich her und spielt sie ab.
func _geschossen() -> void:
	if geladen.is_empty() or welt.ich == null:
		return
	var o: Vector3 = welt.ich.muendung()["ort"]
	for k in geladen.size():
		var b := _bild(geladen[k], 0.34)
		b.visible = false
		_spur.append([b, o, welt.ich.blick() * 13.0 + Vector3.UP * 2.0, 0.09 * k, geladen[k]])
		get_tree().create_timer(0.09 * k).timeout.connect(Klang.spiele_flach.bind("note_saug_%d" % geladen[k], 1.0, 0.6))
	geladen.clear()
