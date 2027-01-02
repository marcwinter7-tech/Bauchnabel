extends Node
## Beitreten wie im echten Spiel, vom Hauptmenü aus (beitritt.sh). Jeder Gast schreibt, wie weit er kommt und was das Menü ihm sagt.
var _wer := OS.get_environment("PROBE_WER")
var _ab := Time.get_ticks_msec()
var _text := ""
var _lage := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ablauf.call_deferred()

func sag(s: String) -> void: printerr("BEITRITT %5.1f s %s: %s" % [(Time.get_ticks_msec() - _ab) / 1000.0, _wer, s])

func _finde(art: String, wort: String) -> Control:
	for b in get_tree().root.find_children("*", art, true, false):
		if (str(b.get("text")) + str(b.get("placeholder_text"))).contains(wort): return b
	return null

func _process(_dt: float) -> void:
	var n := get_node("/root/Netz")
	var w := get_tree().root.get_node_or_null("Spielszene/Welt")
	var l := "%d Spieler %s, laden %s, Welt %s, Figuren %d, im Netz %s" % [n.mitspieler.size(), n.sitze.map(func(i: int) -> int: return mini(i, 2)), n.laedt.size(), w != null, w.spieler.size() if w and w.get("ich") else 0, n.verbunden]
	if l != _lage:
		_lage = l; sag(l)
	var s := get_tree().current_scene
	if s and s.get("_meldung") is Label and s._meldung.text != _text:
		_text = s._meldung.text; sag("MENÜ: " + _text)

func _ablauf() -> void:
	var b: Control = null
	while b == null:
		await get_tree().process_frame
		b = _finde("Button", "Weiterspielen" if _wer == "gastgeber" else "Beitreten")
	await get_tree().create_timer(1.0).timeout
	if _wer == "gastgeber":
		(b as Button).pressed.emit()
		while get_tree().root.get_node_or_null("Spielszene/Welt") == null or not get_node("/root/Spielszene").get("pause"): await get_tree().process_frame
		await get_tree().create_timer(2.0).timeout
		sag("offen: %s" % (get_node("/root/Netz").gastgeber_werden() == OK))
	else:
		await get_tree().create_timer(maxf(0.1, float(OS.get_environment("PROBE_AB")) - (Time.get_ticks_msec() - _ab) / 1000.0)).timeout
		sag("tritt bei")
		(_finde("LineEdit", "Adresse") as LineEdit).text = OS.get_environment("PROBE_ADRESSE")
		(b as Button).pressed.emit()
