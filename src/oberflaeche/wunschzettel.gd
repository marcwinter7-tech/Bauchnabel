class_name Wunschzettel
extends VBoxContainer
## Links im Bild: die Wünsche der Milben. Name, was zu tun ist, wie weit, und ein Pfeil dorthin.

var welt: Welt
var _reihen: Array[Reihe] = []

class Reihe extends PanelContainer:
	var titel: Label
	var tun: Label
	var weg: Label
	var pfeil: Pfeil
	var anteil := 0.0

	func _init() -> void:
		add_theme_stylebox_override("panel", Filzkasten.neu(Stil.CREME, 10.0))
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		pfeil = Pfeil.new()
		h.add_child(pfeil)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		titel = Stil.schrift("", 24, Stil.TINTE, true)
		tun = Stil.schrift("", 19, Stil.TINTE)
		tun.custom_minimum_size.x = 300
		tun.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(titel)
		v.add_child(tun)
		h.add_child(v)
		add_child(h)

	func _draw() -> void: # unten läuft ein Garnfaden mit
		if anteil > 0.0:
			draw_line(Vector2(16, size.y - 9), Vector2(16 + (size.x - 32) * anteil, size.y - 9), Stil.KORALLE, 4.0, true)

class Pfeil extends Control:
	var winkel := 0.0
	var meter := 0
	var da := true
	var frei := false                    # steht ohne Zettel direkt vor der Welt: hell mit dunklem Rand

	func _init() -> void:
		custom_minimum_size = Vector2(44, 52)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func richten(ich: Spieler, o: Vector3) -> void:
		var d := (o - ich.ort) * Vector3(1, 0, 1)
		meter = roundi(ich.ort.distance_to(o))
		var blick := ich.blick()
		winkel = -Vector2(blick.x, -blick.z).angle_to(Vector2(d.x, -d.z))
		queue_redraw()

	func _draw() -> void:
		var m := Vector2(22, 20)
		var c := Stil.GARN if frei else Stil.KORALLE
		if not da:
			draw_circle(m, 6.0, c)
			return
		var l := PackedVector2Array()
		for p: Vector2 in [Vector2(0, -16), Vector2(11, 11), Vector2(0, 5), Vector2(-11, 11)]:
			l.append(m + p.rotated(winkel))
		if frei:
			var rand := l.duplicate()
			rand.append(l[0])
			draw_polyline(rand, Stil.TINTE, 9.0, true)
			for p in l:
				draw_circle(p, 4.5, Stil.TINTE)
		draw_colored_polygon(l, c)
		var t := "%d m" % meter
		var f := Stil.anzeige()
		if frei:
			draw_string_outline(f, Vector2(0, 54), t, HORIZONTAL_ALIGNMENT_CENTER, 44, 16, 8, Stil.TINTE)
			draw_string(f, Vector2(0, 54), t, HORIZONTAL_ALIGNMENT_CENTER, 44, 16, Stil.CREME)
			return
		draw_string(f, Vector2(0, 52), t, HORIZONTAL_ALIGNMENT_CENTER, 44, 15, Stil.TINTE)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	for k in 3:
		var r := Reihe.new()
		r.visible = false
		add_child(r)
		_reihen.append(r)

func haengt() -> bool:
	return _reihen[0].visible

func zeigen() -> void:
	var b := welt.schichtwelt.brett if welt.schichtwelt else null
	var an := b != null and b.offen() and welt.ich.im_nabel()
	for k in 3:
		var r := _reihen[k]
		r.visible = an and k < b.zettel.size()
		if not r.visible:
			continue
		var z: Dictionary = b.zettel[k]
		r.titel.text = Auftraege.ueberschrift(z["art"])
		var t := Auftraege.text(z)
		if z["art"] == "wettsaugen" and z.has("uhr"):
			t = "Noch %d s   Ihr %s : %s Feuerwehr" % [ceili(z["uhr"]), Zahlen.kurz(z["wir"]), Zahlen.kurz(z["gegner"])]
		elif z["art"] == "laterne" and z.has("uhr"):
			t = "%d von 12, noch %d s" % [int(z["fort"]), ceili(z["uhr"])]
		if r.tun.text != t:
			r.tun.text = t
		var voll := clampf(float(z["fort"]) / Auftraege.ziel(z["art"]), 0.0, 1.0)
		if absf(voll - r.anteil) > 0.004:
			r.anteil = voll
			r.queue_redraw()
		var ich := welt.ich
		var o: Vector3 = z["ziel"] if z["art"] in ["schule", "umzug"] and int(z.get("traegt", 0)) != 0 else z["ort"]
		var d := (o - ich.ort) * Vector3(1, 0, 1)
		r.pfeil.da = z["art"] != "ausreisser" or d.length() > 7.0 # ganz nah muss man selbst suchen
		r.pfeil.richten(ich, o)
