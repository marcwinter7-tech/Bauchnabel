extends Node
## Bilder vom Titelbildschirm in fester Zeit: werkzeuge/titel/titelfolge.sh zeiten=0.5,2,3 [gr=1280x720] [aus=/tmp/titel] [maus=0.5,0.5] [los=3] [ueber=Neues] [folge=60]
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
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(gr[0]), int(gr[1]))
	Spiel.speichern_erlaubt = false
	var menue: Node = load("res://src/oberflaeche/start.tscn").instantiate()
	add_child(menue)
	var titel: Object = menue._titel if "_titel" in menue else null
	if titel and not titel.get("fertig"):
		await Signal(titel, "bereit")
	if _arg.has("maus"):
		var m: PackedStringArray = str(_arg["maus"]).split(",")
		get_viewport().warp_mouse(Vector2(float(m[0]) * 1920.0, float(m[1]) * 1080.0) * (float(gr[0]) / 1920.0))
	if _arg.has("los"):
		_los = float(_arg["los"])
	_uhr = 0.0
	for z: String in str(_arg["zeiten"]).split(","):
		while _uhr < float(z):
			await get_tree().process_frame
			_uhr += 1.0 / 60.0
			if _los > 0.0 and _uhr >= _los:
				_los = 0.0
				menue._los()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/t_%05.2f.png" % [_arg["aus"], float(z)])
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
