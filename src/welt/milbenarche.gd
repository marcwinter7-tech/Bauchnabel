class_name Milbenarche
extends Node3D
## Milbenarche: eine Nussschale am Nabelrand. Vor dem Großen Nieser klettert das Volk hinein, der Knall wirft sie hoch in den Rotzbogen,
## und in der neuen Runde schwebt sie am Taschentuch-Fallschirm zurück an ihren Platz, das Deck voll geangelter Fusseln.

const ORT := Vector2(-5.6, 24.2)
const PLATZ_R := 2.3
const EINSTIEG_S := [1.0, 10.6]       # in dieser Zeit klettern alle hinein
const FALL_S := 9.0
const FALL_HOCH := 34.0
const LANDET_AB := 4.0                # so lange nach dem Weiß taucht sie auf

enum Z {STEHT, FUELLT, FLIEGT, SCHWEBT}

var welt: Welt
var zustand := Z.STEHT
var _uhr := 0.0
var _modell: Node3D
var _ap: AnimationPlayer
var _schirm: Node3D
var _milben: Array[Node3D] = []
var _von: Array[Vector3] = []
var _plaetze: Array[Vector3] = []
var _fusseln: Node3D
var _feder := Feder.new(60.0, 6.0)
var _angemeldet := false
var _geraeumt := false

func _ready() -> void:
	name = "Milbenarche"
	visible = false

func _ruhe() -> Vector3:
	return Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) + 0.35 + welt.gelaende.versatz(ORT.x, ORT.y), ORT.y)

func _grund() -> Basis:
	var g := welt.gelaende
	var n := Vector3(g.hoehe(ORT.x - 1.5, ORT.y) - g.hoehe(ORT.x + 1.5, ORT.y), 3.0, g.hoehe(ORT.x, ORT.y - 1.5) - g.hoehe(ORT.x, ORT.y + 1.5)).normalized()
	return Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, PI * 0.42)

func _bauen() -> void:
	_modell = Modelle.laden("milbenarche")
	add_child(_modell)
	_ap = _modell.find_child("AnimationPlayer", true, false)
	_ap.get_animation("schaukeln").loop_mode = Animation.LOOP_LINEAR
	var schaukeln := _ap.get_animation("schaukeln")
	for i in schaukeln.get_track_count(): # die Größe des Schirms stellt _zusammenfallen
		if str(schaukeln.track_get_path(i)).ends_with("Fallschirm"):
			schaukeln.track_set_enabled(i, false)
	_ap.play("schaukeln")
	_schirm = _modell.find_child("Fallschirm", true, false)
	_schirm.visible = false
	for k in 14:
		var platz := _modell.find_child("Platz_%02d" % k, true, false) as Node3D
		_plaetze.append(platz.position)
		var m := Modelle.laden("milbe_mittel")
		_modell.add_child(m)
		m.visible = false
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			var teil := m.find_child(was, true, false) as Node3D
			if teil:
				teil.visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_" + ["nuss", "erbse", "zylinder"][k % 3]) and k % 4 != 3
		for t: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[k % 8])
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for a: String in ["rennen", "festhalten", "winken", "jubeln", "ruhe"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_milben.append(m)
		_von.append(Vector3.ZERO)
	_fusseln = Node3D.new() # was sie unterwegs geangelt haben
	_modell.add_child(_fusseln)
	for k in 9:
		var f := MeshInstance3D.new()
		f.mesh = Look.netz("staubfluse", "FluseMittel0")
		f.material_override = Look.material("fluse")
		f.position = Vector3(0.9 * sin(k * 2.4), 0.75 + 0.12 * (k % 3), -0.2 + 1.2 * cos(k * 2.4))
		f.scale = Vector3.ONE * (0.4 + 0.07 * (k % 4))
		_fusseln.add_child(f)
	_fusseln.visible = false
	visible = true

func _raeumen() -> void:
	_geraeumt = true
	welt.haarfeld.raeumen(Vector3(ORT.x, 0, ORT.y), PLATZ_R + 0.3)
	welt.flaum.maehen(Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y), ORT.y), PLATZ_R + 0.3)

func _tut(m: Node3D, a: String) -> void:
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap.current_animation != a:
		Nachlauf.spiele(ap, a, 0.12)

## Nach dem Nieser: gleich taucht sie am Himmel auf.
func landen() -> void:
	if not Spiel.frei("milbenarche"):
		return
	if _modell == null:
		_bauen()
	zustand = Z.SCHWEBT
	_uhr = -LANDET_AB
	visible = false

func _process(dt: float) -> void:
	if _modell == null:
		if not Spiel.frei("milbenarche"):
			return
		_bauen()
		_feder.x = Vector3.ONE * -0.6
	if not _geraeumt:
		_raeumen()
	if not _angemeldet and zustand == Z.STEHT: # solange sie noch schwebt, kann man dort laufen
		_angemeldet = true
		welt.hindernis_dazu(Vector3(ORT.x, PLATZ_R - 0.5, ORT.y))
	_uhr += dt
	var a := welt.anfall
	if a.laeuft and zustand == Z.STEHT:
		_einstieg()
	match zustand:
		Z.STEHT:
			position = _ruhe()
			basis = _grund().scaled(Vector3.ONE * maxf(0.1, 1.0 + _feder.schritt(dt).x))
		Z.FUELLT:
			_fuellen(a.t)
			if a.t >= Niesanfall.TSCHI:
				zustand = Z.FLIEGT
				_uhr = 0.0
				Klang.spiele("milben_hey", position)
		Z.FLIEGT: # hinauf in den Rotzbogen, dicht am Betrachter vorbei
			position = _ruhe() + Vector3(-3.0 * _uhr, 15.0 * _uhr - 3.0 * _uhr * _uhr, 13.0 * _uhr)
			basis = _grund() * Basis(Vector3.RIGHT, _uhr * 2.6) * Basis(Vector3.BACK, _uhr * 1.1)
		Z.SCHWEBT:
			_schweben(dt)

func _einstieg() -> void:
	zustand = Z.FUELLT
	_fusseln.visible = false
	var hier := _ruhe()
	for k in _milben.size(): # sie kommen aus dem Lager gerannt
		var w := 0.5 + k * 0.61
		var o := Vector3(ORT.x + sin(w) * 9.0, 0, ORT.y + 5.0 + absf(cos(w)) * 6.0)
		_von[k] = (Transform3D(_grund(), hier).affine_inverse()) * Vector3(o.x, welt.gelaende.hoehe(o.x, o.z), o.z)
		_milben[k].visible = false
	Klang.spiele("chor_antwort", hier, 1.1)

func _fuellen(t: float) -> void:
	position = _ruhe()
	var g := _grund()
	for k in _milben.size():
		var ab := lerpf(EINSTIEG_S[0], EINSTIEG_S[1] - 3.0, k / 13.0)
		var u := clampf((t - ab) / 3.0, 0.0, 1.0)
		var m := _milben[k]
		m.visible = t > ab
		if not m.visible:
			continue
		var ziel := _plaetze[k]
		var rand := ziel + (_von[k] - ziel).normalized() * 2.7
		rand.y = _von[k].y * 0.25
		if u < 0.78: # rennen bis an die Schale
			var p := _von[k].lerp(rand, u / 0.78)
			var hin := g * (rand - _von[k])
			m.transform = Transform3D(g.inverse() * Basis(Vector3.UP, atan2(hin.x, hin.z)), p)
			_tut(m, "rennen")
		elif u < 1.0: # Hopp über den Rand
			var s := (u - 0.78) / 0.22
			m.position = rand.lerp(ziel, s) + Vector3.UP * sin(s * PI) * 1.1
			_tut(m, "jubeln")
		else:
			m.position = ziel
			_tut(m, "festhalten" if t > Niesanfall.HA[2] else "winken" if k % 3 == 0 else "ruhe")
			if t - ab - 3.0 < 0.05:
				Klang.spiele("milbe_murmelt", position, 1.3, 0.7)
	# In den Atemzügen neigt sie sich der Nase entgegen
	basis = g * Basis(Vector3.RIGHT, -0.16 * smoothstep(Niesanfall.HA[2], Niesanfall.STILLE, t) + 0.03 * sin(t * 3.0))

func _schweben(dt: float) -> void:
	if _uhr < 0.0:
		return
	if not visible:
		visible = true
		_fusseln.visible = true
		_ap.play("aufklappen")
		_schirm.visible = true
		Klang.spiele("schirm_auf", _ruhe() + Vector3.UP * 12.0, 0.8)
		for k in _milben.size():
			_milben[k].visible = true
			_milben[k].transform = Transform3D(Basis(Vector3.UP, k * 1.7), _plaetze[k])
			_tut(_milben[k], "winken" if k % 2 == 0 else "festhalten")
	var u := clampf(_uhr / FALL_S, 0.0, 1.0)
	var pendel := (1.0 - u) * 0.22
	position = _ruhe() + Vector3(sin(_uhr * 1.1) * 3.0 * (1.0 - u), FALL_HOCH * pow(1.0 - u, 1.35), -9.0 * pow(1.0 - u, 1.5))
	basis = _grund() * Basis(Vector3.BACK, pendel * sin(_uhr * 1.7)) * Basis(Vector3.RIGHT, pendel * 0.6 * cos(_uhr * 1.3))
	if u >= 1.0:
		zustand = Z.STEHT
		_uhr = 0.0
		_feder.x = Vector3.ONE * -0.12
		Nachlauf.spiele(_ap, "schaukeln", 0.3)
		_zusammenfallen()
		welt.effekte.zeigen("staub", position)
		Klang.spiele("chor_jubel", position)
		for k in _milben.size():
			_tut(_milben[k], "jubeln")
		get_tree().create_timer(6.0, false).timeout.connect(func() -> void: # die meisten steigen aus, vier passen aufs Boot auf
			for k in _milben.size():
				if k >= 4 and zustand == Z.STEHT:
					_aussteigen(_milben[k], (k - 4) * 0.23)
				else:
					_tut(_milben[k], "ruhe"))

## Der Schirm hat keinen Wind mehr: Er sackt in sich zusammen und wird eingeholt.
func _zusammenfallen() -> void:
	var w := create_tween()
	w.tween_property(_schirm, "scale", Vector3(1.15, 0.12, 1.15), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	w.tween_property(_schirm, "scale", Vector3.ONE * 0.03, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	w.tween_callback(_schirm.hide) # groß wird er beim nächsten Aufklappen von selbst

## Eine nach der anderen hüpft über die Bordwand und taucht im Fell unter.
func _aussteigen(m: Node3D, warten: float) -> void:
	var von := m.position
	var hin := von + Vector3(von.x, 0.0, von.z).normalized() * 2.2
	var hupf := func(f: float) -> void:
		m.position = von.lerp(hin, f) + Vector3.UP * (4.0 * 1.3 * f * (1.0 - f) - 1.6 * f * f)
		m.scale = Vector3.ONE * lerpf(1.0, 0.05, smoothstep(0.75, 1.0, f))
	var w := create_tween()
	w.tween_interval(warten)
	w.tween_method(hupf, 0.0, 1.0, 0.6)
	w.tween_callback(func() -> void:
		welt.effekte.zeigen("staub", m.global_position)
		m.visible = false)
