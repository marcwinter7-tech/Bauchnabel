class_name TitelHaare
extends Node2D
## Einzelne große Haare im Titelbild. Jedes biegt sich als Feder: Wind, Brunos Pusten und die Maus schieben es an.

const TEILE := 18

var bild: Texture2D
var _h: Array[Dictionary] = []
var _punkte: Array[PackedVector2Array] = []

## winkel: Richtung an der Wurzel, biegung: wie krumm es in Ruhe steht (Bogenmaß bis zur Spitze)
func dazu(wurzel: Vector2, winkel: float, laenge: float, dicke: float, biegung: float) -> void:
	_h.append({"w": wurzel, "a": winkel, "l": laenge, "d": dicke, "b": biegung, "x": 0.0, "v": 0.0, "p": _h.size() * 1.7})
	_punkte.append(PackedVector2Array())
	_biegen(_h.size() - 1)

func _biegen(i: int) -> void:
	var h := _h[i]
	var p := PackedVector2Array([h["w"]])
	for k in TEILE:
		var s := (k + 0.5) / TEILE
		p.append(p[k] + Vector2.from_angle(h["a"] + (h["b"] + h["x"]) * pow(s, 1.35)) * (h["l"] / TEILE))
	_punkte[i] = p

func schritt(dt: float, uhr: float, boe: float, maus: Vector2, druck: Vector2) -> void:
	for i in _h.size():
		var h := _h[i]
		var kraft := 0.9 * sin(uhr * 1.3 + h["p"]) + 0.5 * sin(uhr * 2.7 + h["p"] * 2.1)
		kraft -= boe * (11.0 + 3.5 * sin(uhr * 12.0 + h["p"])) # Bruno pustet nach links
		var p := _punkte[i]
		for k: int in [TEILE / 2, TEILE]:
			var ab := p[k].distance_to(maus)
			if ab < 130.0:
				var quer := Vector2.from_angle(h["a"] + h["b"] + PI * 0.5)
				kraft += clampf(druck.dot(quer) * 0.03, -34.0, 34.0) * (1.0 - ab / 130.0)
		var steif := 24.0 * 330.0 / maxf(200.0, h["l"])
		h["v"] += (kraft - h["x"] * steif - h["v"] * 2.6) * dt
		h["x"] = clampf(h["x"] + h["v"] * dt, -1.5, 1.5)
		_biegen(i)
	queue_redraw()

## Stelle auf dem Haar, 0 Wurzel bis 1 Spitze
func punkt(i: int, s: float) -> Vector2:
	var x := clampf(s, 0.0, 1.0) * TEILE
	var k := mini(int(x), TEILE - 1)
	return _punkte[i][k].lerp(_punkte[i][k + 1], x - k)

func _draw() -> void:
	for i in _h.size():
		var p := _punkte[i]
		var orte := PackedVector2Array()
		var uv := PackedVector2Array()
		var farben := PackedColorArray()
		var ecken := PackedInt32Array()
		for k in TEILE + 1:
			var ri := (p[mini(k + 1, TEILE)] - p[maxi(k - 1, 0)]).normalized()
			var quer := Vector2(-ri.y, ri.x) * float(_h[i]["d"]) * 0.77 # im Bild füllt das Haar 65 Prozent der Breite
			orte.append_array([p[k] - quer, p[k] + quer])
			uv.append_array([Vector2(0, 0.985 - 0.97 * k / TEILE), Vector2(1, 0.985 - 0.97 * k / TEILE)])
			farben.append_array([Color.WHITE, Color.WHITE])
			if k < TEILE:
				var n := k * 2
				ecken.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ecken, orte, farben, uv, PackedInt32Array(), PackedFloat32Array(), bild.get_rid())
