class_name Hatschis
extends Node3D
## Nach dem Großen Nieser: neuer Staub rieselt leise, leuchtende Tröpfchen schweben ins Lager und werden eingesammelt.
## Gutgeschrieben sind sie schon, hier geht es nur ums Auffangen. Jeder Mitspieler fängt seine eigenen.

signal gefangen(schon: int, alle: int)

const HOECHSTENS := 14                 # mehr Tropfen fallen nicht, dafür zählt dann jeder mehrfach
const FANG := 1.5
const ZIEHEN := 3.4                    # ab hier kommen sie von selbst
const VON_SELBST_S := 40.0
const STAUB_S := 24.0
const LEITER := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0, 2.25, 2.5, 3.0, 3.333, 4.0, 4.5, 5.0, 6.0]

var welt: Welt
var anzahl := 0                        # so viele Hatschis hat der Nieser gebracht
var schon := 0

var _tropfen: Array = []               # [Node3D, Ziel (Ruhehöhe), Verzögerung, Zustand 0 fällt 1 schwebt 2 kommt 3 weg, Uhr]
var _wetter := Nieserwetter.new()
var _uhr := 0.0
var _los := false

func aufbauen(w: Welt, n: int) -> void:
	name = "Hatschis"
	welt = w
	anzahl = n
	add_child(_wetter)
	_wetter.riesel.emitting = true
	var stueck := mini(n, HOECHSTENS)
	for k in stueck:
		var m := Modelle.laden("hatschi")
		var a := 0.55 + k * 2.39996    # gleichmäßig verstreut, alle im Blick des Startplatzes
		var r := 2.2 + 3.6 * sqrt(float(k) / maxf(1.0, stueck - 1))
		var p := Vector3(Gelaende.START.x + 2.6 + cos(a) * r, 0, Gelaende.START.y - 4.6 + sin(a) * r * 0.62)
		p = w.gelaende.begrenzen(w.hindernisse_weg(p, 0.6), 1.0)
		p.y = w.gelaende.hoehe(p.x, p.z) + 1.25 + 0.35 * sin(k * 1.7)
		m.scale = Vector3.ONE * 1.35
		m.visible = false
		var l := OmniLight3D.new()
		l.light_color = Color("9fe8dc")
		l.omni_range = 3.2
		l.light_energy = 0.9
		l.shadow_enabled = false
		m.add_child(l)
		add_child(m)
		_tropfen.append([m, p, 0.5 + 0.42 * k, 0, 0.0])

func fehlen() -> int:
	return _tropfen.size() - schon

## Beginnt, sobald das Weiß aufreißt.
func los() -> void:
	_los = true

func _process(dt: float) -> void:
	_uhr += dt
	Klang.schleife("rieseln", 1.0 - smoothstep(STAUB_S - 6.0, STAUB_S, _uhr))
	if _uhr > STAUB_S - 8.0:
		_wetter.riesel.emitting = false
	if not _los:
		return
	var offen := false
	for t: Array in _tropfen:
		var m: Node3D = t[0]
		var ziel: Vector3 = t[1]
		if t[3] == 3:
			t[4] += dt
			if t[4] > 0.32:
				m.visible = false
			continue
		offen = true
		t[2] -= dt
		if t[2] > 0.0:
			continue
		if not m.visible:
			m.visible = true
			(m.find_child("AnimationPlayer", true, false) as AnimationPlayer).play("schweben")
		t[4] += dt
		var versatz := Vector3.UP * welt.gelaende.versatz(ziel.x, ziel.z)
		var ich := welt.ich.ort + Vector3.UP * 1.1
		if t[3] == 0: # pendelt wie eine Feder herunter
			var u := clampf(t[4] / 4.2, 0.0, 1.0)
			var hoch := 17.0 * pow(1.0 - u, 1.6)
			m.position = ziel + versatz + Vector3(sin(t[4] * 1.9) * 1.3 * (1.0 - u), hoch, cos(t[4] * 1.5) * 0.8 * (1.0 - u))
			if u >= 1.0:
				t[3] = 1
		elif t[3] == 1:
			m.position = ziel + versatz + Vector3.UP * 0.12 * sin(_uhr * 1.6 + ziel.x)
		if t[3] < 2 and (m.position - versatz).distance_to(ich) < ZIEHEN or t[3] == 1 and _uhr > VON_SELBST_S:
			t[3] = 2
			t[4] = 0.0
		if t[3] == 2:
			var hin := welt.ich.ort + Vector3.UP * 1.25 + versatz + welt.ich.blick() * 0.5
			m.position = m.position.move_toward(hin, dt * (3.0 + t[4] * 26.0))
			if m.position.distance_to(hin) < FANG * 0.4:
				_fangen(t)
	if not offen:
		_los = false
		await get_tree().create_timer(3.0, false).timeout
		if _uhr < STAUB_S:
			await get_tree().create_timer(STAUB_S - _uhr, false).timeout
		queue_free()

func _fangen(t: Array) -> void:
	t[3] = 3
	t[4] = 0.0
	(t[0].find_child("AnimationPlayer", true, false) as AnimationPlayer).play("einsammeln")
	Klang.spiele_flach("hatschi_nehmen", LEITER[mini(schon, LEITER.size() - 1)] * 0.75)
	welt.effekte.zeigen("funken", welt.ich.ort + Vector3.UP * 1.2 + welt.ich.blick() * 0.9)
	welt.ich.ansicht.rueckstoss(Vector3(0, 0.4, 0.3))
	schon += 1
	gefangen.emit(schon, _tropfen.size())

func _exit_tree() -> void:
	Klang.schleife("rieseln", 0.0)
