class_name Nieswurztafel
extends CanvasLayer
## Der Nieswurz als Stickbild: drei Triebe, 24 Blüten, bezahlt mit Hatschis. Knospen, die noch schlafen, blühen mit späteren Schichten.

const REIHE := 91.0
const FUSS := Vector2(960, 990)
const STAMM := Vector2(960, 905)
const AESTE := {"wurzel": -1.0, "bluete": 0.0, "samen": 1.0}
const TITEL := {"wurzel": "Starthilfe", "bluete": "Können", "samen": "Überraschungen"}
const R := 38.0

const HELL := 1.75
const STIEL := Color("4d8a4a")
const STIEL_HELL := Color("8fc46a")
const BLATT := Color("3c7a45")

var _bild: Control
var _zettel: Filzstueck
var _z_name: Label
var _z_text: Label
var _z_preis: Label
var _z_hinweis: Label
var _kopf: Label
var _unter: Label
var _punkte: Dictionary = {}           # Kennung -> Ort
var _knoten: Dictionary = {}           # Kennung -> Eintrag
var _aktiv := ""
var _uhr := 0.0
var _auf: Dictionary = {}              # Kennung -> 0..1, gerade aufgeblüht
var _filz: Texture2D

func _ready() -> void:
	layer = 20
	visible = false
	set_process(false)
	_filz = load("res://assets/tafel/filz.png")
	var grund := ColorRect.new()
	grund.color = Color("0f363c")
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
	var links := Filzstueck.neu(Color("164e57"), 24.0, Vector4(30, 14, 34, 18))
	links.position = Vector2(34, 30)
	links.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(links)
	var v := VBoxContainer.new()
	links.add_child(v)
	v.add_child(Stil.schrift("Nieswurz", 38, Stil.CREME, true))
	_unter = Stil.schrift("", 24, Color("f2c79a"))
	v.add_child(_unter)
	var rechts := Filzstueck.neu(Color("2f7f78"), 24.0, Vector4(34, 14, 34, 20))
	rechts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	rechts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	rechts.offset_right = -34; rechts.offset_left = -34; rechts.offset_top = 30
	rechts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rechts)
	_kopf = Stil.schrift("", 44, Color("d8fff4"), true)
	rechts.add_child(_kopf)
	_zettel = Filzstueck.neu(Color("efe0c2"), 22.0, Vector4(30, 24, 30, 26), Color("3c7a45"))
	_zettel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_zettel)
	var z := VBoxContainer.new()
	z.custom_minimum_size.x = 350
	z.add_theme_constant_override("separation", 6)
	_zettel.add_child(z)
	_z_name = Stil.schrift("", 34, Stil.TINTE, true)
	_z_text = Stil.schrift("", 22, Color("55321f"))
	_z_preis = Stil.schrift("", 30, Color("1f7a70"), true)
	_z_hinweis = Stil.schrift("", 20, Color("6f4a34"))
	for l: Label in [_z_name, _z_text, _z_preis, _z_hinweis]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		z.add_child(l)
	_zettel.visible = false
	var zahl := {"wurzel": 0, "bluete": 0, "samen": 0}
	for k: Dictionary in Spiel.bal.roh["nieswurz"]["knoten"]:
		var i: int = zahl[k["ast"]]
		zahl[k["ast"]] = i + 1
		_knoten[k["id"]] = k
		_punkte[k["id"]] = _ort(k["ast"], i)
	Spiel.nieswurz_gewachsen.connect(func(id: String) -> void:
		_auf[id] = 0.0
		_auffrischen())

static func _ort(ast: String, i: int) -> Vector2:
	var s: float = AESTE[ast]
	if s == 0.0:
		return Vector2(960 + 26.0 * sin(i * 1.25 + 0.6), 800 - i * REIHE)
	return Vector2(960 + s * (300.0 + 34.0 * i + 24.0 * sin(i * 1.6)), 815 - i * (REIHE - 5.0))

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
	_aktiv = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu")
	get_viewport().disable_3d = false

func _exit_tree() -> void:
	if visible and get_viewport():
		get_viewport().disable_3d = false

func _auffrischen() -> void:
	var st := Spiel.stand
	_kopf.text = "%d Hatschi%s" % [st.hatschi_frei, "" if st.hatschi_frei == 1 else "s"]
	_unter.text = "Für immer +%d %% Geld, auch für ausgegebene" % roundi((Nieser.geldbonus(Spiel.bal, st) - 1.0) * 100.0)
	_bild.queue_redraw()

func _process(dt: float) -> void:
	_uhr += dt
	for id: String in _auf:
		_auf[id] = minf(1.0, float(_auf[id]) + dt / 0.7)
	_bild.queue_redraw()

func _faktor() -> float:
	return minf(_bild.size.x / 1920.0, _bild.size.y / 1080.0)

func _eingabe(e: InputEvent) -> void:
	if e is InputEventMouse:
		var p := ((e as InputEventMouse).position - _bild.size * 0.5) / _faktor() + Vector2(960, 540)
		var neu := ""
		for id: String in _punkte:
			if (_punkte[id] as Vector2).distance_to(p) < R * 1.5:
				neu = id
		if neu != _aktiv:
			_aktiv = neu
			if neu != "":
				Klang.spiele_flach("ui_drueber", 1.0, 0.5)
			_zettel_fuellen()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _aktiv != "":
			if Nieser.kaufbar(Spiel.bal, Spiel.stand, _aktiv):
				Spiel.nieswurz_kaufen(_aktiv)
				Klang.spiele_flach("wurzel_waechst")
			else:
				Klang.spiele_flach("ui_nein")
			_zettel_fuellen.call_deferred()

func _zettel_fuellen() -> void:
	_zettel.visible = _aktiv != ""
	if _aktiv == "":
		return
	var k: Dictionary = _knoten[_aktiv]
	var st := Spiel.stand
	_z_name.text = k["name"]
	_z_text.text = k["text"]
	var hat := Nieser.hat(st, _aktiv)
	_z_preis.text = "Blüht" if hat else "%d Hatschis" % int(k["preis"])
	var v := Nieser.davor(Spiel.bal, _aktiv)
	if hat:
		_z_hinweis.text = "Bleibt für immer."
	elif _aktiv not in Nieser.BLUEHT:
		_z_hinweis.text = "Diese Knospe schläft noch. Sie wacht mit tieferen Schichten auf."
	elif v != "" and not Nieser.hat(st, v):
		_z_hinweis.text = "Erst muss „%s“ blühen." % _knoten[v]["name"]
	elif st.hatschi_frei < int(k["preis"]):
		_z_hinweis.text = "Es fehlen noch %d. Der nächste Große Nieser bringt neue." % (int(k["preis"]) - st.hatschi_frei)
	else:
		_z_hinweis.text = "Klicken: gießen"
	_zettel.reset_size()
	var f := _faktor()
	var p := ((_punkte[_aktiv] as Vector2) - Vector2(960, 540)) * f + _bild.size * 0.5
	var g := _zettel.size
	var x := p.x + 62.0 if AESTE[k["ast"]] < 0.5 else p.x - 62.0 - g.x
	_zettel.position = Vector2(clampf(x, 20.0, _bild.size.x - g.x - 20.0), clampf(p.y - g.y * 0.4, 130.0, _bild.size.y - g.y - 20.0))

# ---------- Malen ----------

func _malen() -> void:
	var f := _faktor()
	_bild.draw_texture_rect(_filz, Rect2(Vector2.ZERO, _bild.size), true, Color(0.17, 0.62, 0.66))
	_bild.draw_set_transform(_bild.size * 0.5 - Vector2(960, 540) * f, 0.0, Vector2.ONE * f)
	_schein()
	for ast: String in AESTE:
		_trieb(ast)
	_topf()
	for id: String in _punkte:
		_bluete(id)
	for ast: String in AESTE:
		var o := {"wurzel": Vector2(560, 936), "bluete": Vector2(960, 996), "samen": Vector2(1360, 936)}[ast] as Vector2
		_text(TITEL[ast], o, 30 if ast != "bluete" else 26, Color(Stil.GARN, 0.95), true)

func _filzform(p: PackedVector2Array, farbe: Color, naht := Color.TRANSPARENT, dick := 6.0) -> void:
	var tr := PackedVector2Array()
	for q in p:
		tr.append(q + Vector2(3, 7))
	_bild.draw_colored_polygon(tr, Color(0.02, 0.05, 0.05, 0.35))
	var uv := PackedVector2Array()
	for q in p:
		uv.append(q / 420.0)
	_bild.draw_colored_polygon(p, Color(farbe.r * HELL, farbe.g * HELL, farbe.b * HELL, farbe.a), uv, _filz) # der Filz selbst ist mittelgrau
	_bild.draw_polyline(p + PackedVector2Array([p[0]]), farbe.darkened(0.35), 1.6, true)
	if naht.a > 0.0:
		var m := Vector2.ZERO
		for q in p: m += q
		m /= p.size()
		var innen := PackedVector2Array()
		for q in p: innen.append(m + (q - m) * (1.0 - dick / maxf(1.0, (q - m).length())))
		_stiche(innen, naht)

func _stiche(form: PackedVector2Array, farbe: Color) -> void:
	var zu := form + PackedVector2Array([form[0]])
	var rest := 0.0
	for i in zu.size() - 1:
		var l := zu[i].distance_to(zu[i + 1])
		var r := (zu[i + 1] - zu[i]) / maxf(l, 0.001)
		var s := rest
		while s < l:
			_bild.draw_line(zu[i] + r * s, zu[i] + r * minf(l, s + 7.0), farbe, 2.6, true)
			s += 12.0
		rest = s - l

## Heller runder Filzfleck hinter der Pflanze, wie eine Lampe von oben
func _schein() -> void:
	for k in 7:
		var form := PackedVector2Array()
		for i in 48:
			form.append(Vector2(960, 560) + Vector2.from_angle(i / 48.0 * TAU) * Vector2(860 - k * 95, 560 - k * 62))
		_bild.draw_colored_polygon(form, Color(0.45, 1.0, 0.92, 0.035))

func _topf() -> void:
	var o := FUSS
	_filzform(PackedVector2Array([o + Vector2(-120, -62), o + Vector2(120, -62), o + Vector2(98, 78), o + Vector2(-98, 78)]), Color("c9743a"), Stil.GARN, 9.0)
	_filzform(PackedVector2Array([o + Vector2(-136, -92), o + Vector2(136, -92), o + Vector2(136, -52), o + Vector2(-136, -52)]), Color("e0914a"), Color("7a2f1c"), 7.0)

func _trieb(ast: String) -> void:
	var p: Array[Vector2] = [Vector2(960, 900)]
	if AESTE[ast] != 0.0:
		p.append(Vector2(960 + AESTE[ast] * 150.0, 868))
	for i in 8:
		p.append(_ort(ast, i))
	var kurve := Curve2D.new()
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) * 0.18
		kurve.add_point(p[i], -t, t)
	var linie := kurve.get_baked_points()
	var bis := 0 # so weit ist der Trieb lebendig
	for i in 8:
		if Nieser.hat(Spiel.stand, _id_bei(ast, i)):
			bis = i + 1
	_bild.draw_polyline(_verschoben(linie, Vector2(3, 6)), Color(0.02, 0.05, 0.05, 0.35), 13.0, true)
	_bild.draw_polyline(linie, Color("2c5a40"), 12.0, true)
	if bis > 0 or AESTE[ast] == 0.0:
		var ende := kurve.get_closest_offset(_ort(ast, maxi(0, bis - 1)))
		var stueck := PackedVector2Array()
		for i in 60:
			stueck.append(kurve.sample_baked(ende * i / 59.0))
		_bild.draw_polyline(stueck, STIEL, 12.0, true)
		_bild.draw_polyline(stueck, STIEL_HELL, 3.0, true)
	for i in 7: # Blätter zwischen den Blüten
		var a := _ort(ast, i).lerp(_ort(ast, i + 1), 0.5)
		var s := 1.0 if i % 2 == 0 else -1.0
		_blatt(a, s, i < bis)

func _verschoben(p: PackedVector2Array, um: Vector2) -> PackedVector2Array:
	var aus := PackedVector2Array()
	for q in p: aus.append(q + um)
	return aus

func _blatt(o: Vector2, s: float, lebt: bool) -> void:
	var form := PackedVector2Array()
	var w := -0.45 * s + (0.0 if s > 0.0 else PI) + 0.05 * sin(_uhr * 1.1 + o.y)
	for i in 14:
		var t := i / 13.0
		form.append(o + Vector2(t * 46.0, -13.0 * sin(t * PI)).rotated(w))
	for i in range(12, 0, -1):
		var t := i / 13.0
		form.append(o + Vector2(t * 46.0, 13.0 * sin(t * PI)).rotated(w))
	_filzform(form, BLATT.lightened(0.12) if lebt else Color("27503d"))
	_bild.draw_line(o + Vector2(5, 0).rotated(w), o + Vector2(39, 0).rotated(w), STIEL_HELL if lebt else Color("37664b"), 2.0, true)

func _id_bei(ast: String, i: int) -> String:
	var n := 0
	for id: String in _knoten:
		if _knoten[id]["ast"] == ast:
			if n == i:
				return id
			n += 1
	return ""

func _bluete(id: String) -> void:
	var o: Vector2 = _punkte[id]
	var st := Spiel.stand
	var hat := Nieser.hat(st, id)
	var kann := Nieser.kaufbar(Spiel.bal, st, id)
	var wach := id in Nieser.BLUEHT
	var t := _uhr + o.x * 0.01
	var gross := 1.0 + (0.10 if id == _aktiv else 0.0) + (0.05 * sin(t * 4.0) if kann else 0.0)
	var ast: String = _knoten[id]["ast"]
	if hat:
		var auf: float = _auf.get(id, 1.0)
		var e := 1.0 + 0.35 * sin(auf * PI) if auf < 1.0 else 1.0
		var w := 0.06 * sin(t * 1.3)
		for lage in 2:
			for k in 6:
				_blatt_rund(o, (k + 0.5 * lage) * TAU / 6.0 + w, (R * (1.42 - 0.42 * lage)) * auf * e * gross, Color("f3a3b4") if lage == 0 else Color("ffd0d6"))
		_scheibe(o, R * 0.42 * gross, Color("f2b63c"), Color("9a5a14"))
	else:
		var farbe := Color("5c9a52") if kann else (Color("3f7049") if wach else Color("37684f"))
		if kann:
			for k in 3:
				_bild.draw_circle(o, R * (1.75 - 0.2 * k) * gross, Color(0.62, 1.0, 0.88, 0.07))
			for k in 5:
				_blatt_rund(o, k * TAU / 5.0 - 0.3, R * 1.12 * gross, Color("e58ba0"))
		_scheibe(o, R * (0.86 if wach else 0.66) * gross, farbe, STIEL_HELL if wach else Color("3f6b56"))
		if wach:
			_text(str(int(_knoten[id]["preis"])), o + Vector2(0, 9), 26, Color("f4ffe9") if kann else Color("b9d3ab"), true)
	var neben: float = {"wurzel": -1.0, "bluete": 1.0, "samen": 1.0}[ast]
	_text(_knoten[id]["name"], o + Vector2(neben * (R + 22.0), 8), 22, Stil.CREME if hat or kann else Color(Stil.CREME, 0.8 if wach else 0.55), false, neben)

func _blatt_rund(o: Vector2, w: float, lang: float, farbe: Color) -> void:
	if lang < 3.0:
		return
	var form := PackedVector2Array()
	for i in 13:
		var a := i / 12.0 * TAU
		form.append(o + Vector2(lang * (0.56 + 0.44 * cos(a)), lang * 0.30 * sin(a)).rotated(w))
	_filzform(form, farbe)

func _scheibe(o: Vector2, r: float, farbe: Color, naht: Color) -> void:
	var form := PackedVector2Array()
	for i in 26:
		form.append(o + Vector2.from_angle(i / 26.0 * TAU) * r)
	_filzform(form, farbe, naht, 6.5)

## seite: -1 rechtsbündig links daneben, 0 mittig, 1 linksbündig
func _text(t: String, o: Vector2, gr: int, farbe: Color, dick: bool, seite := 0.0) -> void:
	var s := Stil.anzeige() if dick else Stil.text()
	var b := s.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var x := o.x - b * 0.5 if seite == 0.0 else (o.x - b if seite < 0.0 else o.x)
	_bild.draw_string_outline(s, Vector2(x, o.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(0.03, 0.12, 0.13, 0.8 * farbe.a))
	_bild.draw_string(s, Vector2(x, o.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe)
