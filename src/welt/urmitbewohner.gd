class_name Urmitbewohner
extends Node3D
## Nach Brunos Finale wohnt der Urfussel im Lager: Er schläft in seinem Eierbecher, brütet auf dem Feuerholz und setzt sich zu
## jedem, der lange still steht. Reine Zierde, läuft auf jedem Rechner für sich.

enum O {BETT, FEUER, SPIELER}

const HOPSER := 0.85                  # Meter je Hüpfer
const HOPS_S := 0.34
const BLEIBT := {O.BETT: Vector2(50, 90), O.FEUER: Vector2(35, 60), O.SPIELER: Vector2(8, 14)}
const STILL_S := 22.0                 # so lange muss man stehen, bis er kommt
const SITZ := Vector3(-1.45, 0.42, 0.7) # auf dem Holz neben dem Feuer

var welt: Welt
var bett: Node3D                      # Knoten "Liegt" im Eierbecher
var klein := KleinerFussel.new()
var ort := O.BETT
var _rest := 40.0
var _wege: Array[Vector3] = []        # noch zu hüpfende Punkte
var _von := Vector3.ZERO
var _uhr := 0.0
var _still := 0.0
var _zuletzt := Vector3.INF
var _gegruesst := 0.0

func _ready() -> void:
	add_child(klein)
	klein.muetze_auf(true)
	klein.global_transform = Transform3D(Basis(Vector3.UP, bett.global_rotation.y), bett.global_position)
	klein.ruhe("schlafen", 0.0)

func _boden(p: Vector3) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.z) + welt.gelaende.versatz(p.x, p.z), p.z)

func _ziel() -> Vector3:
	match ort:
		O.BETT: return bett.global_position
		O.FEUER: return _boden(Vector3(Lager.FEUER.x + SITZ.x, 0, Lager.FEUER.y + SITZ.z)) + Vector3.UP * SITZ.y
	var vor := Vector3(-sin(welt.ich.gier), 0, -cos(welt.ich.gier))
	return _boden(welt.ich.ort + vor * 2.4)

func _aufbrechen(wohin: O) -> void:
	ort = wohin
	_von = klein.global_position
	var ziel := _ziel()
	var n := maxi(1, ceili(Vector2(ziel.x - _von.x, ziel.z - _von.z).length() / HOPSER))
	_wege.clear()
	for k in range(1, n):
		_wege.append(_boden(_von.lerp(ziel, float(k) / n)))
	_wege.append(ziel)
	_uhr = 0.0
	klein.ruhe("stehen", 0.15)
	klein.quiek(1.2, 0.5)

func _process(dt: float) -> void:
	var ich := welt.ich
	if ich == null:
		return
	_still = _still + dt if ich.ort.distance_squared_to(_zuletzt) < 0.01 * dt else 0.0
	_zuletzt = ich.ort
	if not _wege.is_empty():
		_huepfen(dt)
		return
	_rest -= dt
	var nah := ich.ort.distance_to(klein.global_position)
	if ort == O.BETT:
		klein.global_position = bett.global_position
	elif ort == O.FEUER:
		klein.global_position = _ziel()
	else:
		klein.global_position = _boden(klein.global_position)
		_drehen(ich.ort, dt)
	_gegruesst -= dt
	if nah < 3.0 and _gegruesst < 0.0 and ort != O.BETT: # freut sich, wenn jemand vorbeikommt
		_gegruesst = 25.0
		klein.tut("winken")
		klein.quiek(1.35, 0.7)
	if ort != O.SPIELER and _still > STILL_S and nah < 16.0 and not ich.sitzt and not ich.im_nabel():
		_still = 0.0
		_aufbrechen(O.SPIELER)
	elif _rest < 0.0 or ort == O.SPIELER and nah > 5.0:
		_aufbrechen(O.FEUER if ort == O.BETT or ort == O.SPIELER and randf() < 0.5 else O.BETT)

func _drehen(zu: Vector3, dt: float) -> void:
	var d := zu - klein.global_position
	if d.x * d.x + d.z * d.z > 0.01:
		klein.global_rotation = Vector3(0, lerp_angle(klein.global_rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 12.0)), 0)

func _huepfen(dt: float) -> void:
	_uhr += dt / HOPS_S
	var u := minf(_uhr, 1.0)
	var hin := _wege[0]
	var hoch := 0.32 + absf(hin.y - _von.y) * 0.7
	klein.global_position = _von.lerp(hin, u) + Vector3.UP * sin(u * PI) * hoch
	_drehen(hin, dt)
	if u < 1.0:
		return
	_uhr = 0.0
	_von = hin
	_wege.remove_at(0)
	if welt.ich.ort.distance_to(hin) < 14.0:
		Klang.spiele("plopp_klein", hin, 1.5, 0.3)
	if _wege.is_empty():
		var s: Vector2 = BLEIBT[ort]
		_rest = randf_range(s.x, s.y)
		if ort == O.BETT:
			klein.global_rotation = Vector3(0, bett.global_rotation.y, 0)
		klein.ruhe({O.BETT: "schlafen", O.FEUER: "brueten", O.SPIELER: "sitzen"}[ort], 0.3)
