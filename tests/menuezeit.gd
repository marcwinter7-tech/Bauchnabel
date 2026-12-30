extends Node
## Misst, ob das Hauptmenü stockt: godot --headless --path . res://tests/menuezeit.tscn -- [sekunden=20]
## Meldet die Zeit bis zum ersten Bild und jedes Bild, das länger als 16,7 ms gebraucht hat.

var _t := 0
var _zeiten: PackedFloat32Array = []
var _bis := 20.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sekunden="):
			_bis = float(a.substr(9))
	Engine.max_fps = 60
	var t0 := Time.get_ticks_usec()
	add_child(load("res://src/oberflaeche/start.tscn").instantiate())
	print("Menü aufbauen: %.0f ms, seit Programmstart %.2f s" % [(Time.get_ticks_usec() - t0) / 1000.0, Time.get_ticks_msec() / 1000.0])

func _process(_dt: float) -> void:
	var jetzt := Time.get_ticks_usec()
	if _t > 0:
		_zeiten.append((jetzt - _t) / 1000.0)
	_t = jetzt
	_bis -= _dt
	if _bis <= 0.0:
		var lang: Array[float] = []
		for z in _zeiten:
			if z > 20.0: lang.append(z)
		lang.sort(); lang.reverse()
		print("%d Bilder, davon %d über 20 ms, die längsten: %s" % [_zeiten.size(), lang.size(), lang.slice(0, 12).map(func(x: float) -> String: return "%.0f" % x)])
		print("Klänge noch nicht geladen: %d" % Klang.offen() if Klang.has_method("offen") else "Klänge noch nicht geladen: %d" % Klang._offen.size())
		get_tree().quit()
