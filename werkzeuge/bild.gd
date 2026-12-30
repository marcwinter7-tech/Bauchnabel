extends Node
## Macht Bilder aus dem laufenden Spiel. Aufruf über werkzeuge/bild.sh.
## Argumente nach "--": szene=<name> aus=<ordner> bilder=<anzahl> abstand=<sekunden>

var welt: Welt
var _arg := {"szene": "start", "aus": "/tmp/bilder", "bilder": "1", "abstand": "0.12"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2:
			_arg[t[0]] = t[1]
	DirAccess.make_dir_recursive_absolute(_arg["aus"])
	var gr: PackedStringArray = str(_arg.get("gr", "1280x720")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(gr[0]), int(gr[1]))
	var t0 := Time.get_ticks_msec()
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	add_child(sz)
	print("Aufbau: %d ms" % (Time.get_ticks_msec() - t0))
	await get_tree().process_frame
	await call("szene_" + _arg["szene"])
	get_tree().quit()

func warte(sek: float) -> void:
	var ende := Time.get_ticks_msec()
	var t := 0.0
	while t < sek:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
	ende = Time.get_ticks_msec() - ende

func knips(name := "") -> void:
	await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	var pfad := "%s/%s.png" % [_arg["aus"], _arg["szene"] if name == "" else name]
	b.save_png(pfad)
	print("Bild: ", pfad)

func kaufen(ids: Array) -> void:
	for id: String in ids:
		Spiel.stand.stufen[id] = int(Spiel.stand.stufen.get(id, 0)) + 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()

func reihe(name: String) -> void:
	for i in int(_arg["bilder"]):
		await knips("%s_%02d" % [name, i])
		await warte(float(_arg["abstand"]))

func stelle(x: float, z: float, ziel: Vector3) -> void:
	welt.ich.ort = Vector3(x, welt.gelaende.hoehe(x, z), z)
	welt.ich._hoehe_weich = welt.ich.ort.y
	welt.ich.blicke_zu(ziel)

func szene_start() -> void:
	await warte(0.8)
	await knips()

func szene_tafel() -> void:
	kaufen(["handsauger", "motor", "tank", "schwung"])
	Spiel.stand.geld = 140.0
	await warte(0.5)
	get_child(0).get("tafel").oeffnen()
	await warte(0.6)
	await knips()

func szene_haar() -> void:
	stelle(14.0, 35.0, Vector3(20, 1.0, 34))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	await knips()

func szene_oben() -> void:
	var k := Camera3D.new()
	k.position = Vector3(0, 34, 62)
	k.far = 900
	add_child(k)
	k.look_at(Vector3(0, 0, 22))
	k.make_current()
	await warte(0.4)
	await knips()

func szene_rasieren() -> void:
	kaufen(["handsauger", "rasierer"])
	stelle(9.0, 37.0, Vector3(14, 1.2, 40))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.5)
	welt.ich.steuerung.saugen = true
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(0.5)
	await reihe("rasieren")

func szene_saugen() -> void:
	kaufen(["handsauger", "motor", "motor", "motor", "motor", "tank", "tank", "tank", "tank"])
	stelle(9.0, 38.0, Vector3(16, 0.6, 41))
	var nrs := PackedInt32Array()
	for h in welt.haarfeld.duenne_vor(welt.ich.ort, welt.ich.blick(), 9.0, 7.0, 90):
		nrs.append(h.nr)
	welt.haare_schneiden(nrs, 1.0)
	welt.ich.werkzeug_waehlen(1)
	await warte(1.6)
	welt.ich.blicke_zu(welt.ich.ort + Vector3(3.5, 0.2, 1.5))
	welt.ich.steuerung.saugen = true
	await warte(0.45)
	await reihe("saugen")

func szene_schiessen() -> void:
	kaufen(["handsauger", "schwung"])
	stelle(3.0, 35.0, welt.muehle.ruhe + Vector3.UP * 3)
	for i in 200:
		welt.ich.tank.fuellen({"menge": 1.0, "wert": 1.5, "farbe": Fusselfeld.FARBEN[i % 11], "art": 0})
	welt.ich.werkzeug_waehlen(1)
	await warte(0.5)
	welt.ich.steuerung.schiessen = true
	await warte(1.4)
	await reihe("schiessen")

func szene_baum() -> void:
	var h: Haarfeld.Haar = welt.haarfeld.dicke[3]
	var von := h.wurzel + (Vector3(4, 0, 32) - h.wurzel).normalized() * 7.0
	stelle(von.x, von.z, h.wurzel + Vector3.UP * 3)
	await warte(0.4)
	welt.haarfeld.faellen(h, welt.ich.ort)
	await reihe("baum")

func szene_plopp() -> void:
	Spiel.stand.geraeumt = Spiel.stand.gesamt
	stelle(4.5, 26.0, Vector3(0, -2, 5))
	await warte(0.5)
	welt.durchbruch()
	await reihe("plopp")

func szene_ende() -> void:
	Spiel.stand.spielzeit = 634.0
	Spiel.stand.fussel_gesamt = 3412
	Spiel.stand.verdient = 11840.0
	get_child(0).get("ende").oeffnen()
	await warte(2.2)
	await knips()

func szene_mahd() -> void:
	# Blick zurück auf eine gemähte Bahn
	kaufen(["handsauger", "rasierer", "klinge"])
	stelle(9.0, 37.0, Vector3(14, 1.2, 40))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.4)
	welt.ich.steuerung.saugen = true
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(1.8)
	welt.ich.steuerung.saugen = false
	welt.ich.steuerung.laufen = Vector2.ZERO
	welt.ich.blicke_zu(Vector3(9, 0.5, 37))
	await warte(0.8)
	await knips()

func szene_menue() -> void:
	get_child(0).free()
	add_child(load("res://src/oberflaeche/start.tscn").instantiate())
	await warte(0.3)
	await knips()

func szene_lager() -> void:
	stelle(1.0, 37.5, Vector3(7.5, 1.0, 30))
	await warte(4.6) # bis die Einblendung weg ist
	await knips()
