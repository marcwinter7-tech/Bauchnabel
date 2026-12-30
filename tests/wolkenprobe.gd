extends Node
## Schicht 19 im Schnelldurchgang, ohne Bild: jeder Kauf einmal benutzt, Gewitter, Fliegen, Windhose, Ereignisse, Amboss, Laden.
## godot --headless --path . --fixed-fps 60 res://tests/wolkenprobe.tscn -- [nur=blitz,flug]

var welt: Welt
var _szene: Node
var _fehler := 0
var _nur := PackedStringArray()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nur="):
			_nur = a.get_slice("=", 1).split(",")
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Klang.takt.folgt_ton = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(19)
	_bauen()
	await warte(1.0)
	for t: String in ["grund", "blitz", "flug", "windhose", "himmel", "lager", "laden", "amboss"]:
		if _nur.is_empty() or t in _nur:
			print("== ", t)
			await call("_" + t)
	print("WOLKENPROBE fertig, %d Fehler" % _fehler)
	get_tree().quit(1 if _fehler else 0)

func _bauen() -> void:
	_szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func warte(s: float) -> void:
	for i in ceili(s * 60.0):
		await get_tree().process_frame

func wahr(b: bool, was: String) -> void:
	print("  ok     " if b else "  FEHLER ", was)
	if not b: _fehler += 1

func kaufen(ids: Array) -> void:
	for id: String in ids:
		Spiel.stand.stufen[id] = 1
	Spiel.werte_neu_alle()

func hin(p: Vector3) -> void:
	welt.ich.ort = p
	welt.ich.tempo = Vector3.ZERO
	welt.ich._hoehe_weich = p.y

func _taste() -> void: # Leertaste, ein Bild lang
	welt.ich.steuerung.springen = true
	await get_tree().process_frame
	welt.ich.steuerung.springen = false

func _still() -> void:
	var s := welt.ich.steuerung
	s.saugen = false; s.schiessen = false; s.springen = false; s.laufen = Vector2.ZERO

## Vor einen Turm, Blick auf seine Mitte
func _vor_turm() -> int:
	var b := welt.schichtwelt.wolken.berge
	var best := -1
	for k in b.liste.size():
		if b.liste[k].frei and b.liste[k].rest > 0.0 and (best < 0 or b.ort(k).length() < b.ort(best).length()):
			best = k
	var o := b.ort(best)
	var weg := Vector3(-o.x, 0, -o.z).normalized()
	hin(Vector3(o.x, 0, o.z) + weg * (b.liste[best].radius + 3.0))
	welt.ich.ort.y = welt.standhoehe(welt.ich.ort.x, welt.ich.ort.z)
	welt.ich.blicke_zu(o + Vector3.UP * 1.0)
	return best

func _grund() -> void:
	var w := welt.schichtwelt.wolken
	wahr(w != null, "die Wolkenwolle steht")
	var b := w.berge
	print("  Berge %d, Flocken Masse %s, Rest %s, noetig %s" % [b.liste.size(), Zahlen.kurz(welt.schichtwelt.masse.flocken()), Zahlen.kurz(b.liste.reduce(func(a: float, t: Brocken.Berg) -> float: return a + t.rest, 0.0)), Zahlen.kurz(Spiel.stand.lage()["noetig"])])
	hin(Vector3(6, 0, 6))
	welt.ich.ort.y = welt.standhoehe(6, 6) + 0.1
	await warte(1.5)
	wahr(welt.ich.ort.y > Gelaende.LIPPE - 80.0 and welt.ich.am_boden, "man steht auf der Watte: %s" % welt.ich.ort)
	welt.ich.werkzeug_waehlen(1)
	welt.ich.nick = -0.5
	welt.ich.steuerung.saugen = true
	var v := Spiel.stand.geld
	await warte(4.0)
	wahr(welt.ich.tank.menge > 0.0, "der Sauger zieht Watte: %s im Tank von %s" % [Zahlen.kurz(welt.ich.tank.menge), Zahlen.kurz(Spiel.wert("tank"))])
	_still()
	print("  Geld ", Zahlen.geld(v), " ort ", welt.ich.ort)

func _blitz() -> void:
	kaufen(["wolkenzieher", "blitzableiter"])
	await warte(0.3)
	var b := welt.schichtwelt.wolken.berge
	var k := _vor_turm()
	var ich := welt.ich
	ich.werkzeug_waehlen(2)
	var a0: float = b.liste[k].arbeit
	await warte(0.4)
	ich.steuerung.schiessen = true # rechts halten zieht Blitze ins Glas
	for i in 60 * 8:
		await get_tree().process_frame
		if ich.blitzgabel.glas.size() >= 3: break
	_still()
	print("  werkzeug %s ziel %d fang %.2f frei %s im_nabel %s ort %s turm %s r %.1f" % [ich.werkzeug, ich.blitzgabel.ziel, ich.blitzgabel.fang, Spiel.frei("blitz"), ich.im_nabel(), ich.ort, b.ort(k), b.liste[k].radius])
	wahr(ich.blitzgabel.glas.size() == 3, "drei Blitze im Glas: %s" % [ich.blitzgabel.glas])
	await warte(0.3)
	ich.blicke_zu(b.ort(k))
	ich.steuerung.saugen = true
	await warte(6.0)
	_still()
	await warte(6.0)
	print("  Turm %d arbeit %.3f -> %.3f, Kette %s, fehlt %s, Kraft %s je s" % [k, a0, b.liste[k].arbeit, ich.blitzgabel.stellen, b.fehlt(k), ich.blitzgabel.kraft()])
	wahr(b.liste[k].arbeit > a0, "der Blitz arbeitet am Turm")
	kaufen(["eiswolke"])
	b.arbeiten(k, b.fehlt(k), 1.0, ich.ort)
	await warte(3.0)
	wahr(b.liste[k].rest <= 0.0, "der Turm regnet ab, danach auf dem Boden: %d Teile" % welt.fusselfeld.lose)

func _flug() -> void:
	kaufen(["fliegen"])
	await warte(0.3)
	var ich := welt.ich
	hin(Vector3(5, 0, 5)); ich.ort.y = welt.standhoehe(5, 5) + 0.1
	await warte(0.6)
	for n in 2:
		await _taste()
		await warte(0.2)
	wahr(ich.flug.an, "zweimal Leertaste: fliegt")
	ich.steuerung.laufen = Vector2(0, 1)
	ich.nick = 0.3
	var hoch := ich.ort.y
	await warte(2.0)
	print("  nach 2 s ", ich.ort, " Tempo ", ich.tempo.length())
	wahr(ich.ort.y > hoch + 3.0, "es geht nach oben")
	var z := RandomNumberGenerator.new(); z.seed = 4
	var klemmt := 0
	var schlecht := 0
	for i in 60 * 90: # anderthalb Minuten kreuz und quer
		if i % 45 == 0:
			ich.gier = z.randf() * TAU
			ich.nick = z.randf_range(-0.8, 0.8)
		var v := ich.ort
		await get_tree().process_frame
		if not ich.ort.is_finite() or ich.ort.y < Gelaende.LIPPE - 134.0:
			print("   tief ", ich.ort)
			schlecht += 1
		if ich.ort.y < Gelaende.LIPPE and Vector2(ich.ort.x, ich.ort.z).length() > Gelaende.HIMMEL_WEIT + 0.1:
			if schlecht < 9: print("   draußen ", ich.ort, " vorher ", v)
			schlecht += 1
		if ich.ort.distance_to(v) < 0.001: klemmt += 1
	print("  Ende ", ich.ort)
	wahr(schlecht == 0, "nie durch eine Wand: %d" % schlecht)
	wahr(klemmt < 300, "nie lange hängen geblieben: %d Bilder" % klemmt)
	_still()
	await _taste()
	await warte(1.0)

func _windhose() -> void:
	kaufen(["windhose"])
	await warte(0.3)
	var ich := welt.ich
	hin(Vector3(5, 0, 5)); ich.ort.y = welt.standhoehe(5, 5) + 0.1
	if ich.flug.an: ich.flug.an = false
	ich.werkzeug_waehlen(1)
	ich.nick = -0.5
	ich.steuerung.saugen = true
	var gedreht := 0
	for i in 60 * 8:
		var a := i / 60.0 / 0.8 * TAU # die Maus malt Kreise
		ich.steuerung.dreh = Vector2(cos(a), sin(a)) * 0.05
		if i == 60 * 3: # und jetzt in der Luft
			ich.tank.aus_liste([])
			await _taste(); await warte(0.2); await _taste()
			ich.steuerung.springen_halten = true
		await get_tree().process_frame
		if ich.windhose.dreht(): gedreht += 1
	ich.steuerung.dreh = Vector2.ZERO
	ich.steuerung.springen_halten = false
	_still()
	wahr(gedreht > 60, "die Windhose dreht sich, %d geholt" % ich.windhose.geholt)
	print("  gedreht %d Bilder, Tank %s" % [gedreht, Zahlen.kurz(ich.tank.menge)])
	wahr(ich.tank.menge > 0.0, "Tank füllt sich")
	hin(Vector3(1, welt.gelaende.hoehe(1, 34), 34) if ich.ort.y < -9 else ich.ort)
	await warte(0.5)
	ich.blicke_zu(Vector3(0, welt.gelaende.hoehe(0, 27) + 2.4, 27))
	ich.steuerung.schiessen = true
	var g := Spiel.stand.geld
	await warte(4.0)
	_still()
	await warte(2.0)
	print("  Geld +", Zahlen.geld(Spiel.stand.geld - g), ", Tank ", Zahlen.kurz(ich.tank.menge))
	wahr(Spiel.stand.geld > g, "die Mühle bekommt den Wickel")

func _himmel() -> void:
	kaufen(["schaefchenmilben", "sternschnuppen"])
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * 0.5
	hin(Vector3(4, 0, 4)); welt.ich.ort.y = welt.standhoehe(4, 4) + 0.1
	await warte(60.0)
	var e := welt.schichtwelt.wolken.ereignisse
	print("  nach einer Minute: himmel ", Spiel.stand.himmel)
	wahr(e != null, "Ereignisse laufen")
	var t: Script = e.get_script()
	print("  ", t.get_script_method_list().map(func(m: Dictionary) -> String: return m["name"]))
	welt.schnuppen.schicken(true)
	for i in 60 * 8:
		hin(welt.schnuppen.ort)
		await get_tree().process_frame
		if not welt.schnuppen.wahl.is_empty(): break
	print("  Schnuppe ", welt.schnuppen.wahl)
	wahr(welt.schnuppen.wahl.size() == 3, "drei Wünsche zur Wahl")
	welt.ich.steuerung.zahl = 1
	await warte(0.2)
	welt.ich.steuerung.zahl = 0
	wahr(Sternschnuppen.wuensche(Spiel.profil).size() == 1, "Wunsch erfüllt: %s" % [Sternschnuppen.wuensche(Spiel.profil)])
	Spiel.stand.himmel["wuensche"] = {Spiel.profil: Wolken.WUENSCHE.keys()}
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(5.0)
	_still()

func _lager() -> void:
	kaufen(["regenmuehle", "wettermacher"])
	hin(Vector3(-3.4, welt.gelaende.hoehe(-3.4, 30.0), 30.0))
	await warte(1.2)
	wahr(welt.himmelslager.aufforderung().begins_with("E: Anderes Wetter"), "am Barometer: " + welt.himmelslager.aufforderung())
	wahr(welt.himmelslager.benutzen() and str(Spiel.stand.himmel.get("wetter", "")) != "", "Wetter gewählt: %s" % Spiel.stand.himmel.get("wetter", ""))
	for w: String in Wolken.WETTER:
		Spiel.himmel_wunsch("wetter", w)
		welt.traeume.beginnen(w)
		await warte(5.0)
	print("  ", Himmelslager.regenzeile().replace("\n", " "))
	wahr(Himmelslager.regenzeile() != "", "Regenzeile da")
	# Der Anleger steht nach dem Durchbruch da, das Boot bringt einen heil hinunter
	Spiel.stand.geschafft = 19
	welt.lager_wachsen()
	await warte(1.0)
	var o: Vector3 = welt.himmelslager.boote.position
	hin(Vector3(o.x + 2.0, welt.gelaende.hoehe(o.x + 2.0, o.z + 1.0), o.z + 1.0))
	await warte(0.5)
	wahr(welt.himmelslager.aufforderung().contains("Wolkenboot"), "am Anleger: " + welt.himmelslager.aufforderung())
	wahr(welt.himmelslager.benutzen(), "Boot legt ab")
	await warte(3.0)
	wahr(welt.ich.sitzt, "sitzt im Boot, Höhe %.1f" % welt.ich.ort.y)
	await warte(Himmelslager.FAHRT_S + 1.0)
	wahr(not welt.ich.sitzt and welt.ich.im_nabel() and welt.ich.ort.y < Gelaende.DECKE, "unten ausgestiegen, Höhe %.1f über dem Boden" % (welt.ich.ort.y - welt.gelaende.hoehe(welt.ich.ort.x, welt.ich.ort.z)))

func _laden() -> void:
	var w := welt.schichtwelt.wolken
	var vorher: Variant = JSON.stringify(w.packen(), "", true)
	var himmel := JSON.stringify(Spiel.stand.himmel, "", true)
	Spiel.speichern_erlaubt = true
	Spiel.sichern()
	Spiel.speichern_erlaubt = false
	remove_child(_szene)
	_szene.free()
	wahr(Spiel.spiel_laden(97), "lädt")
	_bauen()
	await get_tree().process_frame
	var danach := JSON.stringify(welt.schichtwelt.wolken.packen(), "", true)
	wahr(danach == vorher, "nach dem Laden gleich")
	if danach != vorher: print(str(vorher).left(700), "\n", danach.left(700))
	wahr(JSON.stringify(JSON.parse_string(JSON.stringify(Spiel.stand.himmel)), "", true) == JSON.stringify(JSON.parse_string(himmel), "", true), "Himmel gleich")
	await warte(1.0)

func _amboss() -> void:
	kaufen(["wolkenzieher", "blitzableiter", "fliegen"])
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	var a := welt.schichtwelt.wolken.amboss
	var alt := -1
	for i in 60 * 240:
		await get_tree().process_frame
		if not is_instance_valid(a): break
		if a.phase != alt:
			alt = a.phase
			print("  %5.1f s Amboss %s" % [i / 60.0, Amboss.P.keys()[alt]])
		if a.phase == Amboss.P.SAMMELN and i % 60 == 0:
			a.blitz_bringen(welt.ich.ort)
		if Spiel.stand.geschafft >= 19: break
	wahr(Spiel.stand.geschafft >= 19, "Durchbruch nach dem Amboss, Phase %d" % alt)
	await warte(6.0)
	print("  danach Schicht %d ort %s" % [Spiel.stand.schicht_nr, welt.ich.ort])
