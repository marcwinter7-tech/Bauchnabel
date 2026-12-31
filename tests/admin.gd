extends Node
## Admin-Modus im laufenden Spiel: Der echte Stand bleibt unberührt, Fliegen, Freischalten, jede Schicht, Finale, Nieser, Ereignisse, Rückweg.
## godot --headless --fixed-fps 30 --path . res://tests/admin.tscn -- teil=stand|schichten|ende|helfer [von=1 bis=7]
## Zu zweit: werkzeuge/koop.sh admin

const ECHT := 95

var _arg := {"teil": "stand", "von": "1", "bis": "7"}
var _fehler := 0

func wahr(x: bool, was: String) -> void:
	if not x:
		_fehler += 1
	print("%s %s" % ["ok     " if x else "FEHLER ", was])

func w() -> Welt:
	return Admin.welt()

func bilder(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## wirkliche Sekunden, so rechnet das Fliegen
func echt(s: float) -> void:
	var bis := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < bis:
		await get_tree().process_frame

func datei() -> String:
	return FileAccess.get_md5(Speicher.pfad(ECHT))

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	process_mode = Node.PROCESS_MODE_ALWAYS
	Steuerung.tasten_anlegen()
	if _arg["teil"] == "koop":
		teil_koop()
		return
	Spiel.neues_spiel(ECHT + int(_arg["von"]) * 100 if _arg["teil"] == "schichten" else ECHT)
	Ausgangsstand.setzen(3, 1234.0)
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	sz.get_node("Welt").autospieler = self
	add_child(sz)
	await bilder(40)
	await call("teil_" + _arg["teil"])
	Speicher.loeschen(Spiel.platz if Spiel.platz >= 95 else ECHT)
	print("ADMIN fertig, %d Fehler" % _fehler)
	get_tree().quit(mini(_fehler, 1))

func teil_stand() -> void:
	w().ich.ort = Vector3(6, w().gelaende.hoehe(6, 38), 38)
	w().ich.gier = 0.7
	await bilder(10)
	Admin.geld_geben(5e6)
	Admin.flug_setzen(true)
	wahr(Spiel.stand.geld == 1234.0 and not Admin.fliegt, "ausgeschaltet tut nichts etwas")
	wahr(Admin.einschalten() and Admin.an and Spiel.platz == Admin.PLATZ, "eingeschaltet, läuft auf der Kopie")
	var vorher := datei()
	var stufen := Spiel.stand.stufen.duplicate()
	# Fliegen
	var i := w().ich
	Admin.flug_setzen(true)
	i.nick = 0.6
	i.steuerung.laufen = Vector2(0, 1)
	var y := i.ort.y
	await echt(0.8)
	wahr(i.ort.y > y + 2.0, "fliegt dorthin, wo man hinschaut (%.1f m hoch)" % (i.ort.y - y))
	Admin.zeit_setzen(0.0)
	var z := Spiel.stand.spielzeit
	var o := i.ort
	await echt(0.8)
	wahr(i.ort.distance_to(o) > 3.0 and Spiel.stand.spielzeit - z < 0.05, "Zeit steht, Fliegen geht (%.1f m)" % i.ort.distance_to(o))
	wahr(i.position.is_finite() and i.kamera.global_position.is_finite(), "nichts läuft aus dem Ruder")
	Admin.zeit_setzen(1.0)
	i.nick = -1.4
	Freiflug.tempo = 80.0
	await echt(1.5)
	wahr(i.ort.y >= w().standhoehe(i.ort.x, i.ort.z) + 0.29, "nie unter die Haut")
	i.steuerung.laufen = Vector2.ZERO
	i.ort = Vector3(120, 60, -100)
	Admin.flug_setzen(false)
	await bilder(30)
	wahr(i.am_boden and Vector2(i.ort.x, i.ort.z).distance_to(Gelaende.LAGER) < 12.0, "weit draußen gelandet: zurück im Lager")
	Freiflug.tempo = 14.0
	Admin.anzeige_setzen(true)
	await bilder(3)
	wahr(not (Admin.szene.get("anzeige") as CanvasLayer).visible, "Anzeige weg")
	# Freischalten
	await Admin.skilltree_voll()
	await bilder(20)
	var fertig := true
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) <= Spiel.LETZTE_SCHICHT and int(u.get("nach_nieser", 0)) <= Adminwerk.nieser_bei(Spiel.bal, Spiel.stand.schicht_nr).y and Kaeufe.ist_einmalig(u) and Kaeufe.status(Spiel.bal, Spiel.stand, u["id"]) != Kaeufe.Status.FERTIG:
			fertig = false
			print("   offen: ", u["id"])
	wahr(fertig, "ganzer Skilltree angenäht, nichts versteckt")
	wahr(w().ich.ort.distance_to(i.ort if is_instance_valid(i) else w().ich.ort) < 3.0 and Spiel.stand.schicht_nr == 3, "man steht noch, wo man war")
	wahr(not (Admin.szene.get("anzeige") as CanvasLayer).visible, "Anzeige bleibt weg")
	Admin.anzeige_setzen(false)
	await Admin.extras_voll()
	wahr(Spiel.stand.umbauten.size() == Umbau.liste(Spiel.bal).filter(func(u: Dictionary) -> bool: return u["id"] in Umbau.GEBAUT and Riese.offen(Riese.von_schicht(Spiel.bal, int(u["schicht"])))).size() and Spiel.stand.nieswurz.size() == Nieser.BLUEHT.size(), "Umbauten und Nieswurz")
	Admin.geld_geben(1e9)
	Admin.knoepfe_geben()
	wahr(Spiel.stand.geld >= 1e9 and Spiel.stand.perlmutt >= 50, "Geld und Knöpfe")
	# Ereignisse
	Admin.knurren()
	Admin.gold()
	Admin.lachen()
	await bilder(20)
	wahr(w().kitzel.lacht(), "Bruno lacht")
	while w().kitzel.lacht():
		await bilder(30)
	var sw := w().schichtwelt
	print("       frei für die Nacht? anfall %s bereit %s offen %s finger %s regen %s" % [w().anfall.laeuft, Spiel.ist_bereit(), Spiel.stand.unten_offen(), sw.finger and sw.finger.laeuft(), sw.regen and sw.regen.laeuft()])
	Admin.nacht()
	await bilder(5)
	wahr(w().nacht.laeuft(), "T-Shirt-Nacht")
	Admin.zeit_setzen(4.0)
	await bilder(30 * 3)
	wahr(Engine.time_scale == 4.0 and w().ich.ort.is_finite(), "vierfache Zeit")
	var n := Spiel.stand.nieser
	var alt := Admin.szene
	Admin.niesen()
	Spiel.sichern()
	await bilder(10)
	wahr(w().anfall.laeuft and Engine.time_scale == 1.0, "Bruno holt Luft, Zeit normal")
	await Admin.zur_schicht(2)
	wahr(Admin.szene == alt, "mitten im Nieser springt niemand weg")
	await bilder(30 * 18)
	print("       Nieser vorher %d, jetzt %d, beginnt in %d, neue Szene %s, Admin %s" % [n, Spiel.stand.nieser, Riese.beginnt_in(Spiel.bal, Spiel.stand), Admin.szene != alt, Admin.an])
	wahr(Spiel.stand.nieser == (n if not Riese.offen(Riese.nach_nieser(Spiel.bal, n + 1)) else n + 1) and Spiel.stand.schicht_nr == Riese.beginnt_in(Spiel.bal, Spiel.stand) and Admin.szene != alt and Admin.an, "Großer Nieser, danach immer noch Admin-Modus, Schicht %d" % Spiel.stand.schicht_nr)
	await Admin.skilltree_leer()
	wahr(Spiel.stand.stufen.is_empty() and w().ich.werkzeug == "hand", "Skilltree leer, wieder mit bloßen Händen")
	Spiel.sichern()
	wahr(datei() == vorher, "die echte Datei hat sich die ganze Zeit nicht geändert")
	# Rückweg
	await Admin.zurueck()
	wahr(not Admin.an and Spiel.platz == ECHT, "zurück auf dem echten Platz")
	wahr(Spiel.stand.geld == 1234.0 and Spiel.stand.stufen == stufen and Spiel.stand.schicht_nr == 3 and Spiel.stand.nieser == 0 and Spiel.stand.perlmutt == 0, "echter Stand wie vorher")
	wahr(w().ich.ort.distance_to(Vector3(6, w().ich.ort.y, 38)) < 1.0 and absf(w().ich.gier - 0.7) < 0.1, "man steht wieder, wo man war")
	await bilder(60)
	Spiel.sichern()
	var s := Speicher.laden(ECHT)
	wahr(s.geld == 1234.0 and s.stufen == stufen and s.schicht_nr == 3 and s.nieser == 0, "auch nach dem nächsten Speichern")
	# Ins Hauptmenü mitten im Admin-Modus
	Admin.einschalten()
	vorher = datei()
	Admin.geld_geben(7e9)
	Spiel.nieser_still_vollenden()
	Spiel.sichern()
	Spiel.laeuft = false
	Admin.vergessen()
	wahr(datei() == vorher and Speicher.laden(ECHT).geld == 1234.0, "Spiel verlassen im Admin-Modus: echter Stand bleibt")

func teil_schichten() -> void:
	wahr(Admin.einschalten(), "eingeschaltet")
	for nr: int in Adminwerk.gebaute().filter(func(q: int) -> bool: return q >= int(_arg["von"]) and q <= int(_arg["bis"])):
		await Admin.zur_schicht(nr)
		await bilder(5)
		var s := Spiel.stand
		wahr(s.schicht_nr == nr and s.anteil(Spiel.bal) < 0.01 and not Nieser.ist_alt(s, nr), "Schicht %d frisch, Nieser %d, %s, %d Knöpfe" % [nr, s.nieser, Zahlen.geld(s.geld), s.stufen.size()])
		await bilder(150)
		var i := w().ich
		wahr(i.am_boden or i.im_schlamm(), "Schicht %d: gelandet bei %s" % [nr, i.ort])
		wahr((nr == 1) != i.im_nabel(), "Schicht %d: am richtigen Ort" % nr)
		Admin.zum_lager()
		await bilder(10)
		wahr(not i.im_nabel(), "Schicht %d: ins Lager" % nr)
		Admin.hinunter()
		Admin.fertig_raeumen()
		await bilder(30)
		wahr(Spiel.ist_bereit(), "Schicht %d: Finale bereit" % nr)
		Admin.durchbrechen()
		await bilder(60)
		wahr(s.schicht_nr == (nr + 1 if Riese.geht_tiefer(Spiel.bal, nr) else nr) and s.geschafft == nr, "Schicht %d: durchgebrochen, jetzt %d, geschafft %d" % [nr, s.schicht_nr, s.geschafft])

## Was das Ende verrät, zeigt nur ein Fragezeichen und fragt nach.
func teil_ende() -> void:
	Admin.einschalten()
	var m: Adminmenue = Admin.szene.get("admin")
	m.oeffnen()
	var alle: Array[int] = []
	for nr in range(1, 22): alle.append(nr)
	m.schichten_zeigen(alle)
	await bilder(3)
	var b := m._schichten.get_child(-1) as Button
	wahr(b.text == "?" and m._schichten.get_child(19).text == "20", "Schicht 21 zeigt nur ein Fragezeichen")
	b.mouse_entered.emit()
	wahr(not m._schichtname.text.contains(Spiel.bal.schicht(21)["name"]), "kein Name beim Darüberfahren")
	wahr(Adminwerk.grenze(Spiel.stand, 21, false) == 20 and Adminwerk.grenze(Spiel.stand, 21, true) == 21 and Adminwerk.grenze(Spiel.stand, 7, false) == 7, "der Skilltree hört davor auf")
	Spiel.stand.schicht_nr = 20
	Admin.durchbrechen()
	wahr(Spiel.stand.schicht_nr == 20, "kein Durchbruch ins Ende ohne Nachfrage")
	Spiel.stand.schicht_nr = 3
	b.pressed.emit()
	wahr(b.text == "Ende verraten?" and not Admin.aufgedeckt, "erster Klick fragt nur")
	b.pressed.emit()
	wahr(Admin.aufgedeckt and b.text == "21", "zweiter Klick deckt auf")
	Admin.vergessen()
	wahr(not Admin.aufgedeckt and Admin.braucht_ja(21), "danach ist es wieder ein Geheimnis")
	for nr: int in [1, 4, 6, 8, 10, 11, 17, 21]:
		print("       Schicht %d: Nieser %s" % [nr, Adminwerk.nieser_bei(Spiel.bal, nr)])

## Mit vollem Skilltree bleibt eine frühe Schicht liegen, bis man die Helfer wieder loslässt.
func teil_helfer() -> void:
	Admin.einschalten()
	await Admin.skilltree_voll()
	await Admin.zur_schicht(3)
	await bilder(30 * 25)
	var a := Spiel.stand.anteil(Spiel.bal)
	print("       nach 25 s geräumt: %.4f" % a)
	wahr(Admin.helfer_ruhen and a < 0.02, "Helfer ruhen, Schicht 3 bleibt liegen")
	Admin.helfer_setzen(false)
	await bilder(30 * 25)
	print("       25 s mit Helfern: %.4f" % Spiel.stand.anteil(Spiel.bal))
	wahr(Spiel.stand.anteil(Spiel.bal) > a + 0.1, "Helfer räumen wieder")
	await Admin.zurueck()
	wahr(not Admin.helfer_ruhen, "im echten Spiel ruht niemand")

# ---------- Zu zweit ----------

func _warten(auf: Callable, s := 40.0) -> bool:
	var bis := Time.get_ticks_msec() + int(s * 1000)
	while not auf.call():
		if Time.get_ticks_msec() > bis:
			return false
		await get_tree().process_frame
	return true

func teil_koop() -> void:
	var chef: bool = _arg["rolle"] == "gastgeber"
	var los := func() -> void:
		var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
		sz.get_node("Welt").autospieler = self
		get_tree().root.add_child.call_deferred(sz)
	Spiel.neues_spiel(ECHT if chef else 0) # der Gast hat zu Hause einen eigenen Stand
	Ausgangsstand.setzen(2, 1234.0 if chef else 77.0)
	Spiel.sichern()
	if chef:
		assert(Netz.gastgeber_werden() == OK)
		los.call()
		await _warten(func() -> bool: return Netz.mitspieler.size() == 2 and w() != null and w().spieler.size() == 2)
		await echt(3.0)
		wahr(Admin.einschalten(), "Gastgeber schaltet ein")
		await echt(4.0)
		await Admin.zur_schicht(4)
		await echt(5.0)
		Admin.zeit_setzen(2.0)
		wahr(Admin.zeit == 1.0, "Zeit bleibt zu zweit gleich")
		Admin.geld_geben(5e12)
		await echt(3.0)
		await Admin.zurueck()
		wahr(Spiel.stand.geld == 1234.0 and Spiel.stand.schicht_nr == 2 and Spiel.platz == ECHT, "Gastgeber wieder beim echten Stand")
		wahr(w().spieler.size() == 2 or await _warten(func() -> bool: return w().spieler.size() == 2, 5.0), "beide sind da")
		await echt(4.0)
		Admin.einschalten()
		await echt(3.0)
		Spiel.sichern()
		Spiel.laeuft = false
		Netz.trennen()
		wahr(Speicher.laden(ECHT).geld == 1234.0, "Gastgeber geht mitten im Admin-Modus, sein Stand bleibt")
	else:
		var eigen := FileAccess.get_md5(Speicher.pfad(0))
		Spiel.laeuft = false
		await echt(2.0)
		Netz.beigetreten.connect(func() -> void:
			Spiel.profil = "gast%d" % Netz.eigene_id()
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(los, CONNECT_ONE_SHOT)
		assert(Netz.beitreten("127.0.0.1") == OK)
		wahr(await _warten(func() -> bool: return Admin.an), "Gast erfährt vom Admin-Modus")
		wahr(await _warten(func() -> bool: return Spiel.stand.schicht_nr == 4 and w() != null and not Admin.baut), "Gast springt mit in Schicht 4")
		await echt(1.0)
		wahr(w().ich.im_nabel() and w().schichtwelt.thema.nr == 4 and w().spieler.size() == 2, "steht mit unten")
		var g := Spiel.stand.geld
		Admin.geld_geben(1e15)
		Admin.skilltree_voll()
		await echt(0.5)
		wahr(Spiel.stand.geld < g + 1e14, "Gast kann den Stand nicht verändern")
		w().ich.steuerung.laufen = Vector2(0, 1)
		w().ich.nick = 0.8
		var y := w().ich.ort.y
		Admin.flug_setzen(true)
		await echt(1.0)
		wahr(Admin.fliegt and w().ich.ort.y > y + 3.0, "Gast fliegt für sich")
		wahr(await _warten(func() -> bool: return not Admin.an and not Admin.baut), "Gast kommt mit zurück")
		wahr(Spiel.stand.schicht_nr == 2 and Spiel.stand.geld == 1234.0 and not Admin.fliegt and w().schichtwelt.thema.nr == 2, "Gast im echten Spiel des Gastgebers")
		wahr(await _warten(func() -> bool: return Admin.an) and await _warten(func() -> bool: return not Netz.verbunden), "Gastgeber geht")
		await echt(1.0)
		Spiel.sichern()
		wahr(not Admin.an and FileAccess.get_md5(Speicher.pfad(0)) == eigen and Speicher.laden(0).geld == 77.0, "der eigene Stand des Gasts ist unberührt")
	print("ADMIN %s fertig, %d Fehler" % [_arg["rolle"], _fehler])
	await echt(1.0)
	get_tree().quit(mini(_fehler, 1))
