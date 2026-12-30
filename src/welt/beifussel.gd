class_name Beifussel
extends Node3D
## Kleine Flocken rund um jede liegende Fussel. Sie zählen nicht einzeln, sondern gehören zu ihrer Fussel:
## Wird die eingesaugt, reißt sie ihre Flocken als dichten Strom mit in die Düse. Rollt sie weg, bleiben Flocken liegen:
## Auch die kommen in jeden Sauger und in jede Hand, die auf sie zeigt.

const FELD := 9.0
const NAH := 15.0
const FLUG_MAX := 500
const KACHEL := 1.5

var gelaende: Gelaende
var muendungen: Dictionary          # dieselbe Liste wie im Fusselfeld
var _zufall := RandomNumberGenerator.new()
var _liegend: Dictionary = {}       # Kennung -> Array[[MultiMesh nah, MultiMesh fern, Platz, Lage, Farbe]]
var _orte: Dictionary = {}          # Kachel -> Array derselben Einträge
var _flug: Array[Array] = []        # [Ort, Größe, Farbe, Spieler, Uhr, Dauer, Bogen, Drehung]
var _flug_mm := MultiMesh.new()
var _netz_nah: Mesh
var _netz_fern: Mesh

func _ready() -> void:
	_netz_nah = Look.netz("fussel", "FusselFern2")
	_netz_fern = Fusselfeld.knubbel(2)
	_flug_mm = _neues_mm(_netz_nah, FLUG_MAX)
	_flug_mm.visible_instance_count = 0
	_anzeigen(_flug_mm, AABB(Vector3(-70, -40, -70), Vector3(140, 90, 140)))

func _neues_mm(netz: Mesh, n: int) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = netz
	m.instance_count = n
	return m

func _anzeigen(m: MultiMesh, kasten: AABB, ab := 0.0, bis := 0.0) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = Look.material("fussel")
	mi.custom_aabb = kasten
	mi.visibility_range_begin = ab
	mi.visibility_range_end = bis
	if ab > 0.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## liste: je Fussel [Kennung, Ort, Farbe]
func streuen(liste: Array) -> void:
	_zufall.seed = 1234
	var felder: Dictionary = {}
	for f: Array in liste:
		var mitte: Vector3 = f[1]
		_liegend[f[0]] = []
		for k in int(Grafik.wert("flocken")):
			var w := _zufall.randf() * TAU
			var r := absf(_zufall.randfn(0.35, 0.35)) + 0.12
			var g := _zufall.randf_range(0.2, 0.42)
			var p := Vector3(mitte.x + cos(w) * r, 0, mitte.z + sin(w) * r)
			# dicht an der Mitte stapeln sich die Flocken, außen liegen sie flach
			p.y = gelaende.hoehe(p.x, p.z) + g * 0.4 + maxf(0.0, 0.34 - r) * _zufall.randf_range(0.5, 1.6)
			var farbe: Color = f[2] if _zufall.randf() < 0.45 else Look.fussel_farbe(_zufall)
			var b := Basis.from_euler(Vector3(_zufall.randf(), _zufall.randf(), _zufall.randf()) * TAU).scaled(Vector3.ONE * g)
			var c := Vector2i(floori(p.x / FELD), floori(p.z / FELD))
			if not felder.has(c):
				felder[c] = []
			felder[c].append([f[0], Transform3D(b, p), farbe])
	for c: Vector2i in felder:
		var l: Array = felder[c]
		var nah := _neues_mm(_netz_nah, l.size())
		var fern := _neues_mm(_netz_fern, l.size())
		for i in l.size():
			for m: MultiMesh in [nah, fern]:
				m.set_instance_transform(i, l[i][1])
				m.set_instance_color(i, l[i][2])
			var f := [nah, fern, i, l[i][1], l[i][2], true] # zuletzt: liegt noch da
			_liegend[l[i][0]].append(f)
			_orte.get_or_add(_kachel((l[i][1] as Transform3D).origin), []).append(f)
		var y := gelaende.hoehe((c.x + 0.5) * FELD, (c.y + 0.5) * FELD)
		var kasten := AABB(Vector3(c.x * FELD - 1, y - 5, c.y * FELD - 1), Vector3(FELD + 2, 10, FELD + 2))
		_anzeigen(nah, kasten, 0.0, NAH)
		_anzeigen(fern, kasten, NAH, 0.0)

## Etwas, das woanders gezeichnet wird, kommt auch in den Sog: [MultiMesh nah, fern, Platz, Lage, Farbe, liegt noch da]
func anmelden(f: Array) -> void:
	_orte.get_or_add(_kachel((f[3] as Transform3D).origin), []).append(f)

## Die Fussel mit dieser Kennung wird eingesaugt: ihre Flocken fliegen kurz nacheinander hinterher.
func mitreissen(kennung: int, spieler: int) -> void:
	for f: Array in _liegend.get(kennung, []):
		if f[5]:
			_losfliegen(f, spieler)
	_liegend.erase(kennung)

static func _kachel(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / KACHEL), floori(p.z / KACHEL))

## Alles im Sog kommt mit, höchstens so viele auf einmal. Gibt zurück, wie viele es waren.
func im_sog(ort: Vector3, richtung: Vector3, weite: float, cos_winkel: float, spieler: int, hoechstens: int) -> int:
	var n := 0
	var von := _kachel(ort - Vector3(weite, 0, weite))
	var bis := _kachel(ort + Vector3(weite, 0, weite))
	for x in range(von.x, bis.x + 1):
		for z in range(von.y, bis.y + 1):
			var l: Array = _orte.get(Vector2i(x, z), [])
			for i in range(l.size() - 1, -1, -1):
				var f: Array = l[i]
				if not f[5]:
					l.remove_at(i)
					continue
				var d := (f[3] as Transform3D).origin - ort
				var weit := d.length()
				if weit < weite and (weit < 1.6 or d.dot(richtung) > weit * cos_winkel):
					l.remove_at(i)
					_losfliegen(f, spieler)
					n += 1
					if n >= hoechstens:
						return n
	return n

func _losfliegen(f: Array, spieler: int) -> void:
	f[5] = false
	var weg := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -200, 0))
	(f[0] as MultiMesh).set_instance_transform(f[2], weg)
	(f[1] as MultiMesh).set_instance_transform(f[2], weg)
	if _flug.size() < FLUG_MAX:
		var t: Transform3D = f[3]
		var bogen := Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.9), randf_range(-0.6, 0.6))
		_flug.append([t.origin, t.basis.get_scale().x, f[4], spieler, -randf() * 0.22, randf_range(0.24, 0.5), bogen, t.basis.orthonormalized()])

## Ein paar zusätzliche Flöckchen, die ein größeres Teil mitreißt.
## So viele Flocken reißt ein eingesaugtes Teil mit. Nur Bild und Klang, gerechnet wird ein Teil.
static func je_teil(schicht: int, flocken: float) -> int:
	var b: Dictionary = Spiel.bal.roh["beifussel"]
	var n := int(b["je_teil"].get(str(schicht), b["danach"]))
	return n if flocken < 2.0 else n * 2

func dazu(ort: Vector3, farbe: Color, spieler: int, anzahl: int, weit: float) -> void:
	for k in anzahl:
		if _flug.size() < FLUG_MAX:
			var p := ort + Vector3(randf_range(-1, 1), randf_range(-0.2, 0.6), randf_range(-1, 1)) * weit
			_flug.append([p, randf_range(0.2, 0.4), farbe, spieler, -randf() * 0.18, randf_range(0.24, 0.46), Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 0.9), randf_range(-0.6, 0.6)), Basis()])

func _process(dt: float) -> void:
	if _flug.is_empty():
		return
	var i := 0
	while i < _flug.size():
		var f := _flug[i]
		f[4] += dt
		var m: Dictionary = muendungen.get(f[3], {})
		if m.is_empty() or f[4] >= f[5]:
			_flug[i] = _flug[-1]
			_flug.pop_back()
			continue
		var t := maxf(0.0, f[4]) / float(f[5])
		var e := t * t * (0.35 + 0.65 * t)
		var ziel: Vector3 = m["ort"]
		var vorn: Vector3 = ziel + (m["richtung"] as Vector3) * (0.4 + (f[0] as Vector3).distance_to(ziel) * 0.25)
		var p := ((f[0] as Vector3) + (f[6] as Vector3) * minf(1.0, e * 2.0)).lerp(vorn, e).lerp(vorn.lerp(ziel, e), e)
		var zug := (ziel - p).normalized()
		var g := float(f[1]) * (1.0 if t < 0.7 else lerpf(1.0, 0.25, (t - 0.7) / 0.3))
		# im Sog lang gezogen, das macht aus vielen Flocken einen Strahl
		var b := (f[7] as Basis).scaled(Vector3.ONE * g)
		if t > 0.05 and absf(zug.y) < 0.98 and zug != Vector3.ZERO:
			b = Basis.looking_at(zug).scaled_local(Vector3(g * 0.8, g * 0.8, g * (1.0 + 1.6 * t)))
		_flug_mm.set_instance_transform(i, Transform3D(b, p))
		_flug_mm.set_instance_color(i, f[2])
		i += 1
	_flug_mm.visible_instance_count = _flug.size()

func leeren() -> void:
	_liegend.clear()
	_orte.clear()
	_flug.clear()
	_flug_mm.visible_instance_count = 0
	for k in get_children().slice(1):
		k.queue_free()
