class_name Lagerbuehne
extends Node3D
## Kleine Bühne im Lager, ab Schicht 14: Die Milbenband spielt nach, was eure Mühle zuletzt gespielt hat. Wer sich davorstellt,
## bekommt es noch einmal. Die vierte Milbe spielt nur Triangel, einmal am Ende, aber sehr ernst.

const NAH := 8.0                      # sie steht am Rand des Lagers, näher als 6 m kommt man kaum heran
const TON_S := 0.234                  # zwei Töne je Schlag bei 128
const PAUSE_S := 9.0
const ERNST_S := 1.6                  # so lange holt die Triangel aus
const PLAETZE := ["Gitarre", "Bass", "Schlagzeug", "Triangel"]

var welt: Welt
var gespielt := 0                     # nur zum Messen
var _leute: Array[AnimationPlayer] = []
var _wippen: AnimationPlayer
var _lied: Array = []
var _uhr := 0.0
var _pause := 2.0
var _spielt := false

func aufbauen() -> void:
	name = "Lagerbuehne"
	var n := Modelle.laden("lagerbuehne")
	add_child(n)
	_wippen = n.find_child("AnimationPlayer", true, false)
	_wippen.get_animation("wippen").loop_mode = Animation.LOOP_LINEAR
	for k in 4:
		var m := Moorereignisse.tanzmilbe(k == 0)
		m.scale = Vector3.ONE * 1.15
		n.find_child("Platz_" + PLAETZE[k], true, false).add_child(m)
		_instrument(m, k)
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
		ap.get_animation("ruhe").loop_mode = Animation.LOOP_LINEAR
		ap.play("ruhe")
		ap.seek(k * 0.2)
		_leute.append(ap)

func _instrument(m: Node3D, k: int) -> void:
	match k:
		0, 1: # Gitarre und Bass, aus Holz und einem Faden
			var g := Node3D.new()
			g.position = Vector3(0.05, 0.36, 0.30)
			g.rotation.z = -1.05 - 0.2 * k
			m.add_child(g)
			GrabenPlatzhalter.teil(g, RockoPlatzhalter.rolle(0.15 + 0.03 * k, 0.17 + 0.03 * k, 0.07, 18), "Koralle" if k == 0 else "Petrol", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
			GrabenPlatzhalter.teil(g, RockoPlatzhalter.kasten(0.05, 0.42 + 0.16 * k, 0.035), "HolzDunkel", Vector3(0, 0.33 + 0.08 * k, 0.02))
			GrabenPlatzhalter.teil(g, RockoPlatzhalter.kasten(0.012, 0.55 + 0.16 * k, 0.012), "Messing", Vector3(0, 0.24 + 0.08 * k, 0.05))
		2:
			var t := RockoPlatzhalter.modell("trommelsatz")
			t.scale = Vector3.ONE * 0.75
			t.position = Vector3(-0.05, 0, 0.42)
			m.add_child(t)
		3: # die Triangel, drei Stäbe
			var d := Node3D.new()
			d.position = Vector3(0, 0.42, 0.36)
			m.add_child(d)
			for s in 3:
				var a := s * TAU / 3.0
				GrabenPlatzhalter.teil(d, RockoPlatzhalter.rolle(0.012, 0.012, 0.24, 8), "Stahl", Vector3(sin(a), cos(a), 0) * -0.07, Vector3(0, 0, PI * 0.5 - a))

func _davor() -> bool:
	return Vector2(welt.ich.ort.x - position.x, welt.ich.ort.z - position.z).length() < NAH and welt.ich.ort.y > -4.0

func _process(dt: float) -> void:
	if not _spielt:
		_pause = maxf(0.0, _pause - dt)
		if _pause <= 0.0 and _davor():
			_anfangen()
		return
	var vor := _uhr
	_uhr += dt
	var ende := _lied.size() * TON_S
	for i in _lied.size():
		if vor <= i * TON_S and _uhr > i * TON_S:
			_ton(i)
	if vor < ende + ERNST_S and _uhr >= ende + ERNST_S: # pling
		Klang.spiele("glocke_klein", global_position + Vector3.UP * 1.5, 2.3, 0.7)
		welt.effekte.zeigen("funken", global_position + global_basis * Vector3(1.45, 1.2, 0.5))
	if vor < ende + ERNST_S + 0.7 and _uhr >= ende + ERNST_S + 0.7:
		Klang.spiele("applaus_klein", global_position, 1.0, 0.5)
	if _uhr > ende + ERNST_S + 2.0:
		_spielt = false
		_pause = PAUSE_S
		_wippen.pause()
		for ap in _leute:
			ap.play("ruhe", 0.3)

func _anfangen() -> void:
	_lied = welt.muehle.zuletzt()
	_uhr = 0.0
	_spielt = true
	gespielt += 1
	_wippen.play("wippen")
	for k in 3:
		_leute[k].play("tanzen", 0.2)

func _ton(i: int) -> void:
	var o := global_position + Vector3.UP * 1.2
	Klang.spiele("spieluhr", o, 0.5 * pow(2.0, int(_lied[i]) / 12.0), 0.8)
	if i % 4 == 0:
		Klang.spiele("spieluhr", o, 0.25 * pow(2.0, int(_lied[i]) / 12.0), 0.9)
	if i % 2 == 0:
		Klang.spiele("trommel_fell_%d" % (i / 2 % 3), o, 1.4, 0.35)
