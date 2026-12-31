class_name Laufrad
extends Node3D
## Laufrad-Motor: Sieben Milben rennen hinten im Rucksacksauger. Saugt man, rennen sie schneller, danach hecheln sie.
## Nur Bild und Klang. Wie viel es bringt, steht in Milben.laufrad().

const LAGE := Vector3(0, -0.05, -0.175)
const GROESSE := 0.62
const KLEIN := 0.24
const RUHIG := TAU / 2.4              # so schnell dreht es sich nebenbei
const SCHNELL := TAU / 0.6            # passt zum Klang: eine Runde je 0,6 s
const HECHELT_S := 3.0

var spieler: Spieler
var _rad: Node3D
var _milben: Array[AnimationPlayer] = []
var _tempo := 0.0
var _hechelt := 0.0
var _schlaf := false

## Hängt das Rad an den Rucksacksauger. An jedem anderen Sauger ist kein Platz dafür.
static func anbauen(s: Spieler, modell: Node3D) -> Laufrad:
	var koerper := modell.find_child("Koerper", true, false) as Node3D
	if koerper == null or not Modelle.da("laufrad"):
		return null
	var l := Laufrad.new()
	l.spieler = s
	koerper.add_child(l)
	return l

func _ready() -> void:
	position = LAGE
	rotation.x = -PI * 0.5
	scale = Vector3.ONE * GROESSE
	var m := Modelle.laden("laufrad", true)
	add_child(m)
	_rad = m.find_child("Rad", true, false)
	for k in 7:
		var platz := m.find_child("Platz_%d" % (k + 1), true, false) as Node3D
		var n := Modelle.laden("milbe_mittel", true)
		n.scale = Vector3.ONE * KLEIN
		platz.add_child(n)
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			var teil := n.find_child(was, true, false) as Node3D
			if teil:
				teil.visible = false
		for h: Node3D in n.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "erbse", "party"][k % 3]) and k % 2 == 0
		for t: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[k])
		var ap := n.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for a: String in ["ruhe", "laufen", "rennen"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		ap.play("laufen")
		ap.seek(k * 0.057)
		_milben.append(ap)

func _process(dt: float) -> void:
	var an := Spiel.frei("laufrad") and Spiel.stand.milben > 0.0
	visible = an
	if not an or not is_visible_in_tree():
		if not _schlaf:
			_schlaf = true
			Klang.schleife("laufrad", 0.0)
		return
	_schlaf = false
	var zieht := spieler.saugen.anlauf
	if zieht > 0.5:
		_hechelt = HECHELT_S
	elif _hechelt > 0.0:
		_hechelt -= dt
	var pause := zieht <= 0.5 and _hechelt > 0.0
	var soll := lerpf(RUHIG, SCHNELL, zieht) * (0.0 if pause and _hechelt < HECHELT_S - 0.6 else 1.0)
	_tempo = lerpf(_tempo, soll, 1.0 - exp(-dt * 5.0))
	_rad.rotate_object_local(Vector3.RIGHT, _tempo * dt)
	for k in _milben.size():
		var ap := _milben[k]
		var a := "rennen" if zieht > 0.4 else "ruhe" if pause else "laufen"
		if ap.current_animation != a:
			Nachlauf.spiele(ap, a, 0.15)
		# Beim Hecheln pumpt der ganze Körper, jede in ihrem eigenen Takt
		var h := absf(sin(_hechelt * 13.0 + k)) * 0.16 if pause else 0.0
		(ap.get_parent() as Node3D).scale = Vector3(1.0 + h * 0.4, 1.0 - h, 1.0 + h * 0.4) * KLEIN
		ap.speed_scale = clampf(_tempo / SCHNELL * 1.3, 0.6, 1.4)
	if spieler == spieler.welt.ich:
		Klang.schleife("laufrad", 0.42 * smoothstep(0.1, 0.9, _tempo / SCHNELL), clampf(_tempo / SCHNELL, 0.4, 1.1))
