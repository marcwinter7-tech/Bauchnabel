extends Control
## Hauptmenü: Weiterspielen, neues Spiel, mitspielen, Einstellungen. Die Szene dahinter macht Titelbild.

const BREITE := 560.0
const REIN := 0.075            # so viel später kommt der nächste Knopf herein

var _meldung: Label
var _schild: PanelContainer
var _titel: Titelbild
var _schrift: Control
var _federn: Array[Dictionary] = [] # jede Zeile hängt an einer Feder: hereinschwingen, sich zur Maus neigen, in der Böe flattern
var _geht_los := false
var _dunkel: TextureRect

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Klang.musik.stimmung(1.0, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE # Klicks neben das Menü gehen an die Szene (_unhandled_input)
	_titel = Titelbild.holen()
	add_child(_titel)
	_titel.ausgepustet.connect(_boe)
	add_child(_schleier())
	_schrift = Titelbild.schriftzug()
	add_child(_schrift)
	_feder(_schrift, 0.0, 0.5)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	m.offset_right = 90 + BREITE
	m.add_theme_constant_override("margin_left", 90)
	m.add_theme_constant_override("margin_top", int(Titelbild.SCHRIFTZUG_ORT.end.y) + 24)
	add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 14)
	m.add_child(v)
	_zeile(v, Stil.schrift("Winziger Putztrupp. Riesiger Bauchnabel.", 30, Stil.GARN, false, 12))
	var abstand := Control.new()
	abstand.custom_minimum_size = Vector2(0, 16)
	abstand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(abstand)
	if Speicher.vorhanden(0):
		var w := Stil.knopf("Weiterspielen", 38)
		w.pressed.connect(func() -> void:
			if _geht_los: return
			Netz.abbrechen()
			if Spiel.spiel_laden(0): _los()
			else: _meldung.text = "Der Spielstand lässt sich nicht öffnen. Er stammt wohl aus einer neueren Version.")
		_zeile(v, w)
	var n := Stil.knopf("Neues Spiel", 28 if Speicher.vorhanden(0) else 38, Stil.FILZ_HELL if Speicher.vorhanden(0) else Stil.KORALLE)
	var sicher := [false]
	n.pressed.connect(func() -> void:
		if _geht_los: return
		if Speicher.vorhanden(0) and not sicher[0]:
			sicher[0] = true
			n.text = "Wirklich neu? Alter Stand geht verloren"
			return
		Netz.abbrechen()
		Spiel.neues_spiel(0)
		_los())
	_zeile(v, n)
	var mit := Stil.knopf("Bei Freunden mitspielen", 26, Color("2d6b52"))
	_zeile(v, mit)
	var zeile := HBoxContainer.new()
	zeile.add_theme_constant_override("separation", 12)
	var adresse := LineEdit.new()
	adresse.placeholder_text = "Adresse von deinem Freund"
	adresse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	adresse.add_theme_font_override("font", Stil.text())
	adresse.add_theme_font_size_override("font_size", 24)
	for z: String in ["normal", "focus"]:
		var f := Stil.kasten(Stil.FILZ.darkened(0.35), 14.0).get_theme_stylebox("panel").duplicate()
		adresse.add_theme_stylebox_override(z, f)
	zeile.add_child(adresse)
	var b := Stil.knopf("Beitreten", 26, Color("2d6b52"))
	var beitreten := func() -> void:
		if _geht_los: return
		_meldung.text = "Verbinde … Das kann ein paar Sekunden dauern."
		if Netz.beitreten(adresse.text) != OK:
			_meldung.text = "Das ist keine gültige Adresse. Sie sieht so aus: 84.123.45.67"
	b.pressed.connect(beitreten)
	adresse.text_submitted.connect(func(_t: String) -> void: beitreten.call())
	zeile.add_child(b)
	var fach := _zeile(v, zeile)
	fach.visible = false
	mit.pressed.connect(func() -> void:
		fach.visible = not fach.visible
		if fach.visible:
			for fd in _federn:
				if fd["k"] == zeile: fd["x"] = -120.0
			adresse.grab_focus())
	var e := Stil.knopf("Einstellungen", 26, Stil.FILZ_HELL)
	var letzte_zeile := _zeile(v, e, 326.0)
	var seite := Einstellungsseite.new()
	seite.visible = false
	add_child(seite)
	e.pressed.connect(func() -> void:
		m.visible = false
		seite.oeffnen())
	seite.zu.connect(func() -> void: m.visible = true)
	var x := Stil.knopf("Beenden", 26, Stil.FILZ_HELL)
	x.pressed.connect(func() -> void: get_tree().quit())
	_zeile(v, x, BREITE - 340.0, letzte_zeile, 340.0)
	_meldung = Stil.schrift("", 24, Stil.CREME, false, 10)
	_meldung.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_meldung.custom_minimum_size.x = BREITE - 60.0
	_schild = Stil.kasten(Stil.FILZ.darkened(0.3), 20.0) # lesbar auch vor Haaren und Putztrupp
	_schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schild.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_schild.add_child(_meldung)
	v.add_child(_schild)
	_meldung.text = Update.meldung
	Update.meldung = ""
	Netz.beigetreten.connect(func() -> void:
		_meldung.text = "Verbunden. Der Spielstand kommt …"
		Spiel.stand_erbitten())
	Netz.neuer_versuch.connect(func(nr: int, von: int) -> void:
		if nr > 1: _meldung.text = "Noch keine Antwort. Ich probiere einen anderen Weg (%d von %d) …" % [nr, von])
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
			Ladebild.starten.call_deferred(get_tree())

## Der Rote saugt erst das ganze Menü weg, dann geht es los.
func _los() -> void:
	if _geht_los:
		return
	_geht_los = true
	if not _titel.fertig: # beim Probestart ist noch nichts zu sehen
		Ladebild.starten(get_tree())
		return
	_titel.sog = 1.0
	Klang.schleife("sauger_zug", 1.0, 1.0)
	var ziel := _titel.duese()
	var letzte := 0.0
	for i in _federn.size():
		var k: Control = _federn[i]["k"]
		if k == _schrift or not k.is_visible_in_tree():
			continue
		var vorne := Vector2(k.size.x * 0.96, k.size.y * 0.5) # das rechte Ende geht zuerst in die Düse
		k.position += (k.pivot_offset - vorne) * (Vector2.ONE - k.scale)
		k.pivot_offset = vorne
		letzte = 0.055 * (_federn.size() - i)
		var tw := create_tween()
		tw.tween_interval(letzte)
		tw.tween_method(_einsaugen.bind(k, k.global_position + k.pivot_offset, ziel), 0.0, 1.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			k.visible = false
			Klang.spiele_flach("plopp_klein", 1.0 + 0.06 * (_federn.size() - i), 0.9))
	create_tween().tween_property(_dunkel, "modulate:a", 0.0, 0.7)
	await get_tree().create_timer(0.055 * _federn.size() + 0.6).timeout
	Klang.schleife("sauger_zug", 0.0)
	_titel.sog = 0.0
	Ladebild.starten(get_tree())

func _einsaugen(t: float, k: Control, von: Vector2, ziel: Vector2) -> void:
	var g := lerpf(1.0, 0.03, t * t)
	k.scale = Vector2(g * (1.0 + 0.5 * sin(t * PI)), g)
	k.rotation = sin(t * PI) * 0.45
	k.global_position += von.lerp(ziel, t) + Vector2(0, -90.0 * sin(t * PI)) - k.get_global_transform() * k.pivot_offset

# ---------- Federn ----------

## Legt etwas ins Menü, das sich frei um seinen Platz bewegen darf.
func _zeile(v: Container, k: Control, breite := BREITE, platz: Control = null, ab := 0.0) -> Control:
	if platz == null:
		platz = Control.new()
		platz.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(platz)
	platz.add_child(k)
	var h := k.get_combined_minimum_size().y # erst im Baum kennt der Knopf seine Schrift
	platz.custom_minimum_size = Vector2(BREITE, h)
	k.position.x = ab
	k.size = Vector2(breite, h)
	k.pivot_offset = k.size * Vector2(0.12, 0.5)
	_feder(k, REIN * _federn.size(), 1.0)
	if k is Button:
		k.mouse_entered.connect(func() -> void:
			if not _geht_los: _titel.abstauben(k.global_position + Vector2(k.size.x, k.size.y * 0.5), 3))
	return platz

func _feder(k: Control, spaeter: float, weich: float) -> void:
	_federn.append({"k": k, "ort": k.position, "x": -900.0, "vx": 0.0, "r": -0.06, "vr": 0.0, "g": 1.0, "vg": 0.0, "warten": 0.12 + spaeter, "weich": weich})
	k.modulate.a = 0.0

func _boe() -> void:
	for i in _federn.size():
		_federn[i]["vr"] -= (0.10 + 0.03 * (i % 3)) * (0.35 if _federn[i]["k"] == _schrift else 1.0)
		_federn[i]["vx"] -= 60.0 + 14.0 * (i % 4)

func _process(dt: float) -> void:
	_schild.visible = _meldung.text != "" and not _geht_los
	if _geht_los:
		return
	dt = minf(dt, 0.033)
	for f in _federn:
		var k: Control = f["k"]
		f["warten"] -= dt
		if f["warten"] > 0.0:
			continue
		k.modulate.a = minf(1.0, k.modulate.a + dt * 6.0)
		var b := k as Button
		var drauf := b != null and not b.disabled and (b.is_hovered() or b.has_focus())
		var steif: float = 170.0 * f["weich"]
		var daempf: float = 17.0 * sqrt(f["weich"])
		f["vx"] += (((16.0 if drauf else 0.0) - f["x"]) * steif - f["vx"] * daempf) * dt
		f["x"] += f["vx"] * dt
		f["vr"] += (((-0.010 if drauf else 0.0) - f["r"]) * steif - f["vr"] * daempf * 0.62) * dt
		f["r"] += f["vr"] * dt
		var gz := (0.97 if b and b.button_pressed else 1.05) if drauf else 1.0
		f["vg"] += ((gz - f["g"]) * 420.0 - f["vg"] * 20.0) * dt
		f["g"] += f["vg"] * dt
		k.position = f["ort"] + Vector2(f["x"], 0)
		k.rotation = f["r"] + 0.00002 # nie genau null: ungedrehte Flächen rückt Godot auf ganze Bildpunkte, das ruckelt
		k.scale = Vector2.ONE * f["g"]

func _unhandled_input(e: InputEvent) -> void:
	var m := e as InputEventMouseButton
	if m and m.pressed and m.button_index == MOUSE_BUTTON_LEFT and not _geht_los:
		_titel.antippen(m.position)

## Hinter dem Menü etwas dunkler, damit die Schrift lesbar bleibt. Unten links turnt der Blaue, dort bleibt es hell.
func _schleier() -> TextureRect:
	var dunkel := Stil.FILZ.darkened(0.6)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(dunkel, 0.66), Color(dunkel, 0.5), Color(dunkel, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 128
	t.height = 128
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(1.0, 0.0)
	_dunkel = TextureRect.new()
	_dunkel.texture = t
	_dunkel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dunkel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dunkel.anchor_right = 0.56
	_dunkel.anchor_bottom = 0.94
	_dunkel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _dunkel
