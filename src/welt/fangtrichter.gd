class_name Fangtrichter
extends Node3D
## Trichter im Nabel und der Trinkhalm nach oben ins Lager. Was hineinfällt, zählt sofort wie in der Mühle.
## Mit E wird man selbst hochgeschlürft. Die Trichter schwimmen auf der Masse und sinken mit ihr.

const FAHRT_S := 3.0
const WUCHS := 14.0                # m/s, so schnell schiebt sich der Halm aus dem Trichter
const OEFFNUNG := 2.95             # so hoch liegt der Rand im Modell
const UEBER := 2.7                # so hoch steht die Öffnung über dem Boden
const HALM_R := 0.62
const BALG_TIEFE := 0.16
const HALM_LUFT := 0.55  # so viel Platz bleibt zwischen Halm und Kamera
const HALM_WEIT := 9.0   # weiter vom Trichter weg hängt der Halm über den Köpfen
const KOPF_FREI := 2.6
const ERSTER := Vector2(5.2, 9.6)

class Stelle:
	var x := 0.0
	var z := 0.0
	var y := 0.0                  # Höhe der Öffnung
	var bild: Node3D
	var spieler: AnimationPlayer
	var halm: MeshInstance3D
	var bahn := Curve3D.new()
	var halm_y := INF
	var wuchs := 0.0              # Meter Halm, die schon nach oben gewachsen sind
	var stoss := Feder.new(160.0, 9.0)

var welt: Welt
var liste: Array[Stelle] = []
var form := Vector2.ONE           # Breite und Höhe, siehe Thema.trichter_form
var fahrt: Dictionary = {}        # Spieler -> [Stelle, Zeit]

func aufbauen(w: Welt, orte: Array, form_ := Vector2.ONE) -> void:
	welt = w
	form = form_
	for o: Array in (orte if not orte.is_empty() else [[ERSTER.x, ERSTER.y]]):
		_dazu(float(o[0]), float(o[1]))

func _dazu(x: float, z: float) -> void:
	var s := Stelle.new()
	s.x = x
	s.z = z
	s.y = welt.gelaende.hoehe(x, z) + UEBER * form.y
	s.bild = Node3D.new()
	var modell := Modelle.laden("fangtrichter")
	modell.position.y = -OEFFNUNG
	modell.rotation.y = atan2(-(0.0 - x), -(25.0 - z)) # der Halmansatz zeigt zur Mühle
	s.bild.add_child(modell)
	s.spieler = modell.find_child("AnimationPlayer", true, false)
	var licht := OmniLight3D.new()
	licht.light_color = Color("ffc074")
	licht.light_energy = 2.2
	licht.omni_range = 11.0
	licht.position = Vector3(0, 1.6, 0)
	s.bild.add_child(licht)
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
	liste[nr].y = welt.gelaende.hoehe(x, z) + UEBER * form.y
	liste[nr].halm_y = INF
	liste[nr].stoss.stoss(Vector3(0, 3, 0))
	_melden()

## Um so viel ist der Rand niedriger als beim großen Trichter.
func _fehlt() -> float:
	return UEBER * (1.0 - form.y)

func _melden() -> void:
	var o: Array[Vector3] = [welt.fusselfeld.trichter[0]]
	for s in liste:
		o.append(Vector3(s.x, s.y, s.z))
	welt.fusselfeld.trichter = o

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
	var unten := Vector3(s.x, s.y - (OEFFNUNG - 1.72) * form.y, s.z) + zur * 1.9 * form.x
	var seite := Vector3(s.x, s.y + _fehlt() - 1.0, s.z) + zur * 4.0
	c.add_point(unten, Vector3.ZERO, zur * 0.9)
	c.add_point(seite, -zur * 1.2 + Vector3.DOWN * 0.5, zur * 0.4 + Vector3.UP * 1.6)
	var oben := Vector3(lerpf(s.x, 0.0, 0.5), maxf(4.2, s.y + 5.0), 19.0)
	if s.y < Hoehle.DECKE: # der Halm muss durch das Abflussloch in der Decke
		var rand := Vector3(s.x, 0, s.z).normalized() * 1.4
		c.add_point(Vector3(rand.x * 1.5, Hoehle.DECKE - 5.5, rand.z * 1.5), Vector3(rand.x * 1.8, -3.0, rand.z * 1.8), Vector3(0, 2.6, 0))
		c.add_point(Vector3(rand.x, Hoehle.DECKE + 2.0, rand.z), Vector3(0, -3.0, 0), Vector3(0, 6.0, 0))
	else:
		c.add_point(seite.lerp(oben, 0.55) + Vector3(0, 1.2, -1.2), (seite - oben) * 0.18, (oben - seite) * 0.18)
	c.add_point(oben, Vector3(0, -2.4, -1.6), Vector3(0, 1.6, 2.0))
	c.add_point(Vector3(1.6, 6.9, 25.6), Vector3(0.6, 1.2, -2.0), Vector3(-0.4, -0.6, 0.8))
	s.bahn = c
	if s.halm.material_override == null:
		var st2 := ShaderMaterial.new()
		st2.shader = load("res://src/welt/halm.gdshader")
		s.halm.material_override = st2
	s.halm.mesh = _halm_netz(c, form.y)

const HALM_RING := 24
static var _halm_index := PackedInt32Array()

## Der Trichter sinkt beim Saugen ständig, dann wird der Halm neu gebaut. Darum direkt in fertige Listen, das geht schnell.
static func _halm_netz(c: Curve3D, anfang := 1.0) -> ArrayMesh:
	var grob := c.get_baked_points()
	var grob_hoch := c.get_baked_up_vectors()
	var punkte := PackedVector3Array()
	var hoch := PackedVector3Array()
	var bis := 0.0
	for i in grob.size(): # im Knick dreimal so fein, sonst sind die Falten eckig
		punkte.append(grob[i])
		hoch.append(grob_hoch[i])
		if i < grob.size() - 1:
			if bis > 1.4 and bis < 6.3:
				for t: float in [1.0 / 3.0, 2.0 / 3.0]:
					punkte.append(grob[i].lerp(grob[i + 1], t))
					hoch.append(grob_hoch[i].lerp(grob_hoch[i + 1], t).normalized())
			bis += grob[i].distance_to(grob[i + 1])
	var je := HALM_RING + 1
	var kreis := PackedVector2Array()
	for k in je:
		kreis.append(Vector2.from_angle(k * TAU / HALM_RING))
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array()
	v.resize(punkte.size() * je); n.resize(v.size()); uv.resize(v.size())
	var lang := 0.0
	var j := 0
	for i in punkte.size():
		var p := punkte[i]
		if i > 0:
			lang += p.distance_to(punkte[i - 1])
		var vorn := (punkte[mini(i + 1, punkte.size() - 1)] - punkte[maxi(i - 1, 0)]).normalized()
		var quer := vorn.cross(hoch[i]).normalized()
		var auf := quer.cross(vorn)
		var r := HALM_R * lerpf(anfang, 1.0, smoothstep(0.0, 2.4, lang)) + BALG_TIEFE * _balg(lang) # am kleinen Trichter fängt er dünner an
		var kipp := vorn * ((_balg(lang + 0.04) - _balg(lang - 0.04)) * BALG_TIEFE / 0.08)
		for k in je:
			var nrm := quer * kreis[k].x + auf * kreis[k].y
			v[j] = p + nrm * r
			n[j] = (nrm - kipp).normalized()
			uv[j] = Vector2(float(k) / HALM_RING, lang)
			j += 1
	var noetig := (punkte.size() - 1) * HALM_RING * 6
	while _halm_index.size() < noetig:
		var q := _halm_index.size() / (HALM_RING * 6) * je
		for k in HALM_RING:
			_halm_index.append_array([q + k, q + k + je, q + k + 1, q + k + 1, q + k + je, q + k + je + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = _halm_index.slice(0, noetig)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Der Ziehharmonika-Knick kurz hinter dem Trichter, 0 bis 1
static func _balg(l: float) -> float:
	return (0.5 + 0.5 * sin(l * TAU / 0.44)) * smoothstep(1.6, 2.2, l) * (1.0 - smoothstep(5.6, 6.2, l))

func getroffen(nr: int, menge: float) -> void:
	if nr < liste.size():
		liste[nr].stoss.stoss(Vector3(0, -minf(0.5 + menge * 0.01, 3.5), 0))
		if not liste[nr].spieler.is_playing():
			liste[nr].spieler.play("treffer")

# ---------- Mitfahren ----------

## Der Trichter steht im Weg, höher als sein Rand ist man drüber. Um den Halm geht man herum.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for s in liste:
		if p.y < s.y + _fehlt() - 0.4:
			p = welt._raus(p, s.x, s.z, 1.55 * form.x + r)
		if Vector2(p.x - s.x, p.z - s.z).length() < HALM_WEIT:
			for q in s.bahn.get_baked_points():
				if q.y > p.y - 0.3 and q.y < p.y + KOPF_FREI:
					p = welt._raus(p, q.x, q.z, HALM_R + HALM_LUFT + r)
	return p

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
		var soll := welt.gelaende.hoehe(s.x, s.z) + UEBER * form.y
		s.y = lerpf(s.y, soll, 1.0 - exp(-dt * (4.0 if soll > s.y else 1.6)))
		welt.fusselfeld.trichter[k + 1] = Vector3(s.x, s.y, s.z)
		var f := s.stoss.schritt(dt)
		var v := welt.gelaende.versatz(s.x, s.z)
		s.bild.position = Vector3(s.x, s.y + v + f.y * 0.12, s.z)
		s.bild.scale = Vector3(1.0 - f.y * 0.04, 1.0 + f.y * 0.06, 1.0 - f.y * 0.04) * Vector3(form.x, form.y, form.x)
		s.halm.position.y = v
		if absf(s.halm_y - s.y) > 0.5:
			_halm_legen(s)
		s.wuchs = minf(s.wuchs + dt * WUCHS, 200.0)
		s.halm.material_override.set_shader_parameter("gewachsen", s.wuchs)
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
