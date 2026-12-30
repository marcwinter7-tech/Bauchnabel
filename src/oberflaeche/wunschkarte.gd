class_name Wunschkarte
extends VBoxContainer
## Der Zettel aus dem Glückskeks: ein Spruch und drei Wünsche, gewählt mit 1, 2 oder 3.

const SPRUCH_BREIT := 830.0

var _glueck: Node3D                 # Glückskeks oder Sternschnuppe
var _offen := false
var _knoepfe: Array[PanelContainer] = []
var _balken: ProgressBar
var _uhr := 0.0

func _init() -> void:
	add_theme_constant_override("separation", 14)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func zeigen(g: Node3D, dt: float) -> void:
	_glueck = g
	var soll: bool = g != null and not g.wahl.is_empty()
	if soll and not _offen:
		_bauen()
	_offen = soll
	visible = soll
	if not soll:
		return
	_uhr += dt
	_balken.value = g.wahl_uhr / Glueckskeks.WAHL_S
	for k in _knoepfe.size(): # nacheinander hereinwippen
		var t := clampf((_uhr - 0.35 - k * 0.1) / 0.3, 0.0, 1.0)
		_knoepfe[k].pivot_offset = _knoepfe[k].size * 0.5
		_knoepfe[k].scale = Vector2.ONE * (1.0 + 0.18 * sin(t * PI)) * smoothstep(0.0, 0.4, t)
		_knoepfe[k].rotation = sin(_uhr * 2.0 + k) * 0.008

func _bauen() -> void:
	_uhr = 0.0
	_knoepfe.clear()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var zettel := Stil.kasten(Stil.CREME, 6.0)
	var s := Stil.schrift("„%s“" % _glueck.spruch, 30, Color("7a2f1c"), true, 0)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var breit := Stil.anzeige().get_string_size(s.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	if breit > SPRUCH_BREIT: # rechts daneben liegt vielleicht gerade ein Fund zum Versteigern
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s.custom_minimum_size.x = breit * 0.6 # zwei etwa gleich lange Zeilen
	zettel.add_child(s)
	zettel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(zettel)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 18)
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(reihe)
	for k in _glueck.wahl.size():
		var w: Array = _glueck.texte[_glueck.wahl[k]]
		var kasten := Stil.kasten(Stil.FILZ, 20.0)
		kasten.custom_minimum_size = Vector2(286, 190)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		for z: Array in [[str(k + 1), 46, Stil.GARN], [w[0], 30, Stil.CREME], [w[1], 21, Color(Stil.CREME, 0.85)]]:
			var l := Stil.schrift(z[0], z[1], z[2], z[1] > 25, 6)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 230
			v.add_child(l)
		kasten.add_child(v)
		reihe.add_child(kasten)
		_knoepfe.append(kasten)
	_balken = ProgressBar.new()
	_balken.show_percentage = false
	_balken.max_value = 1.0
	_balken.custom_minimum_size = Vector2(420, 10)
	_balken.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_balken.add_theme_stylebox_override("background", _strich(Color(Stil.FILZ, 0.8)))
	_balken.add_theme_stylebox_override("fill", _strich(Stil.GARN))
	add_child(_balken)

func _strich(f: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = f
	b.set_corner_radius_all(5)
	return b
