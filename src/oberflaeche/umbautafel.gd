class_name Umbautafel
extends CanvasLayer
## Der Bauplan der Umbaubank: 18 Felder, jedes zeigt zwei Eltern-Knöpfe und was daraus wird.
## Was tiefer liegt, bleibt ein Schattenriss mit der Schicht darunter. Klick baut oder wählt aus.

const FELD := Vector2(286, 262)
const KNOPF := 92.0

var _bild: Control
var _knopfzahl: Label
var _zettel: Filzstueck
var _z_name: Label
var _z_text: Label
var _z_preis: Label
var _z_hinweis: Label
var _filz: Texture2D
var _bilder: Dictionary = {}           # Kennung -> Bild, ein Mal gesucht
var _aktiv := -1
var _uhr := 0.0
var _gebaut := ""                      # gerade fertig geworden
var _fest := 0.0                       # 1 .. 0 Freude nach dem Bauen

func _ready() -> void:
	layer = 20
	visible = false
	set_process(false)
	_filz = load("res://assets/tafel/filz.png")
	var grund := ColorRect.new()
	grund.color = Color("2a2036")
	grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(grund)
	_bild = Control.new()
	_bild.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bild.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bild.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bild.draw.connect(_malen)
	_bild.gui_input.connect(_eingabe)
	add_child(_bild)
	var links := Filzstueck.neu(Color("4a3358"), 24.0, Vector4(30, 14, 34, 18))
	links.position = Vector2(34, 30)
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(links)
	var v := VBoxContainer.new()
	links.add_child(v)
	v.add_child(Stil.schrift("Umbaubank", 38, Stil.CREME, true))
	v.add_child(Stil.schrift("Aus zwei Werkzeugen wird ein drittes. Die beiden alten behaltet ihr.", 22, Color("e6cfe9")))
	var rechts := Filzstueck.neu(Color("6d5a86"), 24.0, Vector4(34, 14, 34, 20))
	rechts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rechts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rechts.offset_right = -34; rechts.offset_left = -34; rechts.offset_top = 30
	rechts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rechts)
	_knopfzahl = Stil.schrift("", 38, Color("f3ecff"), true)
	rechts.add_child(_knopfzahl)
	_zettel = Filzstueck.neu(Color("efe0c2"), 22.0, Vector4(30, 24, 30, 26), Color("6d5a86"))
	_zettel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zettel)
	var z := VBoxContainer.new()
	z.custom_minimum_size.x = 370
	z.add_theme_constant_override("separation", 6)
	_zettel.add_child(z)
	_z_name = Stil.schrift("", 34, Stil.TINTE, true)
	_z_text = Stil.schrift("", 22, Color("55321f"))
	_z_preis = Stil.schrift("", 28, Color("7a4a8c"), true)
	_z_hinweis = Stil.schrift("", 20, Color("6f4a34"))
	for l: Label in [_z_name, _z_text, _z_preis, _z_hinweis]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 350      # sonst ist der Zettel beim ersten Zeigen riesig
		z.add_child(l)
	_zettel.visible = false
	Spiel.umgebaut.connect(func(id: String) -> void:
		_gebaut = id
		_fest = 1.0 if visible else 0.0
		_auffrischen())

func oeffnen() -> void:
	visible = true
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("tafel_auf")
	_auffrischen()
	get_viewport().disable_3d = true

func schliessen() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	_zettel.visible = false
	_aktiv = -1
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu")
	get_viewport().disable_3d = false

func _exit_tree() -> void:
	if visible and get_viewport():
		get_viewport().disable_3d = false

func _auffrischen() -> void:
	_knopfzahl.text = "%d Perlmuttknöpfe" % Spiel.stand.perlmutt if Spiel.stand.perlmutt != 1 else "1 Perlmuttknopf"
	_bild.queue_redraw()

func _process(dt: float) -> void:
	_uhr += dt
	if _fest > 0.0:
		_fest -= dt / 1.2
		if _fest <= 0.0: # jetzt der Bank bei der Arbeit zusehen
			schliessen()
	_bild.queue_redraw()

func _faktor() -> float:
	return minf(_bild.size.x / 1920.0, _bild.size.y / 1080.0)

## Nur Umbauten von Riesen, zu denen man auch kommt: bei Bruno sechs Felder, später alle
static func _felder() -> Array:
	return Umbau.liste(Spiel.bal).filter(func(u: Dictionary) -> bool: return Riese.offen(Riese.von_schicht(Spiel.bal, int(u["schicht"]))))

static func _spalten() -> int:
	return 3 if _felder().size() <= 6 else 6

static func _mitte(i: int) -> Vector2:
	var spalten := _spalten()
	return Vector2(960.0 - FELD.x * spalten * 0.5, 208.0 if spalten > 3 else 300.0) + Vector2((i % spalten + 0.5) * FELD.x, (i / spalten + 0.5) * FELD.y)

func _eingabe(e: InputEvent) -> void:
	if not e is InputEventMouse:
		return
	var p := ((e as InputEventMouse).position - _bild.size * 0.5) / _faktor() + Vector2(960, 540)
	var neu := -1
	for i in _felder().size():
		if Rect2(_mitte(i) - FELD * 0.46, FELD * 0.92).has_point(p):
			neu = i
	if neu != _aktiv:
		_aktiv = neu
		if neu >= 0:
			Klang.spiele_flach("ui_drueber", 1.0, 0.5)
		_zettel_fuellen()
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _aktiv >= 0:
		var id: String = _felder()[_aktiv]["id"]
		if Umbau.hat(Spiel.stand, id):
			Spiel.umbau_waehlen(id)
			Klang.spiele_flach("werkzeug_ziehen")
		elif Umbau.fehlt(Spiel.bal, Spiel.stand, id) == "":
			Spiel.umbauen(id)
		else:
			Klang.spiele_flach("ui_nein")
		_zettel_fuellen.call_deferred()

func _zettel_fuellen() -> void:
	_zettel.visible = _aktiv >= 0
	if _aktiv < 0:
		return
	var u: Dictionary = _felder()[_aktiv]
	var da := _kennt(u)
	var hat := Umbau.hat(Spiel.stand, u["id"])
	_z_name.text = u["name"] if da else "?"
	_z_text.text = u.get("text", "") if da else "Was das wird, sieht man erst weiter unten."
	_z_preis.text = "Gebaut" if hat else "%d Perlmuttknöpfe" % int(u["knoepfe"])
	if hat:
		_z_hinweis.text = "Liegt auf Taste 5." if Umbau.getragen(Spiel.stand, Spiel.profil) == u["id"] else "Klicken: auf Taste 5 legen"
	else:
		var f := Umbau.fehlt(Spiel.bal, Spiel.stand, u["id"])
		_z_hinweis.text = f if f != "" else "Klicken: umbauen"
	_zettel.reset_size()
	var k := _faktor()
	var m := (_mitte(_aktiv) - Vector2(960, 540)) * k + _bild.size * 0.5
	var g := _zettel.size
	var x := m.x + FELD.x * 0.5 * k + 8.0 if (_mitte(_aktiv).x < 960.0 or _spalten() == 3 and _mitte(_aktiv).x < 1100.0) else m.x - FELD.x * 0.5 * k - 8.0 - g.x
	_zettel.position = Vector2(clampf(x, 20.0, _bild.size.x - g.x - 20.0), clampf(m.y - g.y * 0.5, 20.0, _bild.size.y - g.y - 20.0))

func _kennt(u: Dictionary) -> bool:
	return Spiel.stand.tiefste >= int(u["schicht"]) and u["id"] in Umbau.GEBAUT

# ---------- Malen ----------

func _malen() -> void:
	var f := _faktor()
	_bild.draw_texture_rect(_filz, Rect2(Vector2.ZERO, _bild.size), true, Color(0.78, 0.55, 0.92))
	_bild.draw_set_transform(_bild.size * 0.5 - Vector2(960, 540) * f, 0.0, Vector2.ONE * f)
	var alle := _felder()
	for i in alle.size():
		_feld(i, alle[i])

func _feld(i: int, u: Dictionary) -> void:
	var o := _mitte(i)
	var da := _kennt(u)
	var hat := Umbau.hat(Spiel.stand, u["id"])
	var kann := Umbau.fehlt(Spiel.bal, Spiel.stand, u["id"]) == ""
	var g := FELD * (0.455 if i != _aktiv else 0.47)
	if kann:
		g *= 1.0 + 0.012 * sin(_uhr * 4.0)
	var feld := Color("c8924a") if hat else (Color("8c6aa8") if kann else (Color("6a5180") if da else Color("463758")))
	_filzform(_rund(o, g, 26.0), feld, Stil.GARN if da else Color(Stil.GARN, 0.35), 9.0)
	var links := o + Vector2(-66, -26)
	var rechts := o + Vector2(66, -26)
	var eltern: Array = u["aus"]
	_knopf(eltern[0], links, KNOPF, da)
	_knopf(eltern[1], rechts, KNOPF, da)
	var w := 0.10 * sin(_uhr * 5.0) if kann else 0.0
	var plus := Color(Stil.CREME, 1.0 if da else 0.4)
	_bild.draw_line(o + Vector2(0, -26) + Vector2(-11, 0).rotated(w), o + Vector2(0, -26) + Vector2(11, 0).rotated(w), plus, 6.0, true)
	_bild.draw_line(o + Vector2(0, -26) + Vector2(0, -11).rotated(w), o + Vector2(0, -26) + Vector2(0, 11).rotated(w), plus, 6.0, true)
	if da:
		_text(u["name"], o + Vector2(0, 58), 25, Stil.CREME, true)
		if hat:
			_text("Taste 5" if Umbau.getragen(Spiel.stand, Spiel.profil) == u["id"] else "gebaut", o + Vector2(0, 90), 22, Color("fff0c4"), false)
		else:
			_perlen(o + Vector2(0, 86), int(u["knoepfe"]), mini(Spiel.stand.perlmutt, int(u["knoepfe"])))
	else:
		_text("Ab Schicht %d" % int(u["schicht"]), o + Vector2(0, 72), 23, Color(Stil.CREME, 0.62), false)
	if u["id"] == _gebaut and _fest > 0.0: # Fadenkranz springt auf
		var r := (1.0 - _fest) * 190.0 + 40.0
		for k in 18:
			var hin := Vector2.from_angle(k * TAU / 18.0 + _fest)
			_bild.draw_line(o + hin * r, o + hin * (r + 34.0 * _fest), Color(1.0, 0.86, 0.45, _fest), 7.0, true)

func _knopf(id: String, o: Vector2, gr: float, da: bool) -> void:
	if not _bilder.has(id):
		var p := "res://assets/tafel/knoepfe/%s.png" % id
		_bilder[id] = load(p) if ResourceLoader.exists(p) else null
	var t: Texture2D = _bilder[id]
	var hat := Kaeufe.stufe(Spiel.stand, id) > 0 if Spiel.bal.nach_id.has(id) else false
	if t and (da or hat):
		_bild.draw_texture_rect(t, Rect2(o - Vector2.ONE * gr * 0.62, Vector2.ONE * gr * 1.24), false, Color.WHITE if hat else Color(0.5, 0.46, 0.58))
		return
	var form := PackedVector2Array() # Schattenriss mit vier Knopflöchern
	for k in 26:
		form.append(o + Vector2.from_angle(k / 26.0 * TAU) * gr * 0.46)
	_filzform(form, Color("35294a"), Color(Stil.GARN, 0.22), 7.0)
	for k in 4:
		_bild.draw_circle(o + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * 11.0, 5.0, Color("1d1529"))

## So viele Perlmuttknöpfe kostet es. Die schon gefundenen schimmern.
func _perlen(o: Vector2, wie_viele: int, davon: int) -> void:
	for k in wie_viele:
		var p := o + Vector2((k - (wie_viele - 1) * 0.5) * 34.0, 0)
		var da := k < davon
		_bild.draw_circle(p + Vector2(1, 3), 13.5, Color(0, 0, 0, 0.3))
		_bild.draw_circle(p, 13.0, Color("e9e2f4") if da else Color("4a3a5c"))
		if da:
			_bild.draw_arc(p, 9.0, 0.4 + _uhr * 0.7, 2.6 + _uhr * 0.7, 12, Color("a8e6e0"), 3.0, true)
			_bild.draw_arc(p, 9.0, 3.4 + _uhr * 0.7, 5.2 + _uhr * 0.7, 12, Color("f5b9d6"), 3.0, true)
		for q: Vector2 in [Vector2(-3, 0), Vector2(3, 0)]:
			_bild.draw_circle(p + q, 1.8, Color("5a4a70") if da else Color("2c2140"))

static func _rund(o: Vector2, g: Vector2, r: float) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for e in 4:
		var m := o + Vector2((g.x - r) * (1.0 if e in [0, 3] else -1.0), (g.y - r) * (1.0 if e < 2 else -1.0))
		for k in 7:
			aus.append(m + Vector2.from_angle(e * PI * 0.5 + k / 6.0 * PI * 0.5) * r)
	return aus

func _filzform(p: PackedVector2Array, farbe: Color, naht: Color, dick: float) -> void:
	Filzmaler.form(_bild, _filz, p, farbe, naht, dick)

func _text(t: String, o: Vector2, gr: int, farbe: Color, dick: bool) -> void:
	Filzmaler.text(_bild, t, o, gr, farbe, dick, 0.0, Color(0.09, 0.05, 0.13))
