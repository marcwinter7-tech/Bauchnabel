class_name Basarkarte
extends CanvasLayer
## Die Karte am Basar: links doppelte Funde gegen Knöpfe, rechts das wechselnde Angebot, darunter alles zum Anziehen und Anstreichen.

var _haben: Label
var _knoepfe: Label
var _tauschen: Button
var _name: Label
var _preis: Label
var _rest: Label
var _kaufen: Button
var _bild: Node3D
var _fenster: SubViewport
var _knopffenster: SubViewport
var _knopf: Node3D
var _reihen: Dictionary = {}          # "hut" und "farbe" -> HFlowContainer
var _gezeigt := "?"

func _ready() -> void:
	layer = 24
	visible = false
	var m := CenterContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	var k := Stil.kasten(Stil.FILZ, 34.0)
	k.custom_minimum_size = Vector2(980, 0)
	m.add_child(k)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	k.add_child(v)
	var t := Stil.schrift("Basar", 50, Stil.CREME, true, 8)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var quer := HBoxContainer.new()
	quer.add_theme_constant_override("separation", 20)
	v.add_child(quer)
	quer.add_child(_tauschseite())
	quer.add_child(_angebotsseite())
	for was: String in ["hut", "farbe"]:
		var r := HFlowContainer.new()
		r.alignment = FlowContainer.ALIGNMENT_CENTER
		r.add_theme_constant_override("h_separation", 10)
		r.add_theme_constant_override("v_separation", 10)
		v.add_child(r)
		_reihen[was] = r
	var fertig := Stil.knopf("Fertig", 30)
	fertig.pressed.connect(schliessen)
	v.add_child(fertig)
	Spiel.basar_geaendert.connect(func(neu: Dictionary) -> void:
		if visible:
			if not neu.is_empty() and str(neu["art"]) != "um":
				Klang.spiele_flach("fund_nehmen", 1.1, 0.8)
			_fuellen())

func _seite(titel: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := Stil.schrift(titel, 30, Stil.KORALLE, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	return v

func _rahmen(inhalt: Control) -> PanelContainer:
	var p := Stil.kasten(Stil.CREME, 22.0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(inhalt)
	return p

func _zeile(v: Control, groesse: int, gross := false) -> Label:
	var l := Stil.schrift("", groesse, Stil.TINTE, gross)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return l

## Ein kleines Fenster mit eigenem Licht, in dem sich ein Ding dreht
func _schaufenster(v: Control) -> SubViewport:
	var halter := SubViewportContainer.new()
	halter.custom_minimum_size = Vector2(220, 190)
	halter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	halter.stretch = true
	halter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := SubViewport.new()
	f.transparent_bg = true
	f.own_world_3d = true
	f.msaa_3d = Viewport.MSAA_4X
	f.render_target_update_mode = SubViewport.UPDATE_DISABLED
	halter.add_child(f)
	var kam := Camera3D.new()
	kam.position = Vector3(0, 0.45, 1.5)
	kam.rotation.x = -0.28
	kam.fov = 38.0
	f.add_child(kam)
	var sonne := DirectionalLight3D.new()
	sonne.rotation = Vector3(-0.9, 0.7, 0)
	sonne.light_energy = 1.6
	sonne.light_color = Color("fff0d8")
	f.add_child(sonne)
	var himmel := WorldEnvironment.new()
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color(0, 0, 0, 0)
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color("ffe9cf")
	u.ambient_light_energy = 0.7
	himmel.environment = u
	f.add_child(himmel)
	v.add_child(halter)
	return f

func _tauschseite() -> Control:
	var v := _seite("Knöpfe")
	_knopffenster = _schaufenster(v)
	_knopf = Node3D.new()
	var k := Modelle.laden("perlmuttknopf")
	k.rotation.x = PI / 2 - 0.15 # das Modell liegt flach, hier zeigt es sein Gesicht
	_knopf.add_child(k)
	_knopffenster.add_child(_knopf)
	_haben = _zeile(v, 24)
	_knoepfe = _zeile(v, 24)
	_tauschen = Stil.knopf("", 26)
	_tauschen.pressed.connect(func() -> void: Spiel.basar("knopf"))
	v.add_child(_tauschen)
	return _rahmen(v)

func _angebotsseite() -> Control:
	var v := _seite("Heute im Angebot")
	_fenster = _schaufenster(v)
	_name = _zeile(v, 26, true)
	_preis = _zeile(v, 22)
	_kaufen = Stil.knopf("Eintauschen", 26)
	_kaufen.pressed.connect(func() -> void: Spiel.basar("angebot"))
	v.add_child(_kaufen)
	_rest = _zeile(v, 20)
	return _rahmen(v)

func oeffnen() -> void:
	visible = true
	_gezeigt = "?"
	for f: SubViewport in [_fenster, _knopffenster]:
		f.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_fuellen()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("tafel_auf", 1.2)
	Klang.spiele_flach("feilschen", 1.0, 0.8)

func schliessen() -> void:
	if not visible:
		return
	visible = false
	for f: SubViewport in [_fenster, _knopffenster]:
		f.render_target_update_mode = SubViewport.UPDATE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu", 1.2)

func _fuellen() -> void:
	var st := Spiel.stand
	var n := Basar.doppelte(st)
	var je := int(Basar.zahlen(Spiel.bal)["doppelte_je_knopf"])
	_haben.text = "Du hast %s." % ("keinen doppelten Fund" if n == 0 else "1 doppelten Fund" if n == 1 else "%d doppelte Funde" % n)
	_knoepfe.text = "Perlmuttknöpfe: %d" % st.perlmutt
	_tauschen.text = "%d Doppelte gegen 1 Knopf" % je
	_tauschen.disabled = n < je
	var a: Dictionary = st.basar.get("angebot", {})
	var kenn := "%s%s" % [a.get("art", ""), a.get("id", "")]
	if kenn != _gezeigt:
		_gezeigt = kenn
		if _bild:
			_bild.queue_free()
		_bild = Basarstand.ware(a)
		if _bild:
			_fenster.add_child(_bild)
	_name.text = Basar.name_von(a) if not a.is_empty() else "Gerade ausverkauft"
	_kaufen.visible = not a.is_empty()
	_preis.visible = not a.is_empty()
	if not a.is_empty():
		var p := Basar.preis(Spiel.bal, a)
		_preis.text = "kostet %d doppelte Funde%s" % [p, ", fehlt noch im Album" if a["art"] == "fund" else ""]
		_kaufen.disabled = n < p
	for was: String in _reihen:
		var r: HFlowContainer = _reihen[was]
		for c in r.get_children():
			c.queue_free()
		var da: Array = st.basar.get("huete" if was == "hut" else "farben", [])
		r.visible = not da.is_empty()
		if da.is_empty():
			continue
		r.add_child(Stil.schrift("Schrubbi:" if was == "hut" else "Hüttendach:", 24, Stil.CREME, true))
		for id: String in [""] + da:
			var namen: Dictionary = Basar.HUETE if was == "hut" else Basar.FARBEN
			var b := Stil.knopf(namen.get(id, "ohne Hut" if was == "hut" else "Pappe"), 22, Stil.KORALLE if str(st.basar.get(was, "")) == id else Stil.FILZ_HELL)
			b.pressed.connect(func() -> void: Spiel.basar(was, id))
			r.add_child(b)

func _process(dt: float) -> void:
	if not visible:
		return
	_knopf.rotation.y = 0.7 * sin(Time.get_ticks_msec() * 0.0012)
	if _bild:
		_bild.rotation.y += dt * 0.9
	var rest := ceili(float(Spiel.stand.basar.get("rest", 0.0)))
	_rest.text = "Neues Angebot in %d:%02d" % [rest / 60, rest % 60]

func _input(e: InputEvent) -> void:
	if visible and (e.is_action_pressed("menue") or e.is_action_pressed("benutzen") or e.is_action_pressed("tafel")):
		schliessen()
		get_viewport().set_input_as_handled()
