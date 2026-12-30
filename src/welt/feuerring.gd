class_name Feuerring
extends Node3D
## Vor jedem Trichter brennt ein Ring und dreht sich dem Schützen zu. Was hindurchfliegt, wird geröstet: +30 % Geld.

const ABSTAND := 2.5
const HOCH := 1.9                 # über der Trichteröffnung, dort läuft der Bogen eines guten Schusses
const RADIUS := 1.25
const DREHEN := 1.4               # Bogenmaß je Sekunde, wer rennt, ist schneller

class Ring:
	var bild: Node3D
	var spieler: AnimationPlayer
	var winkel := 0.0
	var lichter: Array[OmniLight3D] = []
	var puls := 0.0

var welt: Welt
var _liste: Array[Ring] = []
var _uhr := 0.0
var _ton := 0.0

func _ready() -> void:
	welt.fusselfeld.geroestet.connect(_treffer)

func _neu() -> void:
	var r := Ring.new()
	r.bild = Modelle.laden("feuerring")
	r.spieler = r.bild.find_child("AnimationPlayer", true, false)
	for name: String in ["Licht_1", "Licht_2"]:
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.omni_range = 5.0
		r.bild.find_child(name, true, false).add_child(l)
		r.lichter.append(l)
	add_child(r.bild)
	_liste.append(r)

func _process(dt: float) -> void:
	_uhr += dt
	_ton -= dt
	var feld := welt.fusselfeld
	visible = Spiel.frei("feuerring")
	if not visible:
		feld.ringe.clear()
		return
	while _liste.size() < feld.trichter.size():
		_neu()
	feld.ringe.resize(_liste.size())
	for k in _liste.size():
		var r := _liste[k]
		var t := feld.trichter[k]
		var hin := welt.ich.ort - t
		if Vector2(hin.x, hin.z).length() > 1.5:
			r.winkel = rotate_toward(r.winkel, atan2(hin.x, hin.z), DREHEN * dt)
		var achse := Vector3(sin(r.winkel), 0, cos(r.winkel))
		var ort := t + achse * ABSTAND + Vector3.UP * HOCH
		feld.ringe[k] = Transform3D(Basis(Vector3.UP, r.winkel), ort)
		r.bild.position = ort + Vector3.UP * welt.gelaende.versatz(ort.x, ort.z)
		r.bild.rotation.y = r.winkel
		(r.bild.find_child("Halterung", true, false) as Node3D).scale.y = clampf((ort.y - welt.gelaende.hoehe(ort.x, ort.z) + 0.2) / 2.7, 0.6, 3.0)
		r.puls = maxf(0.0, r.puls - dt * 3.0)
		for l in r.lichter:
			l.light_energy = 1.6 + 0.5 * sin(_uhr * 13.0 + k) + 3.0 * r.puls

func _treffer(ort: Vector3, nr: int) -> void:
	if nr >= _liste.size():
		return
	var r := _liste[nr]
	r.puls = 1.0
	if r.spieler and not r.spieler.is_playing():
		r.spieler.play("treffer")
	if _ton <= 0.0:
		_ton = 0.07
		Klang.spiele("popcorn", ort)
		welt.effekte.zeigen("funken", ort)
