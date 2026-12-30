class_name TafelBrett
extends Node2D
## Ein Stück Filz für einen Riesen: Ringe, Nähte, Haarkranz, Fäden, Fusselberg und die Knöpfe.

const E := 100.0
const GARN := {"sauger": Color("2fa7b0"), "werkzeuge": Color("ff6a45"), "muehle": Color("ffc247"), "bewegung": Color("6db8f5"), "milben": Color("b98ae8"), "riese": Color("ff9fa9"), "funde": Color("8fce66")}
const NAMEN := {1: "Bruno", 2: "Rocko", 3: "Der Größte"}
const FARBEN := {
	1: ["103a42", "ad735c", "7c4236", "6b3638", "5b2e3b", "4c283f", "3f2542", "332443", "292643", "202b45", "183145", "10343f"],
	2: ["2a2030", "a26c58", "6e3344", "5d2d48", "4c284b", "3c264a", "2d2647", "212742"],
	3: ["22302c", "98705a", "6d4a30", "583d33", "45343a", "322f40", "212a40"],
}

var lage: TafelLage
var auf := 1.0               # offene Schicht, gleitet beim Durchbruch
var weg := 1.0               # Fussel abgesaugt: 0 = noch da, 1 = weg (nur während des Durchbruchs)
var knoepfe: Dictionary = {}
var grund: ShaderMaterial
var _naehte: MultiMeshInstance2D
var _haare: Array[MultiMeshInstance2D] = []
var _fussel: MultiMeshInstance2D
var _faeden: Node2D
var _knopfebene: Node2D
var _namen: Node2D
var _glanz: Node2D            # Leuchten unter allem Bezahlbaren
var _ring_bild: Sprite2D
var _faden_da: Dictionary = {}   # id -> 0..1 angenähter Faden
var _kreide_da: Dictionary = {}  # id -> 0..1 Kreidelinie
var _dellen: Array[Vector4] = []
var _tween: Tween

static func neu(nr: int, material_grund: ShaderMaterial) -> TafelBrett:
	var b := TafelBrett.new()
	b.lage = TafelLage.new(Spiel.bal, nr)
	b.grund = material_grund
	return b

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for v in 3:
		_haare.append(_viele(TafelKnopf.bild("haar_%d%d" % [clampi(lage.brett, 1, 3) - 1, v])))
	_naehte = _viele(TafelKnopf.bild("stich"))
	_ring_bild = Sprite2D.new()
	_ring_bild.texture = TafelKnopf.bild("ring")
	_ring_bild.scale = Vector2.ONE * 0.95
	_ring_bild.visible = false
	add_child(_ring_bild)
	_beiwerk_legen()
	_faeden = Node2D.new()
	_faeden.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_faeden.draw.connect(_faeden_malen)
	add_child(_faeden)
	_namen = Node2D.new()
	_namen.draw.connect(_namen_malen)
	add_child(_namen)
	_fussel = _viele(TafelKnopf.bild("fussel_atlas"))
	_fussel.multimesh.use_custom_data = true
	var m := ShaderMaterial.new()
	m.shader = load("res://src/oberflaeche/tafel_fussel.gdshader")
	_fussel.material = m
	_knopfebene = Node2D.new()
	_glanz = Node2D.new()
	_glanz.draw.connect(_glanz_malen)
	add_child(_glanz)
	add_child(_knopfebene)
	for u in lage.knoepfe:
		var k := TafelKnopf.new()
		k.einrichten(u, GARN[u["zweig"]])
		_knopfebene.add_child(k)
		knoepfe[u["id"]] = k
	for i in 6:
		_dellen.append(Vector4.ZERO)

## Nähzeug, das neben dem Nabel auf dem Stoff liegt. Rückt mit, wenn der Nabel wächst.
const BEIWERK := [["schere", 0.3, 3.7, 3.4, -0.5], ["massband", -0.36, 3.3, 2.7, 0.3], ["nadelkissen", 3.55, 3.6, 2.6, 0.0], ["fingerhut", -0.02, 2.5, 1.3, 0.2], ["restknoepfe", 2.72, 3.4, 2.4, 0.0]]
var _beiwerk: Array[Sprite2D] = []
func _beiwerk_legen() -> void:
	for b: Array in BEIWERK:
		for schatten: bool in [true, false]:
			var s := Sprite2D.new()
			s.texture = TafelKnopf.bild(("schatten_" if schatten else "") + str(b[0]))
			s.scale = Vector2.ONE * float(b[3]) * E / s.texture.get_width()
			s.rotation = b[4]
			s.set_meta("bei", b)
			s.set_meta("schub", Vector2(10, 16) if schatten else Vector2.ZERO)
			add_child(s)
			_beiwerk.append(s)

func _viele(t: Texture2D) -> MultiMeshInstance2D:
	var n := MultiMeshInstance2D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_2D
	m.use_colors = true
	m.mesh = q
	n.multimesh = m
	n.texture = t
	add_child(n)
	return n

func bauch() -> float:
	return lage.kanten(auf)[0] + 1.5

# ---------- Stand übernehmen ----------

## Alles nach dem Spielstand ausrichten. neu_zeigen: frisch aufgetauchte Knöpfe mit Kreide einblenden.
func auffrischen(neu_zeigen := false) -> void:
	var nr := 0
	for id: String in knoepfe:
		var k: TafelKnopf = knoepfe[id]
		var frisch := k.auffrischen()
		if frisch and neu_zeigen:
			k.auftauchen(0.25 + nr * 0.12)
			_kreide_da[id] = 0.0
			nr += 1
		elif not _kreide_da.has(id) or not neu_zeigen:
			_kreide_da[id] = 1.0
		if k.stufe > 0 and not _faden_da.has(id):
			_faden_da[id] = 0.0 if neu_zeigen else 1.0
	if nr > 0:
		Klang.spiele_flach("kreide")
	_faeden.queue_redraw()

func schicht_setzen(schicht: float) -> void:
	auf = schicht
	# Der Ring liegt erst da, wenn die letzte Schicht offen ist
	_ring_bild.visible = lage.brett == 1 and int(ceilf(auf)) >= lage.schichten[-1]
	_orte()
	_kanten_an_grund()
	_naehte_legen()
	_haare_legen()
	for s in _beiwerk:
		var b: Array = s.get_meta("bei")
		s.position = Vector2.from_angle(float(b[1])) * (bauch() + float(b[2])) * E + (s.get_meta("schub") as Vector2)
	_namen.queue_redraw()
	_faeden.queue_redraw()

func _orte() -> void:
	for id: String in knoepfe:
		(knoepfe[id] as TafelKnopf).position = lage.ort(id, auf) * E

func _kanten_an_grund() -> void:
	var k := lage.kanten(auf)
	var anzahl := k.size()
	var voll := k.duplicate()
	voll.resize(13)
	grund.set_shader_parameter("kante", voll)
	grund.set_shader_parameter("anzahl", anzahl)
	grund.set_shader_parameter("bauch", bauch())
	var f := PackedVector3Array()
	var liste: Array = FARBEN[lage.brett]
	for i in 14:
		var c := Color(str(liste[mini(i, liste.size() - 1)]))
		f.append(Vector3(c.r, c.g, c.b))
	grund.set_shader_parameter("farbe", f)

func fussel_legen(saat := 7) -> void:
	## Der Berg füllt das Loch hinter dem innersten offenen Ring. Ist alles offen, ist er weg.
	var tiefste := lage.schichten[-1]
	var k := lage.kanten(auf)
	var r := k[-1]
	var m := _fussel.multimesh
	(_fussel.material as ShaderMaterial).set_shader_parameter("weg", 0.0)
	if int(auf) >= tiefste:
		m.instance_count = 0
		return
	var z := RandomNumberGenerator.new()
	z.seed = saat + int(auf) * 31
	# Zwei Lagen auf einem wackeligen Wabenraster: unten dicht und dunkel, oben große und kleine Bälle
	var unten: Array[Vector3] = []
	var orte: Array[Vector3] = []
	for lagen: Array in [[unten, 0.6, 1.05, 1.25], [orte, 0.86, 0.72, 1.42]]:
		var weite: float = lagen[1]
		var n := int(r / weite) + 2
		for zeile in range(-n, n + 1):
			for spalte in range(-n, n + 1):
				var p := Vector2((spalte + 0.5 * (zeile & 1)) * weite, zeile * weite * 0.87)
				p += Vector2(z.randf_range(-0.3, 0.3), z.randf_range(-0.3, 0.3)) * weite
				var gross := z.randf_range(lagen[2], lagen[3])
				if p.length() < r + 0.12 - gross * 0.42:
					(lagen[0] as Array[Vector3]).append(Vector3(p.x, p.y, gross))
	m.instance_count = 0
	m.use_custom_data = true
	m.instance_count = (unten.size() + orte.size()) * 2
	var i := 0
	for stapel: Array[Vector3] in [unten, orte]:
		stapel.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y + a.z * 0.4 < b.y + b.z * 0.4)
		for o in stapel:
			var wurf := z.randf()
			var farbe := 0
			for grenze: float in [0.24, 0.42, 0.6, 0.72, 0.82, 0.89, 0.94]:
				if wurf > grenze: farbe += 1
			var hoch := 1.0 - Vector2(o.x, o.y).length() / r
			var hell := (0.5 if stapel == unten else 0.86 + 0.24 * hoch) * z.randf_range(0.9, 1.08)
			var t := Transform2D(z.randf() * TAU, Vector2(o.z, o.z) * E * 1.12, 0.0, Vector2(o.x, o.y) * E)
			var zufall := z.randf()
			var verzug := z.randf() * 0.35 + (1.0 - hoch) * 0.6
			var s := t
			s.origin += Vector2(0.1, 0.17) * o.z * E
			m.set_instance_transform_2d(i, s)
			m.set_instance_color(i, Color.WHITE)
			m.set_instance_custom_data(i, Color(farbe * 2, verzug, 1.0, zufall))
			m.set_instance_transform_2d(i + 1, t)
			m.set_instance_color(i + 1, Color(hell, hell, hell))
			m.set_instance_custom_data(i + 1, Color(farbe * 2 + z.randi() % 2, verzug, 0.0, zufall))
			i += 2

func _naehte_legen() -> void:
	var k := lage.kanten(auf)
	var liste: Array = FARBEN[lage.brett]
	var teile: Array[Transform2D] = []
	var farben: Array[Color] = []
	for i in k.size() + 1:
		var auf_bauch := i == k.size()
		var r := bauch() - 0.24 if auf_bauch else k[i] + 0.2
		var nr := 40 if auf_bauch else i
		var n := int(TAU * r / 0.36)
		var f := Color(str(liste[mini(1 if auf_bauch else i + 1, liste.size() - 1)]))
		f = f.lerp(Color("ffe9c0"), 0.8) * 1.1
		for j in n:
			var w := TAU * j / n
			var p := Vector2.from_angle(w) * TafelLage.schnitt(r, w, nr) * E
			for schatten: bool in [true, false]:
				teile.append(Transform2D(w + PI * 0.5, Vector2(26, 13), 0.0, p + (Vector2(1.5, 3) if schatten else Vector2.ZERO)))
				farben.append(Color(0, 0, 0, 0.4) if schatten else f)
	var m := _naehte.multimesh
	m.instance_count = teile.size()
	for i in teile.size():
		m.set_instance_transform_2d(i, teile[i])
		m.set_instance_color(i, farben[i])

func _haare_legen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var teile: Array = [[], [], []]
	var r := bauch()
	for reihe in 3:
		var n := int(TAU * r / (0.44 + 0.05 * reihe))
		for j in n:
			var w := TAU * (j + z.randf() * 0.7 + reihe * 0.33) / n
			var gr := z.randf_range(1.3, 1.9) * (1.0 - 0.14 * reihe)
			var p := Vector2.from_angle(w) * (r + gr * 0.36 - 0.1 - reihe * 0.12) * E
			# Bild zeigt nach oben, die Haare sollen nach außen zeigen
			var t := Transform2D(w + PI * 0.5 + z.randf_range(-0.22, 0.22), Vector2(gr * (1.0 if z.randf() < 0.5 else -1.0), -gr) * E, 0.0, p)
			(teile[z.randi() % 3] as Array).append([t, z.randf_range(0.7, 1.08) * (0.72 + 0.14 * reihe)])
	for v in 3:
		var m := _haare[v].multimesh
		m.instance_count = teile[v].size()
		for i in teile[v].size():
			var h: float = teile[v][i][1]
			m.set_instance_transform_2d(i, teile[v][i][0])
			m.set_instance_color(i, Color(h, h, h))

# ---------- Fäden ----------

func faden(id: String) -> PackedVector2Array:
	var u: Dictionary = Spiel.bal.nach_id[id]
	var b := lage.ort(id, auf) * E
	var eltern: Variant = u.get("faden_zu")
	var a: Vector2
	if eltern == null or not knoepfe.has(eltern):
		a = Vector2.from_angle(float(lage.achse[u["zweig"]])) * (lage.kanten(auf)[0] + 0.42) * E
	else:
		a = lage.ort(eltern, auf) * E
	var quer := (b - a).orthogonal() * 0.13 * (1.0 if hash(id) % 2 == 0 else -1.0)
	var aus := PackedVector2Array()
	for i in 19:
		var t := i / 18.0
		aus.append(a.lerp(b, t) + quer * sin(t * PI * 2.0) * 0.55 + quer * sin(t * PI) * 0.5)
	return aus

func _kuerzen(p: PackedVector2Array, t: float) -> PackedVector2Array:
	if t >= 1.0:
		return p
	var bis := t * (p.size() - 1)
	var aus := p.slice(0, int(bis) + 1)
	aus.append(p[int(bis)].lerp(p[mini(int(bis) + 1, p.size() - 1)], bis - int(bis)))
	return aus

func _faeden_malen() -> void:
	var garn := TafelKnopf.bild("garn")
	for id: String in knoepfe:
		var k: TafelKnopf = knoepfe[id]
		if not k.visible:
			continue
		var p := faden(id)
		if k.stufe > 0:
			var q := _kuerzen(p, smoothstep(0.0, 1.0, float(_faden_da.get(id, 1.0))))
			if q.size() < 2:
				continue
			_garn(q, garn, Color(0, 0, 0, 0.42), Vector2(4, 9), 20.0)
			_garn(q, garn, k.garn.lightened(0.05), Vector2.ZERO, 19.0)
		elif k.status != Kaeufe.Status.RAETSEL:
			var t := float(_kreide_da.get(id, 1.0))
			for i in range(0, int((p.size() - 1) * t), 2):
				_faeden.draw_line(p[i], p[i + 1], Color(1, 0.97, 0.9, 0.62), 4.0, true)

func _garn(p: PackedVector2Array, t: Texture2D, f: Color, versatz: Vector2, breite: float) -> void:
	var ecken := PackedVector2Array()
	var uv := PackedVector2Array()
	var farben := PackedColorArray()
	var nr := PackedInt32Array()
	var lauf := 0.0
	for i in p.size():
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal() * breite * 0.62
		if i > 0:
			lauf += p[i].distance_to(p[i - 1]) / (breite * 1.24 * 4.0)
		ecken.append(p[i] + d + versatz); ecken.append(p[i] - d + versatz)
		uv.append(Vector2(lauf, 0)); uv.append(Vector2(lauf, 1))
		farben.append(f); farben.append(f)
		if i > 0:
			var j := i * 2
			nr.append_array([j - 2, j - 1, j, j - 1, j + 1, j])
	RenderingServer.canvas_item_add_triangle_array(_faeden.get_canvas_item(), nr, ecken, farben, uv, PackedInt32Array(), PackedFloat32Array(), t.get_rid())

var _namen_mass := 1.0
## Von weit weg werden die Namen größer, damit man sie noch lesen kann.
func namen_groesse(mass: float) -> void:
	if mass != _namen_mass:
		_namen_mass = mass
		_namen.queue_redraw()

func _namen_malen() -> void:
	## Zweignamen, auf den Bauch gestickt, dort wo der Faden beginnt
	var schrift := Stil.anzeige()
	for z: String in lage.achse:
		var da := false
		for id: String in knoepfe:
			if (knoepfe[id] as TafelKnopf).u["zweig"] == z and (knoepfe[id] as TafelKnopf).visible:
				da = true
				break
		if not da:
			continue
		var w: float = lage.achse[z]
		var name := str(Spiel.bal.roh.get("zweige", {}).get(z, z.capitalize()))
		var gr := int(42 * _namen_mass)
		var l := schrift.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
		# dem Rund folgen: jeder Buchstabe einzeln
		var r := (bauch() - 0.78) * E
		var unten := sin(w) > 0.15
		var lauf := -l * 0.5
		for i in name.length():
			var b := schrift.get_string_size(name[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr).x
			var a := w + (-1.0 if unten else 1.0) * (lauf + b * 0.5) / r
			var p := Vector2.from_angle(a) * (r + (12.0 if unten else -12.0) * _namen_mass)
			for s: Array in [[Vector2(1.5, 4), Color(0, 0, 0, 0.45)], [Vector2.ZERO, Color("fff0d2")]]:
				_namen.draw_set_transform(p + s[0], a + (-PI * 0.5 if unten else PI * 0.5))
				_namen.draw_string(schrift, Vector2(-b * 0.5, 0), name[i], HORIZONTAL_ALIGNMENT_LEFT, -1, gr, s[1])
			lauf += b
	_namen.draw_set_transform(Vector2.ZERO)

# ---------- Bewegung ----------

func _glanz_malen() -> void:
	for id: String in knoepfe:
		(knoepfe[id] as TafelKnopf).glanz_malen(_glanz)

func _process(dt: float) -> void:
	_glanz.queue_redraw()
	var neu := false
	for id: String in _faden_da:
		if _faden_da[id] < 1.0:
			_faden_da[id] = minf(1.0, float(_faden_da[id]) + dt / 0.5)
			neu = true
	for id: String in _kreide_da:
		if _kreide_da[id] < 1.0:
			_kreide_da[id] = minf(1.0, float(_kreide_da[id]) + dt / 0.6)
			neu = true
	if neu:
		_faeden.queue_redraw()
	var werte: Array[Vector4] = []
	for i in _dellen.size():
		var d := _dellen[i]
		if d.w > 0.0:
			d.w += dt
			if d.w > 1.4:
				d = Vector4.ZERO
			_dellen[i] = d
		var t := d.w
		werte.append(Vector4(d.x, d.y, d.z * exp(-t * 3.2) * cos(t * 13.0), 0.9 + t * 1.3) if t > 0.0 else Vector4(0, 0, 0, 1))
	grund.set_shader_parameter("delle", werte)

## Der Filz gibt an dieser Stelle nach und federt zurück.
func delle(ort: Vector2, staerke := 1.0) -> void:
	_dellen.pop_front()
	_dellen.append(Vector4(ort.x / E, ort.y / E, staerke, 0.001))

## Durchbruch: Fusseln weg, der Nabel weitet sich, der neue Ring erscheint.
func durchbruch(von: int, nach: int) -> void:
	if _tween:
		_tween.kill()
	schicht_setzen(von)
	fussel_legen()
	Klang.spiele_flach("fussel_weg")
	_tween = create_tween()
	_tween.tween_interval(0.35)
	_tween.tween_method(func(x: float) -> void: (_fussel.material as ShaderMaterial).set_shader_parameter("weg", x), 0.0, 1.0, 1.7)
	_tween.tween_method(func(x: float) -> void: schicht_setzen(x), float(von), float(nach), 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		schicht_setzen(nach)
		fussel_legen()
		_fussel.modulate.a = 0.0
		create_tween().tween_property(_fussel, "modulate:a", 1.0, 0.5))

func bewegt_sich() -> bool:
	return _tween != null and _tween.is_running()

func naechster(ort: Vector2, naehe := 0.86) -> TafelKnopf:
	var bester: TafelKnopf = null
	var weite := naehe
	for id: String in knoepfe:
		var k: TafelKnopf = knoepfe[id]
		if k.visible:
			var d := k.position.distance_to(ort) / E
			if d < weite:
				weite = d
				bester = k
	return bester
