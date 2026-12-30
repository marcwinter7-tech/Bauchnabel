class_name Flaum
extends Node3D
## Das dichte Fell zwischen den großen Haaren. Rein fürs Auge und fürs Mähgefühl.
## Ein Büschel ist ein Netz und wird als Ganzes kurz geschnitten; eine Mähkarte merkt sich, wo schon gemäht ist.

const HALB := 48.0
const KARTE_N := 384
const FELD := 9.0            # Kachelgröße, damit unsichtbare Teile nicht gezeichnet werden
const MASKE_N := 400         # Fellmaske für die Haut darunter: 0,25 m je Bildpunkt
const STOPPEL := {"deck": 0.07, "unter": 0.3}
const RASTER_M := {"deck": 0.34, "unter": 0.40}     # wie Look.FELL_STUFEN["hoch"], gröbere Stufen lassen Büschel weg
const FALL_S := 0.16

var gelaende: Gelaende
var _karte: Image                       # weiß = steht, schwarz = gemäht
var _maske: Image
var _textur: ImageTexture
var _maske_uhr := 0.0
var _geaendert := false
var _felder: Array[MultiMeshInstance3D] = []
var _zellen: Dictionary = {}            # Meterzelle -> Array[[MultiMesh nah, MultiMesh fern, Platz, Schnittort, Eigenes, Stoppellänge]]
var _fallend: Array[Array] = []         # [Büschel, Uhr]

## 1 = volles Fell, 0 = frei. freie_orte: x und z = Mitte, y = Radius
static func dichte(x: float, z: float, freie_orte: Array[Vector3]) -> float:
	var d := smoothstep(20.3, 22.5, Vector2(x, z).length())
	var k := sin(x * 1.3) * 0.35 + sin(z * 1.7 + x) * 0.35 # unregelmäßiger Rand
	for f in freie_orte:
		d = minf(d, smoothstep(f.y - 0.7, f.y + 1.4, Vector2(x - f.x, z - f.z).length() + k))
	return d

func aufbauen(freie_orte: Array[Vector3]) -> void:
	_karte = Image.create(KARTE_N, KARTE_N, false, Image.FORMAT_L8)
	_karte.fill(Color.WHITE)
	_maske = Image.create(MASKE_N, MASKE_N, true, Image.FORMAT_L8)
	for i in MASKE_N:
		for j in range(MASKE_N / 2, MASKE_N):
			var x := (i + 0.5) * 0.25 - 50.0
			var z := (j + 0.5) * 0.25 - 50.0
			if _im_feld(x, z):
				_maske.set_pixel(i, j, Color.WHITE * dichte(x, z, freie_orte))
	_textur = ImageTexture.create_from_image(_maske)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 77
	for art: String in RASTER_M:
		_art_pflanzen(art, freie_orte, zufall)
	_geaendert = true
	_grafik()
	Einstellungen.geaendert.connect(_grafik)

func _im_feld(x: float, z: float) -> bool:
	var r := sqrt(x * x + z * z)
	return r > Gelaende.INNEN and r < Gelaende.AUSSEN + 1.0 and absf(Gelaende.winkel(x, z)) < Gelaende.HALBWINKEL + 0.03

func _art_pflanzen(art: String, freie_orte: Array[Vector3], zufall: RandomNumberGenerator) -> void:
	var schritt: float = RASTER_M[art]
	var felder: Dictionary = {}
	for i in int(76.0 / schritt):
		for j in int(36.0 / schritt):
			var x := -38.0 + (i + zufall.randf()) * schritt
			var z := 10.0 + (j + zufall.randf()) * schritt
			if not _im_feld(x, z):
				continue
			var d := dichte(x, z, freie_orte)
			if d < 0.02 or zufall.randf() > d * 1.6:
				continue
			var fleck := sin(x * 0.45 + 1.0) * sin(z * 0.52) * 0.5 + 0.5 # Wirbel und Buckel im Fell
			var g := (zufall.randf_range(0.85, 1.35) * (0.75 + 0.6 * fleck) if art == "deck" else zufall.randf_range(0.38, 0.62)) * (0.35 + 0.65 * d)
			var w := atan2(z, x) - 0.95 + sin(x * 0.21) * 0.5 + sin(z * 0.17 + x * 0.1) * 0.5 + zufall.randfn(0.0, 0.2)
			var b := zufall.randf_range(0.85, 1.5)
			var t := Transform3D(Basis(Quaternion(Vector3.UP, gelaende.normale(x, z))).scaled(Vector3.ONE * g), Vector3(x, gelaende.hoehe(x, z) - 0.02, z))
			var c := Vector2i(floori(x / FELD), floori(z / FELD))
			if not felder.has(c):
				felder[c] = []
			felder[c].append([t, Color(cos(w) * b, sin(w) * b, zufall.randf(), 1.0)])
	for c: Vector2i in felder:
		var l: Array = felder[c]
		for i in range(l.size() - 1, 0, -1): # gemischt, damit beim Ausdünnen keine Löcher entstehen
			var j := zufall.randi() % (i + 1)
			var h: Array = l[i]
			l[i] = l[j]
			l[j] = h
		var nah := _kachel(art, l, c, false)
		var fern := _kachel(art + "_fern", l, c, true)
		for i in l.size():
			var o := _schnittort((l[i][0] as Transform3D).origin)
			var m := Vector2i(floori(o.x), floori(o.z))
			if not _zellen.has(m):
				_zellen[m] = []
			_zellen[m].append([nah, fern, i, o, l[i][1], STOPPEL[art]])

## Wo man mähen muss, damit ein Büschel fällt. Am Rand der Spielfläche kommt niemand bis an die Wurzel heran,
## dort zählt der nächste Fleck, den man erreicht.
static func _schnittort(o: Vector3) -> Vector3:
	var r := clampf(Vector2(o.x, o.z).length(), Gelaende.INNEN + 1.6, Gelaende.AUSSEN - 0.6)
	var w := clampf(Gelaende.winkel(o.x, o.z), -Gelaende.HALBWINKEL + 0.7 / r, Gelaende.HALBWINKEL - 0.7 / r)
	return Vector3(sin(w) * r, o.y, cos(w) * r)

func _kachel(netz: String, l: Array, c: Vector2i, fern: bool) -> MultiMesh:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.use_colors = true
	m.mesh = Look.bueschel(netz)
	m.instance_count = l.size()
	for i in l.size():
		m.set_instance_transform(i, l[i][0])
		m.set_instance_custom_data(i, l[i][1])
		m.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = Look.material("fell" if netz.begins_with("deck") else "unterwolle")
	if fern or not netz.begins_with("deck"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("fern", fern)
	mi.set_meta("art", netz.trim_suffix("_fern"))
	var y := gelaende.hoehe((c.x + 0.5) * FELD, (c.y + 0.5) * FELD)
	mi.custom_aabb = AABB(Vector3(c.x * FELD - 1, y - 4, c.y * FELD - 1), Vector3(FELD + 2, 9, FELD + 2))
	add_child(mi)
	_felder.append(mi)
	return m

func _grafik() -> void:
	var stufe: Dictionary = Look.FELL_STUFEN[Grafik.wert("fell")]
	var grenze: float = float(stufe["nah"]) + FELD * 0.5
	for f in _felder:
		var art: String = f.get_meta("art")
		f.multimesh.visible_instance_count = int(f.multimesh.instance_count * minf(1.0, pow(RASTER_M[art] / float(stufe[art]), 2.0)))
		if art == "deck" and not f.get_meta("fern"):
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if stufe["schatten"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if f.get_meta("fern"):
			f.visibility_range_begin = grenze
		else:
			f.visibility_range_end = grenze

## Mäht einen Kreis. Gibt zurück, wie viel dabei gefallen ist (0 bis 1), für Schnipsel und Klang.
func maehen(ort: Vector3, radius: float) -> float:
	var je := KARTE_N / (2.0 * HALB)
	var cx := (ort.x + HALB) * je
	var cz := (ort.z + HALB) * je
	var r := radius * je
	var neu := 0
	var alle := 0
	for y in range(maxi(0, int(cz - r)), mini(KARTE_N, int(cz + r) + 2)):
		for x in range(maxi(0, int(cx - r)), mini(KARTE_N, int(cx + r) + 2)):
			if (x - cx) * (x - cx) + (y - cz) * (y - cz) <= r * r:
				alle += 1
				if _karte.get_pixel(x, y).r > 0.5:
					_karte.set_pixel(x, y, Color.BLACK)
					neu += 1
	# Auch wo die grobe Karte schon leer ist, kann am Rand noch ein Büschel stehen: Was im Kreis steht, fällt immer.
	var gefallen := _bueschel_schneiden(ort, radius)
	if _maske_loeschen(ort, radius):
		_geaendert = true
	return maxf(float(neu) / maxf(1.0, alle), minf(1.0, gefallen * 0.05))

func _process(dt: float) -> void:
	_maske_uhr -= dt
	if _geaendert and _maske_uhr <= 0.0:
		_geaendert = false
		_maske_uhr = 0.1
		_maske.generate_mipmaps()
		_textur.update(_maske)
		Look.fell_maske_setzen(_textur)
	# Gemähte Büschel sacken in einem Augenblick zu Stoppeln zusammen
	var i := 0
	while i < _fallend.size():
		var f := _fallend[i]
		f[1] += dt
		_kuerzen(f[0], lerpf(1.0, f[0][5], clampf(f[1] / FALL_S, 0.0, 1.0)))
		if f[1] >= FALL_S:
			_fallend[i] = _fallend[-1]
			_fallend.pop_back()
		else:
			i += 1

func _kuerzen(b: Array, lang: float) -> void:
	var e: Color = b[4]
	e.a = lang
	(b[0] as MultiMesh).set_instance_custom_data(b[2], e)
	(b[1] as MultiMesh).set_instance_custom_data(b[2], e)

## Schneidet alle Büschel im Kreis und sagt, wie viele es waren.
func _bueschel_schneiden(ort: Vector3, radius: float) -> int:
	var zahl := 0
	for zx in range(floori(ort.x - radius), floori(ort.x + radius) + 1):
		for zz in range(floori(ort.z - radius), floori(ort.z + radius) + 1):
			var l: Array = _zellen.get(Vector2i(zx, zz), [])
			var k := 0
			while k < l.size():
				var b: Array = l[k]
				if Vector2((b[3] as Vector3).x - ort.x, (b[3] as Vector3).z - ort.z).length_squared() > radius * radius:
					k += 1
					continue
				l[k] = l[-1]
				l.pop_back()
				_fallend.append([b, randf() * -0.05])
				zahl += 1
	return zahl

## Die Fellmaske der Haut darunter. Sagt, ob sich etwas geändert hat.
func _maske_loeschen(ort: Vector3, radius: float) -> bool:
	var anders := false
	var m := Vector2(ort.x + 50.0, ort.z + 50.0) * 4.0
	var r := radius * 4.0
	for y in range(maxi(0, int(m.y - r)), mini(MASKE_N, int(m.y + r) + 2)):
		for x in range(maxi(0, int(m.x - r)), mini(MASKE_N, int(m.x + r) + 2)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(m)
			if d < r:
				var alt := _maske.get_pixel(x, y).r
				var neu := smoothstep(r - 3.0, r, d)
				if neu < alt - 0.004:
					_maske.set_pixel(x, y, Color.WHITE * neu)
					anders = true
	return anders

## Für den Spielstand: die Karte klein und gepackt als Text.
func als_text() -> String:
	var k: Image = _karte.duplicate()
	k.resize(128, 128, Image.INTERPOLATE_BILINEAR)
	return Marshalls.raw_to_base64(k.save_png_to_buffer())

func aus_text(t: String) -> void:
	if t == "":
		return
	var k := Image.new()
	if k.load_png_from_buffer(Marshalls.base64_to_raw(t)) != OK:
		return
	k.convert(Image.FORMAT_L8)
	k.resize(KARTE_N, KARTE_N, Image.INTERPOLATE_BILINEAR)
	_karte = k
	# Jedes Büschel fragt die Karte an seinem eigenen Fleck. Was sie nicht kennt, bleibt stehen und lässt sich noch abschneiden.
	for c: Vector2i in _zellen:
		var bleibt: Array = []
		for b: Array in _zellen[c]:
			if _steht_noch((b[3] as Vector3).x, (b[3] as Vector3).z) < 0.5:
				_kuerzen(b, b[5])
			else:
				bleibt.append(b)
		_zellen[c] = bleibt
	for y in range(MASKE_N / 2, MASKE_N):
		for x in MASKE_N:
			var alt := _maske.get_pixel(x, y).r
			if alt > 0.0:
				_maske.set_pixel(x, y, Color.WHITE * minf(alt, smoothstep(0.3, 0.7, _steht_noch((x + 0.5) * 0.25 - 50.0, (y + 0.5) * 0.25 - 50.0))))
	_geaendert = true

## 1 = dort steht das Fell noch, 0 = gemäht
func _steht_noch(x: float, z: float) -> float:
	var je := KARTE_N / (2.0 * HALB)
	return _karte.get_pixel(clampi(int((x + HALB) * je), 0, KARTE_N - 1), clampi(int((z + HALB) * je), 0, KARTE_N - 1)).r
