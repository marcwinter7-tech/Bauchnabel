class_name Umbaubank
extends Node3D
## Die Umbaubank: steht nach dem Kauf im Lager und klein am Trichter. Beim Umbauen klemmt sie beide Werkzeuge ein,
## kurbelt, qualmt und spuckt das neue vorne aus.

const ORT := Vector2(-15.4, 28.6)
const AM_TRICHTER := Vector2(2.7, 1.9)  # neben der ersten Trichteröffnung
const KLEIN := 0.62
const NAH := 3.2
const DAUER := 3.0
const TEIL_LANG := 1.0                 # so lang werden die eingespannten Werkzeuge gezeigt

class Bank:
	var bild: Node3D
	var spieler: AnimationPlayer
	var dach: Node3D
	var ort := Vector3.ZERO
	var gedreht := Basis()
	var gross := 1.0
	var sprung := Feder.new(150.0, 9.0)
	var teile: Array[Node3D] = []

var welt: Welt
var baut := -1.0                       # läuft seit so vielen Sekunden
var _was := ""
var _baenke: Array[Bank] = []
var _im_weg := false                   # steht schon bei den Hindernissen der Welt

func aufbauen() -> void:
	name = "Umbaubank"
	Spiel.umgebaut.connect(_umgebaut)
	Spiel.gekauft.connect(func(id: String, _stufe: int) -> void:
		if id == "umbaubank" and _baenke.is_empty():
			aufstellen()
			for b in _baenke:
				b.sprung.x = Vector3.ONE * -1.0
				Klang.spiele("umbau_fertig", b.ort))
	aufstellen()

## Bänke dorthin, wo sie gerade hingehören. Auch nach jedem Schichtwechsel, weil der Trichter umzieht.
func aufstellen() -> void:
	for b in _baenke:
		b.bild.queue_free()
	_baenke.clear()
	if not Spiel.frei("umbaubank"):
		return
	var g := welt.gelaende
	var neigung := Vector3(g.hoehe(ORT.x - 2.0, ORT.y) - g.hoehe(ORT.x + 2.0, ORT.y), 4.0, g.hoehe(ORT.x, ORT.y - 2.0) - g.hoehe(ORT.x, ORT.y + 2.0)).normalized()
	_neue(Vector3(ORT.x, g.hoehe(ORT.x, ORT.y) - Lager.SENKEN, ORT.y), Basis(Quaternion(Vector3.UP, neigung)) * Basis(Vector3.UP, atan2(Gelaende.START.x - ORT.x, Gelaende.START.y - ORT.y)), 1.0)
	if not _im_weg:
		_im_weg = true
		welt.hindernis_dazu(Vector3(ORT.x, 1.7, ORT.y))
	if Spiel.stand.geschafft >= 5:
		_dach_drauf()
	if welt.schichtwelt and not welt.schichtwelt.trichter.liste.is_empty():
		var t := welt.schichtwelt.trichter.liste[0]
		var p := Vector2(t.x, t.z) + AM_TRICHTER
		p = p.limit_length(Gelaende.WAND - 2.2)
		var y := INF
		for k in 8: # auf dem tiefsten Punkt des Fußes stehen, sonst schwebt eine Ecke
			var q := p + Vector2.from_angle(k * PI / 4.0) * 0.8
			y = minf(y, g.hoehe(q.x, q.y))
		_neue(Vector3(p.x, y, p.y), Basis(Vector3.UP, atan2(-p.x, -p.y)), KLEIN)

func _neue(ort: Vector3, gedreht: Basis, gross: float) -> void:
	var b := Bank.new()
	b.bild = Modelle.laden("umbaubank")
	b.spieler = b.bild.find_child("AnimationPlayer", true, false)
	b.ort = ort
	b.gedreht = gedreht
	b.gross = gross
	b.spieler.play("ruhe")
	add_child(b.bild)
	_baenke.append(b)

func _dach_drauf() -> void:
	var b := _baenke[0]
	if b.dach == null:
		b.dach = Modelle.laden("umbaubank_dach")
		b.bild.add_child(b.dach)

## Nach Schicht 5 bekommt sie ihr Dach aus Kaugummi.
func wachsen() -> void:
	if Spiel.stand.geschafft >= 5 and not _baenke.is_empty() and _baenke[0].dach == null:
		_dach_drauf()
		_baenke[0].sprung.x = Vector3.ONE * -0.4

func nah(ort: Vector3) -> bool:
	for b in _baenke:
		if ort.distance_to(b.ort) < NAH * lerpf(1.0, b.gross, 0.5):
			return true
	return false

## Die alte Kassette aus der Höhle des Ohrwurms: Hier kann man sie einmal abspielen. Mehr geschieht nicht.
func kassette_da() -> bool:
	return int(Spiel.stand.rocko.get("kassette", 0)) == 1 and baut < 0.0 and not _baenke.is_empty()

func kassette_spielen() -> void:
	_kassette_laeuft.rpc()

@rpc("any_peer", "call_local", "reliable")
func _kassette_laeuft() -> void:
	if not kassette_da():
		return
	Spiel.stand.rocko["kassette"] = 2
	var b := _baenke[0]
	for k in _baenke:
		if welt.ich.ort.distance_to(k.ort) < welt.ich.ort.distance_to(b.ort):
			b = k
	var bild := WurmPlatzhalter.holen("kassette_mutti")
	bild.scale = Vector3.ONE * 0.6
	b.bild.add_child(bild)
	bild.position = Vector3(0, 2.0, 0.4)
	bild.rotation.x = -0.5
	Klang.spiele("kassette_rauscht", b.ort + Vector3.UP, 1.0, 1.6)
	Klang.musik.leiser(0.12, 13.0)
	get_tree().create_timer(12.5).timeout.connect(bild.queue_free)

func aufforderung() -> String:
	if baut >= 0.0:
		return ""
	if kassette_da():
		return "E: Alte Kassette abspielen"
	for u: Dictionary in Umbau.liste(Spiel.bal):
		if Umbau.fehlt(Spiel.bal, Spiel.stand, u["id"]) == "":
			return "E: Umbauen! Die Knöpfe reichen für: %s" % u["name"]
	return "E: Umbaubank ansehen"

func _umgebaut(id: String) -> void:
	_was = id
	baut = 0.0
	var eltern: Array = Umbau.eintrag(Spiel.bal, id)["aus"]
	for b in _baenke:
		b.spieler.play("umbauen", 0.1)
		_einspannen(b, "Links", eltern[0])
		_einspannen(b, "Rechts", eltern[1])
		Klang.spiele("umbau", b.ort)

func _einspannen(b: Bank, marker: String, datei: String) -> void:
	var m := b.bild.find_child(marker, true, false) as Node3D
	var n := Modelle.laden(datei + "_fern")
	if n == null:
		n = Modelle.laden(datei)
	if m == null or n == null:
		return
	for h: String in ["HandR", "HandL", "Reif_HandR", "Reif_HandL"]:
		var hand := n.find_child(h, true, false) as Node3D
		if hand:
			hand.visible = false
	var kasten := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if mi.visible:
			var lage := _relativ(mi, n)
			kasten = lage * mi.get_aabb() if kasten.size == Vector3.ZERO else kasten.merge(lage * mi.get_aabb())
	var mass := TEIL_LANG / maxf(0.1, kasten.get_longest_axis_size())
	n.scale = Vector3.ONE * mass
	n.position = -kasten.get_center() * mass
	var halter := Node3D.new()
	halter.add_child(n)
	m.add_child(halter)
	b.teile.append(halter)

static func _relativ(n: Node3D, wurzel: Node3D) -> Transform3D:
	var t := Transform3D()
	var k: Node = n
	while k != wurzel:
		t = (k as Node3D).transform * t if k is Node3D else t
		k = k.get_parent()
	return t

func _process(dt: float) -> void:
	for b in _baenke:
		b.bild.position = b.ort + Vector3.UP * welt.gelaende.versatz(b.ort.x, b.ort.z)
		var s := maxf(0.02, 1.0 + b.sprung.schritt(dt).x) * b.gross
		b.bild.basis = b.gedreht.scaled(Vector3(s, s, s))
	if baut < 0.0:
		return
	var war := baut
	baut += dt
	for b in _baenke:
		for k in b.teile.size(): # die Teile zittern in den Schraubstöcken und verschwinden im Kasten
			var weg := smoothstep(1.5, 2.1, baut)
			b.teile[k].rotation = Vector3(0, 0, sin(baut * 38.0 + k) * 0.05 * smoothstep(0.3, 1.2, baut))
			b.teile[k].scale = Vector3.ONE * maxf(0.001, 1.0 - weg)
		if war < DAUER * 0.86 and baut >= DAUER * 0.86:
			_ausspucken(b)
	if baut >= DAUER + 6.0: # das Neue bleibt noch kurz vorne liegen
		baut = -1.0
		for b in _baenke:
			for t in b.teile:
				t.queue_free()
			b.teile.clear()
			b.spieler.play("ruhe", 0.3)

func _ausspucken(b: Bank) -> void:
	for t in b.teile:
		t.queue_free()
	b.teile.clear()
	_einspannen(b, "Ausgabe", _was)
	b.sprung.x = Vector3.ONE * 0.10
	Klang.spiele("umbau_fertig", b.ort)
	var m := b.bild.find_child("Ausgabe", true, false) as Node3D
	if m and m.is_inside_tree():
		welt.effekte.zeigen("funken", m.global_position + Vector3.UP * 0.5)
	if not b.teile.is_empty():
		var t := b.teile[-1]
		t.scale = Vector3.ONE * 0.3
		var w := t.create_tween()
		w.tween_property(t, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		w.parallel().tween_property(t, "rotation:y", TAU, 5.0)
	if welt.ich.ort.distance_to(b.ort) < 12.0:
		welt.hinweis.emit("%s gebaut! Liegt auf Taste 5." % Umbau.eintrag(Spiel.bal, _was)["name"])
