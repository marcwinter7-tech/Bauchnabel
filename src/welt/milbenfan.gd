class_name Milbenfan
extends Node3D
## Autogramm (Nieserknopf nach Rockos Finale): Auf eurem Sauger steht "Danke. Roland." Je Runde wartet höchstens ein Milbenfan
## am Lagerfeuer. Zeigt man ihm das Autogramm, fällt er kurz um und schenkt euch den nächsten fälligen Fund.

const ORT := Vector2(9.3, 32.0)
const NAH := 1.9
const UMFALLEN_S := 0.35
const LIEGT_S := 1.8

var welt: Welt
var _bild: Node3D
var _ap: AnimationPlayer
var _uhr := -1.0                      # seit er das Autogramm gesehen hat, -1 = wartet noch
var _tut := ""

func _ready() -> void:
	name = "Milbenfan" # muss bei allen gleich heißen, sonst findet das Netz ihn nicht
	_bild = Modelle.laden("milbe_mittel")
	for weg: String in ["Koffer", "Klammer", "Zunge"]:
		(_bild.find_child(weg, true, false) as Node3D).visible = false
	for hut: Node3D in _bild.find_children("Hut_*", "Node3D", true, false):
		hut.visible = hut.name == "Hut_party"
	for t: MeshInstance3D in _bild.find_children("*", "MeshInstance3D", true, false):
		t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[4])
	_bild.scale = Vector3.ONE * 1.7
	add_child(_bild)
	_ap = _bild.find_child("AnimationPlayer", true, false)
	for a: String in ["winken", "ruhe", "jubeln"]:
		_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	visible = false

## Wartet er in dieser Runde noch auf jemanden?
static func wartet() -> bool:
	return Spiel.frei("autogramm") and int(Spiel.stand.rocko.get("fan_runde", -1)) != Spiel.stand.nieser

func nah(o: Vector3) -> bool:
	return _uhr < 0.0 and wartet() and Vector2(o.x - ORT.x, o.z - ORT.y).length() < NAH and o.y > -4.0

func aufforderung() -> String:
	return "E: Dem Fan das Autogramm zeigen"

func benutzen() -> void:
	_zeigen_anfragen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _zeigen_anfragen() -> void:
	if Spiel.bin_gastgeber() and _uhr < 0.0 and wartet():
		var id := welt.schichtwelt.funde.art_ziehen()
		_gesehen.rpc()
		Spiel.rocko_merken("fan_runde", Spiel.stand.nieser)
		await get_tree().create_timer(UMFALLEN_S + LIEGT_S, false).timeout
		if is_inside_tree():
			welt.schichtwelt.funde.ueberspringen() # er hatte ihn schon in der Tasche
			Spiel.fund_auszahlen(Fundstuecke.wert(), id)

@rpc("authority", "call_local", "reliable")
func _gesehen() -> void:
	_uhr = 0.0
	Klang.spiele("milben_hey", global_position, 1.25, 1.0)
	welt.effekte.zeigen("glitzer", global_position + Vector3.UP)

func _process(dt: float) -> void:
	visible = wartet() or _uhr >= 0.0
	if not visible:
		return
	var g := welt.gelaende
	position = Vector3(ORT.x, g.hoehe(ORT.x, ORT.y) + g.versatz(ORT.x, ORT.y), ORT.y)
	var hin := welt.ich.ort - position
	if hin.length() < 14.0:
		rotation.y = lerp_angle(rotation.y, atan2(hin.x, hin.z), 1.0 - exp(-6.0 * dt))
	var kipp := 0.0
	if _uhr >= 0.0:
		var alt := _uhr
		_uhr += dt
		kipp = smoothstep(0.0, UMFALLEN_S, _uhr) * (1.0 - smoothstep(LIEGT_S, LIEGT_S + 0.3, _uhr))
		if alt < UMFALLEN_S and _uhr >= UMFALLEN_S:
			Klang.spiele("sofa", global_position, 1.7, 0.6)
		if int(Spiel.stand.rocko.get("fan_runde", -1)) != Spiel.stand.nieser:
			_uhr = -1.0 # neue Runde, neuer Fan
	_bild.rotation.x = -PI * 0.5 * kipp
	_bild.position.y = 0.16 * sin(kipp * PI) + 0.12 * kipp
	_spielen("ruhe" if _uhr >= 0.0 and _uhr < LIEGT_S else "jubeln" if _uhr >= 0.0 else "winken")

func _spielen(a: String) -> void:
	if a != _tut:
		_tut = a
		_ap.play(a, 0.2)
