extends Node3D
## Sucht ungültige Farbwerte (schwarzer Punkt mit weißem Hof). Lässt jeden Effekt ganz nah platzen und liest das Bild mit vollem Farbumfang.
## xvfb-run godot --path . --rendering-driver vulkan --fixed-fps 60 res://tests/weissfleck.tscn -- [nur=muenzen,funken] [mal=6]

var _bild := SubViewport.new()
var _fehler := 0

func _ready() -> void:
	var nur := PackedStringArray()
	var mal := 6
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nur="): nur = a.substr(4).split(",")
		if a.begins_with("mal="): mal = int(a.substr(4))
	_bild.size = Vector2i(320, 240)
	_bild.own_world_3d = true
	_bild.use_hdr_2d = true
	_bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_bild)
	var k := Camera3D.new()
	k.position = Vector3(0, 0.6, 3.0)
	_bild.add_child(k)
	Look.licht_aufbauen(_bild)
	for w: WorldEnvironment in _bild.find_children("*", "WorldEnvironment", true, false):
		w.environment.glow_enabled = false # der Hof verdeckt sonst, wie viele Punkte es sind
	var e := Effekte.new()
	_bild.add_child(e)
	await get_tree().process_frame
	for art: String in Effekte.ARTEN:
		if not nur.is_empty() and not art in nur:
			continue
		var kaputt := 0
		var wann := PackedInt32Array()
		for m in mal:
			e.zeigen(art, Vector3.ZERO)
			for b in 75:
				await RenderingServer.frame_post_draw
				if b % 2 == 0:
					var n := _zaehlen()
					if n > 0:
						kaputt += n
						wann.append(b)
		if kaputt > 0: _fehler += 1
		print("%s  %s: %d kaputte Punkte %s" % ["ok    " if kaputt == 0 else "FEHLER", art, kaputt, wann.slice(0, 12)])
	print("WEISSFLECK fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))

func _zaehlen() -> int:
	var d := _bild.get_texture().get_image()
	d.convert(Image.FORMAT_RGBAF)
	var n := 0
	for w in d.get_data().to_float32_array():
		if is_nan(w) or is_inf(w): n += 1
	return n
