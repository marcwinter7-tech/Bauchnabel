class_name UpgradeKarte
extends Button
## Ein Upgrade auf der Tafel: Name, Wirkung, Preis, Stufen als Knöpfe.

var id := ""
var _name: Label
var _text: Label
var _preis: Label
var _stufen: Control
var _kasten: Filzkasten
var _blitz := 0.0
var _anzahl := 1
var _hat := 0

func _ready() -> void:
	custom_minimum_size = Vector2(0, 112)
	focus_mode = Control.FOCUS_ALL
	_kasten = Filzkasten.neu(Stil.FILZ_HELL, 20.0)
	for z: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(z, _kasten)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s: String in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(s, 20)
	m.add_theme_constant_override("margin_top", 11)
	m.add_theme_constant_override("margin_bottom", 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	_name = Stil.schrift("", 23, Stil.CREME, true)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.clip_text = true
	h.add_child(_name)
	_preis = Stil.schrift("", 23, Stil.GARN, true)
	h.add_child(_preis)
	_text = Stil.schrift("", 17, Color(Stil.CREME, 0.86))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_text)
	_stufen = Control.new()
	_stufen.custom_minimum_size = Vector2(0, 12)
	_stufen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stufen.draw.connect(_stufen_malen)
	v.add_child(_stufen)
	pressed.connect(_gedrueckt)
	mouse_entered.connect(func() -> void: Klang.spiele_flach("ui_drueber", 1.0, 0.5))
	auffrischen()

func _gedrueckt() -> void:
	var u: Dictionary = Spiel.bal.nach_id[id]
	var gruppe: String = u.get("wahlgruppe", "")
	if gruppe != "" and Kaeufe.gruppe_gekauft(Spiel.bal, Spiel.stand, gruppe):
		Spiel.waehlen(gruppe, id)
		Klang.spiele_flach("ui_klick")
		return
	if Kaeufe.status(Spiel.bal, Spiel.stand, id) == Kaeufe.Status.KAUFBAR:
		Spiel.kaufen(id)
	else:
		Klang.spiele_flach("ui_nein")

func feiern() -> void:
	_blitz = 1.0
	Klang.spiele_flach("kauf")
	pivot_offset = size * 0.5
	scale = Vector2(1.06, 0.92)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func auffrischen() -> void:
	if _name == null:
		return
	var u: Dictionary = Spiel.bal.nach_id[id]
	var st := Kaeufe.status(Spiel.bal, Spiel.stand, id)
	visible = st != Kaeufe.Status.VERSTECKT
	_anzahl = int(u["stufen"])
	_hat = Kaeufe.stufe(Spiel.stand, id)
	_name.text = u["name"]
	_text.text = u["text"]
	modulate.a = 1.0
	var farbe := Stil.FILZ_HELL
	var gruppe: String = u.get("wahlgruppe", "")
	match st:
		Kaeufe.Status.RAETSEL:
			_name.text = "???"
			_text.text = "Braucht: " + ", ".join((u["braucht"] as Array).map(func(b: String) -> String: return Spiel.bal.nach_id[b]["name"]))
			_preis.text = ""
			modulate.a = 0.55
		Kaeufe.Status.FERTIG:
			_preis.text = "fertig"
			farbe = Stil.FILZ_HELL.darkened(0.12)
			if gruppe != "":
				var meine := Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, gruppe) == id
				_preis.text = "benutzt" if meine else "umstecken"
				farbe = Color("2d6b52") if meine else Stil.FILZ_HELL
		_:
			_preis.text = Zahlen.geld(Kaeufe.preis(Spiel.bal, Spiel.stand, id))
			if st == Kaeufe.Status.KAUFBAR:
				farbe = Color("a83c22") if u["art"] == "zahl" else Color("c9502c")
	_preis.add_theme_color_override("font_color", Stil.GARN if st != Kaeufe.Status.ZU_TEUER else Color(Stil.CREME, 0.6))
	_kasten.farbe = farbe
	_kasten.emit_changed()
	_stufen.queue_redraw()
	queue_redraw()

func _stufen_malen() -> void:
	if _anzahl <= 1:
		return
	for i in _anzahl:
		var p := Vector2(7 + i * 20, 5)
		_stufen.draw_circle(p + Vector2(0, 1.5), 6.5, Color(0, 0, 0, 0.3))
		_stufen.draw_circle(p, 6.5, Stil.GARN if i < _hat else Color(Stil.CREME, 0.22))
		if i < _hat:
			for q: Vector2 in [Vector2(-1.8, -1.8), Vector2(1.8, -1.8), Vector2(-1.8, 1.8), Vector2(1.8, 1.8)]:
				_stufen.draw_circle(p + q, 1.0, Stil.TINTE)

func _process(dt: float) -> void:
	if _blitz > 0.0:
		_blitz = maxf(0.0, _blitz - dt * 2.0)
		self_modulate = Color.WHITE.lerp(Color(2.0, 1.7, 1.2), _blitz)
