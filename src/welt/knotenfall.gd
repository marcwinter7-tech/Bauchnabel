class_name Knotenfall
extends Node3D
## Der Große Knoten nach dem Durchbruch: stürzt in die nächste Schicht, schlägt auf, hüpft noch einmal und zerstiebt zu Flusen.

const SCHWER := 34.0

var welt: Welt
var _ball: Node3D
var _rot := Basis()
var _v := Vector3(1.2, -14.0, 0.8)
var _druck := Feder.new(240.0, 10.0)
var _uhr := 0.0
var _hopser := 0
var _weg := -1.0
var _klein := 0.925 # drei abgewickelte Fäden

func starten(w: Welt, ball: Node3D, rot: Basis) -> void:
	welt = w
	_ball = ball
	_rot = rot
	add_child(ball)

func _process(dt: float) -> void:
	_uhr += dt
	_v.y -= SCHWER * dt
	var p := _ball.position + _v * dt
	var unten := welt.gelaende.hoehe(p.x, p.z) + Knoten.RADIUS * 0.8 if _uhr > 0.35 else -INF # erst muss die neue Schicht stehen
	if p.y < unten and _v.y < 0.0:
		p.y = unten
		_druck.stoss(Vector3(minf(11.0, -_v.y * 0.3), 0, 0))
		_hopser += 1
		for k in 4:
			var a := k * TAU / 4.0 + _hopser
			welt.effekte.zeigen("staub", p + Vector3(sin(a) * 3.6, -3.0, cos(a) * 3.6))
		welt.ich.wackeln(clampf(1.6 - welt.ich.ort.distance_to(p) / 22.0, 0.0, 1.0))
		Klang.spiele("lawine", p, 0.7 + 0.2 * _hopser, 0.9)
		_v = Vector3(_v.x * 1.4, -_v.y * 0.36, _v.z * 1.4)
		if _hopser >= 2:
			_weg = 0.0
	_druck.schritt(dt)
	if _weg >= 0.0:
		_weg += dt / 0.4
		if randf() < dt * 40.0:
			welt.effekte.zeigen("flusen", p + Vector3(randf_range(-3, 3), randf_range(-2, 3), randf_range(-3, 3)))
		if _weg >= 1.0:
			queue_free()
			return
	elif _uhr > 8.0:
		_weg = 0.0
	_rot = (Basis(Vector3(0.55, 0.1, -0.83).normalized(), dt * 2.6) * _rot).orthonormalized()
	var lang := clampf(1.0 - _druck.x.x, 0.5, 1.4) * (1.0 + clampf(absf(_v.y) * 0.004, 0.0, 0.16))
	var g := _klein * (1.0 - smoothstep(0.0, 1.0, _weg) * 0.98 if _weg >= 0.0 else 1.0)
	_ball.transform = Transform3D(Knoten.entlang(Vector3.UP, lang) * _rot.scaled(Vector3.ONE * g), p)
