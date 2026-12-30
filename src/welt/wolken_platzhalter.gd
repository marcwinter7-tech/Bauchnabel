class_name WolkenPlatzhalter
extends RockoPlatzhalter
## Netze und Stoffe der Wolkenwolle (Schicht 19) und alles, was aus Blender-Modellen (bauchnabel-quellen/werkzeuge/schicht_19.py)
## und Wolle zusammengesetzt wird: Schafe, Blitzgabel, Regenmühle, Anleger.

const STOFFE := {                      # Name: Werte für wolkenwolle.gdshader
	"gewitter": {"boden_folgen": true, "kachel": 0.22, "quillt": 0.05},
	"watte": {"instanz": false, "boden_folgen": true, "schwebt": 0.28, "weich": 0.5, "kachel": 0.8, "auf": 0.9},
	"wolkenwolle": {"instanz": true, "kachel": 0.25},
	"wolkenwolle_nah": {"instanz": false, "kachel": 1.6, "weich": 0.45, "dunst": 0.0},
	"wolken_boden": {"instanz": false, "hoehenfeld": true, "kachel": 0.35},
}

static var _wetter := [0.0, 0.0]

static func stoff(name: String) -> ShaderMaterial:
	if not Look._mat.has(name):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/wolkenwolle.gdshader")
		m.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		m.set_shader_parameter("faser", load("res://assets/texturen/faser_hoehe.png"))
		m.set_shader_parameter("bausch", load("res://assets/texturen/wollbausch.png"))
		for q: String in STOFFE[name]:
			m.set_shader_parameter(q, STOFFE[name][q])
		m.set_shader_parameter("tag", _wetter[0])
		m.set_shader_parameter("dunkel", _wetter[1])
		m.set_shader_parameter("sonne", -Look.RIESEN["groesster"]["richtung"])
		Look._mat[name] = m
	return Look._mat[name]

## Alle Stoffe, die Look.material() sonst nicht kennt. Muss vor dem Aufbau der Schicht gerufen sein.
static func anmelden() -> void:
	for name: String in STOFFE:
		stoff(name)

static func flugstoff(farbe: Color, regen := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/welt/wolkenflug.gdshader")
	m.set_shader_parameter("farbe", farbe)
	m.set_shader_parameter("regen", regen)
	return m

static func deckenstoff() -> ShaderMaterial:
	if not _stoffe.has("wolkendecke"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/wolkenhimmel.gdshader")
		_stoffe["wolkendecke"] = m
	return _stoffe["wolkendecke"]

## Dunst unter den Bänken, für alle, denen die Tiefe zu tief ist
static func dunststoff() -> ShaderMaterial:
	if not _stoffe.has("wolkendunst"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/wolkendunst.gdshader")
		_stoffe["wolkendunst"] = m
	return _stoffe["wolkendunst"]

static func pfuetzenstoff() -> ShaderMaterial:
	if not _stoffe.has("sternenpfuetze"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/sternenpfuetze.gdshader")
		_stoffe["sternenpfuetze"] = m
	return _stoffe["sternenpfuetze"]

## tag 0 Mittag bis 1 Abend, dunkel 0 bis 1 vor dem großen Regen. himmel = der Himmel des Riesen, damit er unten dazu passt.
static var _eigene: Array = []         # WeakRef auf die Stoffe einzelner Wolken (laune_setzen)

static func wetter(tag: float, dunkel: float, himmel: ShaderMaterial = null) -> void:
	_wetter = [tag, dunkel]
	var l: Array = STOFFE.keys().map(func(n: String) -> ShaderMaterial: return stoff(n))
	l.append_array([deckenstoff(), pfuetzenstoff(), dunststoff()])
	if himmel:
		l.append(himmel)
	_eigene = _eigene.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	l.append_array(_eigene.map(func(w: WeakRef) -> ShaderMaterial: return w.get_ref())) # Amboss und Schafe werden mit dunkel
	for m: ShaderMaterial in l:
		m.set_shader_parameter("tag", tag)
		m.set_shader_parameter("dunkel", dunkel)

static func traum(farbe: Color, staerke: float) -> void:
	for n: String in STOFFE:
		stoff(n).set_shader_parameter("wtraumfarbe", farbe)
		stoff(n).set_shader_parameter("wtraum", staerke)
	deckenstoff().set_shader_parameter("wtraumfarbe", farbe)
	deckenstoff().set_shader_parameter("wtraum", staerke)

# ---------- Wolkennetze ----------

## Name wie "GewitterNah2", "WatteFern0", "BallenNah1", "BankNah0", "Amboss". Ungefähr 1 m groß, die Mitte sitzt im Ursprung.
## Der Kern kommt aus Blender (bauchnabel-quellen/wolken/wolken.py), darüber liegen Bäusche: Datei, Anzahl nah und fern, Größe
const FORMEN := {"Gewitter": ["gestein_gewitter", 800, 240, 0.165], "Bank": ["wolkenbank", 520, 170, 0.155], "Watte": ["gestein_watte", 34, 12, 0.25], "Ballen": ["gestein_watte", 70, 16, 0.24], "Amboss": ["amboss", 3400, 0, 0.085]}

static func netz(name: String) -> ArrayMesh:
	if not _netze.has(name):
		var art: String = FORMEN.keys().filter(func(q: String) -> bool: return name.begins_with(q))[0]
		var d: Array = FORMEN[art]
		var fern := name.contains("Fern")
		_netze[name] = bauschen(Look.netz(d[0], name), d[2] if fern else d[1], d[3] * (1.5 if fern else 1.0), 77 + int(name[-1]))
	return _netze[name]

## Legt Bäusche aus echter Wolle (texturen/wollbausch.png) über ein Netz: lauter kleine Karten, die sich im Shader zur Kamera drehen.
## Alle vier Ecken liegen auf demselben Punkt. UV = Ecke, UV2 = (1 + Größe, Zufall), Normale und Farbe erben sie von der Wolke.
static func bauschen(kern: Mesh, anzahl: int, gross: float, saat := 1) -> ArrayMesh:
	var q := kern.surface_get_arrays(0)
	var v: PackedVector3Array = q[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = q[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = q[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = q[Mesh.ARRAY_INDEX]
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var summe := PackedFloat32Array()
	var ganz := 0.0
	for t in range(0, ix.size(), 3):
		ganz += (v[ix[t + 1]] - v[ix[t]]).cross(v[ix[t + 2]] - v[ix[t]]).length()
		summe.append(ganz)
	var o := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	for k in anzahl: # gleichmäßig über die Fläche, mit kleinem Versatz
		var t := mini(summe.bsearch((k + z.randf()) / anzahl * ganz), summe.size() - 1) * 3
		var a := z.randf()
		var b := z.randf()
		if a + b > 1.0:
			a = 1.0 - a
			b = 1.0 - b
		var p := v[ix[t]] * (1.0 - a - b) + v[ix[t + 1]] * a + v[ix[t + 2]] * b
		var nn := (n[ix[t]] * (1.0 - a - b) + n[ix[t + 1]] * a + n[ix[t + 2]] * b).normalized()
		var f := (c[ix[t]] * (1.0 - a - b) + c[ix[t + 1]] * a + c[ix[t + 2]] * b).lerp(Color(0.86, 0.86, 0.86), 0.35)
		var g := gross * lerpf(0.6, 1.45, pow(z.randf(), 1.6))
		var zu := z.randf()
		for e in 4:
			o[0].append(p)
			o[1].append((nn + p.normalized() * 0.9).normalized()) # weicher Verlauf, sonst sieht man einzelne Scheiben
			o[2].append(f)
			o[3].append(Vector2(e % 2, e / 2))
			o[4].append(Vector2(1.0 + g, zu))
		o[5].append_array([k * 4, k * 4 + 1, k * 4 + 2, k * 4 + 1, k * 4 + 3, k * 4 + 2])
	for i in v.size(): # der glatte Kern zieht sich zurück und schließt nur noch die Lücken
		v[i] -= n[i] * gross * 0.24
	var innen := []
	innen.resize(Mesh.ARRAY_MAX)
	innen[Mesh.ARRAY_VERTEX] = v
	innen[Mesh.ARRAY_NORMAL] = n
	innen[Mesh.ARRAY_COLOR] = c
	innen[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, innen)
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = o[0]
	l[Mesh.ARRAY_NORMAL] = o[1]
	l[Mesh.ARRAY_COLOR] = o[2]
	l[Mesh.ARRAY_TEX_UV] = o[3]
	l[Mesh.ARRAY_TEX_UV2] = o[4]
	l[Mesh.ARRAY_INDEX] = o[5]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	m.custom_aabb = m.get_aabb().grow(gross * 0.7)
	return m

## Ein einzelnes Wölkchen für Kleinkram
static func woelkchen(art := "WatteNah0", nah := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz(art)
	m.material_override = stoff("wolkenwolle_nah" if nah else "wolkenwolle")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

## Viele Wolken auf einmal: [Lage, Laune, Leuchten]
static func feld(art: String, liste: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz(art)
	mm.instance_count = liste.size()
	for i in liste.size():
		mm.set_instance_transform(i, liste[i][0])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(liste[i][1], liste[i][2], 0, fmod(i * 0.618, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff("wolkenwolle")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ---------- Blitze ----------

## Ein leuchtendes Band entlang einer Linie, das immer zur Kamera zeigt, ist zu teuer. Zwei gekreuzte Bänder tun es auch.
static func band(punkte: PackedVector3Array, breit: float, spitz := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band_dazu(st, punkte, breit, 0.0, 1.0, spitz)
	return st.commit()

static func _band_dazu(st: SurfaceTool, p: PackedVector3Array, breit: float, von: float, bis: float, spitz: bool) -> void:
	for quer in 2:
		for i in p.size() - 1:
			var weg := (p[i + 1] - p[i]).normalized()
			var seite := weg.cross(Vector3.UP if absf(weg.y) < 0.9 else Vector3.RIGHT).normalized()
			if quer == 1:
				seite = seite.cross(weg)
			var ecken := []
			for q in 2:
				var t := float(i + q) / (p.size() - 1)
				var b := breit * (1.0 - 0.8 * t if spitz else 1.0)
				for s in 2:
					ecken.append([p[i + q] + seite * b * (s - 0.5), Vector2(s, lerpf(von, bis, t))])
			for e: int in [0, 1, 2, 1, 3, 2]:
				st.set_color(Color.WHITE)
				st.set_uv(ecken[e][1])
				st.add_vertex(ecken[e][0])

## Wächst wie eine Wurzel: ein zitternder Stamm, daran Äste, die sich noch einmal teilen. UV.y = wann das Stück dran ist
static func wurzel(von: Vector3, nach: Vector3, saat: int, breit := 0.16, aeste := 6) -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stamm := _zitterlinie(von, nach, 10, von.distance_to(nach) * 0.07, z)
	_band_dazu(st, stamm, breit, 0.0, 0.8, true)
	for k in aeste:
		var i := z.randi_range(3, 9)
		var hin := (nach - von) * z.randf_range(0.18, 0.42) + Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)).normalized() * von.distance_to(nach) * 0.3
		var ast := _zitterlinie(stamm[i], stamm[i] + hin, 5, hin.length() * 0.10, z)
		_band_dazu(st, ast, breit * 0.55, 0.08 * i, minf(1.0, 0.08 * i + 0.3), true)
		_band_dazu(st, _zitterlinie(ast[3], ast[3] + hin.rotated(Vector3.UP, z.randf_range(-1, 1)) * 0.45, 4, hin.length() * 0.06, z), breit * 0.35, minf(0.9, 0.08 * i + 0.2), 1.0, true)
	return st.commit()

static func _zitterlinie(a: Vector3, b: Vector3, n: int, zitter: float, z: RandomNumberGenerator) -> PackedVector3Array:
	var l := PackedVector3Array()
	for i in n + 1:
		var t := float(i) / n
		l.append(a.lerp(b, t) + Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)) * zitter * sin(t * PI))
	return l

# ---------- Werkzeuge ----------

## Hände mit dem Einmachglas des Wirbelglases, daran eine zweizinkige Gabel. Im Glas haben drei Blitze Platz.
static func gabel_in_haenden() -> Node3D:
	var w := Look.werkzeug_laden("wirbelglas")
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	var glas := w.find_child("Glas", true, false) as Node3D
	for n: Node3D in glas.get_children():
		n.visible = n.name.begins_with("Glas")
	_gabel_anbauen(glas, true)
	return w

static func _gabel_anbauen(an: Node3D, hand: bool) -> void:
	an.add_child(Modelle.laden("blitzgabel_teil", hand))
	if hand:
		in_die_hand(an.get_child(-1))
	for k in 3:
		var b := MeshInstance3D.new()
		b.name = "Blitz_%d" % (k + 1)
		b.mesh = wurzel(Vector3(-0.045 + 0.045 * k, -0.045, 0), Vector3(-0.03 + 0.03 * k, 0.055, 0.02), 40 + k, 0.012, 3)
		b.material_override = flugstoff(Color(0.62, 0.80, 1.0, 1.0))
		b.layers = 3 if hand else 1
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		an.add_child(b)
	var sp := Node3D.new()
	sp.name = "Muendung_gabel"
	sp.position = Vector3(0, 0.02, -0.46)
	an.add_child(sp)

# ---------- Leute und Sachen ----------

## Schaf aus Wolke, 1,6 m. Knoten Kopf, Leib und vier Beine aus Dunst
static func schaf(schwarz := false) -> Node3D:
	var n := Node3D.new()
	var leib := woelkchen("BallenNah0")
	leib.name = "Leib"
	leib.position.y = 0.92
	leib.scale = Vector3(1.25, 1.05, 1.7)
	n.add_child(leib)
	var kopf := Node3D.new()
	kopf.name = "Kopf"
	kopf.position = Vector3(0, 1.18, 0.74)
	n.add_child(kopf)
	var modell := Modelle.laden("wolkenschaf")
	for name: String in ["Kopf_schwarz"] if schwarz else ["Kopf", "Glocke"]: # die Lider hängen am Kopf
		var t := modell.find_child(name, true, false) as Node3D
		t.get_parent().remove_child(t)
		t.owner = null
		kopf.add_child(t)
	modell.free()
	var schopf := woelkchen("WatteNah1")
	schopf.position = Vector3(0, 0.22, -0.02)
	schopf.scale = Vector3.ONE * 0.5
	kopf.add_child(schopf)
	for k in 4:
		var b := woelkchen("WatteNah2")
		b.name = "Bein%d" % k
		b.position = Vector3(-0.22 if k % 2 else 0.22, 0.42, -0.34 if k < 2 else 0.36)
		b.scale = Vector3(0.28, 0.9, 0.28)
		n.add_child(b)
	return n

## Laune eines Schafs oder einer kleinen Wolke: Jedes bekommt seinen eigenen Stoff.
static func laune_setzen(n: Node3D, laune: float, leuchten := 0.0) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var s := m.material_override as ShaderMaterial
		if s == null or not s.shader == stoff("wolkenwolle").shader:
			continue
		if not m.has_meta("eigen"):
			m.material_override = s.duplicate()
			m.set_meta("eigen", true)
			s = m.material_override
			s.set_shader_parameter("instanz", false)
			_eigene.append(weakref(s))
			s.set_shader_parameter("tag", _wetter[0])
			s.set_shader_parameter("dunkel", _wetter[1])
		s.set_shader_parameter("laune", laune)
		s.set_shader_parameter("leuchten", leuchten)

## Hut und Hirtenstab, für eine Milbe
static func hirtenset() -> Node3D:
	return Modelle.laden("hirtenset")

## Wasserrad mit eigener kleiner Wolke
static func regenmuehle() -> Node3D:
	var n := Modelle.laden("regenmuehle")
	var w := woelkchen("BankNah1")
	w.name = "Wolke"
	w.position.y = 4.1
	w.scale = Vector3(3.0, 3.4, 3.0)
	n.add_child(w)
	return n

## Barometer mit drei Bildern und einem Zeiger, 0,9 m
static func barometer() -> Node3D:
	return Modelle.laden("barometer")

## 12 m lang, gefaltet aus kariertem Papier. Auf dem linken Flügel steht etwas in krakeliger Schrift.
static func papierflieger() -> Node3D:
	return Modelle.laden("papierflieger")

## Topf am Ende des Regenbogens
static func regenbogentopf() -> Node3D:
	return Modelle.laden("regenbogentopf")

static func funde() -> Node3D:
	return Modelle.laden("funde_19")

## Steg aus Eisstielen, daran vier Wölkchen wie Boote
static func wolkenanleger() -> Node3D:
	var n := Modelle.laden("wolkenanleger")
	for k in 4:
		var w := woelkchen("BankNah%d" % (k % 3))
		w.position = (n.find_child("Sitz_%d" % (k + 1), true, false) as Node3D).position
		w.scale = Vector3(1.8, 1.5, 2.2)
		n.add_child(w)
	return n
