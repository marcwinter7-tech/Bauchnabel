extends Node
## Passt alle Schrift im Spiel auf den Schirm? Misst Kästen und Texte in jeder Schicht, ohne Bild.
## godot --headless --path . --fixed-fps 30 res://tests/anzeigelage.tscn -- [ab=1] [bis=10]
## 1920 x 1080 ist die engste Fläche: Andere Seitenverhältnisse bekommen nur Platz dazu.

const SCHIRM := Rect2(0, 0, 1920, 1080)

const AUFTRAEGE := ["Durch den Halm nach oben, zur Pfefferkanone", "Zur Umbaubank: Ein Werkzeug wird golden", "Schaut euch die drei Andenken auf dem Kissen an", "Bruno in der Nase kitzeln: Pfefferkanone am Nabelrand", "Saugt die fünf alten Spiegel frei und dreht sie zur Mitte!", "Kauft den Presslufthammer für die glühenden Risse!", "Zieht am leuchtenden Wurzelhaar!"]

var fehler := 0
var geprueft := 0
var a: Anzeige
var welt: Welt
var _arg := {"ab": "1", "bis": "10"}
var _gemeldet: Dictionary = {}

func _ready() -> void:
	for t in OS.get_cmdline_user_args():
		if "=" in t:
			_arg[t.get_slice("=", 0)] = t.get_slice("=", 1)
	get_window().size = Vector2i(1920, 1080)
	Spiel.speichern_erlaubt = false
	Aufwaermen.fertig = true
	var saetze := _saetze(_skripte())
	for nr in range(int(_arg["ab"]), int(_arg["bis"]) + 1):
		await _schicht(nr, saetze)
	print("%d Lagen geprüft, %d Fehler" % [geprueft, fehler])
	get_tree().quit(1 if fehler > 0 else 0)

## Alle deutschen Sätze aus dem Quelltext: Jeder davon muss als Hinweis passen, die aus der Anzeige auch als Lehre.
func _saetze(dateien: Array[String]) -> Array[String]:
	var raus: Array[String] = []
	var r := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
	for datei in dateien:
		for m in r.search_all(FileAccess.get_file_as_string(datei)):
			var t := m.get_string(1).c_unescape()
			if t.length() > 12 and " " in t and not "://" in t and not "\n" in t and not t in raus:
				raus.append(t.replace("%d", "88").replace("%s", "Achtundachtzig").replace("%%", "%"))
	return raus

func _skripte() -> Array[String]:
	var raus: Array[String] = ["res://src/oberflaeche/anzeige.gd", "res://src/oberflaeche/grundlehren.gd", "res://src/oberflaeche/schichtlehren.gd"]
	for ordner: String in ["res://src/welt/", "res://src/welt/finale/"]:
		for datei in DirAccess.get_files_at(ordner):
			if datei.ends_with(".gd"):
				raus.append(ordner + datei)
	return raus

func _schicht(nr: int, saetze: Array[String]) -> void:
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(nr, 0.0)
	Spiel.stand.geld = 888.88e9 if nr > 6 else 888888.0
	Spiel.stand.bestzeit[nr] = 3599.0
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	add_child(sz)
	a = sz.get("anzeige")
	for i in 20:
		await get_tree().process_frame
	if nr > 1:
		welt.ich.ort = welt.schichtwelt.trichter.position + Vector3(3, 1, 0) if welt.schichtwelt else welt.ich.ort
	for i in 20:
		await get_tree().process_frame
	await _messen("Schicht %d, wie sie ist" % nr)
	_voll(nr)
	for i in 3:
		await get_tree().process_frame
	await _messen("Schicht %d, alles zugleich" % nr)
	a.set_process(false)
	for t: String in AUFTRAEGE: # der große Kasten mit Pfeil, auch unter den drei Wünschen
		a._ziel.zeigen(t)
		a._ziel.pfeil.visible = true
		a._ziel.reset_size()
		await get_tree().process_frame
		a._wuensche.position.y = a._ziel.position.y + a._ziel.size.y + 10.0
		if _arg.has("zeig"):
			print("  ", t, a._ziel.get_global_rect())
		await _messen("Schicht %d, Auftrag „%s“" % [nr, t])
		if a._ziel.size.y > 160.0:
			_melde("Auftrag „%s“ ist %d hoch" % [t, a._ziel.size.y])
	a._ziel.visible = false # weicht im Spiel jedem Hinweis und jeder Einblendung, siehe Anzeige._ziel_verdeckt
	var lehren := _saetze(["res://src/oberflaeche/anzeige.gd", "res://src/oberflaeche/grundlehren.gd", "res://src/oberflaeche/schichtlehren.gd"])
	for t in saetze:
		a._hinweise.leeren()
		a.hinweis(t)
		a._hinweis_zeichnen(0.0, false)
		if _arg.has("zeig") and t.length() > 150:
			print("  ", _kasten(a._hinweis_kasten), t)
		_paare("Hinweis „%s“" % t, [a._hinweis_kasten], _feste())
		a._hinweis_kasten.visible = false
		if t.length() < 60:
			a._aufforderung_text.text = t
			a._mittig(a._aufforderung, 0.0)
			a._aufforderung.visible = true
			_paare("Aufforderung „%s“" % t, [a._aufforderung], _feste())
			a._aufforderung.visible = false
		if not t in lehren:
			continue
		a._lehre.text = a._umbrochen(a._lehre, t, a._platz(Anzeige.BREIT))
		a._mittig(a._lehre_kasten, 0.0)
		a._lehre_kasten.visible = true
		_paare("Lehre „%s“" % t, [a._lehre_kasten], _feste())
		a._lehre_kasten.visible = false
	for u in Spiel.bal.upgrades:
		a._einblendungen.leeren()
		a.einblenden(u["name"], u["text"])
		a._einblendung_zeichnen(0.0, false)
		a._banner.scale = Vector2.ONE
		_paare("Einblendung „%s“" % u["name"], [a._banner], _feste())
	var erklaerung := [""]
	var hoeren := func(t: String) -> void: erklaerung[0] = t
	welt.hinweis.connect(hoeren)
	for u in Spiel.bal.upgrades: # was bei einem neuen Werkzeug statt des Kauftexts dasteht
		erklaerung[0] = ""
		welt._kauf_erklaeren(u["id"])
		a._einblendungen.leeren()
		a.einblenden(u["name"], erklaerung[0] if erklaerung[0] != "" else u["text"])
		a._einblendung_zeichnen(0.0, false)
		a._banner.scale = Vector2.ONE
		_paare("Erklärung „%s“" % u["name"], [a._banner], _feste())
	welt.hinweis.disconnect(hoeren)
	_lehren_enden(nr)
	sz.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

## Wer eine Lehre nicht befolgt, wird sie trotzdem los: Mit allem Können kommt jeder Satz dran und bleibt danach weg.
func _lehren_enden(nr: int) -> void:
	if nr < 3:
		return
	for u in Spiel.bal.upgrades:
		if int(u.get("schicht", 1)) <= nr:
			Spiel.stand.stufen[u["id"]] = maxi(1, int(Spiel.stand.stufen.get(u["id"], 0)))
	Spiel._werte_puffer.clear()
	welt.ich.werkzeug = "sauger"
	welt.ich.sitzt = false
	var lehren := Schichtlehren.new(welt, {})
	var gesehen := {}
	var letzte := ""
	for s in 60 * 25:
		letzte = lehren.lehre(1.0)
		if letzte == "":
			break
		gesehen[letzte] = int(gesehen.get(letzte, 0)) + 1
	print("Schicht %d: %d Lehren, je höchstens %d s" % [nr, gesehen.size(), (gesehen.values() + [0]).max()])
	if gesehen.is_empty() or letzte != "" or gesehen.values().max() > 27:
		_melde("Schicht %d, Lehren hören nicht auf: %s" % [nr, gesehen])

## So viel auf einmal, wie das Spiel höchstens zeigt
func _voll(nr: int) -> void:
	var st := Spiel.stand
	if nr >= 7:
		st.milben = 888888.0
	if nr >= 6:
		st.angebote = [["zahnspange", 888.88e9, 20.0]]
		st.auktionen = [["zahnspange", 888.88e9, 20.0], ["zahnspange", 888.88e9, 25.0]]
	a._bestzeit.text = "Bestzeit 59:59, noch 58:58"
	a._bestzeit.visible = true
	a._band.visible = true
	a._je_minute.visible = true
	a._ruhig_uhr = 1e9
	a._knopf_ecke.visible = true
	a._ziel.zeigen(_laengstes_ziel(nr), false)
	if nr == 7: # die drei längsten Wünsche der Milben
		var arten: Array = Auftraege.ZETTEL.keys()
		arten.sort_custom(func(x: String, y: String) -> bool: return Auftraege.ZETTEL[x][1].length() > Auftraege.ZETTEL[y][1].length())
		for k in 3:
			var r: Control = a._wuensche._reihen[k]
			r.titel.text = Auftraege.ueberschrift(arten[k])
			r.tun.text = Auftraege.text({"art": arten[k]})
			r.visible = true
		a.set_process(false)
		a._ziel.position.y = maxf(174.0, a._geld_kasten.position.y + a._geld_kasten.get_combined_minimum_size().y + 8.0)

func _laengstes_ziel(nr: int) -> String:
	var bestes := ""
	for u: Dictionary in Spiel.bal.upgrades:
		if int(u["schicht"]) <= nr and str(u["name"]).length() > bestes.length():
			bestes = u["name"]
	return "Noch 888,88 Mrd. €: " + bestes

func _feste() -> Array[Control]:
	var l: Array[Control] = [a._geld_kasten, a._titel, a._band, a._bestzeit, a._glatt, a._knopf_ecke, a._tank, a._ziel, a._wunsch, a._blatt]
	l.append_array(a._wuensche._reihen)
	for c in a._fundkarte.get_children():
		if c is Control:
			l.append(c)
	return l

func _messen(wo: String) -> void:
	await get_tree().process_frame
	var f := _feste()
	if _arg.has("zeig"):
		for c in f:
			print("  %s %s %s" % [_name(c), "da" if c.is_visible_in_tree() else "weg", _kasten(c)])
	_paare(wo, f, f)

func _kasten(c: Control) -> Rect2:
	var r := c.get_global_rect()
	if c is Label and (c as Label).autowrap_mode == TextServer.AUTOWRAP_OFF: # die Schrift selbst, nicht das leere Feld daneben
		var breit := 0.0
		for z in (c as Label).text.split("\n"):
			breit = maxf(breit, c.get_theme_font("font").get_string_size(z, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x)
		if (c as Label).horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += (r.size.x - breit) * 0.5
		r.size.x = breit
	return r

func _paare(wo: String, links: Array, rechts: Array) -> void:
	geprueft += 1
	for c: Control in links:
		if not c.is_visible_in_tree() or c is Label and (c as Label).text == "":
			continue
		var r := _kasten(c)
		if not SCHIRM.grow(1.0).encloses(r):
			_melde("%s: %s ragt hinaus %s" % [wo, _name(c), r])
		for d: Control in rechts:
			if d == c or not d.is_visible_in_tree() or d is Label and (d as Label).text == "":
				continue
			var s := r.intersection(_kasten(d))
			if s.size.x > 4.0 and s.size.y > 6.0:
				_melde("%s: %s liegt %d x %d über %s" % [wo, _name(c), s.size.x, s.size.y, _name(d)])

func _name(c: Control) -> String:
	for n: String in ["_geld_kasten", "_titel", "_band", "_bestzeit", "_glatt", "_knopf_ecke", "_tank", "_ziel", "_wunsch", "_blatt", "_hinweis_kasten", "_lehre_kasten", "_aufforderung", "_banner"]:
		if a.get(n) == c:
			return n.trim_prefix("_")
	return "%s/%s" % [c.get_parent().get_class(), c.get_class()]

func _melde(t: String) -> void:
	if _gemeldet.has(t):
		return
	_gemeldet[t] = true
	fehler += 1
	print("FEHLER  ", t)

func schritt(_dt: float) -> void:
	pass
