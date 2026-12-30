class_name Schlafraum
extends Node3D
## Die Hülle von Brunos Schlafzimmer, aufgeklappt wie ein Puppenhaus: drei Wände, Fenster, Türen, Dielen, Lampe. Bleibt stehen,
## bis alles weg ist, dann faltet sie sich zusammen (siehe auszug.gd). Platzhalter, bis es brunos_haus.glb gibt.

const HOCH := 11.0
const DICK := 0.34
const H := Hausplan.HALB
const FENSTER := Rect2(2.4, 3.5, 4.0, 4.6)   # x links, unten, breit, hoch, in der hinteren Wand
const FENSTERBANK := Vector3(4.4, 3.62, -7.55)
const SCHALTER := Vector3(-9.78, 1.45, 3.0)
const LAMPE := Vector3(0.0, 8.0, 0.0)
const TAPETE := Color(0.10, 0.30, 0.32, 0.05)
const TUERHOCH := 6.6
const BILDER := [ # helle Rechtecke an der Tapete, je Wand bis zu vier: Mitte entlang der Wand, Höhe, halbe Größe
	[Vector4(-8.3, 6.6, 0.8, 1.0), Vector4(-0.7, 6.4, 1.1, 0.8), Vector4(-5.0, 7.4, 1.5, 0.95), Vector4(8.6, 6.0, 0.7, 1.1)],
	[Vector4(3.4, 6.2, 1.0, 1.3), Vector4(-0.8, 6.0, 0.8, 0.8)],
	[Vector4(-4.2, 4.0, 2.2, 3.4), Vector4(0.9, 6.0, 1.0, 1.2)],
]

var welt: Welt
var waende: Array[Node3D] = []           # hinten, links, rechts: klappen um ihre Unterkante
var dielen: Node3D
var lampe: Node3D
var licht: OmniLight3D
var an := true
var hell := 1.0                          # 0 = das Licht ist aus
var schalter: Node3D
var _stoffe: Array[ShaderMaterial] = []
var _uhr := 0.0
var _boden := 0.0
var _leer := -1.0

func aufbauen(w: Welt) -> void:
	welt = w
	name = "Schlafraum"
	_boden = -w.schichtwelt.thema.tiefe
	_hinten()
	_seite(-1.0, Hausplan.TUER.y)
	_seite(1.0, Hausplan.DURCHGANG.y)
	_dielen()
	_lampe_bauen()
	schalter = Node3D.new()
	waende[1].add_child(schalter)
	schalter.position = Vector3(-SCHALTER.z, SCHALTER.y, DICK * 0.5 + 0.03)
	RockoPlatzhalter.teil(schalter, RockoPlatzhalter.kasten(0.8, 1.0, 0.10), "Creme")
	RockoPlatzhalter.teil(schalter, RockoPlatzhalter.kasten(0.34, 0.52, 0.14), "Weiss", Vector3(0, 0, 0.07), Vector3(0.22, 0, 0), Vector3.ONE, "Wippe")

## Eine Wand entsteht aus Feldern, damit Tür und Fenster offen bleiben. felder = [x, y, breit, hoch], Ursprung unten in der Mitte
func _wand(felder: Array, bilder: Array) -> Node3D:
	var b := Moebelform.Bau.new()
	b.fein = false
	b.hoch = HOCH
	for f: Rect2 in felder:
		var n := maxi(1, ceili(f.size.x / 2.0))
		for k in n:
			var breit := f.size.x / n
			var x := f.position.x + (k + 0.5) * breit
			b.kasten(Vector3(x, f.position.y + f.size.y * 0.5, 0.04), Vector3(breit, f.size.y, DICK - 0.08), TAPETE)
			b.kasten(Vector3(x, f.position.y + f.size.y * 0.5, -DICK * 0.5), Vector3(breit - 0.05, f.size.y, 0.10), Moebelform.HELL * Color(0.8 + 0.12 * (k % 3), 0.8 + 0.12 * (k % 3), 0.82, 1))
			if f.position.y < 0.01: # Fußleiste
				b.kasten(Vector3(x, 0.55, DICK * 0.5 + 0.05), Vector3(breit, 1.1, 0.12), Moebelform.CREME)
			if f.end.y > HOCH - 0.01:
				b.kasten(Vector3(x, HOCH - 0.12, DICK * 0.5), Vector3(breit, 0.3, 0.22), Moebelform.CREME)
	var halter := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = b.netz()
	var s := Look.material("hauswand").duplicate() as ShaderMaterial
	s.set_shader_parameter("tapete", 1.0)
	s.set_shader_parameter("je_punkt", true)
	s.set_shader_parameter("verstaubt", 0.7)
	var e: Array = bilder.duplicate()
	while e.size() < 6:
		e.append(Vector4.ZERO)
	s.set_shader_parameter("bilder", e)
	m.material_override = s
	m.custom_aabb = AABB(Vector3(-12, -2, -4), Vector3(24, 16, 8))
	_stoffe.append(s)
	halter.add_child(m)
	add_child(halter)
	waende.append(halter)
	return halter

func _rahmen(an_: Node3D, r: Rect2, unten: bool) -> void:
	var P := RockoPlatzhalter
	var z := DICK * 0.5 + 0.04
	for x: float in [r.position.x, r.end.x]:
		P.teil(an_, P.kasten(0.3, r.size.y + 0.3, DICK + 0.24), "Creme", Vector3(x, r.get_center().y, 0))
	P.teil(an_, P.kasten(r.size.x + 0.6, 0.32, DICK + 0.3), "Creme", Vector3(r.get_center().x, r.end.y, 0))
	if unten:
		P.teil(an_, P.kasten(r.size.x + 1.0, 0.22, 1.1), "Creme", Vector3(r.get_center().x, r.position.y, z + 0.3))
		P.teil(an_, P.kasten(0.12, r.size.y, 0.12), "Creme", Vector3(r.get_center().x, r.get_center().y, 0))
		P.teil(an_, P.kasten(r.size.x, 0.12, 0.12), "Creme", Vector3(r.get_center().x, r.get_center().y + 0.5, 0))

func _hinten() -> void:
	var f := FENSTER
	var w := _wand([Rect2(-H.x, 0, H.x + f.position.x, HOCH), Rect2(f.end.x, 0, H.x - f.end.x, HOCH), Rect2(f.position.x, 0, f.size.x, f.position.y), Rect2(f.position.x, f.end.y, f.size.x, HOCH - f.end.y)], BILDER[0])
	w.position = Vector3(0, _boden, -H.y - DICK * 0.5)
	_rahmen(w, f, true)
	var P := RockoPlatzhalter # Gardinen an einer Stange, wie im Rundbild aus Schicht 1
	P.teil(w, P.rolle(0.07, 0.07, f.size.x + 2.6, 12), "Messing", Vector3(f.get_center().x, f.end.y + 0.55, DICK * 0.5 + 0.35), Vector3(0, 0, PI * 0.5))
	for s: float in [-1.0, 1.0]:
		for k in 5:
			P.teil(w, P.rolle(0.21, 0.15, f.size.y + 1.7, 10), "Koralle", Vector3(f.get_center().x + s * (f.size.x * 0.5 + 0.75 - k * 0.27), f.get_center().y + 0.05, DICK * 0.5 + 0.35 + 0.07 * (k % 2)))

func _seite(s: float, tuer: float) -> void:
	# Die Wand steht quer: Ihr eigenes x läuft an der Wand entlang, vorne zeigt ins Zimmer
	var mitte := s * tuer # nach dem Drehen liegt sie an der richtigen Stelle
	var l := mitte - Hausplan.TUER_BREIT * 0.5
	var r := mitte + Hausplan.TUER_BREIT * 0.5
	var w := _wand([Rect2(-H.y, 0, l + H.y, HOCH), Rect2(r, 0, H.y - r, HOCH), Rect2(l, TUERHOCH, r - l, HOCH - TUERHOCH)], BILDER[1 if s < 0.0 else 2])
	w.position = Vector3(s * (H.x + DICK * 0.5), _boden, 0)
	w.rotation.y = -s * PI * 0.5
	_rahmen(w, Rect2(l, 0, r - l, TUERHOCH), false)
	if s < 0.0: # das Türblatt steht offen
		var t := Node3D.new()
		w.add_child(t)
		t.position = Vector3(r, 0, -DICK)
		t.rotation.y = 1.9
		RockoPlatzhalter.teil(t, RockoPlatzhalter.kasten(Hausplan.TUER_BREIT, TUERHOCH - 0.2, 0.22), "HolzHell", Vector3(-Hausplan.TUER_BREIT * 0.5, TUERHOCH * 0.5, 0))
		RockoPlatzhalter.teil(t, RockoPlatzhalter.kugel(0.17), "Messing", Vector3(-Hausplan.TUER_BREIT + 0.35, 2.9, 0.22))

func _dielen() -> void:
	var b := Moebelform.Bau.new()
	b.fein = false
	b.hoch = 14.0 # so bleibt der Fuß der Diele im Licht des Raums
	for k in 16:
		for q in 5:
			var ton := 0.78 + 0.10 * ((k * 7 + q * 3) % 5)
			b.kasten(Vector3(-H.x + 2.0 + q * 4.0, 0.03, -H.y + 0.5 + k), Vector3(3.97, 0.05, 0.96), Moebelform.HOLZ * Color(ton, ton, ton, 1) * Color(1.25, 1.2, 1.1, 1))
	b.kasten(Vector3(2.0, 0.07, 2.6), Vector3(7.0, 0.06, 5.0), Moebelform.KORALLE * Color(1, 1, 1, 0) + Color(0, 0, 0, 0.5)) # Teppich
	b.kasten(Vector3(2.0, 0.10, 2.6), Vector3(5.8, 0.05, 3.9), Color(Moebelform.CREME, 0.5))
	dielen = Node3D.new()
	add_child(dielen)
	dielen.position.y = _boden
	var m := MeshInstance3D.new()
	m.mesh = b.netz()
	var s := Look.material("hauswand").duplicate() as ShaderMaterial
	s.set_shader_parameter("je_punkt", true)
	s.set_shader_parameter("verstaubt", 0.35)
	m.material_override = s
	m.custom_aabb = AABB(Vector3(-12, -2, -10), Vector3(24, 4, 20))
	_stoffe.append(s)
	dielen.add_child(m)

func _lampe_bauen() -> void:
	var P := RockoPlatzhalter
	lampe = Node3D.new()
	add_child(lampe)
	lampe.position = LAMPE + Vector3(0, _boden + 3.0, 0) # gedreht wird um die Aufhängung
	P.teil(lampe, P.kasten(H.x * 2.0 + 0.6, 0.45, 0.5), "HolzDunkel", Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, "Balken")
	var h := Node3D.new()
	h.name = "Pendel"
	lampe.add_child(h)
	P.teil(h, P.rolle(0.05, 0.05, 2.4, 8), "Kohle", Vector3(0, -1.3, 0))
	P.teil(h, P.rolle(1.35, 0.55, 1.1, 28), "Creme", Vector3(0, -2.9, 0))
	var glas := Look.stoff("Lampe")
	P.eigen(h, P.kugel(0.42), glas, Vector3(0, -3.25, 0), Vector3.ZERO, Vector3.ONE, "Birne")
	licht = OmniLight3D.new()
	licht.light_color = Color("ffd9a0")
	licht.omni_range = 19.0
	licht.omni_attenuation = 1.1
	licht.light_energy = 3.0
	licht.position.y = -3.6
	h.add_child(licht)

func _process(dt: float) -> void:
	_uhr += dt
	hell = move_toward(hell, 1.0 if an else 0.0, dt * 8.0)
	licht.light_energy = 3.0 * hell
	(lampe.get_node("Pendel/Birne") as Node3D).visible = hell > 0.5
	(lampe.get_node("Pendel") as Node3D).rotation = Vector3(0.03 * sin(_uhr * 0.9), 0, 0.025 * sin(_uhr * 0.7 + 1.0))
	(schalter.get_node("Wippe") as Node3D).rotation.x = 0.22 if an else -0.22
	var v := welt.gelaende.versatz(0, 0)
	lampe.position.y = LAMPE.y + _boden + 3.0 + v
	var soll := clampf(Spiel.stand.anteil(Spiel.bal), 0.0, 1.0)
	if absf(soll - _leer) > 0.01:
		_leer = soll
		for s in _stoffe:
			s.set_shader_parameter("leer", smoothstep(0.35, 1.0, soll))

## Löcher ziehen auch an Tapete und Gardinen
func loecher(l: PackedVector4Array) -> void:
	for s in _stoffe:
		s.set_shader_parameter("loecher", l)

# ---------- Körper ----------

## Die drei Wände als flache Kästen, Türen bleiben frei: [Mitte x, Mitte z, halbe Breite, halbe Tiefe]
static func kaesten() -> Array[Vector4]:
	var d := DICK * 0.5
	var t := Hausplan.TUER_BREIT * 0.5
	var l: Array[Vector4] = [Vector4(0, -H.y - d, H.x + DICK, d)]
	for e: Array in [[-1.0, Hausplan.TUER.y], [1.0, Hausplan.DURCHGANG.y]]:
		var x: float = e[0] * (H.x + d)
		var ab: float = e[1] - t
		var bis: float = e[1] + t
		l.append(Vector4(x, (-H.y + ab) * 0.5, d, (ab + H.y) * 0.5))
		l.append(Vector4(x, (bis + H.y) * 0.5, d, (H.y - bis) * 0.5))
	return l

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if not visible or p.y > _boden + HOCH - 0.3 or waende[0].rotation.x != 0.0:
		return p
	for k in kaesten():
		p = welt.aus_kasten(p, Vector3(k.x, 0, k.y), Vector2(k.z + r, k.w + r), 0.0)
	return p
