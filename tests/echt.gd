extends Node
## Spielt wie ein Mensch vom Startbildschirm aus, ohne Testspieler in der Welt: Weiterspielen drücken, etwas Großes auslösen,
## genau dann beenden, wieder Weiterspielen. Danach muss alles stimmen. Nur mit eigenem Ordner für Spielstände:
## XDG_DATA_HOME=/tmp/echt godot --headless --path . res://tests/echt.tscn -- [teil=bruch|nieser|finale|wechsel] [schicht=3]

const START := "res://src/oberflaeche/start.tscn"
var _fehler := 0
var _arg := {"teil": "bruch", "schicht": "0", "nach": "1"}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	if not OS.get_user_data_dir().begins_with("/tmp/"):
		print("FEHLER: braucht XDG_DATA_HOME unter /tmp, sonst wäre der echte Spielstand weg")
		get_tree().quit(1)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.remove_child.call_deferred(self)
	get_tree().root.add_child.call_deferred(self)
	_los.call_deferred()

func _los() -> void:
	get_tree().current_scene = null
	match str(_arg["teil"]):
		"bruch":
			for nr: int in ([int(_arg["schicht"])] if int(_arg["schicht"]) > 0 else range(1, 10)):
				for bilder: int in ([0, 1, 2, 40] if nr == 3 else [0, 40]):
					for wie: String in ["zu", "menue"]:
						await _bruch(nr, bilder, wie)
		"nieser":
			for t: float in [1.0, 12.0, 16.0, 18.0, 99.0]:
				for wie: String in ["zu", "menue"]:
					await _nieser(t, wie)
		"finale":
			for b in range(1, 9):
				await _finale(b, "zu" if b % 2 == 0 else "menue")
		"wechsel":
			var frisch := await _neu_ansehen()
			for nr: int in ([int(_arg["schicht"])] if int(_arg["schicht"]) > 0 else range(2, 11)):
				await _wechsel(nr, frisch)
	print("ECHT %s: %d Fehler" % [_arg["teil"], _fehler])
	get_tree().quit(1 if _fehler > 0 else 0)

func _wahr(gut: bool, was: String) -> void:
	_fehler += 0 if gut else 1
	print("%s %s" % ["ok" if gut else "FEHLER", was])

func _bilder(n: int) -> void:
	for i in n: await get_tree().process_frame

## Ein Stand liegt auf Platz 0, wie bei Marc. Dann der Startbildschirm und der große Knopf.
func _hinlegen(nr: int, dazu := Callable()) -> void:
	Spiel.laeuft = false
	Netz.vergessen()
	Spiel.neues_spiel(0)
	if nr > 1: Ausgangsstand.setzen(nr)
	if dazu.is_valid(): dazu.call()
	Speicher.loeschen(0)
	Speicher.sichern(Spiel.stand, 0)
	Spiel.laeuft = false

func _weiterspielen() -> Welt:
	if get_tree().current_scene == null or get_tree().current_scene.scene_file_path != START:
		get_tree().change_scene_to_file(START)
	await _bilder(3)
	var knopf: Button = null
	for k: Button in get_tree().current_scene.find_children("*", "Button", true, false):
		if k.text == "Weiterspielen": knopf = k
	if knopf == null:
		_wahr(false, "kein Knopf Weiterspielen")
		return null
	knopf.pressed.emit()
	for i in 3000:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s and s.scene_file_path != START and s.has_node("Welt") and not is_instance_valid(Ladebild.da):
			return s.get_node("Welt")
	_wahr(false, "das Spiel startet nicht")
	return null

func _raus(wie: String) -> void:
	if wie == "menue":
		get_tree().current_scene.call("_zum_menue")
	else: # Fenster zu: gespeichert wird, danach ist das Programm weg
		Spiel._notification(NOTIFICATION_WM_CLOSE_REQUEST)
		Spiel.laeuft = false
		Engine.time_scale = 1.0
		get_tree().paused = false
		get_tree().change_scene_to_file(START)
	await _bilder(4)

func _bruch(nr: int, bilder: int, wie: String) -> void:
	_hinlegen(nr, func() -> void:
		if nr > 1: Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
		else: Spiel.stand.geraeumt = Spiel.stand.gesamt)
	var w: Welt = await _weiterspielen()
	if w == null: return
	if w.schichtwelt: # ausgeräumt, wie es am Ende einer Schicht aussieht
		for b in w.schichtwelt.brocken.liste: b.rest = 0.0
	w.durchbruch()
	if bilder > 0: await _bilder(bilder)
	await _raus(wie)
	w = await _weiterspielen()
	if w == null: return
	await _bilder(5)
	var s := Spiel.stand
	var name := "Schicht %d, %d Bilder nach dem Durchbruch, %s" % [nr, bilder, wie]
	_wahr(s.schicht_nr == nr + 1 and s.geschafft >= nr and w.schichtwelt != null and w.schichtwelt.thema.nr == nr + 1, "%s: Schicht %d steht da" % [name, s.schicht_nr])
	if w.schichtwelt:
		var viel := w.schichtwelt.vorrat() / float(s.lage()["noetig"])
		_wahr(viel > 1.3, "%s: %.2f mal so viel da, wie nötig ist" % [name, viel])
	_wahr(w.ich.ort.is_finite() and not w.ich.gebunden and not get_tree().paused and Engine.time_scale == 1.0, "%s: ich kann laufen" % name)
	await _raus("menue")

func _nieser(t: float, wie: String) -> void:
	_hinlegen(1, func() -> void:
		Spiel.stand.geschafft = 3
		Spiel.stand.tiefste = 3
		Spiel.stand.verdient = 26.0e6
		Spiel.stand.stufen["pfefferkanone"] = 1)
	var w: Welt = await _weiterspielen()
	if w == null: return
	_wahr(Spiel.kann_niesen(), "Nieser möglich")
	w.kanone.getroffen.emit()
	await _bilder(2)
	_wahr(w.anfall.laeuft, "Bruno holt Luft")
	var szene := get_tree().current_scene
	if t > 13.0: # noch auf der Knopftafel, wenn das große Bild kommt, danach kurz in ein anderes Fenster
		(szene.get("tafel") as Tafel).oeffnen()
		while w.anfall.laeuft and w.anfall.t < 13.0: await get_tree().process_frame
		_wahr(not (szene.get("tafel") as Tafel).visible, "die Knopftafel ging von selbst zu")
		szene.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		_wahr(get_tree().paused, "anderes Fenster: Pause")
		await _bilder(30)
		var e := InputEventAction.new()
		e.action = "menue"
		e.pressed = true
		szene._unhandled_input(e)
		_wahr(not get_tree().paused, "Esc: es geht weiter")
	while is_instance_valid(w) and w.is_inside_tree() and w.anfall.laeuft and w.anfall.t < t:
		await get_tree().process_frame
	await _raus(wie)
	w = await _weiterspielen()
	if w == null: return
	await _bilder(5)
	var s := Spiel.stand
	var name := "Nieser bei %.0f s, %s" % [t, wie]
	_wahr(s.nieser == 1 and s.schicht_nr == 1 and s.hatschi_gesamt > 0 and not s.stufen.has("motor"), "%s: Nieser %d, %d Hatschis" % [name, s.nieser, s.hatschi_gesamt])
	_wahr(not w.anfall.laeuft and w.ich.kamera.current and not w.ich.gebunden and not w.ich.gefuehrt.is_valid() and not get_tree().paused and Engine.time_scale == 1.0, "%s: ich kann laufen" % name)
	_wahr(not is_instance_valid(Nieserblende.da) or Nieserblende.da.is_queued_for_deletion() or not Nieserblende.da.visible, "%s: das Bild ist frei" % name)
	await _bilder(200)
	_wahr(not is_instance_valid(Nieserblende.da), "%s: das Bild bleibt frei" % name)
	await _raus("menue")

func _finale(b: int, wie: String) -> void:
	_hinlegen(10, func() -> void:
		Spiel.stand.geschafft = 9
		Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]))
	var w: Welt = await _weiterspielen()
	if w == null: return
	w.schichtwelt.nest._klein_werden()
	await _bilder(5)
	if b > 1: w.finale._zeigen(b)
	await _bilder(60)
	_wahr(w.finale.bild == b, "Finale Bild %d läuft" % b)
	await _raus(wie)
	w = await _weiterspielen()
	if w == null: return
	await _bilder(30)
	_wahr(w.finale.bild == b and Spiel.stand.schicht_nr == 10, "Finale nach %s in Bild %d: weiter in Bild %d" % [wie, b, w.finale.bild])
	await _raus("menue")

## Erst ein weit gespielter Stand, dann zurück ins Menü und ein neues Spiel: Vom alten darf nichts übrig sein.
func _wechsel(nr: int, frisch: Dictionary) -> void:
	_hinlegen(nr, func() -> void:
		Spiel.stand.nieser = 1
		Spiel.stand.nachwirkung = ["federleicht", "goldstaub", "echo"] as Array[String])
	var w: Welt = await _weiterspielen()
	if w == null: return
	w.ich.ort = Vector3(0, w.gelaende.hoehe(0, 6) + 0.5, 6)
	Spiel.wunsch_setzen({"saugkraft": 3.0}, 600.0)
	await _bilder(240)
	Spiel._echo_dazu(1.0e12)
	await _raus("menue")
	var jetzt := await _neu_ansehen()
	var anders: Array[String] = []
	for k: String in jetzt:
		if frisch.get(k) == null and "/nabel_" in k: continue # bei Look._tiefe erst nach dem ersten Laden gesetzt
		if frisch.has(k) and not _gleich(frisch[k], jetzt[k]): anders.append("%s: %s statt %s" % [k, str(jetzt[k]).left(50), str(frisch[k]).left(50)])
	_wahr(anders.is_empty(), "nach Schicht %d ein neues Spiel: %d Werte anders" % [nr, anders.size()])
	for a in anders: print("    ", a)

func _gleich(a: Variant, b: Variant) -> bool:
	if a is float and b is float: return absf(a - b) < 0.02 * maxf(1.0, absf(a))
	if a is Vector4 and b is Vector4: return (a as Vector4).distance_to(b) < 0.05
	if a is Vector3 and b is Vector3: return (a as Vector3).distance_to(b) < 0.05
	if a == null or b == null: return not (b if a == null else a) # nie gesetzt heißt: Voreinstellung, bei allen diesen Reglern aus
	return a == b

func _neu_ansehen() -> Dictionary:
	_hinlegen(int(_arg["nach"])) # nach=3: statt in ein neues Spiel in einen Stand auf Schicht 3
	var w: Welt = await _weiterspielen()
	await _bilder(150)
	var s := Spiel.stand
	var d := {"Geld": s.geld, "Käufe": s.stufen.size(), "Schwerkraft": Fusselfeld.SCHWERKRAFT, "Fall": Spieler.FALL, "Haarfarbe": Fusselfeld.HAARFARBE,
		"Tempo": Engine.time_scale, "Pause": get_tree().paused, "Riese": Look.riese, "Spielzeug": Ueberraschung.aktiv, "Wünsche": Spiel._wuensche.size(), "Andacht": Klang.andacht}
	for name: String in ["saugkraft", "loesekraft", "lauftempo", "wert_je_fussel", "tank"]: d["Wert " + name] = Spiel.wert(name)
	for teil: String in Look._mat:
		if teil == "wand" and w.schichtwelt == null: continue # oben gibt es keine, jede Schicht stellt sie neu ein
		var m: Variant = Look._mat[teil]
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
				var v: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
				if not v is Object: d["%s/%s" % [teil, u["name"]]] = v
	var env := w.get_viewport().find_world_3d().environment
	if env:
		for e: String in ["fog_enabled", "fog_density", "fog_light_color", "ambient_light_energy", "ambient_light_color", "background_energy_multiplier", "tonemap_exposure", "glow_intensity", "adjustment_saturation", "volumetric_fog_enabled"]:
			d["Licht/" + e] = env.get(e)
	for k: String in Klang._schleifen: d["Klang/" + k] = true
	await _raus("menue")
	return d
