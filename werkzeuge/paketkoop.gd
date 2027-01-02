extends Node
## Zwei fertige Pakete spielen zusammen (override.cfg aus paketkoop.sh): beide mähen von Hand, dann kommt nach einem Durchbruch Neues ans Lager.
## Am Ende müssen gemähte Fläche und Lager bei beiden gleich sein, und am neuen Platz darf kein Fell mehr stehen.
var _gast := OS.get_environment("PROBE_ROLLE") == "gast"
var _wer := "gast" if _gast else "gastgeber"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ablauf.call_deferred()

func sag(s: String) -> void: printerr("PROBE %s: %s" % [_wer, s])

func _finde(art: String, wort: String) -> Control:
	for b in get_tree().root.find_children("*", art, true, false):
		if (str(b.get("text")) + str(b.get("placeholder_text"))).contains(wort): return b
	return null

func _warte(s: float) -> void: await get_tree().create_timer(s, true).timeout

func _welt() -> Node:
	return get_tree().root.get_node_or_null("Spielszene/Welt")

func _ablauf() -> void:
	var b: Control = null
	while b == null:
		await get_tree().process_frame
		b = _finde("Button", "Beitreten" if _gast else "Weiterspielen")
	await _warte(1.0)
	if _gast:
		await _warte(float(OS.get_environment("PROBE_AB")))
		(_finde("LineEdit", "Adresse") as LineEdit).text = OS.get_environment("PROBE_ADRESSE") if OS.has_environment("PROBE_ADRESSE") else "127.0.0.1"
	(b as Button).pressed.emit()
	while _welt() == null or not _welt().get("ich") or not _welt().schichtwelt: await get_tree().process_frame
	await _warte(2.0)
	var sp := get_node("/root/Spiel")
	if not _gast:
		sag("Netz offen: %s" % (get_node("/root/Netz").gastgeber_werden() == OK))
	sag("gemähtes Fell nach dem Laden %s" % _fell())
	while sp.stand.spieler.size() < 2 or get_node("/root/Netz").multiplayer.get_peers().is_empty(): await get_tree().process_frame
	await _warte(14.0 if not _gast else 4.0) # der Gast lädt noch
	var w := _welt()
	for k in 60: # eine Bahn, jeder auf seiner Seite, wie mit dem Rasierer über denselben Netzweg
		var o := Vector3((-1.0 if _gast else 1.0) * (12.0 + k * 0.12), 0, 26.0 + k * 0.1)
		w.maehen(o, 0.9)
		await _warte(0.05)
	await _warte(12.0)
	sag("ZUGLEICH nach dem Mähen %s" % _fell())
	var vorher: Array = w.lager.zuwachs._da.keys()
	if not _gast:
		sp.stand.lage()["geraeumt"] = float(sp.stand.lage()["noetig"])
		w.durchbruch()
	await _warte(20.0)
	w = _welt()
	var neu: Array = w.lager.zuwachs._da.keys().filter(func(n: String) -> bool: return not vorher.has(n))
	sag("ZUGLEICH Schicht %d, neu am Lager %s" % [w.schichtwelt.tiefe if "tiefe" in w.schichtwelt else sp.stand.geschafft, neu])
	sag("ZUGLEICH gemäht nach dem Neuen %s" % _fell())
	for n: String in neu:
		var platz: Array = w.lager.zuwachs.TEILE[n]
		sag("ZUGLEICH %s: %d Büschel in der Mitte des Platzes" % [n, _bueschel(w, platz[0], float(platz[1]) * 0.5)])
	sag("Gegenprobe: %d Büschel insgesamt (0 heißt: Zählung taugt nicht)" % _bueschel(w, Vector2.ZERO, 200.0))
	sag("ENDE")
	await _warte(4.0)
	get_tree().quit()

func _fell() -> String:
	var t: String = _welt().flaum.als_text()
	return "%d kahle Meter, Karte %s" % [_welt().flaum._kahle, t.md5_text().left(8)]

func _bueschel(w: Node, o: Vector2, r: float) -> int:
	var zahl := 0
	for l: Array in w.flaum._wurzeln.values():
		for b: Array in l:
			var t: Transform3D = b[6]
			if Vector2(t.origin.x, t.origin.z).distance_to(o) < r: zahl += 1
	return zahl
