class_name Stadtankunft
extends Node3D
## Wer zum ersten Mal in der Milbenstadt landet: Münzen regnen mit herunter, alle Milben spannen Schirme auf, Stille.
## Dann tippt eine ans Knie, läuft zu einem verschütteten Haus, aus dem es klopft, und zeigt darauf. Mehr wird nicht erklärt.

const REGEN_S := 5.0
const SCHIRME_S := 7.5
const TIPPT_AB := 5.6
const ENDE_S := 60.0

var welt: Welt
var uhr := -1.0
var _bote: Node3D
var _ap: AnimationPlayer
var _ort := Vector3.ZERO
var _haus := -1
var _tut := 0                         # 0 kommt, 1 tippt, 2 läuft vor, 3 klopft und zeigt
var _seit := 0.0
var _tropf := 0.0
var _war := 0

func _ready() -> void:
	name = "Stadtankunft"
	_war = Spiel.stand.tiefste

func laeuft() -> bool:
	return uhr >= 0.0

func schirme() -> bool:
	return uhr >= 0.0 and uhr < SCHIRME_S

func beginnen() -> void:
	uhr = 0.0
	_tut = 0
	_seit = 0.0
	_haus = -1
	Klang.spiele("schirm_auf", welt.ich.ort + welt.ich.blick() * 3.0)

func _process(dt: float) -> void:
	var st := Spiel.stand
	if _war < 7 and st.tiefste >= 7 and welt.schichtwelt and welt.schichtwelt.thema.milben:
		beginnen()
	_war = st.tiefste
	if uhr < 0.0:
		return
	uhr += dt
	_seit += dt
	if uhr < REGEN_S:
		_regnen(dt)
	if uhr > TIPPT_AB:
		_fuehren(dt)
	if uhr > ENDE_S or welt.schichtwelt == null or not welt.schichtwelt.thema.milben:
		_schluss()

func _regnen(dt: float) -> void:
	_tropf -= dt
	if _tropf > 0.0:
		return
	_tropf = 0.16
	var a := randf() * TAU
	var o := welt.ich.ort + Vector3(sin(a), 0, cos(a)) * randf_range(1.0, 7.0)
	o.y = welt.gelaende.hoehe(o.x, o.z) + 0.8
	welt.effekte.zeigen("muenzen", o)
	Klang.spiele("muenze", o, randf_range(0.9, 1.5), 0.5)

func _schluss() -> void:
	uhr = -1.0
	if _bote:
		welt.effekte.zeigen("staub", _ort + Vector3.UP * 0.3)
		_bote.queue_free()
		_bote = null

func _bote_holen() -> void:
	_bote = Modelle.laden("milbe")
	add_child(_bote)
	for was: String in ["Koffer", "Klammer", "Zunge"]:
		(_bote.find_child(was, true, false) as Node3D).visible = false
	for h: Node3D in _bote.find_children("Hut_*", "Node3D", true, false):
		h.visible = h.name.begins_with("Hut_nuss")
	for t: MeshInstance3D in _bote.find_children("*", "MeshInstance3D", true, false):
		t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[1])
	_ap = _bote.find_child("AnimationPlayer", true, false)
	for a: String in ["ruhe", "laufen", "rennen", "klopfen", "winken"]:
		_ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	var ich := welt.ich
	var zur := Vector3(-ich.ort.x, 0, -ich.ort.z)
	_ort = ich.ort + (zur.normalized() if zur.length() > 1.0 else Vector3.RIGHT) * 5.0
	_ort.y = welt.gelaende.hoehe(_ort.x, _ort.z)

func _zeigt(a: String) -> void:
	if _ap.current_animation != a:
		Nachlauf.spiele(_ap, a, 0.15)

func _geht(zu: Vector3, tempo: float, dt: float, bis: float) -> bool:
	var hin := (zu - _ort) * Vector3(1, 0, 1)
	if hin.length() < bis:
		return true
	var neu := _ort + hin.limit_length(tempo * dt)
	neu = welt.hindernisse_weg(neu, 0.25, false)
	neu.y = move_toward(_ort.y, welt.gelaende.hoehe(neu.x, neu.z), dt * 7.0)
	_ort = neu
	_blickt(hin, dt)
	return false

func _blickt(hin: Vector3, dt: float) -> void:
	if Vector2(hin.x, hin.z).length() > 0.05:
		_bote.rotation.y = lerp_angle(_bote.rotation.y, atan2(hin.x, hin.z), 1.0 - exp(-dt * 10.0))

func _naechstes_haus() -> int:
	var kr := welt.schichtwelt.brocken as Kruste
	var best := -1
	for k in kr.liste.size():
		if kr.liste[k].frei and (best < 0 or kr.ort(k).distance_to(welt.ich.ort) < kr.ort(best).distance_to(welt.ich.ort)):
			best = k
	return best

func _fuehren(dt: float) -> void:
	if _bote == null:
		_bote_holen()
		_seit = 0.0
	var ich := welt.ich
	var kr := welt.schichtwelt.brocken as Kruste
	match _tut:
		0:
			_zeigt("rennen")
			if _geht(ich.ort, 4.6, dt, 0.75) or _seit > 6.0:
				_tut = 1
				_seit = 0.0
				Klang.spiele("milbe_murmelt", _ort + Vector3.UP * 0.4, 1.1, 1.2)
		1: # tippt ans Knie und schaut hoch
			_blickt(ich.ort - _ort, dt)
			_zeigt("klopfen" if _seit < 1.2 else "winken")
			if _seit > 2.4:
				_haus = _naechstes_haus()
				_tut = 2 if _haus >= 0 else 9
				_seit = 0.0
		2: # läuft vor und wartet, wenn man nicht mitkommt
			if ich.ort.distance_to(_ort) > 7.0:
				_blickt(ich.ort - _ort, dt)
				_zeigt("winken")
				if fmod(_seit, 2.6) < dt:
					Klang.spiele("milbe_murmelt", _ort, 1.2)
				return
			_zeigt("rennen")
			var o := kr.ort(_haus)
			var ab := o * Vector3(1, 0, 1)
			if _geht(o - ab.normalized() * 2.4, 4.0, dt, 0.4) or _seit > 25.0:
				_tut = 3
				_seit = 0.0
		3: # aus dem Haus klopft es, sie klopft zurück
			_blickt(kr.ort(_haus) - _ort, dt)
			var takt := fmod(_seit, 3.2)
			_zeigt("klopfen" if takt < 1.4 else "winken")
			if takt < dt or absf(takt - 1.7) < dt * 0.5:
				Klang.spiele("kruste_klopf", kr.ort(_haus) + Vector3.UP, 1.0, 0.9)
			if not kr.liste[_haus].frei or kr.liste[_haus].arbeit > 0.05:
				_tut = 9
		_:
			_zeigt("winken")
			if _seit > 1.0:
				_schluss()
				return
	_bote.position = _ort + Vector3.UP * welt.gelaende.versatz(_ort.x, _ort.z)
