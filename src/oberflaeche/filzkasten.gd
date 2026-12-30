class_name Filzkasten
extends StyleBox
## Ein Stück Filz mit weicher Kante, Schatten und umlaufender Steppnaht.

var farbe := Color("123f47")
var radius := 26.0
var naht := Color("f2c36b")
var naht_abstand := 9.0
var schatten := true

static func neu(f: Color, r := 26.0, n := Color(0.95, 0.76, 0.42, 0.75)) -> Filzkasten:
	var k := Filzkasten.new()
	k.farbe = f
	k.radius = r
	k.naht = n
	k.content_margin_left = 26.0
	k.content_margin_right = 26.0
	k.content_margin_top = 16.0
	k.content_margin_bottom = 18.0
	return k

func _draw(ci: RID, rect: Rect2) -> void:
	if schatten:
		_flaeche(ci, Rect2(rect.position + Vector2(0, 7), rect.size), Color(0.05, 0.02, 0.01, 0.35), radius)
	_flaeche(ci, rect, farbe.darkened(0.28), radius)
	_flaeche(ci, Rect2(rect.position, rect.size - Vector2(0, 4)), farbe, radius)
	var innen := rect.grow(-naht_abstand)
	innen.size.y -= 4.0
	if innen.size.x < 20.0 or innen.size.y < 12.0 or naht.a <= 0.0:
		return
	var punkte := form(innen, maxf(4.0, radius - naht_abstand))
	punkte.append(punkte[0])
	# Steppnaht: kurze Stiche mit Abstand, leicht schattiert
	var stich := 11.0
	var luecke := 7.0
	var lauf := 0.0
	for i in punkte.size() - 1:
		var a := punkte[i]
		var b := punkte[i + 1]
		var l := a.distance_to(b)
		var x := 0.0
		while x < l:
			var phase := fmod(lauf + x, stich + luecke)
			if phase < stich:
				var e := minf(l, x + stich - phase)
				var p := a.lerp(b, x / l)
				var q := a.lerp(b, e / l)
				RenderingServer.canvas_item_add_line(ci, p + Vector2(0, 1.5), q + Vector2(0, 1.5), Color(0, 0, 0, 0.28), 2.6, true)
				RenderingServer.canvas_item_add_line(ci, p, q, naht, 2.4, true)
				x = e + 0.01
			else:
				x += stich + luecke - phase
		lauf += l

static func form(r: Rect2, rad: float) -> PackedVector2Array:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var aus := PackedVector2Array()
	var ecken: Array[Vector2] = [r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad), Vector2(r.position.x + rad, r.end.y - rad)]
	for e in 4:
		for i in 9:
			aus.append(ecken[e] + Vector2.from_angle(PI + e * PI * 0.5 + i / 8.0 * PI * 0.5) * rad)
	return aus

static func _flaeche(ci: RID, r: Rect2, f: Color, rad: float) -> void:
	var p := form(r, rad)
	var c := PackedColorArray()
	c.resize(p.size())
	c.fill(f)
	RenderingServer.canvas_item_add_polygon(ci, p, c)
