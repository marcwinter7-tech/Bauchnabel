class_name Kartenblatt
extends Control
## Die Schatzkarte unten links: krakelige Umrisse der Dünen, ein kleiner Trichter zur Orientierung und das Kreuz.
## Wer nur ein Stück hat, sieht auch nur dieses.

const GROSS := 270.0
const PAPIER := Color("ecd9ad")
const TINTE := Color("5a3a22")
const RASTER := 26
const RISSE := [0.0, 0.36, 0.66, 1.0]  # wo die drei Stücke getrennt sind

var welt: Welt
var _karte: Schatzkarte
var _linien := PackedVector2Array()
var _trichter := PackedVector2Array()
var _da := 0.0
var _uhr := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(GROSS, GROSS)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func zeigen(k: Schatzkarte, dt: float) -> void:
	if k != _karte:
		_karte = k
		if k:
			k.geaendert.connect(_neu)
			_neu()
	var soll := k != null and k.gefunden() > 0
	_da = move_toward(_da, 1.0 if soll else 0.0, dt * 3.0)
	visible = _da > 0.0
	if not visible:
		return
	_uhr += dt
	pivot_offset = Vector2(0, GROSS)
	rotation = -0.05 + 0.4 * pow(1.0 - _da, 2.0) + sin(_uhr * 1.1) * 0.008
	scale = Vector2.ONE * (0.6 + 0.4 * _da)

## Höhenlinien aus der Landschaft, einmal gezeichnet, wenn sich etwas ändert
func _neu() -> void:
	_linien.clear()
	_trichter.clear()
	if _karte == null or welt.schichtwelt == null:
		return
	var h := PackedFloat32Array()
	var tief := INF
	var hoch := -INF
	for z in RASTER + 1:
		for x in RASTER + 1:
			var p := _welt(Vector2(x, z) / RASTER)
			var v := welt.gelaende.hoehe(p.x, p.y)
			h.append(v)
			if p.length() < Masse.rand - 1.0:
				tief = minf(tief, v)
				hoch = maxf(hoch, v)
	for stufe: float in [0.3, 0.55, 0.78]:
		var s := lerpf(tief, hoch, stufe)
		for z in RASTER:
			for x in RASTER:
				if _welt(Vector2(x + 0.5, z + 0.5) / RASTER).length() > Masse.rand - 1.5:
					continue
				var e := [h[z * (RASTER + 1) + x], h[z * (RASTER + 1) + x + 1], h[(z + 1) * (RASTER + 1) + x + 1], h[(z + 1) * (RASTER + 1) + x]]
				var ecken := [Vector2(x, z), Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2(x, z + 1)]
				var schnitt := PackedVector2Array()
				for i in 4:
					var a: float = e[i]
					var b: float = e[(i + 1) % 4]
					if (a < s) != (b < s):
						schnitt.append((ecken[i] as Vector2).lerp(ecken[(i + 1) % 4], (s - a) / (b - a)) / RASTER)
				if schnitt.size() >= 2:
					_linien.append(_krakel(schnitt[0]))
					_linien.append(_krakel(schnitt[1]))
	for t in welt.schichtwelt.trichter.liste:
		_trichter.append(_blatt(Vector2(t.x, t.z)))
	queue_redraw()

static func _welt(q: Vector2) -> Vector2:
	return (q - Vector2(0.5, 0.5)) * 2.0 * Masse.rand

static func _blatt(p: Vector2) -> Vector2:
	return p / (2.0 * Masse.rand) + Vector2(0.5, 0.5)

static func _krakel(q: Vector2) -> Vector2:
	return q + Vector2(sin(q.y * 61.0 + q.x * 23.0), cos(q.x * 57.0 - q.y * 19.0)) * 0.006

static func _riss(k: int, y: float) -> float:
	if k == 0 or k == 3:
		return RISSE[k]
	return RISSE[k] + 0.018 * sin(y * 31.0 + k) + 0.012 * sin(y * 77.0)

func _stueck(q: Vector2) -> int:
	for k in 3:
		if q.x < _riss(k + 1, q.y):
			return k
	return 2

func _draw() -> void:
	if _karte == null:
		return
	for k in 3:
		if not _karte.sehe_ich(k):
			continue
		var rand := PackedVector2Array()
		for i in 21:
			rand.append(Vector2(_riss(k, i / 20.0), i / 20.0))
		for i in 21:
			rand.append(Vector2(_riss(k + 1, 1.0 - i / 20.0), 1.0 - i / 20.0))
		var schatten := PackedVector2Array()
		for i in rand.size():
			rand[i] = rand[i] * GROSS
			schatten.append(rand[i] + Vector2(4, 6))
		draw_colored_polygon(schatten, Color(0.1, 0.04, 0.02, 0.35))
		draw_colored_polygon(rand, PAPIER)
		rand.append(rand[0])
		draw_polyline(rand, Color(TINTE, 0.55), 2.0, true)
	var kreis := PackedVector2Array()
	for i in 49:
		var a := i * TAU / 48.0
		kreis.append(_krakel(Vector2(0.5, 0.5) + Vector2(cos(a), sin(a)) * 0.455))
	for i in 48:
		_strich(kreis[i], kreis[i + 1], TINTE, 3.0)
	for i in range(0, _linien.size(), 2):
		_strich(_linien[i], _linien[i + 1], Color(TINTE, 0.6), 1.8)
	for t in _trichter:
		if _karte.sehe_ich(_stueck(t)):
			var o := t * GROSS
			draw_polyline(PackedVector2Array([o + Vector2(-9, -8), o + Vector2(9, -8), o + Vector2(2, 4), o + Vector2(2, 11), o + Vector2(-2, 11), o + Vector2(-2, 4), o + Vector2(-9, -8)]), TINTE, 2.5, true)
	if _karte.kreuz.is_finite():
		var q := _blatt(_karte.kreuz)
		if _karte.sehe_ich(_stueck(q)):
			var o := q * GROSS
			for d: Array in [[Vector2(-12, -10), Vector2(11, 12)], [Vector2(12, -11), Vector2(-11, 10)]]:
				draw_line(o + d[0], o + d[1], Color("c22f1d"), 6.0, true)

func _strich(a: Vector2, b: Vector2, farbe: Color, dicke: float) -> void:
	if _karte.sehe_ich(_stueck(a)) and _karte.sehe_ich(_stueck(b)):
		draw_line(a * GROSS, b * GROSS, farbe, dicke, true)

## Ein Fetzen Papier für die Welt: ausgerissener Rand, ein paar Striche
static func papier(k: int) -> ImageTexture:
	var b := Image.create(128, 102, false, Image.FORMAT_RGBA8)
	var r := FastNoiseLite.new()
	r.seed = 40 + k
	r.frequency = 0.03
	for y in 102:
		for x in 128:
			var am_rand := minf(minf(x, 127 - x), minf(y, 101 - y)) + r.get_noise_2d(x * 2.0, y * 2.0) * 9.0
			var linie := absf(r.get_noise_2d(x + 300.0, y)) < 0.028
			var c := PAPIER.lerp(TINTE, 0.75 if linie else clampf(0.35 - am_rand * 0.05, 0.0, 0.35))
			b.set_pixel(x, y, Color(c, 1.0 if am_rand > 4.0 else 0.0))
	return ImageTexture.create_from_image(b)

## Das Kreuz am Boden, mit rauen Rändern wie aus Kreide
static func kreuz_bild() -> ImageTexture:
	var n := 128
	var b := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var r := FastNoiseLite.new()
	r.frequency = 0.06
	for y in n:
		for x in n:
			var p := Vector2(x, y) / n * 2.0 - Vector2.ONE
			var d := minf(absf(p.x - p.y), absf(p.x + p.y)) * 0.707
			var kante := 0.13 + 0.05 * r.get_noise_2d(x, y)
			var a := smoothstep(kante, kante - 0.05, d) * smoothstep(0.98, 0.9, p.length()) * (0.8 + 0.4 * r.get_noise_2d(x * 3.0, y * 3.0))
			b.set_pixel(x, y, Color(0.85, 0.13, 0.07, clampf(a, 0.0, 1.0)))
	b.generate_mipmaps()
	return ImageTexture.create_from_image(b)
