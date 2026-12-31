extends Node
## Läuft im fertigen Paket mit (override.cfg aus paketprobe.sh): lädt über den Menüknopf, bricht durch, speichert wie im echten Spiel, beendet.
var _fehler := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ablauf.call_deferred()

func sag(s: String) -> void: printerr("PROBE ", s) # Fehlerausgabe, weil die andere erst am Ende erscheint

func _knopf(n: Node, wort: String) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and str(b.text).contains(wort): return b
	return null

func _warte(s: float) -> void: await get_tree().create_timer(s, true).timeout

func _ablauf() -> void:
	var b: Button = null
	for i in 600:
		await get_tree().process_frame
		b = _knopf(get_tree().root, "Weiterspielen")
		if b: break
	if b == null:
		sag("FEHLER kein Knopf"); get_tree().quit(1); return
	await _warte(1.0)
	b.pressed.emit()
	var w: Node = null
	for i in 20000:
		await get_tree().process_frame
		var sz := get_tree().current_scene
		w = sz.get_node_or_null("Welt") if sz else null
		if w and w.get("ich") and w.schichtwelt: break
	await _warte(4.0)
	var sp := get_node("/root/Spiel")
	sag("geladen: speichern_erlaubt %s, Platz %s" % [sp.speichern_erlaubt, sp.platz])
	_zeig(w, "nach dem Laden")
	await _bild(w)
	if OS.get_environment("PROBE_PRESSEN") == "1": await _pressen(w)
	for k in int(OS.get_environment("PROBE_BRUECHE")):
		_ausraeumen(w)
		w.durchbruch()
		await _warte(3.0)
		_zeig(w, "nach Durchbruch %d" % (k + 1))
		await _bild(w)
		await _warte(float(OS.get_environment("PROBE_WARTEN")) if OS.has_environment("PROBE_WARTEN") else 3.0)
	sag("ENDE %d Fehler" % _fehler)
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	await _warte(1.0)
	get_tree().quit()

func _ausraeumen(w: Node) -> void:
	var sp := get_node("/root/Spiel")
	for b in w.schichtwelt.brocken.liste: b.rest = 0.0
	for k in w.schichtwelt.masse.hoch.size(): w.schichtwelt.masse.hoch[k] = w.schichtwelt.masse.boden[k]
	if w.schichtwelt.finger: w.schichtwelt.finger.vorbei = true
	sp.stand.lage()["geraeumt"] = float(sp.stand.lage()["noetig"])

func _zeig(w: Node, wann: String) -> void:
	var sp := get_node("/root/Spiel")
	var sw: Node = w.schichtwelt
	var weg := 0
	for b in sw.brocken.liste:
		if b.rest <= 0.0: weg += 1
	var leer: bool = sw.masse.flocken() <= 100.0 or weg > sw.brocken.liste.size() / 2
	if sw.thema.nr != sp.stand.schicht_nr or leer: _fehler += 1
	sag("%s %s: Schicht %d (Welt %d), Masse %.0f, %d von %d Brocken fehlen, Finger war schon da %s, geräumt %.3f" % ["LEER" if leer else "voll", wann, sp.stand.schicht_nr, sw.thema.nr, sw.masse.flocken(), weg, sw.brocken.liste.size(), sw.finger != null and sw.finger.vorbei, sp.stand.anteil(sp.bal)])

## Mit PROBE_BILD=/tmp/x_ (nur ohne --headless): stellt den Spieler unten in die Schicht und nimmt zwei Blickrichtungen auf.
func _bild(w: Node) -> void:
	var wohin := OS.get_environment("PROBE_BILD")
	if wohin == "":
		return
	for k in 2:
		w.ich.ort = Vector3(0, w.gelaende.hoehe(0, 6) + 0.5, 6)
		w.ich.tempo = Vector3.ZERO
		w.ich.gier += PI * 0.75 * k
		for i in 12:
			await get_tree().process_frame
		var datei := "%s%d_%d.png" % [wohin, w.schichtwelt.thema.nr, k]
		sag("Bild %s %s" % [datei, get_viewport().get_texture().get_image().save_png(datei)])

## PROBE_PRESSEN=1: voller Tank aus dieser Schicht, zuletzt ein kleiner Fussel von oben, dann die Presse halten. Der Spielstand braucht die Handpresse.
func _pressen(w: Node) -> void:
	var tank: Object = w.ich.tank
	sag("im Tank nach dem Laden: %d Stücke, Menge %.0f" % [tank.inhalt.size(), tank.menge])
	var nr: int = get_node("/root/Spiel").stand.schicht_nr
	tank.fuellen({"menge": 60.0 * tank.flocke[nr], "wert": 6.0e6, "farbe": Color.RED, "art": 2 + 10 * (nr - 1)})
	tank.fuellen({"menge": 1.0, "wert": 1.0, "farbe": Color.BLUE, "art": 1})
	var vorher: float = tank.menge
	w.autospieler = self # ohne Fenster gibt es keine gefangene Maus, die Tasten kommen von hier
	w.ich.steuerung.pressen = true
	var laengstes := 0
	var t := Time.get_ticks_usec()
	var ende := t + 6000000
	while t < ende:
		await get_tree().process_frame
		laengstes = maxi(laengstes, Time.get_ticks_usec() - t)
		t = Time.get_ticks_usec()
	w.ich.steuerung.pressen = false
	w.autospieler = null
	var gut: bool = tank.inhalt.size() < 500 and tank.inhalt.any(func(e: Dictionary) -> bool: return int(e["art"]) >= 1000 + 10 * (nr - 1))
	if not gut: _fehler += 1
	sag("%s gemischt gepresst: %d Stücke, Menge %.0f von %.0f, längstes Bild %d ms" % ["gut" if gut else "FEHLER", tank.inhalt.size(), tank.menge, vorher, laengstes / 1000])
