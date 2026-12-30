class_name Nachttisch
extends Node3D
## Lager beim dritten Riesen: die Lampe von Brunos Nachttisch als Sonne mit Zugschalter, dahinter das Hochzeitsfoto, am Nabelrand
## die Türklingel mit Fußmatte. Formen sind Platzhalter, bis es nachttisch.glb und tuerklingel.glb gibt.

const LAMPE := Vector2(13.0, 45.6)
const SCHNUR := Vector2(10.9, 43.9)     # hier hängt der Zugschalter
const FOTO := Vector2(3.4, 49.0)
const KLINGEL := Vector2(-11.5, 22.6)
const NAH := 2.4
const DUNKEL := 0.72                    # so viel vom Tag nimmt der Schalter weg

var welt: Welt
var klingel := Node3D.new()
var flusen: Node3D                      # liegt bis zur Ankunft auf der Klingel
var matte: Node3D
var blume: Node3D
var _dinge: Array = []                  # [Node3D, Vector2]
var _schirm: Array[MeshInstance3D] = []
var _licht := OmniLight3D.new()
var _schnur: Node3D
var _zug := 0.0
var _nacht := 0.0

func aufbauen() -> void:
	name = "Nachttisch"
	_nacht = 0.0 if _tag() else 1.0
	_stellen(_lampe_bauen(), LAMPE)
	_stellen(_foto_bauen(), FOTO)
	_stellen(klingel, KLINGEL)
	_klingel_bauen()

func _tag() -> bool:
	return Spiel.stand.groesster.get("tag", true)

func _stellen(n: Node3D, wo: Vector2) -> void:
	add_child(n)
	n.rotation.y = atan2(Gelaende.START.x - wo.x, Gelaende.START.y - wo.y)
	_dinge.append([n, wo])

func hindernisse() -> Array[Vector3]:
	return [Vector3(LAMPE.x, 2.2, LAMPE.y), Vector3(FOTO.x, 2.6, FOTO.y)]

func _lampe_bauen() -> Node3D:
	var n := Node3D.new()
	var P := RockoPlatzhalter
	P.teil(n, P.rolle(2.1, 2.3, 0.5, 32), "Messing", Vector3(0, 0.2, 0))
	P.teil(n, P.kugel(1.25), "Petrol", Vector3(0, 1.7, 0), Vector3.ZERO, Vector3(1, 1.05, 1))
	P.teil(n, P.rolle(0.28, 0.4, 3.2, 20), "Messing", Vector3(0, 4.0, 0))
	for k in 2: # außen Stoff, innen hell
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.9
		c.bottom_radius = 3.5
		c.height = 3.6
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 40
		c.flip_faces = k == 1
		s.mesh = c
		s.position.y = 6.9
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("f2dcae")
		m.roughness = 0.9
		m.emission_enabled = true
		m.emission = Color("ffbf70")
		s.material_override = m
		n.add_child(s)
		_schirm.append(s)
	P.teil(n, P.reif(3.5, 0.07), "Senf", Vector3(0, 5.1, 0))
	P.teil(n, P.reif(1.9, 0.07), "Senf", Vector3(0, 8.7, 0))
	_licht.light_color = Color("ffc682")
	_licht.omni_range = 34.0
	_licht.omni_attenuation = 1.2
	_licht.position.y = 6.2
	n.add_child(_licht)
	_schnur = Node3D.new()
	_schnur.top_level = true
	add_child(_schnur)
	P.teil(_schnur, P.rolle(0.035, 0.035, 4.4), "Messing", Vector3(0, 3.6, 0))
	P.teil(_schnur, P.kugel(0.2), "Koralle", Vector3(0, 1.35, 0))
	return n

func _foto_bauen() -> Node3D:
	var n := Node3D.new()
	var P := RockoPlatzhalter
	var bild := Node3D.new()
	bild.rotation.x = -0.12
	bild.position.y = 4.6
	n.add_child(bild)
	P.teil(bild, P.kasten(8.2, 10.4, 0.5), "Altgold")
	P.teil(bild, P.kasten(7.0, 9.2, 0.52), "Papier", Vector3(0, 0, 0.03))
	P.teil(bild, P.kasten(6.2, 7.2, 0.54), "Himmel", Vector3(0, 0.5, 0.05))
	for s: float in [-1.0, 1.0]: # Lena und Bruno, von weitem
		P.teil(bild, P.kugel(1.0), "Weiss" if s < 0 else "Kohle", Vector3(1.15 * s, -1.9, 0.3), Vector3.ZERO, Vector3(1.25, 1.75, 0.18))
		P.teil(bild, P.kugel(1.0), "Handschuh", Vector3(1.0 * s, 0.7, 0.32), Vector3.ZERO, Vector3(0.82, 0.95, 0.16))
		P.teil(bild, P.kugel(1.0), "Leder" if s < 0 else "HolzDunkel", Vector3(1.0 * s, 1.35, 0.3), Vector3.ZERO, Vector3(0.95, 0.62, 0.15))
	P.teil(bild, P.kugel(0.32), "Koralle", Vector3(-0.1, -1.4, 0.5), Vector3.ZERO, Vector3(1.6, 1.0, 0.5))
	P.teil(n, P.kasten(0.6, 7.0, 0.4), "HolzDunkel", Vector3(0, 3.0, -1.6), Vector3(0.38, 0, 0))
	return n

func _klingel_bauen() -> void:
	var P := RockoPlatzhalter
	P.teil(klingel, P.kasten(1.5, 1.0, 0.18), "Messing", Vector3(0, 0.75, 0), Vector3(-0.5, 0, 0))
	P.teil(klingel, P.kugel(0.2), "Weiss", Vector3(-0.42, 0.8, 0.12))
	var t := Label3D.new()
	t.text = "B. und L."
	t.font_size = 90
	t.pixel_size = 0.0028
	t.modulate = Color("3a2a1c")
	t.outline_size = 0
	t.position = Vector3(0.18, 0.79, 0.12)
	t.rotation.x = -0.5
	klingel.add_child(t)
	matte = P.teil(klingel, P.kasten(2.6, 0.1, 1.5), "Kork", Vector3(0, 0.06, 1.5))
	flusen = Node3D.new()
	klingel.add_child(flusen)
	for k in 7:
		P.teil(flusen, P.kugel(1.0), "Staub", Vector3(sin(k * 2.4) * 0.6, 0.55 + 0.22 * (k % 3), cos(k * 1.7) * 0.4), Vector3(k, k, 0), Vector3.ONE * (0.42 + 0.05 * (k % 3)))
	flusen.visible = not Spiel.stand.groesster.get("angekommen", false)

## Der Weg zur Blume, sobald sie aus dem Zimmer gerettet ist: Sie bekommt den besten Platz.
func blume_hinstellen() -> void:
	if blume == null:
		blume = Zimmerblume.modell()
		_stellen(blume, Vector2(-1.3, 30.6))
		Zimmerblume.stellen(blume, 1.0, 1.0)

func nah(ort: Vector3) -> bool:
	return Vector2(ort.x, ort.z).distance_to(SCHNUR) < NAH and ort.y > -4.0

func aufforderung() -> String:
	return "E: An der Schnur ziehen (%s)" % ("Nacht" if _tag() else "Tag")

func ziehen() -> void:
	_gezogen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _gezogen() -> void:
	if Spiel.bin_gastgeber():
		Spiel.groesster_merken("tag", not _tag())
		_klick.rpc()

@rpc("authority", "call_local", "reliable")
func _klick() -> void:
	_zug = 1.0
	Klang.spiele("schalter_klick", Vector3(SCHNUR.x, welt.gelaende.hoehe(SCHNUR.x, SCHNUR.y) + 2.0, SCHNUR.y))

func _process(dt: float) -> void:
	for d: Array in _dinge:
		d[0].position = Vector3(d[1].x, welt.gelaende.hoehe(d[1].x, d[1].y) - 0.1 + welt.gelaende.versatz(d[1].x, d[1].y), d[1].y)
	_zug = move_toward(_zug, 0.0, dt * 3.0)
	_schnur.global_position = Vector3(SCHNUR.x, welt.gelaende.hoehe(SCHNUR.x, SCHNUR.y) + welt.gelaende.versatz(SCHNUR.x, SCHNUR.y) - 0.35 * sin(_zug * PI), SCHNUR.y)
	if blume == null and Spiel.stand.groesster.get("blume_gerettet", false):
		blume_hinstellen()
	var soll := 0.0 if _tag() else 1.0
	if _nacht != soll:
		_nacht = move_toward(_nacht, soll, dt * 0.8)
	var an := lerpf(0.35, 1.0, _nacht)
	_licht.light_energy = 2.6 * an
	for s in _schirm:
		(s.material_override as StandardMaterial3D).emission_energy_multiplier = 0.9 * an
	if not welt.nacht.laeuft() and welt.nacht.dunkel() != _nacht * DUNKEL:
		welt.nacht.verdunkeln(_nacht * DUNKEL)
	if welt.kulisse.stoff:
		welt.kulisse.stoff.nacht(maxf(_nacht * 0.8, welt.nacht.dunkel()))
