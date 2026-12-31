class_name KleinerFussel
extends Node3D
## Der Urfussel, so wie er wirklich ist: 80 cm, rosig, vier Haare, und ab dem zweiten Bild mit Mützchen.
## Nur Aussehen und Bewegung. Wo er steht, sagt das Bild, in dem er mitspielt.

var ap: AnimationPlayer
var muetze: Node3D
var _halt: Node3D
var _ruhe := "schlottern"
var _modell: Node3D
var _rutscht := 0.0                   # 1 = die Mütze sitzt über den Augen
var _bommel := Feder.new(70.0, 5.0)
var _letzter := Vector3.ZERO
var _hopp := Feder.new(120.0, 9.0)

func _init() -> void:
	name = "KleinerFussel"

func _ready() -> void:
	_modell = Modelle.laden("urfussel")
	add_child(_modell)
	ap = _modell.find_child("AnimationPlayer", true, false)
	for a in Urfussel.SCHLEIFEN:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_halt = _modell.find_child("Muetzenhalt", true, false)
	ruhe(_ruhe, 0.0)

func ruhe(a: String, ueber := 0.4) -> void:
	_ruhe = a
	if ap:
		Nachlauf.spiele(ap, a, ueber)

func tut(a: String, ueber := 0.2, danach := "") -> float:
	if danach != "":
		_ruhe = danach
	Nachlauf.spiele(ap, a, ueber)
	ap.queue(_ruhe)
	return ap.get_animation(a).length

## Am Ende ist alles gut: Beim Sitzen und Winken gehen die Brauen hoch. Die Bewegungen gehören danach nur noch diesem einen Fussel.
func froh() -> void:
	var alt := ap.get_animation_library("")
	var neu := AnimationLibrary.new()
	for n in alt.get_animation_list():
		var a := alt.get_animation(n)
		if n in ["sitzen", "winken"]:
			a = a.duplicate(true)
			var pfad := ""
			for k in range(a.get_track_count() - 1, -1, -1):
				var p := str(a.track_get_path(k))
				if p.contains(":"):
					pfad = p.get_slice(":", 0)
				if p.contains(":Braue_"):
					a.remove_track(k)
			for seite: Array in [["Braue_L", 0.30], ["Braue_R", -0.30]]:
				var k := a.add_track(Animation.TYPE_ROTATION_3D)
				a.track_set_path(k, NodePath("%s:%s" % [pfad, seite[0]]))
				a.rotation_track_insert_key(k, 0.0, Quaternion(Vector3.BACK, 2.0 * float(seite[1])))
		neu.add_animation(n, a)
	ap.stop()
	ap.remove_animation_library("")
	ap.add_animation_library("", neu)
	ruhe(_ruhe, 0.0)

func quiek(tonhoehe := 1.0, laut := 1.0) -> void:
	Klang.spiele("ur_quiek", global_position + Vector3.UP * 0.6, tonhoehe, laut)

func huepfen(kraft := 1.0) -> void:
	_hopp.stoss(Vector3.UP * 3.2 * kraft)

func muetze_auf(sofort := false) -> void:
	if muetze == null:
		muetze = Modelle.laden("muetzchen")
		add_child(muetze)
	_rutscht = 0.0 if sofort else 1.0

func muetze_richten() -> void:
	tut("muetze_richten")
	create_tween().tween_property(self, "_rutscht", 0.0, 0.5).set_delay(0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func kopf() -> Vector3:
	return _halt.global_position

func _process(dt: float) -> void:
	_modell.position.y = absf(_hopp.schritt(dt).y)
	if muetze == null:
		return
	var v := (global_position - _letzter) / maxf(dt, 0.001)
	_letzter = global_position
	_bommel.v -= v.limit_length(8.0) * dt * 1.6
	var b := _bommel.schritt(dt)
	var t := _halt.global_transform
	var gross := global_basis.get_scale().x
	var hoch := 1.0 - _rutscht         # sitzt sie, rutscht sie ein Stück in den Nacken, sonst schneidet der Rand die Augen an und er schaut böse
	var lage := Basis.from_euler(Vector3(0.34 * _rutscht - 0.26 * hoch + b.z * 0.25, 0, 0.10 - b.x * 0.25))
	muetze.global_transform = Transform3D(t.basis.orthonormalized() * lage * Basis.from_scale(Vector3.ONE * gross), t.origin + t.basis.orthonormalized() * Vector3(0, -0.10 * _rutscht + 0.035 * hoch, 0.03 * _rutscht - 0.02 * hoch) * gross)
