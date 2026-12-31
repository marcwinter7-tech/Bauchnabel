extends Node
## Spielt wie ein Mensch vom Startbildschirm aus, ohne Testspieler in der Welt: Weiterspielen drücken, etwas Großes auslösen,
## genau dann beenden, wieder Weiterspielen. Danach muss alles stimmen. Nur mit eigenem Ordner für Spielstände:
## XDG_DATA_HOME=/tmp/echt godot --headless --path . res://tests/echt.tscn -- [teil=bruch|ende|nieser|finale|wechsel|look|runde|tasten] [schicht=3]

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
		"ende":
			for nr: int in ([int(_arg["schicht"])] if int(_arg["schicht"]) > 0 else range(1, 11)):
				for alt: bool in ([false, true] if nr < 10 else [false]):
					await _ende(nr, alt)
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
		"look":
			for nr: int in ([int(_arg["schicht"])] if int(_arg["schicht"]) > 0 else range(1, 10)):
				await _hineinfallen(nr)
		"runde": # nach dem Großen Nieser und nach dem Finale steht dieselbe Welt da wie nach dem Neuladen
			await _nach_oben(int(_arg["schicht"]) if int(_arg["schicht"]) > 0 else 5)
		"tasten":
			await _tasten()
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
	if wie == "menue":
		var laut: Array = Klang._schleifen.keys().filter(func(n: String) -> bool: return float(Klang._schleifen[n][1]) > 0.0)
		if Einstellungen.stille > 0.0 or Engine.time_scale != 1.0 or get_tree().paused or not laut.is_empty():
			_wahr(false, "im Hauptmenü: stumm %.2f, Tempo %.2f, Pause %s, Dauerklänge %s" % [Einstellungen.stille, Engine.time_scale, get_tree().paused, laut])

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

## Das Schlussrätsel jeder Schicht, einmal vom Testspieler gelöst und dabei jede halbe Sekunde gespeichert. Aus jedem dieser
## Augenblicke muss es nach dem Laden weitergehen. alt: nach einem Nieser, da öffnet sich das Ende von selbst.
func _ende(nr: int, alt: bool) -> void:
	_hinlegen(nr, func() -> void:
		if nr > 1: Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
		else: Spiel.stand.geraeumt = Spiel.stand.gesamt
		if nr == 3: Spiel.stand.stufen["presslufthammer"] = 1
		if alt:
			Spiel.stand.nieser = 1
			Spiel.stand.geschafft = nr)
	var w: Welt = await _weiterspielen()
	if w == null: return
	var was := "Schicht %d%s" % [nr, ", altes Ende" if alt else ""]
	if w.schichtwelt: # ein Rest bleibt meist stehen
		for k in w.schichtwelt.brocken.liste.size():
			if k % 3 > 0: w.schichtwelt.brocken.liste[k].rest = 0.0
	var momente: Array[PackedByteArray] = []
	var dauer := await _bis_unten(w, nr, 400.0, momente)
	_wahr(dauer < 400.0, "%s: offen nach %.0f s" % [was, dauer])
	await _raus("menue")
	var n := momente.size()
	for k in n:
		if k < n - 10 and k % maxi(1, n / 5) != 0: continue # die letzten fünf Sekunden alle, davor fünf Stichproben
		Speicher.loeschen(0)
		var d := FileAccess.open(Speicher.pfad(0), FileAccess.WRITE)
		d.store_buffer(momente[k])
		d.close()
		w = await _weiterspielen()
		if w == null: return
		var t := await _bis_unten(w, nr, dauer + 90.0, [])
		_wahr(t < dauer + 90.0, "%s, gespeichert %.1f s vor dem Durchbruch: weiter nach %.0f s" % [was, (n - k) * 0.5, t])
		if t >= dauer + 90.0:
			var i := w.ich
			print("    Ort %s, gebunden %s, sitzt %s, Werkzeug %s, Ende %s" % [i.ort.snappedf(0.1), i.gebunden, i.sitzt, i.werkzeug, w.schichtwelt.packen().get(["", "", "faeden", "chip", "stoepsel", "blase", "murmel", "fest", "orgel", "schnitt"][nr]) if w.schichtwelt else ""])
		await _raus("menue")

func _bis_unten(w: Welt, nr: int, hoechstens: float, momente: Array[PackedByteArray]) -> float:
	var auto := Autospieler.new()
	auto.welt = w
	auto.kauft = false
	w.autospieler = auto
	var t := 0.0
	var sichern := 0.5
	while t < hoechstens:
		await get_tree().process_frame
		if Spiel.stand.schicht_nr != nr or Spiel.stand.unten_offen() or w.finale.bild > 0: break # in Schicht 10 übernimmt dort das Finale, siehe teil=finale
		var dt := get_process_delta_time()
		t += dt
		sichern -= dt
		if sichern <= 0.0:
			sichern = 0.5
			Spiel.sichern()
			momente.append(FileAccess.get_file_as_bytes(Speicher.pfad(0)))
		auto.schritt(dt)
	w.autospieler = null
	return t

## Der Look einer Schicht muss derselbe sein, ob man hineinfällt oder neu lädt. nr = die Schicht, die durchbricht
func _hineinfallen(nr: int) -> void:
	_hinlegen(nr, func() -> void:
		if nr > 1: Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
		else: Spiel.stand.geraeumt = Spiel.stand.gesamt)
	var w: Welt = await _weiterspielen()
	if w == null: return
	await _bilder(60) # die Schicht hat ihre Farben gesetzt
	if w.schichtwelt and w.schichtwelt.finger: # und Bruno kratzt sich gerade
		w.schichtwelt.finger.starten()
		await _bilder(200)
	w.durchbruch()
	await _bilder(300)
	await _hinstellen(w)
	var gefallen := _stoffe()
	gefallen.merge(_szene(w))
	await _raus("menue")
	for m: Variant in Look._mat.values(): # wie nach einem Neustart: nichts gesetzt
		if m is ShaderMaterial: (m as ShaderMaterial).set_shader_parameter("schlamm_oben", -999.0)
	Look._tiefe.clear()
	w = await _weiterspielen()
	if w == null: return
	await _bilder(100)
	await _hinstellen(w)
	var geladen := _stoffe()
	geladen.merge(_szene(w))
	for k: String in geladen: # fehlt nach dem Hineinfallen etwas ganz
		if not gefallen.has(k) and not k.begins_with("Klang/"): gefallen[k] = "fehlt"
	for k: String in gefallen:
		if not geladen.has(k) and k.begins_with("Szene/"): geladen[k] = "zu viel"
	_vergleichen("hineingefallen in Schicht %d" % (nr + 1), geladen, gefallen)
	await _raus("menue")

func _nach_oben(nr: int) -> void:
	_hinlegen(nr, func() -> void:
		Spiel.stand.verdient = 1.0e18
		if nr < 10: Spiel.stand.geschafft = nr
		Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
		Spiel.stand.stufen["pfefferkanone"] = 1)
	var w: Welt = await _weiterspielen()
	if w == null: return
	await _bilder(60)
	if nr == 10:
		w.schichtwelt.nest._klein_werden()
		for b in range(1, 9): # jedes Bild darf etwas verstellen
			w.finale._zeigen(b)
			await _bilder(150)
		w.finale.weiter()
	else:
		_wahr(Spiel.kann_niesen(), "Nieser möglich, bisher %d, geschafft %d" % [Spiel.stand.nieser, Spiel.stand.geschafft])
		w.kanone.getroffen.emit()
	var alt := w
	for i in 4000:
		await get_tree().process_frame
		if not is_instance_valid(alt) and get_tree().current_scene and get_tree().current_scene.has_node("Welt") and not is_instance_valid(Nieserblende.da): break
	_wahr(not is_instance_valid(alt), "Schicht %d: die neue Runde ist da" % nr)
	if is_instance_valid(alt): return
	w = get_tree().current_scene.get_node("Welt")
	await _bilder(900) # die Hatschis sind herunter
	await _oben_hin(w)
	var weiter := _stoffe()
	weiter.merge(_szene(w))
	await _raus("menue")
	w = await _weiterspielen()
	if w == null: return
	await _oben_hin(w)
	var geladen := _stoffe()
	geladen.merge(_szene(w))
	for k: String in geladen: if not weiter.has(k): weiter[k] = "fehlt"
	for k: String in weiter: if not geladen.has(k) and k.begins_with("Szene/"): geladen[k] = "zu viel"
	_vergleichen("neue Runde nach Schicht %d" % nr, geladen, weiter)
	await _raus("menue")

func _oben_hin(w: Welt) -> void:
	w.ich.ort = Vector3(Gelaende.START.x, w.gelaende.hoehe(Gelaende.START.x, Gelaende.START.y) + 0.2, Gelaende.START.y)
	w.ich.gier = 0.4
	w.ich.nick = -0.1
	await _bilder(240)

func _hinstellen(w: Welt) -> void:
	w.ich.ort = Vector3(3, w.gelaende.hoehe(3, 9) + 0.2, 9)
	w.ich.tempo = Vector3.ZERO
	w.ich.gier = 0.4
	w.ich.nick = -0.1
	await _bilder(240)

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
	Look.roentgen_setzen(1.0) # mit der Röntgenbrille auf der Nase, im Lichtstreifen der glatten Haut
	Look.glanzlauf_setzen(0.5)
	await _raus("menue")
	_vergleichen("nach Schicht %d ein anderer Stand" % nr, frisch, await _neu_ansehen())

func _vergleichen(name: String, frisch: Dictionary, jetzt: Dictionary) -> void:
	var anders: Array[String] = []
	for k: String in jetzt:
		if (frisch.get(k) == null or jetzt[k] == null) and "/nabel_" in k: continue # bei Look._tiefe erst nach dem ersten Laden gesetzt
		if name.begins_with("neue Runde") and k.begins_with("Szene/"): continue # Hatschis schweben noch, der Pfropf fliegt, Bruno kratzt sich vielleicht gerade
		if name.begins_with("hinein") and k in ["haut/fell_maske", "Szene/Sprite3D in Schrubbi", "Szene/Licht Node3D OmniLight3D", "Szene/Licht kicherpunkt OmniLight3D"] or "Gasschein" in k: continue # Haarstoppeln gerundet, Blase, Flackern
		if k.get_slice("/", 1) in ["wind", "staerke", "schatten", "lampen", "MultiMeshInstance3D in Fusselfeld Fusselfeld", "MultiMeshInstance3D in Node3D Fusselfeld", "MultiMeshInstance3D in Node3D Beifussel"] or k.begins_with("Szene/Licht Licht_"): continue # bewegt sich ständig
		if frisch.has(k) and not _gleich(frisch[k], jetzt[k]): anders.append("%s: %s statt %s" % [k, str(jetzt[k]).left(50), str(frisch[k]).left(50)])
	_wahr(anders.is_empty(), "%s: %d Werte anders" % [name, anders.size()])
	for a in anders: print("    ", a)

func _gleich(a: Variant, b: Variant) -> bool:
	if a is float and b is float: return absf(a - b) < 0.02 * maxf(1.0, absf(a))
	if a is Vector4 and b is Vector4: return (a as Vector4).distance_to(b) < 0.05
	if a is Vector3 and b is Vector3: return (a as Vector3).distance_to(b) < 0.05
	if a is String or b is String: return a is String and b is String and a == b
	if a is Vector3 and a.y == -999.0 or b is Vector3 and b.y == -999.0: return a == null or b == null or a == b # kein Magnet
	if a is float and a == -999.0 or b is float and b == -999.0: return a == null or b == null or a == b # schlammrand: kein Schlamm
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
	d.merge(_stoffe())
	var env := w.get_viewport().find_world_3d().environment
	if env:
		for e: String in ["fog_enabled", "fog_density", "fog_light_color", "ambient_light_energy", "ambient_light_color", "background_energy_multiplier", "tonemap_exposure", "glow_intensity", "adjustment_saturation", "volumetric_fog_enabled"]:
			d["Licht/" + e] = env.get(e)
	for k: String in Klang._schleifen: d["Klang/" + k] = true
	await _raus("menue")
	return d

# ---------- Tastatur und Maus ----------

const TASTEN := {KEY_SPACE: ["springen", "springen_halten"], KEY_E: ["benutzen_neu", "benutzen"], KEY_F: ["pressen"], KEY_SHIFT: ["rutschen"], KEY_T: ["trichter_neu"],
	KEY_G: ["werfen_neu"], KEY_Q: ["seil"], KEY_V: ["pumpe_neu"], KEY_X: ["brille_neu"], KEY_B: ["feder_neu"], KEY_H: ["hammer_neu"], KEY_K: ["klatschen_neu"], KEY_N: ["milbe_neu"], KEY_C: ["kitzeln_neu", "blasen"]}

func _taste(k: Key, an: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = an
	Input.parse_input_event(e)

func _knopf(nr: MouseButton, an: bool, wo := Vector2.ZERO) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = nr
	e.pressed = an
	e.position = wo
	e.global_position = wo
	Input.parse_input_event(e)

func _maus(wo: Vector2, um: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = wo
	e.global_position = wo
	e.relative = um
	e.screen_relative = um
	Input.parse_input_event(e)

func _tippen(k: Key) -> void:
	_taste(k, true)
	await _bilder(3)
	_taste(k, false)
	await _bilder(3)

## Das Fenster ist kleiner als die Oberfläche, Ereignisse zählen in Fensterpunkten
func _fenster(wo: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * wo

func _klick(wo: Vector2) -> void:
	wo = _fenster(wo)
	_maus(wo, Vector2(3, 3))
	await _bilder(2)
	_knopf(MOUSE_BUTTON_LEFT, true, wo)
	await _bilder(2)
	_knopf(MOUSE_BUTTON_LEFT, false, wo)
	await _bilder(3)

## Dieselben Ereignisse, die Windows schickt. Braucht ein Fenster, das die Maus fängt: xvfb-run ohne --headless.
func _tasten() -> void:
	RenderingServer.render_loop_enabled = false # hier schaut niemand hin, gebraucht wird nur das Fenster
	_hinlegen(1, func() -> void: Spiel.stand.geld = 60.0)
	var w: Welt = await _weiterspielen()
	if w == null: return
	await _bilder(5)
	var sz := get_tree().current_scene
	var ich := w.ich
	_wahr(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "die Maus ist gefangen")
	for paar: Array in [[KEY_W, Vector2(0, 1)], [KEY_S, Vector2(0, -1)], [KEY_A, Vector2(-1, 0)], [KEY_D, Vector2(1, 0)]]:
		ich.ort = Vector3(Gelaende.START.x, w.gelaende.hoehe(Gelaende.START.x, Gelaende.START.y), Gelaende.START.y)
		var vor := Vector3(-sin(ich.gier), 0, -cos(ich.gier))
		var von := ich.ort
		_taste(paar[0], true)
		await _bilder(30)
		_taste(paar[0], false)
		await _bilder(2)
		var weg := (ich.ort - von) * Vector3(1, 0, 1)
		var soll := vor * (paar[1] as Vector2).y + vor.cross(Vector3.UP) * (paar[1] as Vector2).x
		_wahr(weg.length() > 0.5 and weg.normalized().dot(soll) > 0.9, "%s läuft %.1f m in die richtige Richtung" % [OS.get_keycode_string(paar[0]), weg.length()])
	var g := ich.gier
	var n := ich.nick
	_maus(Vector2(640, 360), Vector2(120, -60))
	await _bilder(3)
	_wahr(ich.gier < g - 0.05 and ich.nick > n + 0.03, "Maus nach rechts oben dreht nach rechts oben")
	for k: Key in TASTEN:
		var gesehen := {}
		_taste(k, true)
		for b in 12:
			await get_tree().process_frame
			for f: String in TASTEN[k]: gesehen[f] = int(gesehen.get(f, 0)) + (1 if ich.steuerung.get(f) else 0)
		_taste(k, false)
		await _bilder(3)
		var gut := true
		for f: String in TASTEN[k]:
			gut = gut and not ich.steuerung.get(f) and (gesehen[f] == 1 if f.ends_with("_neu") or f == "springen" else gesehen[f] > 6)
		_wahr(gut, "%s wirkt: %s" % [OS.get_keycode_string(k), gesehen])
	for paar: Array in [[MOUSE_BUTTON_LEFT, "saugen"], [MOUSE_BUTTON_RIGHT, "schiessen"], [MOUSE_BUTTON_MIDDLE, "luft"]]:
		_knopf(paar[0], true)
		await _bilder(4)
		var an: bool = ich.steuerung.get(paar[1])
		_knopf(paar[0], false)
		await _bilder(3)
		_wahr(an and not ich.steuerung.get(paar[1]), "Maustaste %d: %s" % [paar[0], paar[1]])
	if not (sz.get("pause") as Pausenmenue).visible:
		await _tippen(KEY_ESCAPE)
	var pause: Pausenmenue = sz.get("pause")
	_wahr(pause.visible and get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Esc: Pause, Maus frei")
	for k: Button in pause.find_children("*", "Button", true, false):
		if k.text == "Weiterspielen": await _klick(k.get_global_rect().get_center())
	_wahr(not pause.visible and not get_tree().paused and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Klick auf Weiterspielen: es geht weiter")
	var tafel: Tafel = sz.get("tafel")
	await _tippen(KEY_TAB)
	_wahr(tafel.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Tab: Knopftafel offen")
	await _bilder(40)
	var ziel := tafel._naechster_kauf("")
	var vorher := Kaeufe.stufe(Spiel.stand, ziel.id)
	var wo := _fenster(tafel._zum_bild(ziel.position / Tafel.E))
	_maus(wo, Vector2(3, 3))
	await _bilder(2)
	_knopf(MOUSE_BUTTON_LEFT, true, wo)
	await _bilder(90)
	_knopf(MOUSE_BUTTON_LEFT, false, wo)
	await _bilder(4)
	_wahr(Kaeufe.stufe(Spiel.stand, ziel.id) > vorher, "Knopf „%s“ mit der Maus angenäht, Geld %.0f" % [ziel.id, Spiel.stand.geld])
	await _tippen(KEY_TAB)
	_wahr(not tafel.visible and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Tab: Tafel wieder zu")
	ich.ort = Vector3(Lager.TAFEL.x, 0, Lager.TAFEL.y) + Vector3(0, w.gelaende.hoehe(Lager.TAFEL.x, Lager.TAFEL.y - 2.8), -2.8)
	ich.blicke_zu(Vector3(Lager.TAFEL.x, ich.ort.y + 1.5, Lager.TAFEL.y))
	await _bilder(20)
	await _tippen(KEY_E)
	_wahr(tafel.visible, "E an der Tafel öffnet sie")
	await _tippen(KEY_E)
	_wahr(not tafel.visible, "E schließt sie wieder")
	await _raus("menue")
	_wahr(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "im Hauptmenü ist die Maus frei")

func _stoffe() -> Dictionary:
	var d := {}
	for teil: String in Look._mat:
		if teil == "wand" and Spiel.stand.schicht_nr == 1: continue # oben gibt es keine, jede Schicht stellt sie neu ein
		var m: Variant = Look._mat[teil]
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
				var v: Variant = (m as ShaderMaterial).get_shader_parameter(u["name"])
				if not v is Object: d["%s/%s" % [teil, u["name"]]] = v
				elif v is Texture2D and u["name"].ends_with("maske"): d["%s/%s" % [teil, u["name"]]] = hash((v as Texture2D).get_image().get_data())
	return d

## Himmel, Lichter und was wie oft dasteht
func _szene(w: Welt) -> Dictionary:
	var d := {}
	var env := w.get_viewport().find_world_3d().environment
	for u: Dictionary in env.get_property_list():
		var v: Variant = env.get(u["name"])
		if u["usage"] & PROPERTY_USAGE_STORAGE and not v is Object: d["Himmel/" + u["name"]] = v
	for l: Light3D in w.find_children("*", "Light3D", true, false):
		var k := "Szene/Licht %s %s" % [l.get_parent().name if not "@" in l.get_parent().name else l.get_parent().get_class(), l.name if not "@" in l.name else l.get_class()]
		d[k] = float(d.get(k, 0.0)) + (roundf(l.light_energy * 4.0) / 4.0 if l.is_visible_in_tree() else 0.0)
	for n: Node3D in w.find_children("*", "Node3D", true, false):
		if n.is_visible_in_tree() and not n is Light3D and n.get_parent() is Node3D and (n.get_parent() == w or n.get_parent().get_parent() == w or w.schichtwelt and n.get_parent() == w.schichtwelt):
			var k := "Szene/%s in %s" % [n.get_class() if "@" in n.name else str(n.name).rstrip("0123456789"), n.get_parent().get_class() if "@" in n.get_parent().name else str(n.get_parent().name)]
			if n.get_parent().get_script(): k += " " + str((n.get_parent().get_script() as Script).get_global_name())
			d[k] = float(d.get(k, 0.0)) + 1.0
	return d
