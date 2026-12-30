class_name Feilschbogen
extends Control
## Der Bogen beim Feilschen: grünes Feld, pendelnder Zeiger mit Knopf an der Spitze. Nach dem Handschlag bleibt er kurz stehen.

const R := 74.0
const VON := PI * 1.08
const BIS := PI * 1.92

var feld := 0.5
var stand := 0.0
var fest := 0.0                       # so lange steht das Ergebnis noch
var sitzt := false

func _init() -> void:
	custom_minimum_size = Vector2(230, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _winkel(t: float) -> float:
	return lerpf(VON, BIS, t)

func _draw() -> void:
	var m := Vector2(size.x * 0.5, size.y - 12.0)
	draw_arc(m, R, VON, BIS, 40, Color(Stil.TINTE, 0.9), 24.0, true)
	draw_arc(m, R, VON + 0.02, BIS - 0.02, 40, Stil.CREME_DUNKEL, 18.0, true)
	var g := Stil.GRUEN.darkened(0.12)
	draw_arc(m, R, _winkel(feld - Feilschen.BREIT * 0.5), _winkel(feld + Feilschen.BREIT * 0.5), 18, g.lightened(0.25) if fest > 0.0 and sitzt else g, 18.0, true)
	for k in 13: # Steppnaht am Rand
		var w := _winkel((k + 0.25) / 13.0)
		draw_arc(m, R + 6.0, w, w + 0.09, 3, Color(Stil.CREME, 0.9), 2.0, true)
	var hin := Vector2.from_angle(_winkel(stand))
	draw_line(m, m + hin * (R + 2.0), Stil.TINTE, 7.0, true)
	draw_line(m, m + hin * (R - 2.0), Stil.KORALLE, 4.0, true)
	var spitze := m + hin * R
	draw_circle(spitze, 12.0, Stil.TINTE)
	draw_circle(spitze, 10.0, Stil.KORALLE)
	for k in 4:
		draw_circle(spitze + Vector2.from_angle(PI * 0.25 + k * PI * 0.5) * 3.6, 1.6, Stil.TINTE)
	draw_circle(m, 9.0, Stil.TINTE)
	draw_circle(m, 6.5, Stil.GARN)
