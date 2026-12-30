class_name Filzstueck
extends PanelContainer
## Ein Schild aus echtem Filz (Textur aus Blender) mit Garnnaht. Inhalt einfach als Kind einhängen.

const RAND := 26.0
var farbe := Color("164e57"): set = _farbe_setzen
var radius := 20.0
var naht := Color("f2c36b")
var naht_abstand := 9.0
var _flaeche: Control
var _naht: Control
var _mat: ShaderMaterial
static var _filz: Texture2D
static var _stich: Texture2D

static func neu(f: Color, r := 20.0, innen := Vector4(24, 14, 24, 16), garn := Color("f2c36b")) -> Filzstueck:
	var s := Filzstueck.new()
	s.farbe = f
	s.radius = r
	s.naht = garn
	var b := StyleBoxEmpty.new()
	b.content_margin_left = innen.x; b.content_margin_top = innen.y
	b.content_margin_right = innen.z; b.content_margin_bottom = innen.w
	s.add_theme_stylebox_override("panel", b)
	return s

func _init() -> void:
	if _filz == null:
		_filz = load("res://assets/tafel/filz.png")
		_stich = load("res://assets/tafel/stich.png")
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/oberflaeche/filzstueck.gdshader")
	_flaeche = Control.new()
	_flaeche.material = _mat
	_flaeche.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_flaeche.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_naht = Control.new()
	_naht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_naht.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_flaeche, false, Node.INTERNAL_MODE_FRONT)
	add_child(_naht, false, Node.INTERNAL_MODE_FRONT)
	_flaeche.draw.connect(_male_flaeche)
	_naht.draw.connect(_male_naht)
	resized.connect(func() -> void:
		_flaeche.queue_redraw(); _naht.queue_redraw())

func _farbe_setzen(f: Color) -> void:
	farbe = f
	if _mat:
		_mat.set_shader_parameter("farbe", f)

func _male_flaeche() -> void:
	var g := size + Vector2(RAND, RAND) * 2.0
	_mat.set_shader_parameter("groesse", g)
	_mat.set_shader_parameter("rand", RAND)
	_mat.set_shader_parameter("radius", minf(radius, minf(size.x, size.y) * 0.5))
	_flaeche.draw_texture_rect(_filz, Rect2(-_flaeche.position - Vector2(RAND, RAND), g), false)

func _male_naht() -> void:
	if naht.a <= 0.0:
		return
	var r := Rect2(-_naht.position, size).grow(-naht_abstand)
	if r.size.x < 30.0 or r.size.y < 16.0:
		return
	naht_ziehen(_naht, Filzkasten.form(r, maxf(5.0, radius - naht_abstand)), naht)

## Gleichmäßige Stiche rund um ein geschlossenes Vieleck
static func naht_ziehen(ziel: CanvasItem, form: PackedVector2Array, f: Color, laenge := 13.0, dick := 5.6) -> void:
	form.append(form[0])
	var umfang := 0.0
	for i in form.size() - 1:
		umfang += form[i].distance_to(form[i + 1])
	var schritt := umfang / maxf(1.0, roundf(umfang / (laenge * 1.42)))
	var bis := schritt * 0.5
	for i in form.size() - 1:
		var l := form[i].distance_to(form[i + 1])
		while bis < l:
			var p := form[i].lerp(form[i + 1], bis / l)
			var w := (form[i + 1] - form[i]).angle()
			ziel.draw_set_transform(p + Vector2(0.8, 1.8), w)
			ziel.draw_texture_rect(_stich, Rect2(-laenge * 0.64, -dick * 0.6, laenge * 1.28, dick * 1.2), false, Color(0, 0, 0, 0.35 * f.a))
			ziel.draw_set_transform(p, w)
			ziel.draw_texture_rect(_stich, Rect2(-laenge * 0.64, -dick * 0.6, laenge * 1.28, dick * 1.2), false, f)
			bis += schritt
		bis -= l
	ziel.draw_set_transform(Vector2.ZERO)
