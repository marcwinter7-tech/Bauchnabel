class_name Flaum
extends Node3D
## Das dichte Fell zwischen den großen Haaren. Rein fürs Auge und fürs Mähgefühl.
## Ein Büschel ist ein Netz und wird als Ganzes kurz geschnitten; eine Mähkarte merkt sich, wo schon gemäht ist.

const HALB := 48.0
const KARTE_N := 384
const FELD := 9.0            # Kachelgröße, damit unsichtbare Teile nicht gezeichnet werden
const MASKE_N := 400         # Fellmaske für die Haut darunter: 0,25 m je Bildpunkt
const ZELLEN := 96           # so viele Meterzellen je Seite, in jeder 4 mal 4 Bildpunkte von Karte und Maske
const STOPPEL := {"deck": 0.07, "unter": 0.3}
const RASTER_M := {"deck": 0.34, "unter": 0.40}     # volle Dichte, sparsamere Grafik lässt Büschel weg
const FALL_S := 0.16

var gelaende: Gelaende
var _karte: Image                       # weiß = steht, schwarz = gemäht
var _maske: Image
var _textur: ImageTexture
var _maske_uhr := 0.0
var _geaendert := false
var _felder: Array[MultiMeshInstance3D] = []
var _zellen: Dictionary = {}            # Meterzelle -> Array[[MultiMesh nah, MultiMesh fern, Platz, Schnittort, Eigenes, Stoppellänge, Lage]], nur was noch steht
var _wurzeln: Dictionary = {}           # Meterzelle, in der es wirklich wächst -> Array[Büschel wie oben], auch gemähte
var _fallend: Array[Array] = []         # [Büschel, Uhr]
var _kahl := PackedByteArray()          # je Meterzelle: 1 = hier ist alles gemäht, nichts mehr zu tun
var _kahle := 0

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
	_kahl.resize(ZELLEN * ZELLEN)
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
	Einstellungen.grafik_geaendert.connect(_grafik)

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
			var b := [nah, fern, i, o, l[i][1], STOPPEL[art], l[i][0]]
			_zellen[m].append(b)
			var t: Vector3 = (l[i][0] as Transform3D).origin
			var w := Vector2i(floori(t.x), floori(t.z))
			if not _wurzeln.has(w):
				_wurzeln[w] = []
			_wurzeln[w].append(b)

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
	var stufe: Dictionary = Grafik.wert("fell")
	var schatten := int(Grafik.wert("haarschatten")) >= 3
	var grenze: float = float(stufe["nah"]) + FELD * 0.5
	for f in _felder:
		var art: String = f.get_meta("art")
		f.multimesh.visible_instance_count = int(f.multimesh.instance_count * float(stufe[art]))
		if art == "deck" and not f.get_meta("fern"):
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if schatten else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if f.get_meta("fern"):
			f.visibility_range_begin = grenze
		else:
			f.visibility_range_end = grenze

## Mäht einen Kreis. Gibt zurück, wie viel dabei gefallen ist (0 bis 1), für Schnipsel und Klang.
## Geht Meterzelle für Meterzelle vor und lässt kahle aus: Mit später Klinge ist der Kreis größer als der ganze Bauch, und das in jedem Bild.
func maehen(ort: Vector3, radius: float) -> float:
	if _kahle == _kahl.size():
		return 0.0
	var neu := 0
	var alle := 0
	var gefallen := 0
	var ganz := maxf(0.0, radius - 0.8) # innerhalb davon bleibt auch vom weichen Rand der Maske nichts stehen
	for zz in range(maxi(-ZELLEN / 2, floori(ort.z - radius)), mini(ZELLEN / 2, floori(ort.z + radius) + 1)):
		for zx in range(maxi(-ZELLEN / 2, floori(ort.x - radius)), mini(ZELLEN / 2, floori(ort.x + radius) + 1)):
			var weg := Vector2(zx + 0.5 - ort.x, zz + 0.5 - ort.z)
			var nr := (zz + ZELLEN / 2) * ZELLEN + zx + ZELLEN / 2
			if _kahl[nr] == 1:
				if weg.length_squared() <= radius * radius:
					alle += 16
				continue
			if Vector2(maxf(0.0, absf(weg.x) - 0.5), maxf(0.0, absf(weg.y) - 0.5)).length_squared() > radius * radius:
				continue
			var stand := _zelle_maehen(zx, zz, ort, radius)
			neu += stand.x
			alle += stand.y
			# Auch wo die grobe Karte schon leer ist, kann am Rand noch ein Büschel stehen: Was im Kreis steht, fällt immer.
			gefallen += _bueschel_schneiden(Vector2i(zx, zz), ort, radius)
			if Vector2(absf(weg.x) + 0.5, absf(weg.y) + 0.5).length_squared() <= ganz * ganz:
				_kahl[nr] = 1
				_kahle += 1
	return maxf(float(neu) / maxf(1.0, alle), minf(1.0, gefallen * 0.05))

## Karte und Fellmaske in einer Meterzelle. x = neu gemähte Punkte, y = alle Punkte im Kreis
func _zelle_maehen(zx: int, zz: int, ort: Vector3, radius: float) -> Vector2i:
	var zahl := Vector2i.ZERO
	var c := Vector2(ort.x + HALB, ort.z + HALB) * 4.0
	var m := Vector2(ort.x + 50.0, ort.z + 50.0) * 4.0
	var r := radius * 4.0
	for y in range(4):
		for x in range(4):
			var k := Vector2i((zx + ZELLEN / 2) * 4 + x, (zz + ZELLEN / 2) * 4 + y)
			if (k.x - c.x) * (k.x - c.x) + (k.y - c.y) * (k.y - c.y) <= r * r:
				zahl.y += 1
				if _karte.get_pixelv(k).r > 0.5:
					_karte.set_pixelv(k, Color.BLACK)
					zahl.x += 1
			k += Vector2i(8, 8) # die Maske ist rundum zwei Meter größer
			var d := Vector2(k.x + 0.5, k.y + 0.5).distance_to(m)
			if d < r:
				var neu := smoothstep(r - 3.0, r, d)
				if neu < _maske.get_pixelv(k).r - 0.004:
					_maske.set_pixelv(k, Color.WHITE * neu)
					_geaendert = true
	return zahl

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

## Hier wird etwas hingestellt: Das Fell fällt, und wo beim nächsten Laden keines mehr wächst, bleiben auch jetzt keine Stoppeln,
## sonst stechen sie durch flache Platten. sofort = beim Aufbau, das Fell drum herum bleibt lang.
func roden(ort: Vector3, radius: float, sofort := false) -> void:
	var platz: Array[Vector3] = [Vector3(ort.x, radius, ort.z)]
	var rand := radius + 2.1 # so weit reicht dichte()
	for zz in range(floori(ort.z - rand), floori(ort.z + rand) + 1):
		for zx in range(floori(ort.x - rand), floori(ort.x + rand) + 1):
			var bleibt: Array = []
			for b: Array in _wurzeln.get(Vector2i(zx, zz), []):
				var o: Vector3 = (b[6] as Transform3D).origin
				var d := dichte(o.x, o.z, platz)
				if d >= 0.02 and randf() <= d * 1.6:
					bleibt.append(b)
					continue
				var steht: Array = _zellen.get(Vector2i(floori((b[3] as Vector3).x), floori((b[3] as Vector3).z)), [])
				var nr := steht.find_custom(func(x: Array) -> bool: return is_same(x, b))
				b[5] = 0.0
				if nr >= 0:
					steht.remove_at(nr)
				if nr >= 0 and not sofort:
					_fallend.append([b, randf() * -0.05])
				else:
					_kuerzen(b, 0.0)
			if _wurzeln.has(Vector2i(zx, zz)):
				_wurzeln[Vector2i(zx, zz)] = bleibt
	if not sofort:
		maehen(ort, radius)
	for y in range(maxi(0, int((ort.z - rand + 50.0) * 4.0)), mini(MASKE_N, int((ort.z + rand + 50.0) * 4.0) + 1)):
		for x in range(maxi(0, int((ort.x - rand + 50.0) * 4.0)), mini(MASKE_N, int((ort.x + rand + 50.0) * 4.0) + 1)):
			var alt := _maske.get_pixel(x, y).r
			if alt > 0.0:
				_maske.set_pixel(x, y, Color.WHITE * minf(alt, dichte((x + 0.5) * 0.25 - 50.0, (y + 0.5) * 0.25 - 50.0, platz)))
	_geaendert = true

func _kuerzen(b: Array, lang: float) -> void:
	if lang <= 0.0: # ganz weg
		(b[0] as MultiMesh).set_instance_transform(b[2], Transform3D(Basis.from_scale(Vector3.ZERO), (b[6] as Transform3D).origin))
		(b[1] as MultiMesh).set_instance_transform(b[2], Transform3D(Basis.from_scale(Vector3.ZERO), (b[6] as Transform3D).origin))
		return
	var e: Color = b[4]
	e.a = lang
	(b[0] as MultiMesh).set_instance_custom_data(b[2], e)
	(b[1] as MultiMesh).set_instance_custom_data(b[2], e)

## Schneidet alle Büschel dieser Meterzelle, die im Kreis stehen, und sagt, wie viele es waren.
func _bueschel_schneiden(zelle: Vector2i, ort: Vector3, radius: float) -> int:
	var zahl := 0
	var l: Array = _zellen.get(zelle, [])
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
	_kahl.fill(0)
	_kahle = 0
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
