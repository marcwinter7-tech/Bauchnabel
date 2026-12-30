extends Control
## Hauptmenü: Weiterspielen, neues Spiel, beitreten, Einstellungen.

var _meldung: Label
var _hintergrund: MenueBild

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Klang.musik.stimmung(1.0, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var grund := ColorRect.new()
	grund.color = Stil.FILZ
	grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(grund)
	_hintergrund = MenueBild.new()
	_hintergrund.fertig.connect(func() -> void: create_tween().tween_property(grund, "modulate:a", 0.0, 1.2))
	add_child(_hintergrund)
	move_child(_hintergrund, 0)
	add_child(_schleier())
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	m.offset_right = 760
	for s: String in ["margin_left", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(s, 90)
	add_child(m)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 16)
	m.add_child(v)
	v.add_child(Stil.schrift("Nabelschau", 108, Stil.CREME, true, 26))
	v.add_child(Stil.schrift("Winziger Putztrupp. Riesiger Bauchnabel.", 30, Stil.GARN, false, 12))
	var abstand := Control.new()
	abstand.custom_minimum_size = Vector2(0, 24)
	v.add_child(abstand)
	if Speicher.vorhanden(0):
		var w := Stil.knopf("Weiterspielen", 36)
		w.pressed.connect(func() -> void:
			if Spiel.spiel_laden(0): _los()
			else: _meldung.text = "Der Spielstand lässt sich nicht öffnen. Er stammt wohl aus einer neueren Version.")
		v.add_child(w)
	var n := Stil.knopf("Neues Spiel", 30 if Speicher.vorhanden(0) else 36, Stil.FILZ_HELL if Speicher.vorhanden(0) else Stil.KORALLE)
	var sicher := [false]
	n.pressed.connect(func() -> void:
		if Speicher.vorhanden(0) and not sicher[0]:
			sicher[0] = true
			n.text = "Wirklich neu? Der alte Stand geht verloren"
			return
		Spiel.neues_spiel(0)
		_los())
	v.add_child(n)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	var adresse := LineEdit.new()
	adresse.placeholder_text = "Adresse, z. B. 192.168.0.12"
	adresse.custom_minimum_size = Vector2(330, 0)
	adresse.add_theme_font_override("font", Stil.text())
	adresse.add_theme_font_size_override("font_size", 24)
	for z: String in ["normal", "focus"]:
		var f := Stil.kasten(Stil.FILZ.darkened(0.35), 14.0).get_theme_stylebox("panel").duplicate()
		adresse.add_theme_stylebox_override(z, f)
	zeile.add_child(adresse)
	var b := Stil.knopf("Beitreten", 26, Color("2d6b52"))
	b.pressed.connect(func() -> void:
		_meldung.text = "Verbinde ..."
		if Netz.beitreten(adresse.text) != OK:
			_meldung.text = "Diese Adresse funktioniert nicht.")
	zeile.add_child(b)
	v.add_child(zeile)
	var e := Stil.knopf("Einstellungen", 26, Stil.FILZ_HELL)
	v.add_child(e)
	var seite := Stil.kasten(Stil.FILZ, 30.0)
	seite.visible = false
	seite.add_child(Einstellungsseite.new())
	add_child(seite)
	seite.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 90)
	seite.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	seite.grow_vertical = Control.GROW_DIRECTION_BOTH
	e.pressed.connect(func() -> void: seite.visible = not seite.visible)
	var x := Stil.knopf("Beenden", 26, Stil.FILZ_HELL)
	x.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(x)
	_meldung = Stil.schrift("", 24, Stil.CREME, false, 10)
	_meldung.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_meldung)
	Netz.beigetreten.connect(func() -> void:
		Spiel.profil = "gast%d" % Netz.eigene_id()
		Spiel.stand_erbitten())
	Netz.getrennt.connect(func(grund: String) -> void: _meldung.text = grund)
	Spiel.stand_ersetzt.connect(func() -> void:
		if Netz.verbunden and not Spiel.bin_gastgeber(): _los())
	_probe()

## Startet gleich mit einem mitgelieferten Stand: Nabelschau.exe -- probe=nieser. Nur beim ersten Öffnen des Menüs.
static var _probe_war := false

func _probe() -> void:
	if _probe_war:
		return
	_probe_war = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("probe=") and Speicher.probe_hinlegen(a.substr(6)) and Spiel.spiel_laden(Speicher.PROBE_PLATZ):
			_los.call_deferred()

func _los() -> void:
	_hintergrund.beenden()
	_meldung.text = "Die Schuhe werden geschnürt ..."
	await Aufwaermen.alles(get_tree())
	await get_tree().process_frame
	get_tree().change_scene_to_file.call_deferred("res://src/oberflaeche/spielszene.tscn")

## Links etwas dunkler, damit die Schrift über der lebenden Szene lesbar bleibt.
func _schleier() -> TextureRect:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(Stil.FILZ.darkened(0.45), 0.92), Color(Stil.FILZ.darkened(0.45), 0.6), Color(Stil.FILZ.darkened(0.45), 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.anchor_right = 0.62
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
