class_name Grabenbau
extends RefCounted
## Was im Boxengraben fest steht: Bühne, Traverse, Gitter und Anzeige aus Blender, dazu Bretterboden, Rampe und Tribüne.
## In boxengraben.glb läuft die Schlucht entlang x, im Spiel entlang z. Deshalb steht alles um eine Vierteldrehung gedreht.

const BOX_MASS := [0.41, 0.40, 0.40, 0.335, 0.365, 0.43]   # so ist jede Form auf 1 m Kante gebracht
const BOX_HOCH := [1.95, 2.2, 1.85, 1.55, 1.6, 1.98]       # Stapelhöhe im Original
const ANZEIGE_HOCH := 3.4             # die Tafel steht auf Stangen, sonst läge die Hälfte im Staub
const KOFFER_WEG := 2.0               # die Kisten rücken nach hinten, vorn stehen später Boxen
const GITTER_TIEFER := 0.65           # bis zum Fußbrett eingelassen, damit man darüberspringen kann
const GITTER_X := Vector2(7.9, 8.6)   # davon steht das Gitter im Weg

static func box(form: int, stufe: int) -> Mesh:
	return Look.netz("gestein_box", "Box%s%d" % [["Nah", "Mittel", "Fern"][stufe], form])

## Höhe einer Box im Stapel, als Teil der Kante
static func hoch(form: int) -> float:
	return BOX_MASS[form] * BOX_HOCH[form]

## Baut alles unter eltern und liefert, was als Ganzes mitatmet: [Landschaft, Rampe]. Kopf_0 bis Kopf_3 sind die Scheinwerfer.
static func bauen(eltern: Node3D) -> Array[Node3D]:
	var k := Look.graben_bauen(eltern)
	k.rotation.y = PI * 0.5
	var teil := func(name: String) -> Node3D: return k.find_child(name, true, false)
	for name: String in ["Anzeige"] + range(1, 11).map(func(i: int) -> String: return "Stufe_%d" % i):
		teil.call(name).position.y += ANZEIGE_HOCH
	teil.call("Koffer").position.z -= KOFFER_WEG
	var gitter: Node3D = teil.call("Gitter")
	gitter.position.y += Boxengraben.TRIBUENE + 76.0 - GITTER_TIEFER
	for s: float in [-1.1, 1.1]:
		GrabenPlatzhalter.teil(k, GrabenPlatzhalter.rolle(0.11, 0.11, ANZEIGE_HOCH + 0.2, 12), "Stahl", Vector3(-16.75, ANZEIGE_HOCH * 0.5, -1.6 + s))
	# gegenüber dieselbe Stirnwand wie vor der Bühne, nur etwas niedriger
	var kante: Node3D = teil.call("Buehnenkante")
	var wand := kante.duplicate() as Node3D
	kante.get_parent().add_child(wand)
	wand.rotation.y += PI
	wand.position.y += Boxengraben.TRIBUENE - Boxengraben.BUEHNE
	for name: String in ["buehnen_platte", "buehnen_boden"]:
		Look.material(name).set_shader_parameter("hoehenfeld", false)
		Look.material(name).set_shader_parameter("folgen", true)
	(teil.call("Buehnenplatte") as Node3D).reparent(eltern) # atmet im Stoff, die übrige Landschaft als Ganzes
	_platte(eltern, Rect2(Boxengraben.HALB + 0.7, -17.6, 10.6, 35.2), Boxengraben.TRIBUENE, "buehnen_platte", Vector2i(4, 14))
	var r := Node3D.new()
	r.name = "Rampe"
	eltern.add_child(r)
	_rampe(r)
	return [k, r]

static func _platte(eltern: Node3D, r: Rect2, y: float, stoff: String, felder := Vector2i(1, 1)) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = r.size
	p.subdivide_width = felder.x - 1
	p.subdivide_depth = felder.y - 1
	var m := MeshInstance3D.new()
	m.mesh = p
	m.material_override = Look.material(stoff)
	m.position = Vector3(r.get_center().x, y, r.get_center().y)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(m)
	return m

## Der Bretterboden der Schlucht. Beim Durchbruch wölbt er sich und reißt, siehe aufelf.gd.
static func boden(eltern: Node3D) -> MeshInstance3D:
	var m := _platte(eltern, Rect2(-Boxengraben.HALB - 0.4, -17.6, Boxengraben.HALB * 2.0 + 0.8, 35.2), -76.0, "buehnen_boden", Vector2i(30, 70))
	(m.material_override as ShaderMaterial).set_shader_parameter("membran", 0.0)
	m.custom_aabb = AABB(Vector3(-9, -4, -19), Vector3(18, 9, 38))
	return m

static func _rampe(eltern: Node3D) -> void:
	var von := Vector3((Boxengraben.RAMPE_X - Boxengraben.HALB) * 0.5, -76.0, Boxengraben.RAMPE_Z.x)
	var bis := Vector3(von.x, Boxengraben.BUEHNE, Boxengraben.RAMPE_Z.y)
	var steil := Vector3(-atan2(bis.y - von.y, bis.z - von.z), 0, 0)
	var breit := absf(Boxengraben.RAMPE_X + Boxengraben.HALB)
	var hin := (bis - von).normalized()
	var auf := Basis.from_euler(steil) * Vector3.UP
	for i in 26: # Bretter quer, alle paar eines mit Klebeband als Trittkante
		var p := von.lerp(bis, (i + 0.5) / 26.0) - auf * 0.05
		GrabenPlatzhalter.teil(eltern, GrabenPlatzhalter.kasten(breit, 0.10, von.distance_to(bis) / 26.0 - 0.025), "HolzDunkel" if i % 3 else "Holz", p, steil)
		if i % 3 == 0:
			GrabenPlatzhalter.teil(eltern, GrabenPlatzhalter.kasten(breit - 0.3, 0.012, 0.09), "BandGelb", p + auf * 0.055, steil)
	for x: float in [von.x - breit * 0.46, von.x + breit * 0.46]: # die beiden Holme darunter
		GrabenPlatzhalter.teil(eltern, GrabenPlatzhalter.kasten(0.12, 0.22, von.distance_to(bis)), "Stahl", Vector3(x, 0, 0) + (von + bis) * 0.5 * Vector3(0, 1, 1) - auf * 0.2, steil)
	for t: float in [0.35, 0.65, 0.92]: # Stützen außen, sonst schwebte sie
		var p := von + hin * von.distance_to(bis) * t
		var h := p.y + 76.0 - 0.2
		GrabenPlatzhalter.teil(eltern, GrabenPlatzhalter.kasten(0.12, h, 0.12), "Stahl", Vector3(von.x + breit * 0.46, -76.0 + h * 0.5, p.z))
