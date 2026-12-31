class_name Basarstand
extends Node3D
## Der Basar steht am Markt der Milbenstadt und noch einmal im Lager. Auf dem Tisch liegt das Angebot, dahinter ein Händler mit Zylinder.

const MARKT := 1.0                    # Winkel des Marktstands, siehe Look.stadt_stellen
const LAGER := Vector2(-8.6, 29.8)
const PLATZ_R := 1.5
const NAH := 3.4

var welt: Welt
var _im_lager: Node3D
var _haendler: Array[Node3D] = []     # im Lager und am Markt
var _ware: Array[Node3D] = []
var _zeigt := "?"
var _uhr := 0.0
var _jubel := 0.0

func _ready() -> void:
	name = "Basarstand"
	Spiel.basar_geaendert.connect(_geaendert)

func offen() -> bool:
	return Spiel.frei("basar")

func _orte() -> Array[Transform3D]:
	var l: Array[Transform3D] = []
	var g := welt.gelaende
	var hin := Vector2(Gelaende.LAGER.x - LAGER.x, Gelaende.LAGER.y - LAGER.y)
	l.append(Transform3D(Basis(Vector3.UP, atan2(hin.x, hin.y)), Vector3(LAGER.x, g.hoehe(LAGER.x, LAGER.y) - 0.06 + g.versatz(LAGER.x, LAGER.y), LAGER.y)))
	if welt.schichtwelt and welt.schichtwelt.stadt:
		var o := Vector3(sin(MARKT) * 5.6, 0, cos(MARKT) * 5.6)
		o.y = g.hoehe(o.x, o.z) + g.versatz(o.x, o.z)
		l.append(Transform3D(Basis(Vector3.UP, MARKT + PI), o))
	return l

## Steht jemand davor?
func nah(p: Vector3) -> bool:
	return offen() and _orte().any(func(t: Transform3D) -> bool: return _davor(t).distance_to(p) < NAH)

## Der Stand, vor dem man steht
func stand(p: Vector3) -> Vector3:
	return _orte().reduce(func(a: Transform3D, t: Transform3D) -> Transform3D: return t if _davor(t).distance_to(p) < _davor(a).distance_to(p) else a).origin

func _davor(t: Transform3D) -> Vector3:
	return t * Vector3(0, 0, 1.2)

func _lager_bauen() -> void:
	_im_lager = Node3D.new()
	add_child(_im_lager)
	var m := MeshInstance3D.new()
	m.mesh = Look.netz("milbenstadt_teile", "Marktstand")
	m.material_override = Look.stoff("Milbenhaus")
	_im_lager.add_child(m)
	welt.haarfeld.raeumen(Vector3(LAGER.x, 0, LAGER.y), PLATZ_R + 0.6)
	welt.flaum.maehen(Vector3(LAGER.x, welt.gelaende.hoehe(LAGER.x, LAGER.y), LAGER.y), PLATZ_R + 0.6)
	welt.hindernis_dazu(Vector3(LAGER.x, PLATZ_R - 0.3, LAGER.y))
	for k in 2:
		var h := Modelle.laden("milbe")
		add_child(h)
		for was: String in ["Koffer", "Klammer", "Zunge"]:
			(h.find_child(was, true, false) as Node3D).visible = false
		for hut: Node3D in h.find_children("Hut_*", "Node3D", true, false):
			hut.visible = hut.name.begins_with("Hut_zylinder")
		for t: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			t.set_instance_shader_parameter("fell", Milbenvolk.FELLE[3 + k])
		var ap := h.find_child("AnimationPlayer", true, false) as AnimationPlayer
		for a: String in ["ruhe", "winken", "jubeln"]:
			ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
		ap.play("ruhe")
		_haendler.append(h)
		var w := Node3D.new()
		add_child(w)
		_ware.append(w)

func _geaendert(neu: Dictionary) -> void:
	if neu.is_empty() or str(neu["art"]) == "um":
		return
	_jubel = 2.2
	for t in _orte():
		Klang.spiele("handschlag", t.origin + Vector3.UP)
		welt.effekte.zeigen("muenzen", t.origin + Vector3.UP * 1.2)

var _traegt := "?"
var _pappe: Material

## Was man hier gekauft hat, sieht man im Lager: Schrubbis Hut und das Dach der Hütte.
func _ausstaffieren() -> void:
	var hut_id := str(Spiel.stand.basar.get("hut", ""))
	var farbe := str(Spiel.stand.basar.get("farbe", ""))
	var kenn := "%s|%s|%d" % [hut_id, farbe, welt.schrubbi.liste.size()]
	if kenn == _traegt:
		return
	_traegt = kenn
	for r in welt.schrubbi.liste:
		var kopf := r.bild.find_child("Haar", true, false) as Node3D
		var alt := kopf.get_parent().get_node_or_null("Basarhut")
		if alt:
			alt.free()
		if hut_id != "":
			var h := hut(hut_id)
			h.name = "Basarhut"
			kopf.get_parent().add_child(h)
			h.scale = Vector3.ONE * 1.35
			h.position = kopf.position + Vector3(0, 0.02, 0.02)
			h.rotation = Vector3(0.1, PI, 0.12)
	var dach := welt.lager.find_child("Dach", true, false) as MeshInstance3D
	if dach:
		if _pappe == null:
			_pappe = dach.get_active_material(0)
		dach.set_surface_override_material(0, _pappe if farbe == "" else Look.stoff(farbe))

func _process(dt: float) -> void:
	if not Spiel.stand.basar.is_empty():
		_ausstaffieren()
	visible = offen()
	if not visible:
		return
	if _im_lager == null:
		_lager_bauen()
	_uhr += dt
	_jubel -= dt
	var orte := _orte()
	_im_lager.transform = orte[0]
	var a: Dictionary = Spiel.stand.basar.get("angebot", {})
	var kenn := "%s%s" % [a.get("art", ""), a.get("id", "")]
	if kenn != _zeigt:
		_zeigt = kenn
		for w in _ware:
			for n in w.get_children():
				n.queue_free()
			var d := ware(a)
			if d:
				w.add_child(d)
	for k in 2:
		var da := k < orte.size()
		_haendler[k].visible = da
		_ware[k].visible = da
		if not da:
			continue
		_haendler[k].transform = orte[k] * Transform3D(Basis().scaled(Vector3.ONE * 1.25), Vector3(-0.35, 0.62, -0.32)) # steht auf einer Kiste hinter dem Tisch
		var weit := welt.ich.ort.distance_to(orte[k].origin)
		var ap := _haendler[k].find_child("AnimationPlayer", true, false) as AnimationPlayer
		var soll := "jubeln" if _jubel > 0.0 else "winken" if weit < 7.0 and fmod(_uhr, 6.0) < 2.4 else "ruhe"
		if ap.current_animation != soll:
			Nachlauf.spiele(ap, soll, 0.2)
			if soll == "winken":
				Klang.spiele("feilschen", orte[k].origin + Vector3.UP, 1.0, 0.7)
		_ware[k].transform = orte[k] * Transform3D(Basis(Vector3.UP, _uhr * 0.8), Vector3(0.42, 1.18 + 0.04 * sin(_uhr * 2.0), 0.25))

## So sieht das Angebot auf dem Tisch aus
static func ware(a: Dictionary) -> Node3D:
	match str(a.get("art", "")):
		"fund":
			var f := Fundstuecke.modell(str(a["id"]))
			f.scale = Vector3.ONE * 0.5
			return f
		"hut":
			var h := hut(str(a["id"]))
			h.scale = Vector3.ONE * 1.5
			h.position.y = -0.2
			return h
		"farbe": # ein Farbeimer: Dose mit Rand und Farbe bis oben
			var e := Node3D.new()
			for d: Array in [[0.17, 0.34, "Stahl", 0.0], [0.15, 0.02, str(a["id"]), 0.172], [0.175, 0.14, str(a["id"]), -0.01]]:
				var z := CylinderMesh.new()
				z.top_radius = d[0]
				z.bottom_radius = d[0]
				z.height = d[1]
				var m := MeshInstance3D.new()
				m.mesh = z
				m.material_override = Look.stoff(d[2])
				m.position.y = d[3]
				e.add_child(m)
			return e
	return null

## Ein einzelner Milbenhut, Rand unten bei 0
static func hut(id: String) -> Node3D:
	var m := Modelle.laden("milbe")
	var n: Node3D = null
	for h: Node3D in m.find_children("Hut_%s*" % id, "Node3D", true, false):
		n = h
		break
	var halter := Node3D.new()
	if n:
		n.owner = null
		n.get_parent().remove_child(n)
		n.position = Vector3.ZERO
		n.visible = true
		halter.add_child(n)
	m.free()
	return halter
