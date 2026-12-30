class_name TitelFusseln
extends Node2D
## Alles, was im Titelbild durch die Luft fliegt: treibende Fusseln, Staub im Licht, der Strom in den Sauger
## und die Fusseln, die Bruno dem Zuschauer ins Gesicht pustet. Ein Knoten zeichnet alles auf einmal.

enum {TREIBT, STROM, PUSTE, FETZEN}
const ARTEN := 6
const HOECHSTENS := 110

var bild: Texture2D
var ziel := Vector2.ZERO       # Düse
var nase := Vector2.ZERO
var sog := 0.0
var _f: Array[Dictionary] = []
var _staub: Array[Dictionary] = []
var _punkt: Texture2D
var _strom_uhr := 0.0

func _ready() -> void:
	_punkt = Titelbild._punkt(Color.WHITE, 32)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 13:
		_neu(TREIBT, Vector2(randf_range(-900, 900), randf_range(-420, 480)), randf_range(9, 26))
	for i in 40:
		_staub.append({"o": Vector2(randf_range(-960, 960), randf_range(-540, 540)), "g": randf_range(1.6, 4.2), "p": randf() * TAU})
	for i in 14: # beim ersten Bild läuft der Strom schon
		_strom(randf())

func _neu(art: int, ort: Vector2, gr: float) -> Dictionary:
	if _f.size() >= HOECHSTENS:
		_f.pop_front()
	var d := {"art": art, "o": ort, "v": Vector2.ZERO, "g": gr, "n": randi() % ARTEN, "w": randf() * TAU, "dw": randf_range(-1.4, 1.4), "t": 0.0, "d": 1.0, "s": ort, "p": randf() * TAU}
	_f.append(d)
	return d

func _strom(t := 0.0) -> void:
	var d := _neu(STROM, Vector2(randf_range(-520, -150), randf_range(330, 470)), randf_range(13, 34))
	d["d"] = randf_range(1.7, 2.9)
	d["t"] = t

func pusten() -> void:
	for i in 14:
		var d := _neu(PUSTE, nase, randf_range(38, 115))
		var a := randf_range(0.15, PI - 0.15)
		d["v"] = Vector2(cos(a) * 640.0 - 160.0, sin(a) * 430.0 + 40.0)
		d["t"] = -i * 0.07
		d["d"] = randf_range(1.5, 2.4)

func spritzen(ort: Vector2, anzahl: int) -> void:
	for i in anzahl:
		var d := _neu(FETZEN, ort, randf_range(8, 19))
		d["v"] = Vector2.from_angle(randf() * TAU) * randf_range(120, 330) - Vector2(0, 80)
		d["d"] = randf_range(0.9, 1.5)

func stupsen(ort: Vector2) -> bool:
	for d in _f:
		if d["art"] in [TREIBT, STROM] and ort.distance_to(d["o"]) < d["g"] + 16.0:
			spritzen(d["o"], 6)
			d["t"] = 0.0
			d["o"] = Vector2(randf_range(-900, 900), 600)
			d["s"] = Vector2(randf_range(-520, -150), randf_range(330, 470))
			d["v"] = Vector2.ZERO
			return true
	return false

## Gibt zurück, wie viele Fusseln gerade in der Düse verschwunden sind.
func schritt(dt: float, uhr: float, boe: float, maus: Vector2, druck: Vector2) -> int:
	var geschluckt := 0
	_strom_uhr -= dt
	if _strom_uhr <= 0.0:
		_strom_uhr = randf_range(0.09, 0.22) * (1.0 - 0.6 * sog)
		_strom()
	for i in range(_f.size() - 1, -1, -1):
		var d := _f[i]
		d["w"] += d["dw"] * dt * (1.0 + 4.0 * boe)
		d["t"] += dt / d["d"]
		match int(d["art"]):
			TREIBT:
				var v: Vector2 = d["v"]
				var schub: Vector2 = Vector2(sin(uhr * 0.5 + d["p"]) * 9.0 - 5.0, cos(uhr * 0.37 + d["p"] * 1.7) * 8.0) + Vector2(-190, 60) * boe * (0.5 + d["g"] / 26.0)
				var ab := (d["o"] as Vector2).distance_to(maus)
				if ab < 150.0:
					schub += (druck * 0.35).limit_length(420.0) * (1.0 - ab / 150.0)
				schub += (ziel - d["o"]).normalized() * 900.0 * sog
				v = v.lerp(schub, 1.0 - exp(-dt * 1.8))
				d["v"] = v
				d["o"] += v * dt
				if d["o"].x < -1020: d["o"].x = 1015.0
				elif d["o"].x > 1020: d["o"].x = -1015.0
				if d["o"].y < -590: d["o"].y = 585.0
				elif d["o"].y > 590: d["o"].y = -585.0
				if d["o"].distance_to(ziel) < 46.0:
					geschluckt += 1
					d["o"] = Vector2(1010, randf_range(-400, 300))
			STROM:
				var t := clampf(d["t"], 0.0, 1.0)
				var e := pow(t, 2.3)
				var weite := (1.0 - e) * minf(1.0, t * 3.0)
				var a: float = d["p"] + e * 13.0
				d["o"] = (d["s"] as Vector2).lerp(ziel, e) + Vector2(cos(a) * 16.0, sin(a) * 62.0 - 80.0 * sin(t * PI)) * weite
				if d["t"] >= 1.0:
					geschluckt += 1
					_f.remove_at(i)
			_:
				if d["t"] < 0.0:
					continue
				if d["art"] == FETZEN:
					d["v"] += Vector2(0, 260) * dt
					d["v"] *= exp(-dt * 1.2)
				else:
					d["v"] *= 1.0 + dt * 0.8 # kommt auf den Zuschauer zu
				d["o"] += d["v"] * dt
				if d["t"] >= 1.0:
					_f.remove_at(i)
	for s in _staub:
		s["o"] += (Vector2(sin(uhr * 0.4 + s["p"]) * 7.0 - 3.0, 5.0 * cos(uhr * 0.3 + s["p"])) + Vector2(-70, 25) * boe) * dt
		if s["o"].x < -970: s["o"].x = 965.0
	queue_redraw()
	return geschluckt

func _draw() -> void:
	for s in _staub:
		var a: float = 0.16 + 0.34 * maxf(0.0, sin(s["p"] * 3.0 + s["o"].x * 0.02 + s["o"].y * 0.013))
		draw_texture_rect(_punkt, Rect2(s["o"] - Vector2.ONE * s["g"], Vector2.ONE * s["g"] * 2.0), false, Color(1.0, 0.93, 0.78, a))
	for d in _f:
		if d["t"] < 0.0:
			continue
		var g: float = d["g"]
		var a := 1.0
		match int(d["art"]):
			STROM: g *= minf(1.0, d["t"] * 5.0) * (1.0 - 0.72 * pow(d["t"], 3.0))
			PUSTE:
				g *= 0.10 + 1.35 * pow(d["t"], 1.6)
				a = minf(1.0, d["t"] * 6.0) * (1.0 - Titelbild._glatt(0.8, 1.0, d["t"]))
			FETZEN: a = 1.0 - Titelbild._glatt(0.6, 1.0, d["t"])
		draw_set_transform(d["o"], d["w"], Vector2.ONE)
		draw_texture_rect_region(bild, Rect2(-g, -g, g * 2.0, g * 2.0), Rect2(256.0 * d["n"], 0, 256, 256), Color(1.0, 0.98, 0.84, a)) # warm wie das Licht im Zimmer
	draw_set_transform(Vector2.ZERO)
