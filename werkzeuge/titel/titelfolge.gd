extends Node
## Bilder vom Titelbildschirm in fester Zeit: werkzeuge/titel/titelfolge.sh zeiten=0.5,2,3 [gr=1280x720] [aus=/tmp/titel] [maus=0.5,0.5|wandert] [los=3] [klick=1170,440] [ueber=Neues] [folge=60] [tempo=60] [update=0.4] [meldung=Text]
## folge=N knipst ab der ersten Zeit N Bilder hintereinander und zählt, wie viele davon sich unterscheiden.

var _arg := {"zeiten": "2", "aus": "/tmp/titel", "gr": "1280x720"}
var _uhr := 0.0
var _los := 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2:
			_arg[t[0]] = t[1]
	DirAccess.make_dir_recursive_absolute(_arg["aus"])
	seed(3)
	var gr: PackedStringArray = str(_arg["gr"]).split("x")
	var size_x := float(gr[0])
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(gr[0]), int(gr[1]))
	Spiel.speichern_erlaubt = false
	Update.meldung = str(_arg.get("meldung", ""))
	var menue: Node = load("res://src/oberflaeche/%s.tscn" % ("updatebild" if _arg.has("update") else "start")).instantiate()
	if _arg.has("update"): # update=0.4: Ladebalken eines Updates, ab 1 wird eingebaut
		menue.nur_zeigen = true
	add_child(menue)
	if _arg.has("update"):
		menue._update.zu_laden = 43000000
		menue._update.geladen = int(43000000 * minf(1.0, float(_arg["update"])))
		menue._update.baut = maxf(0.0, float(_arg["update"]) - 1.0)
	var titel: Object = Titelbild.da
	if titel and not titel.get("fertig"):
		await Signal(titel, "bereit")
	if _arg.has("maus") and str(_arg["maus"]) != "wandert":
		var m: PackedStringArray = str(_arg["maus"]).split(",")
		get_viewport().warp_mouse(Vector2(float(m[0]) * 1920.0, float(m[1]) * 1080.0) * (float(gr[0]) / 1920.0))
	if _arg.has("los"):
		_los = float(_arg["los"])
	_uhr = 0.0
	if _arg.has("klick"): # x,y auf dem Schirm 1920 x 1080, gleich nach dem ersten Bild der Szene
		var k: PackedStringArray = str(_arg["klick"]).split(",")
		await get_tree().create_timer(1.0).timeout
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(float(k[0]), float(k[1])) * (size_x / 1920.0)
		e.global_position = e.position
		Input.parse_input_event(e)
		await get_tree().process_frame
		print("Folge: Blase fort %.1f s, Zucken %.2f" % [titel._blase_weg, titel._zucken])
	for z: String in str(_arg["zeiten"]).split(","):
		while _uhr < float(z):
			await get_tree().process_frame
			_uhr += get_process_delta_time()
			if str(_arg.get("maus", "")) == "wandert":
				get_viewport().warp_mouse(Vector2(size_x * (0.5 + 0.42 * sin(_uhr * 0.8)), size_x * 0.5625 * (0.55 + 0.3 * sin(_uhr * 1.3))))
			if _los > 0.0 and _uhr >= _los:
				_los = 0.0
				menue._los()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/t_%05.2f.png" % [_arg["aus"], float(z)])
	if _arg.has("tempo"): # Millisekunden je Bild, nur zum Vergleichen zweier Stände auf demselben Rechner
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		var t0 := Time.get_ticks_usec()
		for i in int(_arg["tempo"]):
			await get_tree().process_frame
		print("Folge: %.1f ms je Bild" % ((Time.get_ticks_usec() - t0) / 1000.0 / int(_arg["tempo"])))
	if _arg.has("folge"):
		var vorher := PackedByteArray()
		var anders := 0
		for i in int(_arg["folge"]):
			await RenderingServer.frame_post_draw
			var b := get_viewport().get_texture().get_image()
			b = b.get_region(Rect2i(int(gr[0]) / 2, 0, int(gr[0]) / 2, int(gr[1]) / 8)) # oben rechts: nur Zimmer, keine Fusseln
			if b.get_data() != vorher: anders += 1
			vorher = b.get_data()
		print("Folge: %d Bilder, davon %d neu" % [int(_arg["folge"]), anders])
	get_tree().quit()
