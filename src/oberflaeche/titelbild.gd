class_name Titelbild
extends Control
## Das fertig gerechnete Bild hinter Hauptmenü und Ladebalken. Eine einzige Fläche statt der ganzen 3D-Welt:
## Es wiegt sich ganz langsam, die vordersten Haare (falls es die Ebene gibt) etwas stärker.

const BILD := "res://assets/texturen/titelbild.webp"
const VORN := "res://assets/texturen/titelbild_vorn.webp"
const SCHRIFTZUG := "res://assets/texturen/schriftzug.webp"
const SCHRIFTZUG_ORT := Rect2(75, 60, 750, 141.5)
const LUFT := 0.018 # so viel ist das Bild größer als der Bildschirm, damit beim Wiegen kein Rand zu sehen ist

static var _uhr := 0.0 # läuft vom Menü in den Ladebildschirm weiter, damit nichts springt
var _ebenen: Array[TextureRect] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	var grund := ColorRect.new()
	grund.color = Stil.FILZ
	grund.set_anchors_preset(PRESET_FULL_RECT)
	grund.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(grund)
	for pfad: String in [BILD, VORN]:
		if ResourceLoader.exists(pfad):
			var r := TextureRect.new()
			r.texture = load(pfad)
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			r.mouse_filter = MOUSE_FILTER_IGNORE
			add_child(r)
			_ebenen.append(r)
	_process(0.0)

func _process(dt: float) -> void:
	_uhr += minf(dt, 0.1)
	for i in _ebenen.size():
		var kraft := 0.35 if i == 0 else 1.0
		var weg := Vector2(sin(_uhr * 0.21), sin(_uhr * 0.16 + 1.0) * 0.6) * kraft
		_ebenen[i].size = size * (1.0 + 2.0 * LUFT)
		_ebenen[i].position = size * LUFT * (weg - Vector2.ONE)

## Der Name des Spiels mit weichem Schlagschatten, liegt über allem anderen.
static func schriftzug() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	for schatten: bool in [true, false]:
		var t := TextureRect.new()
		t.texture = load(SCHRIFTZUG)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.position = SCHRIFTZUG_ORT.position + (Vector2(5, 9) if schatten else Vector2.ZERO)
		t.size = SCHRIFTZUG_ORT.size
		if schatten:
			t.modulate = Color(0.03, 0.08, 0.09, 0.5)
		c.add_child(t)
	return c
