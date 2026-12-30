class_name Tankglas
extends Control
## Einmachglas unten rechts. Zeigt den echten Inhalt des Tanks in den echten Farben.

var spieler: Spieler
var _huepf := 0.0
var _rot := 0.0
var _stand := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(150, 210)

func huepfen() -> void:
	_huepf = 1.0

func warnen() -> void:
	_rot = 1.0

func _process(dt: float) -> void:
	_huepf = maxf(0.0, _huepf - dt * 6.0)
	_rot = maxf(0.0, _rot - dt * 1.4)
	if spieler:
		_stand = lerpf(_stand, spieler.saugen.fuellung(), 1.0 - exp(-dt * 14.0))
	queue_redraw()

func _draw() -> void:
	if spieler == null:
		return
	var s := size
	var glas := Rect2(14, 34 - _huepf * 5.0, s.x - 28, s.y - 44 + _huepf * 5.0)
	var rand := Filzkasten.form(glas, 26)
	draw_colored_polygon(Filzkasten.form(Rect2(glas.position + Vector2(0, 6), glas.size), 26), Color(0.05, 0.02, 0.01, 0.3))
	draw_colored_polygon(rand, Color(0.75, 0.93, 0.92, 0.16))
	# Fusseln als weiche Kugeln, unten die ältesten
	var liste := spieler.tank.inhalt
	var voll := maxf(1.0, spieler.saugen.tankgroesse())
	var breit := glas.size.x - 14.0
	var hoch := (glas.size.y - 20.0)
	var spalten := 5
	var plaetze := spalten * 8
	var zeigen := int(ceilf(clampf(spieler.tank.menge / voll, 0.0, 1.05) * plaetze))
	var r := breit / spalten * 0.62
	for i in zeigen:
		var teil: Dictionary = liste[mini(int(float(i) / maxf(1.0, zeigen) * liste.size()), liste.size() - 1)] if not liste.is_empty() else {}
		if teil.is_empty():
			break
		var zeile := i / spalten
		var x := (i % spalten + 0.5 + (0.25 if zeile % 2 == 1 else -0.12)) * breit / spalten
		var y := (zeile + 0.5) * hoch / 8.0
		var p := glas.position + Vector2(7 + clampf(x, r * 0.8, breit - r * 0.8), glas.size.y - 10 - y)
		p += Vector2(sin(i * 12.9), cos(i * 7.7)) * 2.5
		var f: Color = teil["farbe"]
		draw_circle(p + Vector2(0, 2), r, f.darkened(0.35))
		draw_circle(p, r * 0.94, f)
		draw_circle(p - Vector2(r, r) * 0.28, r * 0.45, f.lightened(0.18))
	rand.append(rand[0])
	draw_polyline(rand, Color(0.9, 1.0, 0.98, 0.7).lerp(Stil.KORALLE, _rot), 4.0 + _rot * 4.0, true)
	draw_line(glas.position + Vector2(16, 30), glas.position + Vector2(16, glas.size.y - 44), Color(1, 1, 1, 0.35), 6.0, true)
	var deckel := Rect2(6, 12 - _huepf * 9.0 - _rot * 5.0 * absf(sin(Time.get_ticks_msec() * 0.04)), s.x - 12, 28)
	draw_colored_polygon(Filzkasten.form(deckel, 10), Color("0f5c63").lerp(Stil.KORALLE, _rot * 0.6))
	draw_colored_polygon(Filzkasten.form(Rect2(deckel.position, Vector2(deckel.size.x, 9)), 4), Color(1, 1, 1, 0.14))
	# zwei Zeilen im Glas: groß, was drin ist, darunter klein, was hineinpasst
	_zeile(Zahlen.knapp(spieler.tank.menge), s.y - 42, 27, Stil.CREME)
	_zeile("von " + Zahlen.knapp(spieler.saugen.tankgroesse()), s.y - 17, 20, Stil.CREME)

func _zeile(t: String, y: float, gr: int, f: Color) -> void:
	var fnt := Stil.anzeige()
	var platz := size.x - 40.0
	var b := fnt.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	if b > platz:
		gr = int(gr * platz / b)
		b = fnt.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
	draw_string_outline(fnt, Vector2((size.x - b) * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, 9, Color(Stil.TINTE, 0.9))
	draw_string(fnt, Vector2((size.x - b) * 0.5, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, gr, f)
