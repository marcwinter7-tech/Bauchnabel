class_name WolkenPlatzhalter
extends RockoPlatzhalter
## Netze und Stoffe der Wolkenwolle (Schicht 19), solange es die Blender-Modelle nicht gibt. Liegt eine Datei aus der Liste ALLE in
## assets/modelle, nimmt modell() sie von selbst. Wolken sind sternförmige Netze aus vielen Kugeln, weich nur am Rand.

const ALLE := ["blitzgabel", "wolkenzieher", "wolkenschaf", "hirtenset", "regenmuehle", "barometer", "papierflieger", "regenbogentopf", "funde_19", "wolkenanleger", "amboss"]
const STOFFE := {                      # Name: Werte für wolkenwolle.gdshader
	"gewitter": {"boden_folgen": true, "kachel": 0.22, "quillt": 0.05},
	"watte": {"instanz": false, "boden_folgen": true, "schwebt": 0.28, "weich": 0.5, "kachel": 0.8},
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

## Name wie "GewitterNah2", "WatteFern0", "BallenNah1", "BankNah0". Ungefähr 1 m groß, die Mitte sitzt im Ursprung.
static func netz(name: String) -> ArrayMesh:
	if _netze.has(name):
		return _netze[name]
	var fein := 0 if name.contains("Fern") else 1
	var nr := int(name[-1])
	var kugeln := []
	var z := RandomNumberGenerator.new()
	var stufe := 2
	if name.begins_with("Gewitter"): # unten flach, oben quillt es: ein kleiner Turm
		z.seed = 190 + nr
		stufe = 2 + 2 * fein
		for ring in 3:
			var n: int = [7, 6, 4][ring]
			for k in n:
				var a := k * TAU / n + z.randf_range(-0.3, 0.3) + ring
				var weit: float = [0.27, 0.23, 0.13][ring] * z.randf_range(0.85, 1.15)
				kugeln.append([Vector3(sin(a) * weit, [-0.24, 0.02, 0.27][ring] + z.randf_range(-0.05, 0.05), cos(a) * weit), [0.20, 0.215, 0.19][ring] * z.randf_range(0.85, 1.15)])
		kugeln.append([Vector3(z.randf_range(-0.06, 0.06), 0.38, z.randf_range(-0.06, 0.06)), 0.14])
	elif name.begins_with("Bank"): # breit und flach wie eine Schäfchenwolke
		z.seed = 290 + nr
		stufe = 2 + fein
		kugeln.append([Vector3.ZERO, 0.32])
		for ring in 2: # dicht an dicht, sonst reißt das Netz zwischen zwei Buckeln auf
			for k in [6, 10][ring]:
				var a: float = (k + z.randf_range(-0.22, 0.22)) * TAU / [6, 10][ring] + ring
				var weit: float = [0.19, 0.37][ring] * z.randf_range(0.9, 1.1)
				kugeln.append([Vector3(sin(a) * weit, z.randf_range(-0.04, 0.05), cos(a) * weit * 0.78), [0.25, 0.185][ring] * z.randf_range(0.88, 1.14)])
	else:
		z.seed = (390 if name.begins_with("Watte") else 490) + nr
		stufe = 1 + fein + int(name.begins_with("Ballen") and fein == 1)
		for k in 7 if name.begins_with("Watte") else 11:
			var d := Vector3(z.randf_range(-1, 1), z.randf_range(-0.7, 0.7), z.randf_range(-1, 1)).normalized()
			kugeln.append([d * z.randf_range(0.14, 0.24), z.randf_range(0.19, 0.29)])
	_netze[name] = _quellen(kugeln, stufe, name.begins_with("Gewitter"), 0.62 if name.begins_with("Bank") else 1.0)
	return _netze[name]

## Von der Mitte aus in jede Richtung bis zur äußersten Kugel. In den Fugen zwischen zwei Kugeln liegt Schatten.
static func _quellen(kugeln: Array, stufe: int, flach: bool, platt := 1.0) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	_ikosaeder(stufe, v, ix)
	var farbe := PackedColorArray()
	var rr := PackedFloat32Array()
	for i in v.size():
		var d := v[i]
		var weit := 0.0
		var zweit := 0.0
		var summe := 0.0
		for k: Array in kugeln:
			var o: Vector3 = k[0]
			var b := d.dot(o)
			var q: float = b * b - o.length_squared() + k[1] * k[1]
			if q <= 0.0:
				continue
			var r := b + sqrt(q)
			summe += exp(r * 34.0)
			if r > weit:
				zweit = weit
				weit = r
			elif r > zweit:
				zweit = r
		var r := maxf(0.05, log(maxf(summe, 1.0)) / 34.0)
		rr.append(r)
		var f := lerpf(0.35, 1.0, smoothstep(0.0, 0.05, weit - zweit))
		farbe.append(Color(f, f, f))
	for mal in 9: # hinter einem Buckel fiele das Netz senkrecht ab und risse in Zacken: dort steigt es sanfter an
		var ruhig := true
		for t in range(0, ix.size(), 3):
			for e in 3:
				var i := ix[t + e]
				var j := ix[t + (e + 1) % 3]
				var steil := 1.0 - 1.5 * v[i].distance_to(v[j])
				if rr[j] < rr[i] * steil - 0.0005:
					rr[j] = rr[i] * steil
					ruhig = false
				elif rr[i] < rr[j] * steil - 0.0005:
					rr[i] = rr[j] * steil
					ruhig = false
		if ruhig:
			break
	for i in v.size():
		v[i] *= rr[i]
		if flach and v[i].y < -0.36:
			v[i].y = lerpf(v[i].y, -0.36, 0.8)
		v[i].y *= platt
	var n := PackedVector3Array()
	n.resize(v.size())
	for t in range(0, ix.size(), 3):
		var a := v[ix[t]]
		var fl := (v[ix[t + 2]] - a).cross(v[ix[t + 1]] - a)
		for e in 3:
			n[ix[t + e]] += fl
	for i in n.size():
		n[i] = n[i].normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = farbe
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func _ikosaeder(stufe: int, v: PackedVector3Array, ix: PackedInt32Array) -> void:
	var t := (1.0 + sqrt(5.0)) / 2.0
	for p: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		v.append(p.normalized())
	var d := PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for s in stufe:
		var mitten := {}
		var neu := PackedInt32Array()
		for f in range(0, d.size(), 3):
			var m := PackedInt32Array()
			for e in 3:
				var a := d[f + e]
				var b := d[f + (e + 1) % 3]
				var k := mini(a, b) * 100000 + maxi(a, b)
				if not mitten.has(k):
					mitten[k] = v.size()
					v.append((v[a] + v[b]).normalized())
				m.append(mitten[k])
			neu.append_array([d[f], m[0], m[2], d[f + 1], m[1], m[0], d[f + 2], m[2], m[1], m[0], m[1], m[2]])
		d = neu
	for f in range(0, d.size(), 3): # Godot will die Vorderseite im Uhrzeigersinn
		ix.append_array([d[f], d[f + 2], d[f + 1]])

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
	if gibt_es("blitzgabel"):
		return Look.werkzeug_laden("blitzgabel")
	var w := Look.werkzeug_laden("wirbelglas")
	for n: String in ["kauf_riesenruessel", "kauf_zwillingssturm"]:
		(w.find_child(n, true, false) as Node3D).visible = false
	var glas := w.find_child("Glas", true, false) as Node3D
	for n: Node3D in glas.get_children():
		n.visible = n.name.begins_with("Glas")
	_gabel_anbauen(glas, true)
	return w

static func _gabel_anbauen(an: Node3D, hand: bool) -> void:
	var neu := func(netz_: Mesh, stoff_: String, ort: Vector3, dreh := Vector3.ZERO) -> void:
		if hand:
			_hand(an, netz_, stoff_, ort, dreh)
		else:
			teil(an, netz_, stoff_, ort, dreh)
	neu.call(rolle(0.010, 0.010, 0.20, 10), "Messing", Vector3(0, 0.02, -0.17), Vector3(PI * 0.5, 0, 0))
	neu.call(rolle(0.020, 0.020, 0.07, 12), "Kork", Vector3(0, 0.02, -0.10), Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		neu.call(rolle(0.007, 0.007, 0.10, 8), "Messing", Vector3(0.032 * s, 0.02, -0.285), Vector3(PI * 0.5, 0.55 * s, 0))
		neu.call(rolle(0.006, 0.003, 0.14, 8), "Messing", Vector3(0.056 * s, 0.02, -0.385), Vector3(-PI * 0.5, 0, 0))
		neu.call(kugel(0.011), "Kupfer", Vector3(0.056 * s, 0.02, -0.455))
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
	if gibt_es("wolkenschaf"):
		return Modelle.laden("wolkenschaf")
	var n := Node3D.new()
	var leib := woelkchen("BallenNah0")
	leib.name = "Leib"
	leib.position.y = 0.95
	leib.scale = Vector3(1.25, 1.05, 1.7)
	n.add_child(leib)
	var kopf := Node3D.new()
	kopf.name = "Kopf"
	kopf.position = Vector3(0, 1.25, 0.82)
	n.add_child(kopf)
	var ton := "Kohle" if schwarz else "Creme"
	teil(kopf, kugel(0.24), ton, Vector3(0, 0, 0.05), Vector3.ZERO, Vector3(0.8, 0.95, 1.2))
	for s: float in [-1.0, 1.0]:
		teil(kopf, kugel(0.13), ton, Vector3(0.26 * s, 0.05, -0.05), Vector3(0, 0, 0.5 * s), Vector3(1.5, 0.5, 0.8))
		teil(kopf, kugel(0.05), "Auge", Vector3(0.10 * s, 0.09, 0.27))
		teil(kopf, kugel(0.026), "Kohle", Vector3(0.10 * s, 0.09, 0.313))
	var schopf := woelkchen("WatteNah1")
	schopf.position = Vector3(0, 0.22, -0.02)
	schopf.scale = Vector3.ONE * 0.5
	kopf.add_child(schopf)
	for k in 4:
		var b := woelkchen("WatteNah2")
		b.name = "Bein%d" % k
		b.position = Vector3(-0.35 if k % 2 else 0.35, 0.38, -0.5 if k < 2 else 0.5)
		b.scale = Vector3(0.26, 0.85, 0.26)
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
	if gibt_es("hirtenset"):
		return Modelle.laden("hirtenset")
	var n := Node3D.new()
	teil(n, rolle(0.42, 0.42, 0.04, 24), "HolzHell", Vector3(0, 1.30, 0))
	teil(n, rolle(0.22, 0.17, 0.2, 20), "HolzHell", Vector3(0, 1.41, 0))
	teil(n, reif(0.21, 0.025), "Koralle", Vector3(0, 1.34, 0))
	teil(n, rolle(0.03, 0.03, 1.7, 8), "Holz", Vector3(0.55, 0.85, 0.1))
	var haken := TorusMesh.new()
	haken.inner_radius = 0.10
	haken.outer_radius = 0.16
	teil(n, haken, "Holz", Vector3(0.68, 1.72, 0.1), Vector3(PI * 0.5, 0, 0))
	return n

## Wasserrad mit eigener kleiner Wolke
static func regenmuehle() -> Node3D:
	if gibt_es("regenmuehle"):
		return Modelle.laden("regenmuehle")
	var n := Node3D.new()
	var rad := Node3D.new()
	rad.name = "Rad"
	rad.position.y = 1.5
	n.add_child(rad)
	for s: float in [-0.22, 0.22]:
		teil(rad, reif(1.1, 0.055), "Holz", Vector3(0, 0, s), Vector3(PI * 0.5, 0, 0))
	teil(rad, rolle(0.12, 0.12, 0.9), "Messing", Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	for k in 10:
		var a := k * TAU / 10.0
		teil(rad, kasten(0.34, 0.05, 0.5), "HolzHell", Vector3(sin(a), cos(a), 0) * 1.05, Vector3(0, 0, -a + 0.5))
		if k % 2 == 0:
			teil(rad, kasten(0.05, 1.05, 0.06), "Holz", Vector3(sin(a), cos(a), 0) * 0.55, Vector3(0, 0, -a))
	for s: float in [-0.5, 0.5]:
		teil(n, kasten(0.16, 1.7, 0.12), "HolzDunkel", Vector3(0, 0.75, s))
	var w := woelkchen("BankNah1")
	w.name = "Wolke"
	w.position.y = 4.1
	w.scale = Vector3(3.0, 3.4, 3.0)
	n.add_child(w)
	return n

## Barometer mit drei Bildern und einem Zeiger, 0,9 m
static func barometer() -> Node3D:
	if gibt_es("barometer"):
		return Modelle.laden("barometer")
	var n := Node3D.new()
	var vor := Vector3(PI * 0.5, 0, 0)
	teil(n, rolle(0.46, 0.46, 0.12, 36), "HolzDunkel", Vector3.ZERO, vor)
	teil(n, reif(0.42, 0.04), "Messing", Vector3(0, 0, 0.07), vor)
	teil(n, rolle(0.40, 0.40, 0.02, 36), "Papier", Vector3(0, 0, 0.065), vor)
	var orte := [Vector3(-0.22, 0.10, 0.085), Vector3(0, 0.25, 0.085), Vector3(0.22, 0.10, 0.085)]
	teil(n, kugel(0.075), "Kohle", orte[0], Vector3.ZERO, Vector3(1.2, 0.8, 0.25))
	teil(n, kasten(0.02, 0.10, 0.015), "BSenf", orte[0] + Vector3(0, -0.09, 0), Vector3(0, 0, 0.4))
	teil(n, kugel(0.075), "Weiss", orte[1], Vector3.ZERO, Vector3(1.2, 0.8, 0.25))
	teil(n, kugel(0.065), "Gold", orte[2], Vector3.ZERO, Vector3(1, 1, 0.25))
	var zeiger := Node3D.new()
	zeiger.name = "Zeiger"
	zeiger.position.z = 0.10
	n.add_child(zeiger)
	teil(zeiger, kasten(0.025, 0.24, 0.015), "Koralle", Vector3(0, 0.09, 0))
	teil(n, kugel(0.03), "Messing", Vector3(0, 0, 0.10))
	return n

## 12 m lang, gefaltet aus kariertem Papier. Auf dem linken Flügel steht etwas in krakeliger Schrift.
static func papierflieger() -> Node3D:
	if gibt_es("papierflieger"):
		return Modelle.laden("papierflieger")
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spitze := Vector3(0, 0, 6)
	for s: float in [-1.0, 1.0]:
		var a := Vector3(0.35 * s, 0.35, -6)
		var b := Vector3(4.6 * s, 0.9, -6)
		var kiel := Vector3(0, -1.3, -5.2)
		for d: Array in [[spitze, a, b], [spitze, kiel, a]]:
			for p: Vector3 in (d if s > 0.0 else [d[0], d[2], d[1]]):
				st.set_uv(Vector2(p.x, p.z))
				st.add_vertex(p)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("f6f1e4")
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = Color(0.34, 0.33, 0.30)
	eigen(n, st.commit(), m)
	return n

## Topf am Ende des Regenbogens
static func regenbogentopf() -> Node3D:
	if gibt_es("regenbogentopf"):
		return Modelle.laden("regenbogentopf")
	var n := Node3D.new()
	teil(n, kugel(0.8), "Kohle", Vector3(0, 0.75, 0), Vector3.ZERO, Vector3(1, 0.9, 1))
	teil(n, reif(0.68, 0.09), "Messing", Vector3(0, 1.32, 0))
	teil(n, rolle(0.62, 0.62, 0.04, 28), "Petrol", Vector3(0, 1.28, 0))
	for k in 9:
		var a := k * 2.4
		teil(n, kugel(0.12), "Schaumweiss", Vector3(sin(a) * 0.4, 1.34, cos(a) * 0.4))
	return n

static func funde() -> Node3D:
	return Modelle.laden("funde_19") if gibt_es("funde_19") else (WolkenPlatzhalter.new() as WolkenPlatzhalter)._funde_19()

## Steg aus Eisstielen, daran vier Wölkchen wie Boote
static func wolkenanleger() -> Node3D:
	if gibt_es("wolkenanleger"):
		return Modelle.laden("wolkenanleger")
	var n := Node3D.new()
	for k in 9:
		teil(n, kasten(1.7, 0.09, 0.40), "HolzHell" if k % 2 else "Holz", Vector3(0.04 * sin(k * 3.0), 0.62, -1.8 + 0.45 * k), Vector3(0, 0.03 * sin(k * 5.0), 0))
	for k in 6:
		teil(n, rolle(0.09, 0.09, 1.9, 12), "HolzDunkel", Vector3(0.9 if k % 2 else -0.9, 0.5, -1.6 + 1.6 * (k / 2)))
	for k in 4:
		var w := woelkchen("BankNah%d" % (k % 3))
		w.position = Vector3(2.4 if k % 2 else -2.4, 0.75, -1.0 + 2.2 * (k / 2))
		w.scale = Vector3(1.8, 1.5, 2.2)
		n.add_child(w)
		teil(n, rolle(0.02, 0.02, 1.3, 6), "Seil", Vector3(1.5 if k % 2 else -1.5, 0.95, -1.0 + 2.2 * (k / 2)), Vector3(0, 0, PI * 0.5 + (0.25 if k % 2 else -0.25)))
	return n

func _funde_19() -> Node3D:
	var n := Node3D.new()
	var neu := func(name: String) -> Node3D:
		var f := Node3D.new()
		f.name = "Fund_" + name
		n.add_child(f)
		return f
	var f: Node3D = neu.call("drachen") # Schnur mit Schleifen, der Drachen fehlt
	teil(f, rolle(0.10, 0.10, 0.5), "Holz", Vector3(0, -0.2, 0), Vector3(0, 0, PI * 0.5))
	teil(f, rolle(0.2, 0.2, 0.3), "Seil", Vector3(0, -0.2, 0), Vector3(0, 0, PI * 0.5))
	for k in 4:
		var o := Vector3(0.08 * sin(k * 2.0), 0.08 + 0.2 * k, 0.05 * cos(k * 3.0))
		teil(f, rolle(0.012, 0.012, 0.22, 6), "Seil", o)
		for s: float in [-1.0, 1.0]:
			teil(f, kasten(0.16, 0.10, 0.02), ["Koralle", "Senf", "Petrol", "Rosa"][k], o + Vector3(0.09 * s, 0.05, 0), Vector3(0, 0, 0.35 * s))
	f = neu.call("pilotenbrille")
	for s: float in [-0.25, 0.25]:
		teil(f, reif(0.22, 0.06), "Leder", Vector3(s, 0, 0), Vector3(PI * 0.5, 0, 0))
		teil(f, rolle(0.2, 0.2, 0.03, 26), "Visier", Vector3(s, 0, 0.01), Vector3(PI * 0.5, 0, 0))
	teil(f, reif(0.46, 0.05), "LederDunkel", Vector3(0, 0, -0.42), Vector3.ZERO, Vector3(1.05, 1.6, 0.9))
	f = neu.call("ballon")
	teil(f, kugel(0.36), "Koralle", Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(1, 1.2, 1))
	teil(f, rolle(0.07, 0.01, 0.1), "Koralle", Vector3(0, -0.24, 0))
	teil(f, rolle(0.008, 0.008, 0.5, 6), "Seil", Vector3(0.02, -0.5, 0), Vector3(0, 0, 0.1))
	f = neu.call("wetterhahn")
	teil(f, rolle(0.03, 0.03, 1.0), "Kupfer", Vector3(0, -0.15, 0))
	teil(f, kasten(0.8, 0.03, 0.03), "Kupfer", Vector3(0, -0.2, 0))
	teil(f, kugel(0.2), "Gold", Vector3(0, 0.32, 0), Vector3.ZERO, Vector3(1.4, 0.9, 0.3))
	teil(f, kugel(0.11), "Gold", Vector3(0.26, 0.5, 0), Vector3.ZERO, Vector3(1, 1, 0.5))
	teil(f, kasten(0.12, 0.12, 0.03), "Koralle", Vector3(0.26, 0.63, 0), Vector3(0, 0, 0.7))
	for k in 3:
		teil(f, kugel(0.13), "Kupfer", Vector3(-0.32, 0.36 + 0.09 * k, 0), Vector3(0, 0, 0.5 + 0.3 * k), Vector3(1.3, 0.4, 0.25))
	f = neu.call("schirm_umgeklappt")
	teil(f, rolle(0.025, 0.025, 1.1), "Holz", Vector3(0, -0.12, 0))
	teil(f, rolle(0.05, 0.62, 0.42, 9), "Petrol", Vector3(0, 0.42, 0))
	f = neu.call("flaschenpost")
	teil(f, rolle(0.2, 0.2, 0.62), "Eis", Vector3(0, -0.12, 0))
	teil(f, rolle(0.18, 0.07, 0.18), "Eis", Vector3(0, 0.28, 0))
	teil(f, rolle(0.07, 0.06, 0.14), "Kork", Vector3(0, 0.43, 0))
	var w := woelkchen("WatteNah3")
	w.scale = Vector3.ONE * 0.42
	w.position.y = -0.1
	f.add_child(w)
	return n
