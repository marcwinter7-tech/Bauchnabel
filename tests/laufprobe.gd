extends Node
## Läuft in Schlangenlinien durch eine Schicht und misst, wie ruhig sich das anfühlt: Rucke der Kamera, Hüpfer, Seitensprünge.
## godot --headless --path . --fixed-fps 60 res://tests/laufprobe.tscn -- stand=80 sekunden=40 [spur=1] [saugt=1]

var welt: Welt
var ich: Spieler
var _arg := {"stand": "80", "sekunden": "40", "saat": "1"}
var _t := 0.0
var _vor: Array = []                 # letzte Kameraorte
var _v := Vector3.ZERO
var _z := RandomNumberGenerator.new()
var _dreh := 0.0
var _dreh_uhr := 0.0
var _werte: Array[float] = []
var _hoch: Array[float] = []
var _seit: Array[float] = []
var _luft := 0
var _wechsel := 0
var _war := true
var _n := 0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="): _arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	assert(Spiel.spiel_laden(int(_arg["stand"])))
	Spiel.speichern_erlaubt = false
	var s: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)
	ich = welt.ich
	_z.seed = int(_arg["saat"])
	process_priority = 10

func _process(dt: float) -> void:
	_t += dt
	var st := ich.steuerung
	if _t < 1.0:
		if _arg.has("ort"):
			var o: PackedStringArray = _arg["ort"].split(",")
			ich.ort = Vector3(float(o[0]), 0, float(o[1]))
			ich.ort.y = welt.standhoehe(ich.ort.x, ich.ort.z) + 0.1
		return
	_dreh_uhr -= dt
	if _dreh_uhr <= 0.0:
		_dreh_uhr = _z.randf_range(0.6, 2.0)
		_dreh = _z.randf_range(-1.4, 1.4)
	st.laufen = Vector2(0, 1)
	st.dreh = Vector2(_dreh * dt, 0)
	st.saugen = _arg.has("saugt")
	var r := Vector2(ich.ort.x, ich.ort.z)
	if ich.ort.y < Gelaende.LIPPE and r.length() > 13.5: # an der Wand umkehren
		var hin := atan2(r.x, r.y)
		st.dreh = Vector2(clampf(wrapf(hin - ich.gier, -PI, PI), -3.0, 3.0) * dt * 2.0, 0)
	var k := ich.kamera.global_position
	_vor.append(k)
	if _vor.size() > 3:
		_vor.pop_front()
		var a: Vector3 = (_vor[2] - _vor[1]) / dt - (_vor[1] - _vor[0]) / dt # Tempo ändert sich um so viel in einem Bild
		_werte.append(a.length())
		_hoch.append(absf(a.y))
		_seit.append(Vector2(a.x, a.z).length())
		if _arg.has("spur") and (a.length() > 2.5):
			print("%.2f ort %s ruck %s boden %s tempo %s weg %s" % [_t, ich.ort.snappedf(0.01), a.snappedf(0.1), ich.am_boden, ich.tempo.snappedf(0.1), welt.schichtwelt.brocken.im_weg(ich.ort, 0.42) if welt.schichtwelt else "-"])
	_n += 1
	_luft += int(not ich.am_boden)
	_wechsel += int(ich.am_boden != _war)
	_war = ich.am_boden
	if _t > float(_arg["sekunden"]):
		_werte.sort(); _hoch.sort(); _seit.sort()
		var q := func(l: Array[float], p: float) -> float: return l[int((l.size() - 1) * p)]
		print("LAUF stand %s: in der Luft %d %%, Boden verlassen %.1f je s; Ruck (m/s je Bild) Mitte %.2f, 95 %% %.2f, 99 %% %.2f, groesster %.1f; hoch 99 %% %.2f; seitlich 99 %% %.2f; Rucke über 2 m/s: %.1f je s" % [_arg["stand"], 100 * _luft / _n, _wechsel / 2.0 / _t, q.call(_werte, 0.5), q.call(_werte, 0.95), q.call(_werte, 0.99), _werte[-1], q.call(_hoch, 0.99), q.call(_seit, 0.99), _werte.filter(func(x: float) -> bool: return x > 2.0).size() / _t])
		get_tree().quit()
