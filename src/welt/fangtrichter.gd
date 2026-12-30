class_name Fangtrichter
extends Node3D
## Trichter im Nabel und der Trinkhalm nach oben ins Lager. Was hineinfällt, zählt sofort wie in der Mühle.
## Mit E wird man selbst hochgeschlürft. Die Trichter schwimmen auf der Masse und sinken mit ihr.

const FAHRT_S := 3.0
const UEBER := 2.5                # so hoch steht die Öffnung über dem Boden
const HALM_R := 0.62
const BALG_TIEFE := 0.16
const ERSTER := Vector2(5.2, 9.6)

class Stelle:
	var x := 0.0
	var z := 0.0
	var y := 0.0                  # Höhe der Öffnung
	var bild: Node3D
	var halm: MeshInstance3D
	var bahn := Curve3D.new()
	var halm_y := INF
	var stoss := Feder.new(160.0, 9.0)

var welt: Welt
var liste: Array[Stelle] = []
var fahrt: Dictionary = {}        # Spieler -> [Stelle, Zeit]
var _stoff: ShaderMaterial

func aufbauen(w: Welt, orte: Array) -> void:
	welt = w
	for o: Array in (orte if not orte.is_empty() else [[ERSTER.x, ERSTER.y]]):
		_dazu(float(o[0]), float(o[1]))

func _dazu(x: float, z: float) -> void:
	var s := Stelle.new()
	s.x = x
	s.z = z
	s.y = welt.gelaende.hoehe(x, z) + UEBER
	s.bild = Modelle.laden("fangtrichter")
	if s.bild == null:
		s.bild = _trichter_formen()
	add_child(s.bild)
	s.halm = MeshInstance3D.new()
	add_child(s.halm)
	liste.append(s)
	_melden()

func setzen(nr: int, x: float, z: float) -> void:
	if nr >= liste.size():
		_dazu(x, z)
		return
	liste[nr].x = x
	liste[nr].z = z
	liste[nr].y = welt.gelaende.hoehe(x, z) + UEBER
	liste[nr].halm_y = INF
	liste[nr].stoss.stoss(Vector3(0, 3, 0))
	_melden()

func _melden() -> void:
	var o: Array[Vector3] = [welt.fusselfeld.trichter[0]]
	for s in liste:
		o.append(Vector3(s.x, s.y, s.z))
	welt.fusselfeld.trichter = o

## Trichter als Drehkörper: Rand aus Messing, Wand koralle, unten der Hals.
func _trichter_formen() -> Node3D:
	var n := Node3D.new()
	var wand := MeshInstance3D.new()
	wand.mesh = _drehen([Vector2(2.62, 0.0), Vector2(2.5, 0.05), Vector2(2.42, -0.08), Vector2(1.5, -1.0), Vector2(0.75, -1.65), Vector2(0.62, -2.1), Vector2(0.62, -2.6), Vector2(0.78, -2.6), Vector2(0.78, -2.05), Vector2(0.92, -1.6), Vector2(1.7, -0.95), Vector2(2.62, 0.0)], 40)
	wand.material_override = Look.stoff("Koralle")
	n.add_child(wand)
	for r: Array in [[2.6, 0.13, 0.02, "Messing"], [0.8, 0.12, -1.75, "Messing"], [1.72, 0.05, -0.92, "Creme"]]:
		var t := TorusMesh.new()
		t.inner_radius = r[0] - r[1]
		t.outer_radius = r[0] + r[1]
		t.rings = 40
		t.ring_segments = 10
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.position.y = r[2]
		mi.material_override = Look.stoff(r[3])
		n.add_child(mi)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffc074")
	licht.light_energy = 2.2
	licht.omni_range = 11.0
	licht.position = Vector3(0, 1.6, 0)
	n.add_child(licht)
	return n

static func _drehen(profil: Array, seiten: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in seiten + 1:
		var a := k * TAU / seiten
		for p: Vector2 in profil:
			st.set_uv(Vector2(float(k) / seiten, p.y))
			st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	var n := profil.size()
	for k in seiten:
		for i in n - 1:
			var q := k * n + i
			for e: int in [q, q + 1, q + n, q + 1, q + n + 1, q + n]:
				st.add_index(e)
	st.generate_normals()
	return st.commit()

## Der Halm: vom Hals des Trichters zur Seite, an der Wand hinauf, über den Rand bis zur Mühle.
func _halm_legen(s: Stelle) -> void:
	s.halm_y = s.y
	var c := Curve3D.new()
	c.bake_interval = 0.11
	var zur := Vector3(-s.x, 0, 25.0 - s.z).normalized()
	var unten := Vector3(s.x, s.y - 2.55, s.z)
	var seite := Vector3(s.x, s.y - 2.2, s.z) + zur * 3.3
	c.add_point(unten, Vector3.ZERO, Vector3.DOWN * 1.2)
	c.add_point(seite, -zur * 1.6 + Vector3.DOWN * 0.9, zur * 0.4 + Vector3.UP * 1.6)
	var oben := Vector3(lerpf(s.x, 0.0, 0.5), maxf(4.2, s.y + 5.0), 19.0)
	c.add_point(seite.lerp(oben, 0.55) + Vector3(0, 1.2, -1.2), (seite - oben) * 0.18, (oben - seite) * 0.18)
	c.add_point(oben, Vector3(0, -2.4, -1.6), Vector3(0, 1.6, 2.0))
	c.add_point(Vector3(1.6, 6.9, 25.6), Vector3(0.6, 1.2, -2.0), Vector3(-0.4, -0.6, 0.8))
	s.bahn = c
	var punkte := c.get_baked_points()
	var hoch := c.get_baked_up_vectors()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := 24
	var lang := 0.0
	for i in punkte.size():
		if i > 0:
			lang += punkte[i].distance_to(punkte[i - 1])
		var vorn := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized()
		var quer := vorn.cross(hoch[i]).normalized()
		var r := HALM_R + BALG_TIEFE * _balg(lang)
		for k in ring + 1:
			var w := k * TAU / ring
			var nrm := quer * cos(w) + quer.cross(vorn) * sin(w)
			st.set_normal((nrm - vorn * (_balg(lang + 0.04) - _balg(lang - 0.04)) * BALG_TIEFE / 0.08).normalized())
			st.set_uv(Vector2(float(k) / ring, lang))
			st.add_vertex(punkte[i] + nrm * r)
	for i in punkte.size() - 1:
		for k in ring:
			var q := i * (ring + 1) + k
			for e: int in [q, q + ring + 1, q + 1, q + 1, q + ring + 1, q + ring + 2]:
				st.add_index(e)
	s.halm.material_override = _halm_stoff()
	s.halm.mesh = st.commit()

## Der Ziehharmonika-Knick kurz hinter dem Trichter, 0 bis 1
static func _balg(l: float) -> float:
	return (0.5 + 0.5 * sin(l * TAU / 0.44)) * smoothstep(1.6, 2.2, l) * (1.0 - smoothstep(5.6, 6.2, l))

func _halm_stoff() -> ShaderMaterial:
	if _stoff == null:
		_stoff = ShaderMaterial.new()
		_stoff.shader = load("res://src/welt/halm.gdshader")
	return _stoff

func getroffen(nr: int, menge: float) -> void:
	if nr < liste.size():
		liste[nr].stoss.stoss(Vector3(0, -minf(0.5 + menge * 0.01, 3.5), 0))

# ---------- Mitfahren ----------

func in_der_naehe(ort: Vector3) -> int:
	for k in liste.size():
		if Vector2(ort.x - liste[k].x, ort.z - liste[k].z).length() < 4.2 and absf(ort.y - liste[k].y) < 6.0:
			return k
	return -1

func faehrt(wer: int) -> bool:
	return fahrt.has(wer)

func einsteigen(sp: Spieler, nr: int) -> void:
	fahrt[sp.id] = [nr, 0.0]
	sp.gebunden = true
	Klang.spiele_flach("halmfahrt")

func _process(dt: float) -> void:
	for k in liste.size():
		var s := liste[k]
		var soll := welt.gelaende.hoehe(s.x, s.z) + UEBER
		s.y = lerpf(s.y, soll, 1.0 - exp(-dt * (4.0 if soll > s.y else 1.6)))
		welt.fusselfeld.trichter[k + 1] = Vector3(s.x, s.y, s.z)
		var f := s.stoss.schritt(dt)
		var v := welt.gelaende.versatz(s.x, s.z)
		s.bild.position = Vector3(s.x, s.y + v + f.y * 0.12, s.z)
		s.bild.scale = Vector3(1.0 - f.y * 0.04, 1.0 + f.y * 0.06, 1.0 - f.y * 0.04)
		s.halm.position.y = v
		if absf(s.halm_y - s.y) > 0.5:
			_halm_legen(s)
	for wer: int in fahrt.keys():
		var sp: Spieler = welt.spieler.get(wer)
		var e: Array = fahrt[wer]
		e[1] += dt / FAHRT_S
		if sp == null:
			fahrt.erase(wer)
			continue
		var bahn: Curve3D = liste[e[0]].bahn
		var t := clampf(e[1], 0.0, 1.0)
		var weg := bahn.get_baked_length() * t * t * (3.0 - 2.0 * t)
		sp.ort = bahn.sample_baked(weg) - Vector3.UP * Spieler.AUGE * 0.55
		if t >= 1.0:
			fahrt.erase(wer)
			sp.gebunden = false
			sp.schleudern(Vector3(4.2, 6.5, 3.6))
			Klang.spiele_flach("plopp")
			welt.effekte.zeigen("flusen", sp.ort + Vector3.UP)

func packen() -> Array:
	var a := []
	for s in liste:
		a.append([snappedf(s.x, 0.01), snappedf(s.z, 0.01)])
	return a
