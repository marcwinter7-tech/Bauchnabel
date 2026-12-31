class_name Mineurtrupp
extends Node3D
## Fünf Milben tragen die Sprengbrause wie einen Baumstamm ans Ziel, zünden sie, rennen kreischend weg, drei Sekunden später "FUMP".
## Eine kommt immer rußig zurück und will noch einmal. Alle Rechner spielen das selbst ab, den Schaden bucht der Gastgeber.

enum P {TRAGEN, ZUENDEN, DANACH}
const TEMPO := 6.5
const GRIFF_HOCH := 0.64
const RUSSIG_S := 3.6
const RUSS := Color(0.05, 0.045, 0.045)

var welt: Welt
var ziel := Vector3.ZERO
var ort := Vector3.ZERO
var phase := P.TRAGEN
var uhr := 0.0
var _gier := 0.0
var _last: Node3D
var _last_ap: AnimationPlayer
var _milben: Array[Node3D] = []
var _orte: Array[Vector3] = []
var _weg: Array[Vector3] = []
var _plaetze: Array[Vector3] = []
var _von := Vector3.ZERO
var _heim := Vector3.ZERO
var _hoechstens := 6.0
var _licht: OmniLight3D

func los(von: Vector3, nach: Vector3) -> void:
	_von = von
	ziel = nach
	_heim = Vector3(von.x, 0, von.z)
	ort = Vector3(von.x, welt.gelaende.hoehe(von.x, von.z), von.z)
	_hoechstens = maxf(1.2, Vector2(nach.x - von.x, nach.z - von.z).length() / TEMPO * 1.6)
	_last = Modelle.laden("milben_mineure_welt")
	add_child(_last)
	_last_ap = _last.find_child("AnimationPlayer", true, false)
	_last_ap.get_animation("tragen").loop_mode = Animation.LOOP_LINEAR
	_last_ap.play("tragen")
	(_last.find_child("Funke", true, false) as Node3D).visible = false
	for k in 5:
		_plaetze.append((_last.find_child("Griff_%d" % (k + 1), true, false) as Node3D).position * Vector3(1, 0, 1))
		var m := Modelle.laden("milbe")
		add_child(m)
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			(m.find_child(was, true, false) as Node3D).visible = false
		for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
			h.visible = h.name.begins_with("Hut_erbse")
		for t: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[k])
		var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for a: String in ["tragen", "rennen", "jubeln", "winken"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		_tut(m, "tragen")
		ap.seek(k * 0.1)
		_milben.append(m)
		_orte.append(ort)
		_weg.append(ort)
	_drehen_zu(ziel - ort, 1.0)

func _tut(m: Node3D, a: String) -> void:
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap.current_animation != a:
		Nachlauf.spiele(ap, a, 0.12)

func _drehen_zu(v: Vector3, wie: float) -> void:
	if Vector2(v.x, v.z).length() > 0.05:
		_gier = lerp_angle(_gier, atan2(v.x, v.z), wie)

func _boden(p: Vector3) -> Vector3:
	return Vector3(p.x, welt.gelaende.hoehe(p.x, p.z), p.z)

func _process(dt: float) -> void:
	uhr += dt
	match phase:
		P.TRAGEN: _tragen(dt)
		P.ZUENDEN: _zuenden(dt)
		P.DANACH: _danach(dt)
	for k in 5:
		if _milben[k].visible:
			var o := _orte[k]
			_milben[k].position = o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)

func _tragen(dt: float) -> void:
	var hin := (ziel - ort) * Vector3(1, 0, 1)
	_drehen_zu(hin, 1.0 - exp(-dt * 9.0))
	var neu := ort + hin.limit_length(TEMPO * dt)
	neu.y = move_toward(ort.y, welt.gelaende.hoehe(neu.x, neu.z), dt * 9.0) # Stufen klettern sie hinauf, ohne abzusetzen
	ort = neu
	var b := Basis(Vector3.UP, _gier)
	_last.transform = Transform3D(b, ort + Vector3.UP * (welt.gelaende.versatz(ort.x, ort.z) + 0.03 * absf(sin(uhr * 12.0))))
	for k in 5:
		_orte[k] = ort + b * _plaetze[k]
		_milben[k].basis = b
	if hin.length() < 0.15 or uhr > _hoechstens:
		_absetzen(b)

func _absetzen(b: Basis) -> void:
	phase = P.ZUENDEN
	uhr = 0.0
	_last_ap.play("zuenden")
	(_last.find_child("Funke", true, false) as Node3D).visible = true
	_last.position = ort + Vector3.UP * (welt.gelaende.versatz(ort.x, ort.z) - GRIFF_HOCH * 0.9)
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffb060")
	_licht.omni_range = 5.0
	_licht.position.y = 1.0
	_last.add_child(_licht)
	Klang.spiele("brause_knistert", ort)
	Klang.spiele("mineure_kreischen", ort + Vector3.UP * 0.5)
	for k in 5:
		var a := _gier + PI + (k - 2) * 0.55 + randf_range(-0.2, 0.2)
		var r := float(Milben.stadt(Spiel.bal)["umbau"]["radius_m"]) * randf_range(0.95, 1.2)
		var z := ort + Vector3(sin(a), 0, cos(a)) * r
		if welt.schichtwelt and Vector2(ort.x, ort.z).length() < Masse.rand:
			var v := Vector2(z.x, z.z).limit_length(Masse.rand - 0.8)
			z = Vector3(v.x, 0, v.y)
		_weg[k] = z
		_milben[k].basis = b

func _rennen(k: int, zu: Vector3, tempo: float, dt: float) -> bool:
	var hin := (zu - _orte[k]) * Vector3(1, 0, 1)
	if hin.length() < 0.2:
		return true
	var neu := _orte[k] + hin.limit_length(tempo * dt)
	neu.y = move_toward(_orte[k].y, welt.gelaende.hoehe(neu.x, neu.z), dt * 9.0)
	_orte[k] = neu
	_milben[k].basis = Basis(Vector3.UP, atan2(hin.x, hin.z))
	return false

func _zuenden(dt: float) -> void:
	_licht.light_energy = (1.0 + 2.5 * randf()) * minf(1.0, uhr)
	for k in 5:
		if uhr > 0.25 + k * 0.06:
			_tut(_milben[k], "rennen")
			if _rennen(k, _weg[k], 5.2, dt): # in Sicherheit: ducken und zuschauen
				_tut(_milben[k], "festhalten")
				_milben[k].basis = Basis(Vector3.UP, atan2(ort.x - _orte[k].x, ort.z - _orte[k].z))
	if uhr >= float(Milben.stadt(Spiel.bal)["umbau"]["zuender_s"]):
		_fump()

func _fump() -> void:
	phase = P.DANACH
	uhr = 0.0
	_last.visible = false
	var z: Dictionary = Milben.stadt(Spiel.bal)["umbau"]
	var weit := float(z["radius_m"])
	Klang.spiele("mineure_fump", ort)
	for k in 7:
		var a := k * TAU / 6.0
		var r := 0.0 if k == 0 else weit * 0.45
		welt.effekte.zeigen("staub", _boden(ort + Vector3(sin(a) * r, 0, cos(a) * r)) + Vector3.UP * 0.6)
	welt.effekte.zeigen("funken", ort + Vector3.UP * 0.6)
	welt.fusselfeld.stossen(ort, weit, Vector3.UP * 15.0)
	var ich := welt.ich
	var d := ich.ort + Vector3.UP - ort
	ich.wackeln(1.4 * clampf(1.0 - d.length() / 24.0, 0.0, 1.0))
	if d.length() < weit * 0.6 and not ich.gebunden:
		ich.schleudern((d * Vector3(1, 0, 1)).normalized() * 5.0 + Vector3.UP * 6.0)
	# Die Mutigste stand zu nah: Sie taucht rußig aus dem Staub auf
	_orte[0] = _boden(ort)
	for t: MeshInstance3D in _milben[0].find_children("*", "MeshInstance3D", true, false):
		t.set_instance_shader_parameter("fell", RUSS)
	for h: Node3D in _milben[0].find_children("Hut_*", "Node3D", true, false):
		h.visible = false
	_schaden(z, weit)

func _schaden(z: Dictionary, weit: float) -> void:
	var sw := welt.schichtwelt
	if not Spiel.bin_gastgeber() or sw == null or Vector2(ort.x, ort.z).length() > Masse.rand:
		return
	var ziele := PackedInt32Array()
	for k in sw.brocken.liste.size():
		if sw.brocken.liste[k].frei and sw.brocken.ort(k).distance_to(ort) < weit + sw.brocken.groesse(sw.brocken.liste[k]) * 0.5:
			ziele.append(k)
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(z["kraft_mal"])
	for k in ziele: # die ganze Ladezeit steckt in einem Schlag, verteilt auf alles im Umkreis
		sw.brocken.arbeiten(k, kraft * float(z["laden_s"]) / ziele.size(), kraft, ort)
	if sw.chip:
		for k in 5:
			if sw.chip.offen(k) and sw.chip.riss_ort(k).distance_to(ort) < weit:
				sw.chip_hauen(k, Chipboden.RISS_S)

func _danach(dt: float) -> void:
	for k in 5:
		if k == 0:
			if uhr < 0.7:
				_milben[0].visible = uhr > 0.3
				_tut(_milben[0], "winken")
				_milben[0].basis = Basis(Vector3.UP, atan2(_heim.x - ort.x, _heim.z - ort.z)).scaled(Vector3.ONE * smoothstep(0.3, 0.6, uhr) + Vector3.ONE * 0.01)
			elif uhr < RUSSIG_S:
				_tut(_milben[0], "rennen")
				var nah := _heim + (ort - _heim).normalized() * 1.8 * Vector3(1, 0, 1)
				if _rennen(0, nah, TEMPO, dt): # noch einmal! noch einmal!
					_tut(_milben[0], "jubeln")
					if fmod(uhr, 0.9) < dt:
						Klang.spiele("milbe_murmelt", _orte[0], 1.7)
		elif uhr < 1.6:
			_tut(_milben[k], "jubeln")
	if uhr > 1.6 and _milben[1].visible:
		for k in range(1, 5):
			welt.effekte.zeigen("staub", _orte[k] + Vector3.UP * 0.2)
			_milben[k].visible = false # verschwinden im Fusselboden
	if uhr > RUSSIG_S:
		welt.effekte.zeigen("staub", _orte[0] + Vector3.UP * 0.2)
		queue_free()
