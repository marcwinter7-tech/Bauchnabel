class_name Gaslaternen
extends Node3D
## Nach Schicht 8 leuchtet das Lager mit Gas: Schläuche laufen vom Gasometer zu sechs Laternen, der Ballon im Käfig hebt und senkt sich.
## Wer an einer Laterne zupft, hört einen der fünf Töne. Daneben schläft der Laufsauger und schnarcht.

const ORTE: Array[Vector2] = [Vector2(14.7, 30.6), Vector2(16.2, 27.0), Vector2(4.0, 38.4), Vector2(-5.0, 40.0), Vector2(-12.4, 36.4), Vector2(-11.6, 30.6)]
const TIEF := 0.06
const NAH := 1.7
const SCHLAEFER := Vector2(24.2, 31.2)  # neben der Garage
const SCHLAEFER_R := 3.8

var welt: Welt
var gasometer: Node3D
var _laternen: Array[Node3D] = []
var _perlen: Array[Node3D] = []
var _lichter: Array[OmniLight3D] = []
var _zug: Array[Feder] = []
var _hell: Array[float] = []
var _ballon: Node3D
var _voll := 0.7
var _zeiger: Node3D
var _rad: Node3D
var _uhr := 0.0
var _schlaf: Node3D
var _schnarcht := 2.0

func _ready() -> void:
	_ballon = gasometer.find_child("Ballon", true, false)
	_zeiger = gasometer.find_child("Zeiger", true, false)
	_rad = gasometer.find_child("Ventilrad", true, false)
	for k in ORTE.size():
		var n := Modelle.laden("gaslaterne")
		Look.lampen(n)
		var o := ORTE[k]
		n.basis = _kippen(o.x, o.y) * Basis(Vector3.UP, atan2(Gelaende.LAGER.x - o.x, Gelaende.LAGER.y - o.y) - PI * 0.5)
		add_child(n)
		_laternen.append(n)
		_perlen.append(n.find_child("Zug", true, false))
		var l := n.find_children("*", "OmniLight3D", true, false)
		_lichter.append(l[0] if not l.is_empty() else null)
		_zug.append(Feder.new(120.0, 3.0))
		_hell.append(0.0)
	_schlaefer_stellen()

func _kippen(x: float, z: float) -> Basis:
	var g := welt.gelaende
	return Basis(Quaternion(Vector3.UP, Vector3(g.hoehe(x - 1.0, z) - g.hoehe(x + 1.0, z), 2.0, g.hoehe(x, z - 1.0) - g.hoehe(x, z + 1.0)).normalized()))

func _schlaefer_stellen() -> void:
	if not Spiel.frei("laufsauger") or _schlaf:
		return
	_schlaf = Modelle.laden("laufsauger_fern")
	_schlaf.basis = _kippen(SCHLAEFER.x, SCHLAEFER.y) * Basis(Vector3.UP, 2.6)
	add_child(_schlaf)
	(_schlaf.find_child("kauf_nachbrenner", true, false) as Node3D).visible = Spiel.frei("nachbrenner")
	for f: Node3D in _schlaf.find_children("Fuellung_*", "Node3D", true, false):
		f.visible = false
	var ap := _schlaf.find_child("AnimationPlayer", true, false) as AnimationPlayer
	ap.get_animation("schlafen").loop_mode = Animation.LOOP_LINEAR
	ap.play("schlafen")

func nah(p: Vector3) -> int:
	for k in ORTE.size():
		if p.y > Gelaende.LIPPE and Vector2(p.x, p.z).distance_to(ORTE[k]) < NAH:
			return k
	return -1

@rpc("any_peer", "call_local", "reliable")
func zupfen(k: int) -> void:
	if k < 0 or k >= ORTE.size():
		return
	_zug[k].stoss(Vector3(0, -2.4, 0))
	_hell[k] = 1.0
	var o := Vector3(ORTE[k].x, welt.gelaende.hoehe(ORTE[k].x, ORTE[k].y) + 2.6, ORTE[k].y)
	Klang.spiele("schlot_puff_%d" % (k % 5), o, 2.0, 0.8)
	Klang.spiele("glas_klappert", o, 1.5, 0.4)

func _process(dt: float) -> void:
	_uhr += dt
	var g := welt.gelaende
	for k in ORTE.size():
		var o := ORTE[k]
		_laternen[k].position = Vector3(o.x, g.hoehe(o.x, o.y) - TIEF + g.versatz(o.x, o.y), o.y)
		_zug[k].schritt(dt)
		_perlen[k].scale = Vector3(1, 1.0 - _zug[k].x.y * 1.2, 1)
		_perlen[k].rotation.z = 0.06 * sin(_uhr * 1.6 + k) + _zug[k].x.y
		_hell[k] = maxf(0.0, _hell[k] - dt * 0.7)
		if _lichter[k]:
			_lichter[k].light_energy = 1.1 + 0.08 * sin(_uhr * 7.0 + k * 2.0) + 2.4 * _hell[k]
	# Der Ballon atmet langsam: Er füllt sich und gibt an die Laternen ab
	var soll := 0.72 + 0.22 * sin(_uhr * 0.16)
	_rad.rotation.z += (soll - _voll) * dt * 60.0
	_voll = lerpf(_voll, soll, 1.0 - exp(-dt * 2.0))
	_ballon.scale = Vector3.ONE * _voll
	_zeiger.rotation.z = lerpf(1.1, -1.1, _voll) + 0.03 * sin(_uhr * 11.0)
	if _schlaf == null and Spiel.frei("laufsauger"):
		_schlaefer_stellen()
	if _schlaf:
		_schnarcht -= dt
		if _schnarcht <= 0.0:
			_schnarcht = 4.0 # im Takt seiner Schlafbewegung
			if not welt.ich.im_nabel():
				Klang.spiele("schnarchen", _schlaf.position + Vector3.UP * 2.0, 1.7, 0.35)
		_schlaf.position = Vector3(SCHLAEFER.x, g.hoehe(SCHLAEFER.x, SCHLAEFER.y) + g.versatz(SCHLAEFER.x, SCHLAEFER.y), SCHLAEFER.y)
