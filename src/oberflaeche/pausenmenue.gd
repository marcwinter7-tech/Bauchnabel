class_name Pausenmenue
extends CanvasLayer
## Pause mit Einstellungen und Mitspielen. Im Netz läuft das Spiel im Hintergrund weiter.

signal zum_menue
signal einstellungen_offen(ja: bool)
signal zum_admin

var _titel: Label
var _inhalt: VBoxContainer
var _einstellungen: Einstellungsseite
var _koop: Button
var _ende: Button
var _tasten: Tastenliste

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var g := Control.new()
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(g)
	var d := ColorRect.new()
	d.color = Color(0.06, 0.03, 0.02, 0.6)
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.add_child(d)
	var m := CenterContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.add_child(m)
	var k := Stil.kasten(Stil.FILZ, 36.0)
	k.custom_minimum_size = Vector2(640, 0)
	m.add_child(k)
	var rand := VBoxContainer.new()
	rand.add_theme_constant_override("separation", 14)
	k.add_child(rand)
	_titel = Stil.schrift("Pause", 50, Stil.CREME, true, 8)
	_titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rand.add_child(_titel)
	_inhalt = VBoxContainer.new()
	_inhalt.add_theme_constant_override("separation", 12)
	rand.add_child(_inhalt)
	_tasten = Tastenliste.new()
	g.add_child(_tasten)
	_tasten.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_tasten.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tasten.grow_vertical = Control.GROW_DIRECTION_BOTH
	_tasten.offset_left = -40.0
	_tasten.offset_right = -40.0
	var weiter := Stil.knopf("Weiterspielen", 30)
	weiter.pressed.connect(schliessen)
	_inhalt.add_child(weiter)
	_koop = Stil.knopf("Für Mitspieler öffnen", 26, Color("2d6b52"))
	var koop := _koop
	koop.pressed.connect(func() -> void:
		if Netz.verbunden:
			return
		koop.text = "Offen! Adresse: " + _adresse() if Netz.gastgeber_werden() == OK else "Das hat nicht geklappt, Port 24517 ist belegt."
		get_tree().paused = false)
	_inhalt.add_child(koop)
	var ein := Stil.knopf("Einstellungen", 26, Stil.FILZ_HELL)
	_inhalt.add_child(ein)
	_einstellungen = Einstellungsseite.new()
	_einstellungen.visible = false
	add_child(_einstellungen)
	ein.pressed.connect(func() -> void:
		g.visible = false          # das Spiel dahinter soll ohne Schleier zu sehen sein
		_einstellungen.oeffnen())
	_einstellungen.zu.connect(func() -> void: g.visible = true)
	_einstellungen.visibility_changed.connect(func() -> void: einstellungen_offen.emit(_einstellungen.visible))
	var admin := Stil.knopf("Admin-Modus: alles ausprobieren", 26, Stil.FILZ_HELL)
	admin.pressed.connect(func() -> void: zum_admin.emit())
	_inhalt.add_child(admin)
	_ende = Stil.knopf("Speichern und zum Hauptmenü", 26, Stil.FILZ_HELL)
	var ende := _ende
	ende.pressed.connect(func() -> void: zum_menue.emit())
	_inhalt.add_child(ende)

static func _adresse() -> String:
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10."):
			return a
	return "die von deinem PC im Heimnetz"

func umschalten() -> void:
	if visible: schliessen()
	else: oeffnen()

func oeffnen(grund := "Pause") -> void:
	_titel.text = grund
	var gast := Netz.verbunden and not Spiel.bin_gastgeber() or Netz.war_gast != 0 # öffnen und speichern kann nur, wem das Spiel gehört
	_koop.visible = not gast
	_ende.text = "Zum Hauptmenü" if gast else "Speichern und zum Hauptmenü"
	_tasten.fuellen()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not Netz.verbunden:
		get_tree().paused = true
	Spiel.sichern()

func schliessen() -> void:
	if _einstellungen.visible:
		_einstellungen.schliessen()
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
