extends Node
## Wo bleibt die Rechenzeit? Der automatische Spieler spielt, jedes _process wird einzeln gestoppt.
## godot --headless --path . --fixed-fps 60 res://tests/rechenzeit.tscn -- [schicht=1] [sekunden=60] [geld=-1] [frei=0 milben=400]

var auto := Autospieler.new()
var welt: Welt
var _arg := {"schicht": "1", "sekunden": "60", "geld": "-1", "vorlauf": "2"}
var _summe: Dictionary = {}
var _spitze: Dictionary = {}
var _bilder: PackedFloat32Array = []
var _schlimm: Array = []
var _szene: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	if int(_arg["schicht"]) > 1:
		Ausgangsstand.setzen(int(_arg["schicht"]), float(_arg["geld"]))
	for z: String in ["vorlauf", "sekunden"]: # Rockos Uhr läuft beim Start schon, gezählt wird relativ dazu
		_arg[z] = str(float(_arg[z]) + Spiel.stand.spielzeit)
	auto.pause_je_kauf = 0.5
	Aufwaermen.modelle_holen()
	var t0 := Time.get_ticks_msec()
	_szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	auto.welt = welt
	add_child(_szene)
	print("Aufbau %d ms" % (Time.get_ticks_msec() - t0))
	if _arg.has("frei"): # Milbenstadt mit so vielen befreiten Häusern
		var kr := welt.schichtwelt.brocken as Kruste
		for i in int(_arg["frei"]):
			var k := (i * 37 + 5) % kr.liste.size()
			kr.liste[k].rest = 0.0
			kr.liste[k].arbeit = 1.0
			kr.liste[k].frei = false
			Spiel.haus_befreit(kr.haus[k])
		welt.schichtwelt.stadt.einrichten(kr)
		Spiel.stand.milben = float(_arg.get("milben", "400"))
	auto.modus = Autospieler.M.DENKEN
	process_mode = Node.PROCESS_MODE_ALWAYS

func _alle(n: Node, liste: Array) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree() and not n.is_processing(): return
	if n.is_processing() or n.has_meta("gestoppt"):
		if n.get_script() and n.has_method("_process"):
			n.set_process(false)
			n.set_meta("gestoppt", true)
			liste.append(n)
	for c in n.get_children(): _alle(c, liste)

func _process(dt: float) -> void:
	var bild := Time.get_ticks_usec()
	auto.schritt(dt)
	var l := []
	_alle(_szene, l)
	var hier := {}
	var start := Time.get_ticks_usec()
	for n: Variant in l:
		if not is_instance_valid(n) or not n.is_inside_tree(): continue
		var t := Time.get_ticks_usec()
		n._process(dt)
		if not is_instance_valid(n): continue
		var d := (Time.get_ticks_usec() - t) / 1000.0
		var name: String = (n.get_script() as Script).resource_path.get_file()
		hier[name] = float(hier.get(name, 0.0)) + d
	var ganz := (Time.get_ticks_usec() - start) / 1000.0
	if Spiel.stand.spielzeit < float(_arg["vorlauf"]): return
	_bilder.append(ganz)
	for k: String in hier:
		_summe[k] = float(_summe.get(k, 0.0)) + hier[k]
		_spitze[k] = maxf(_spitze.get(k, 0.0), hier[k])
	if ganz > 6.0:
		var worst := ""
		for k: String in hier:
			if hier[k] > 2.0: worst += "%s %.1f  " % [k, hier[k]]
		_schlimm.append([ganz, "%5.1f ms bei %6.1f s, %s: %s" % [ganz, Spiel.stand.spielzeit, Autospieler.M.keys()[auto.modus], worst]])
	if Spiel.stand.spielzeit > float(_arg["sekunden"]):
		_fertig()

func _fertig() -> void:
	var s := _bilder.duplicate(); s.sort()
	var m := 0.0
	for x in _bilder: m += x
	print("Bilder %d  Mittel %.2f  Mitte %.2f  95%% %.2f  99%% %.2f  Spitze %.1f ms" % [s.size(), m / s.size(), s[s.size() / 2], s[int(s.size() * 0.95)], s[int(s.size() * 0.99)], s[-1]])
	var k := _summe.keys()
	k.sort_custom(func(a: String, b: String) -> bool: return _summe[a] > _summe[b])
	for name: String in k.slice(0, 16):
		print("  %-26s Mittel %.3f  Spitze %.1f" % [name, _summe[name] / s.size(), _spitze[name]])
	_schlimm.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for x: Array in _schlimm.slice(0, 14): print("  ", x[1])
	get_tree().quit()
