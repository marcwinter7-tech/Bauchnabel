class_name Flaum
extends Node3D
## Der dichte Haarteppich zwischen den großen Haaren. Rein fürs Auge und fürs Mähgefühl:
## Schere und Rasierer malen in eine Mähkarte, der Shader kürzt die Haare dort.

const HALB := 48.0
const KARTE_N := 384
const FELD := 9.0            # Kachelgröße, damit unsichtbare Teile nicht gezeichnet werden

var gelaende: Gelaende
var _karte: Image
var _textur: ImageTexture
var _mat: ShaderMaterial
var _geaendert := false
var _felder: Array[MultiMesh] = []

func aufbauen(anzahl: int, freie_orte: Array[Vector3]) -> void:
	_karte = Image.create(KARTE_N, KARTE_N, false, Image.FORMAT_L8)
	_karte.fill(Color.WHITE)
	_textur = ImageTexture.create_from_image(_karte)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/welt/flaum.gdshader")
	_mat.set_shader_parameter("maehkarte", _textur)
	_mat.set_shader_parameter("karte_halb", HALB)
	_mat.set_shader_parameter("licht_oben", Look.material("flaum").get_shader_parameter("licht_oben"))
	_mat.set_shader_parameter("licht_unten", Look.material("flaum").get_shader_parameter("licht_unten"))
	var netz := Look.netz("haar", "HaarBand")
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 77
	var felder: Dictionary = {}
	var gesetzt := 0
	while gesetzt < anzahl:
		var w := zufall.randf_range(-1.0, 1.0) * (Gelaende.HALBWINKEL + 0.03)
		var r := sqrt(zufall.randf_range(pow(Gelaende.INNEN + 1.5, 2.0), pow(Gelaende.AUSSEN + 1.0, 2.0)))
		var x := sin(w) * r
		var z := cos(w) * r
		var frei := 1.0
		for f in freie_orte: # xz = Mitte, y = Radius
			frei = minf(frei, smoothstep(f.y * 0.8, f.y * 1.25, Vector2(x - f.x, z - f.z).length()))
		# am Nabelrand wird das Haar kürzer
		var kuerzer := smoothstep(Gelaende.INNEN, Gelaende.INNEN + 7.0, r) * frei
		# teils einzelne Halme, teils Büschel mit fast gleicher Neigung; jedes siebte Büschel ist viel länger
		var halme: int = [1, 1, 1, 1, 2, 3, 7][zufall.randi() % 7]
		var lang_b := zufall.randf_range(0.5, 1.1) * (1.9 if zufall.randf() < 0.14 else 1.0) * kuerzer
		# gleiche Wuchsrichtung wie die großen Haare: vom Nabel weg und im Wirbel zur Seite
		var wuchs_b := atan2(z, x) - 0.95 + zufall.randf_range(-0.7, 0.7)
		var krumm_b := zufall.randf_range(0.5, 1.5)
		var dreh := Basis(Quaternion(Vector3.UP, gelaende.normale(x, z)))
		for j in halme:
			var lang := lang_b * zufall.randf_range(0.55, 1.25)
			if lang < 0.16:
				continue
			gesetzt += 1
			var wuchs := wuchs_b + zufall.randfn(0.0, 0.28)
			var krumm := krumm_b * zufall.randf_range(0.7, 1.3)
			var hx := x + zufall.randfn(0.0, 0.1)
			var hz := z + zufall.randfn(0.0, 0.1)
			var t := Transform3D(dreh.scaled(Vector3.ONE * lang), Vector3(hx, gelaende.hoehe(hx, hz) - 0.02, hz))
			var eigen := Color(cos(wuchs) * krumm, sin(wuchs) * krumm, zufall.randf(), 1.0)
			var c := Vector2i(floori(x / FELD), floori(z / FELD))
			if not felder.has(c):
				felder[c] = []
			felder[c].append([t, eigen, zufall.randf_range(0.7, 1.3) / clampf(lang, 0.7, 1.6)])
	for c: Vector2i in felder:
		var liste: Array = felder[c]
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.use_colors = true
		m.mesh = netz
		m.instance_count = liste.size()
		for i in liste.size():
			m.set_instance_transform(i, liste[i][0])
			m.set_instance_custom_data(i, liste[i][1])
			m.set_instance_color(i, Color(1, 1, 1, liste[i][2]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var y := gelaende.hoehe((c.x + 0.5) * FELD, (c.y + 0.5) * FELD)
		mi.custom_aabb = AABB(Vector3(c.x * FELD - 1, y - 4, c.y * FELD - 1), Vector3(FELD + 2, 9, FELD + 2))
		add_child(mi)
		_felder.append(m)
	_grafik()
	Einstellungen.geaendert.connect(_grafik)

func _grafik() -> void:
	for m in _felder:
		m.visible_instance_count = int(m.instance_count * float(Grafik.wert("flaum")))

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
	if neu > 0:
		_geaendert = true
	return float(neu) / maxf(1.0, alle)

func _process(_dt: float) -> void:
	if _geaendert:
		_geaendert = false
		_textur.update(_karte)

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
	_textur.update(_karte)
