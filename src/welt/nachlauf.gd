class_name Nachlauf
extends Node
## Kein harter Schnitt zwischen zwei Bewegungen. Fängt eine neue an, bleibt der Abstand zur alten Haltung stehen und federt in gut
## einer Zehntelsekunde aus. Gilt für play, queue, stop und Neustart, ohne dass der Aufrufer etwas dafür tut.
## Die Überblendung von Godot (zweite Zahl in play) taugt hier nicht: Sie rechnet ab der Ruhelage und schlägt Glieder, die im Modell
## um 180 Grad gedreht hängen, einmal durch den Körper. Darum immer Nachlauf.spiele() statt play(name, dauer).
## Rechnet nur in dieser kurzen Zeit. Mit schwung (für das eigene Werkzeug vor der Kamera) läuft auch das alte Tempo weich aus.

const DAUER := 9.0                    # danach (mal weich) ist vom Abstand nichts mehr zu sehen
const HOECHSTENS := 30.0              # schneller schwingt nichts nach (Meter oder Bogenmaß je Sekunde)

var ap: AnimationPlayer
var weich := 0.045                    # nach dieser Zeit ist der Abstand auf gut ein Drittel geschrumpft
var _weich := 0.045                   # gilt für den laufenden Übergang
var schwung := false
var von_hand := false
var _spuren: Dictionary = {}          # Bewegung -> [Knoten, Spur für den Ort, Spur für die Drehung]
var _alle: Array[Node3D] = []
var _da: Dictionary = {}              # Knoten -> so war er zuletzt zu sehen
var _davor: Dictionary = {}
var _ab: Array = []                   # [Knoten, Spur Ort, Spur Drehung, Abstand, Schwung, Drehabstand, Drall]
var _name := &""
var _rest := 0.0
var _schnitt := false
var _dt_vor := 1.0 / 60.0
var _einmal := 0.0                    # so weich nur beim nächsten Schnitt

static func an(spieler: AnimationPlayer, weich_s := 0.045, mit_schwung := false) -> Nachlauf:
	var n := Nachlauf.new()
	n.ap = spieler
	n.weich = weich_s
	n.schwung = mit_schwung
	n.process_priority = 1 # nach der Bewegung selbst
	spieler.add_child(n)
	spieler.animation_started.connect(n._beginnt)
	n.set_process(mit_schwung)
	spieler.set_meta("nachlauf", n)
	return n

## Wie play, geht aber in dauer Sekunden weich hinüber. Figuren mit Skelett blendet Godot selbst richtig über.
static func spiele(spieler: AnimationPlayer, name: StringName, dauer := 0.15, tempo := 1.0) -> void:
	if not spieler.has_meta("nachlauf"):
		spieler.play(name, dauer, tempo)
		return
	(spieler.get_meta("nachlauf") as Nachlauf)._einmal = dauer / 3.5
	spieler.play(name, -1.0, tempo)

## Gerade erst hervorgeholt: Die alte Haltung hat niemand gesehen, also auch nicht von dort herüberfedern.
func neu() -> void:
	ap.advance(0.0)
	_schnitt = false
	_rest = 0.0
	_da.clear()
	_davor.clear()

func _beginnt(name: StringName) -> void:
	if not _spuren.has(name):
		_spuren[name] = _suchen(name)
	_name = name
	if _schnitt: # zweimal im selben Bild: Zu sehen war nur, was vor dem ersten Mal da stand
		return
	_schnitt = true
	if not schwung:
		_da.clear()
	for t: Array in _spuren[name]:
		if schwung and t[0] not in _alle:
			_alle.append(t[0])
		if not schwung or not _da.has(t[0]):
			_da[t[0]] = t[0].transform
	set_process(true)

func _suchen(name: StringName) -> Array:
	var aus := {}
	var wurzel := ap.get_node_or_null(ap.root_node)
	var a := ap.get_animation(name)
	for i in a.get_track_count():
		var art := a.track_get_type(i)
		if a.track_get_path(i).get_subname_count() == 0 and art in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D] and a.track_get_key_count(i) > 0:
			var n := wurzel.get_node_or_null(a.track_get_path(i)) as Node3D
			if n:
				if not aus.has(n):
					aus[n] = [n, -1, -1]
				aus[n][1 if art == Animation.TYPE_POSITION_3D else 2] = i
	return aus.values()

## Für Figuren, die ihre Beine nach der Bewegung selbst stellen: gleich nach advance rufen, dann bleibt das letzte Wort bei ihnen.
static func weiter(spieler: AnimationPlayer, dt: float) -> void:
	spieler.advance(dt)
	var n := spieler.get_meta("nachlauf") as Nachlauf
	n.von_hand = true
	n._rechnen(dt)

func _process(dt: float) -> void:
	if von_hand:
		set_process(false)
	else:
		_rechnen(dt)

func _rechnen(dt: float) -> void:
	if _schnitt:
		_schnitt = false
		_schneiden()
	elif _rest > 0.0:
		_rest -= dt
		_federn(dt)
	if schwung:
		for n in _alle:
			_davor[n] = _da.get(n, n.transform)
			_da[n] = n.transform
		_dt_vor = maxf(dt, 0.001)
	elif _rest <= 0.0:
		set_process(false)

## Die Haltung wird aus der Bewegung gelesen, nicht vom Knoten: Der steht im ersten Bild oft noch in der alten.
func _stelle() -> float:
	return ap.current_animation_position if ap.assigned_animation == _name and ap.is_animation_active() else ap.get_animation(_name).length

func _schneiden() -> void:
	_ab.clear()
	var a := ap.get_animation(_name)
	var t := _stelle()
	for s: Array in _spuren[_name]:
		var n: Node3D = s[0]
		var da: Transform3D = _da.get(n, n.transform)
		var davor: Transform3D = _davor.get(n, da)
		# Was gerade erscheint oder verschwindet, soll das sofort tun
		if _winzig(da) or _winzig(davor):
			continue
		var e := [n, s[1], s[2], Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		if s[1] >= 0:
			e[3] = da.origin - a.position_track_interpolate(s[1], t)
			e[4] = ((da.origin - davor.origin) / _dt_vor).limit_length(HOECHSTENS)
		if s[2] >= 0:
			var sein := da.basis.orthonormalized().get_rotation_quaternion()
			e[5] = _achse(sein * a.rotation_track_interpolate(s[2], t).inverse())
			e[6] = (_achse(sein * davor.basis.orthonormalized().get_rotation_quaternion().inverse()) / _dt_vor).limit_length(HOECHSTENS)
		_ab.append(e)
	_weich = _einmal if _einmal > 0.0 else weich
	_einmal = 0.0
	_rest = _weich * DAUER if not _ab.is_empty() else 0.0
	_zeigen()

## Kritisch gedämpfte Feder, genau ausgerechnet
func _federn(dt: float) -> void:
	var d := exp(-dt / _weich)
	for e: Array in _ab:
		for i: int in [3, 5]:
			var s: Vector3 = e[i + 1] + e[i] / _weich
			e[i] = (e[i] + s * dt) * d
			e[i + 1] = (e[i + 1] - s * dt / _weich) * d
	_zeigen()

func _zeigen() -> void:
	var a := ap.get_animation(_name)
	var t := _stelle()
	for e: Array in _ab:
		var n: Node3D = e[0]
		if e[1] >= 0:
			n.position = a.position_track_interpolate(e[1], t) + e[3]
		if e[2] >= 0:
			var w: float = e[5].length()
			var q := a.rotation_track_interpolate(e[2], t)
			n.quaternion = Quaternion(e[5] / w, w) * q if w > 0.0001 else q

static func _winzig(t: Transform3D) -> bool:
	return t.basis.x.length_squared() < 0.0025

static func _achse(q: Quaternion) -> Vector3:
	if q.w < 0.0:
		q = -q
	var w := q.get_angle()
	return q.get_axis() * w if w > 0.0001 else Vector3.ZERO
