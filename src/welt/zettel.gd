class_name Zettel
extends Sprite3D
## Kleiner Sprechzettel über einem Helfer: klappt auf, wippt, klappt wieder zu. Schaut immer zur Kamera.

const BREIT := 420
const BLEIBT_S := 4.2
const NAH_AB := 4.5                   # ab hier wird er beim Näherkommen kleiner
const OBEN_FREI := 0.13               # so viel vom Bild gehört oben der Anzeige
const SEITE_FREI := Vector2(0.02, 0.89)  # links und rechts, dort stehen Tankglas und Kästen
const UNTEN_FREI := 0.17
const HALB_BREIT := 0.76              # halbe Breite des Papiers in Metern
const SPITZE := 0.77                  # Höhe des Papiers über seinem Ort

var _bild := SubViewport.new()
var _schrift: Label
var _uhr := INF
var _dauer := BLEIBT_S

func _init() -> void:
	_bild.size = Vector2i(BREIT + 40, 230)
	_bild.transparent_bg = true
	_bild.disable_3d = true
	_bild.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_bild)
	var blatt := Blatt.new()
	blatt.size = Vector2(BREIT + 40, 230)
	_bild.add_child(blatt)
	_schrift = Stil.schrift("", 34, Stil.TINTE, true)
	_schrift.position = Vector2(44, 26)
	_schrift.size = Vector2(BREIT - 48, 128)
	_schrift.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_schrift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_schrift.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bild.add_child(_schrift)
	texture = _bild.get_texture()
	pixel_size = 0.0036
	offset = Vector2(0, 100)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	modulate = Color(0.92, 0.9, 0.86)
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	visible = false

func sagen(t: String) -> void:
	_schrift.text = t
	_bild.render_target_update_mode = SubViewport.UPDATE_ONCE
	_uhr = 0.0
	_dauer = BLEIBT_S + t.length() * 0.03
	visible = true

func offen() -> bool:
	return _uhr < _dauer

func folgen(ort: Vector3, dt: float) -> void:
	if not visible:
		return
	_uhr += dt
	position = ort + Vector3.UP * 0.03 * sin(_uhr * 2.6)
	var auf := clampf(_uhr / 0.28, 0.0, 1.0)
	var zu := clampf((_uhr - _dauer) / 0.18, 0.0, 1.0)
	var g := (1.0 - pow(1.0 - auf, 3.0)) * (1.0 + 0.16 * sin(auf * PI)) * (1.0 - zu)
	scale = Vector3(1, 1, 1) * maxf(g * _ausweichen(ort), 0.001)
	if zu >= 1.0:
		visible = false

## Aus der Nähe kleiner und tiefer, damit der Zettel nicht über dem Fortschrittsbalken klebt. Liefert die Größe.
func _ausweichen(ort: Vector3) -> float:
	var k := get_viewport().get_camera_3d()
	if k == null or k.is_position_behind(ort):
		return 1.0
	var g := clampf(ort.distance_to(k.global_position) / NAH_AB, 0.4, 1.0)
	var hoch := k.global_basis.y
	var frei := get_viewport().get_visible_rect().size.y * OBEN_FREI
	var spitze := k.unproject_position(position + hoch * SPITZE * g).y
	var je_meter := maxf(spitze - k.unproject_position(position + hoch * (SPITZE * g + 1.0)).y, 1.0)
	position -= hoch * clampf((frei - spitze) / je_meter, 0.0, 0.7)
	# seitlich und unten hereinrücken, nie unter der Anzeige verschwinden. Reicht das nicht, bleibt er lieber weg.
	var bild := get_viewport().get_visible_rect().size
	var mitte := k.unproject_position(position + hoch * SPITZE * 0.55 * g)
	var halb := HALB_BREIT * g * je_meter
	var quer := maxf(bild.x * SEITE_FREI.x + halb - mitte.x, 0.0) - maxf(mitte.x + halb - bild.x * SEITE_FREI.y, 0.0)
	var auf := maxf(mitte.y + SPITZE * 0.6 * g * je_meter - bild.y * (1.0 - UNTEN_FREI), 0.0)
	var weit := Vector2(quer, auf).length() / je_meter
	position += k.global_basis.x * quer / je_meter + hoch * auf / je_meter
	return g * (1.0 - smoothstep(1.3, 1.7, weit))

## Das Papier: schief geschnitten, Stecknadelschatten, unten der Zipfel zum Sprecher.
class Blatt extends Control:
	func _draw() -> void:
		var b := size.x
		var rand := PackedVector2Array([Vector2(24, 18), Vector2(b * 0.5, 12), Vector2(b - 22, 20), Vector2(b - 28, 150), Vector2(b * 0.5 + 34, 156), Vector2(b * 0.5 + 2, 214), Vector2(b * 0.5 - 10, 157), Vector2(28, 160)])
		var schatten := PackedVector2Array()
		for p in rand:
			schatten.append(p + Vector2(5, 8))
		draw_colored_polygon(schatten, Color(0.1, 0.04, 0.02, 0.35))
		draw_colored_polygon(rand, Color("f8ecd2"))
		rand.append(rand[0])
		draw_polyline(rand, Color("c9a877"), 3.0, true)
		for y: float in [58.0, 92.0, 126.0]:
			draw_line(Vector2(40, y), Vector2(b - 40, y + 1), Color(0.55, 0.72, 0.74, 0.25), 2.0, true)
