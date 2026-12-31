class_name Milbenmuehle
extends Node3D
## Die Milbenmühle: eine zweite, kleine Mühle aus einer Pillendose neben der großen. Zwei Milben drehen die Kurbel.
## Ihr Schwung steigt mit jeder Ladung vom Volk und geht nie ganz aus. Geld rechnet sie keines, das steht in balancing.json.

const ORT := Vector2(-4.4, 27.2)
const PLATZ_R := 1.5
const SCHWUNG_MIN := 0.25
const RUNDE_S := 0.8                  # passt zur Bewegung "mahlen" und zum Klang

var welt: Welt
var schwung := SCHWUNG_MIN
var _modell: Node3D
var _ap: AnimationPlayer
var _rad: Node3D
var _milben: Array[AnimationPlayer] = []
var _auswurf: Node3D
var _ruhe := Vector3.ZERO
var _plopp := Feder.new(150.0, 9.0)
var _muenze := 0.0
var _stoss := 0.0
var _alter := 0.0

func _ready() -> void:
	name = "Milbenmuehle"
	visible = false

func hindernis() -> Vector3:
	return Vector3(ORT.x, PLATZ_R, ORT.y)

func steht() -> bool:
	return _modell != null

func _bauen() -> void:
	_modell = Modelle.laden("milbenmuehle")
	add_child(_modell)
	_ap = _modell.find_child("AnimationPlayer", true, false)
	_ap.get_animation("mahlen").loop_mode = Animation.LOOP_LINEAR
	_rad = _modell.find_child("Schwungrad", true, false)
	_auswurf = _modell.find_child("Auswurf", true, false)
	for k in 2:
		var m := Modelle.laden("milbe")
		(_modell.find_child("Platz_%d" % (k + 1), true, false) as Node3D).add_child(m)
		m.rotation.y = PI * 0.5 if k == 0 else -PI * 0.5
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			(m.find_child(was, true, false) as Node3D).visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "zylinder"][k])
		for t: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[1 + k * 2])
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ap.get_animation("klopfen").loop_mode = Animation.LOOP_LINEAR
		ap.play("klopfen")
		ap.seek(k * 0.25)
		_milben.append(ap)
	var g := welt.gelaende
	_ruhe = Vector3(ORT.x, g.hoehe(ORT.x, ORT.y) - 0.05, ORT.y)
	var neigung := Vector3(g.hoehe(ORT.x - 1.0, ORT.y) - g.hoehe(ORT.x + 1.0, ORT.y), 2.0, g.hoehe(ORT.x, ORT.y - 1.0) - g.hoehe(ORT.x, ORT.y + 1.0)).normalized()
	basis = Basis(Quaternion(Vector3.UP, neigung)) * Basis(Vector3.UP, atan2(Gelaende.LAGER.x - ORT.x, Gelaende.LAGER.y - ORT.y))
	welt.haarfeld.raeumen(Vector3(ORT.x, 0, ORT.y), PLATZ_R + 0.4)
	welt.flaum.maehen(_ruhe, PLATZ_R + 0.4)
	welt.hindernis_dazu(hindernis())
	visible = true
	if _alter > 3.0: # gerade gekauft, nicht geladen
		_plopp.x = Vector3.ONE * -1.0
		Klang.spiele("muehle_klein", _ruhe, 1.2)

## Alle paar Sekunden kommt eine Ladung vom Volk: ein Stoß für den Schwung. Je voller das Volk, desto öfter.
func _ladung(dt: float, nah: bool) -> void:
	_stoss -= dt
	if _stoss > 0.0 or Spiel.stand.milben <= 0.0:
		return
	var voll := clampf(Spiel.stand.milben / maxf(1.0, Milben.plaetze(Spiel.bal, Spiel.werte(), Spiel.stand.haus_licht.size())), 0.0, 1.0)
	_stoss = lerpf(3.4, 1.7, voll)
	schwung = minf(1.0, schwung + lerpf(0.12, 0.2, voll))
	if nah:
		Nachlauf.spiele(_ap, "treffer", 0.14)
		_ap.queue("mahlen")

func _process(dt: float) -> void:
	_alter += dt
	if _modell == null:
		if Spiel.frei("milbenmuehle"):
			_bauen()
		return
	if not Spiel.frei("milbenmuehle"): # nach dem Großen Nieser muss sie neu verdient werden
		visible = false
		Klang.schleife("muehle_klein", 0.0)
		return
	visible = true
	schwung = maxf(SCHWUNG_MIN, schwung - dt * 0.05)
	position = _ruhe + Vector3.UP * welt.gelaende.versatz(ORT.x, ORT.y)
	scale = Vector3.ONE * maxf(0.12, 1.0 + _plopp.schritt(dt).x)
	var weit := welt.ich.ort.distance_to(position)
	Klang.schleife("muehle_klein", 0.5 * clampf(1.0 - weit / 13.0, 0.0, 1.0), 0.7 + 0.5 * schwung)
	_ladung(dt, weit < 25.0)
	if weit > 60.0:
		return
	var tempo := 0.7 + 0.8 * schwung
	if not _ap.is_playing():
		_ap.play("mahlen")
	_ap.speed_scale = tempo
	for ap in _milben:
		ap.speed_scale = tempo * 0.625
	_muenze -= dt * schwung
	if _muenze <= 0.0 and Spiel.stand.milben > 0.0 and weit < 20.0:
		_muenze = 0.9
		welt.effekte.zeigen("muenzen", _auswurf.global_position)
		Klang.spiele("muenze", _auswurf.global_position, 1.6, 0.35)
