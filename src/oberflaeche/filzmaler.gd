class_name Filzmaler
extends RefCounted
## Malt Filzstücke mit Schatten und Naht auf eine Fläche. Gemeinsam für Nieswurz und Umbaubank.

const HELL := 1.75                     # der Filz selbst ist mittelgrau

static func form(wo: CanvasItem, filz: Texture2D, p: PackedVector2Array, farbe: Color, naht := Color.TRANSPARENT, dick := 6.0) -> void:
	var tr := PackedVector2Array()
	var uv := PackedVector2Array()
	for q in p:
		tr.append(q + Vector2(3, 7))
		uv.append(q / 420.0)
	wo.draw_colored_polygon(tr, Color(0.02, 0.05, 0.05, 0.35))
	wo.draw_colored_polygon(p, Color(farbe.r * HELL, farbe.g * HELL, farbe.b * HELL, farbe.a), uv, filz)
	wo.draw_polyline(p + PackedVector2Array([p[0]]), farbe.darkened(0.35), 1.6, true)
	if naht.a > 0.0:
		var m := Vector2.ZERO
		for q in p: m += q
		m /= p.size()
		var innen := PackedVector2Array()
		for q in p: innen.append(m + (q - m) * (1.0 - dick / maxf(1.0, (q - m).length())))
		stiche(wo, innen, naht)

static func stiche(wo: CanvasItem, linie: PackedVector2Array, farbe: Color) -> void:
	var zu := linie + PackedVector2Array([linie[0]])
	var rest := 0.0
	for i in zu.size() - 1:
		var l := zu[i].distance_to(zu[i + 1])
		var r := (zu[i + 1] - zu[i]) / maxf(l, 0.001)
		var s := rest
		while s < l:
			wo.draw_line(zu[i] + r * s, zu[i] + r * minf(l, s + 7.0), farbe, 2.6, true)
			s += 12.0
		rest = s - l

## seite: -1 rechtsbündig links daneben, 0 mittig, 1 linksbündig
static func text(wo: CanvasItem, t: String, o: Vector2, gr: int, farbe: Color, dick: bool, seite := 0.0, rand := Color(0.03, 0.12, 0.13)) -> void:
	var s := Stil.anzeige() if dick else Stil.text()
	var b := s.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	var x := o.x - b * 0.5 if seite == 0.0 else (o.x - b if seite < 0.0 else o.x)
	wo.draw_string_outline(s, Vector2(x, o.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 7, Color(rand, 0.8 * farbe.a))
	wo.draw_string(s, Vector2(x, o.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, farbe)
