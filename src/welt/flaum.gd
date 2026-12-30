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

func aufbauen(anzahl: int, freie_orte: Array[Vector3]) -> void:
	_karte = Image.create(KARTE_N, KARTE_N, false, Image.FORMAT_L8)
	_karte.fill(Color.WHITE)
	_textur = ImageTexture.create_from_image(_karte)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/welt/flaum.gdshader")
	_mat.set_shader_parameter("maehkarte", _textur)
	_mat.set_shader_parameter("karte_halb", HALB)
	var netz := _halm()
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 77
	var felder: Dictionary = {}
	for k in anzahl:
		var w := zufall.randf_range(-1.0, 1.0) * (Gelaende.HALBWINKEL + 0.03)
		var r := sqrt(zufall.randf_range(pow(Gelaende.INNEN + 1.5, 2.0), pow(Gelaende.AUSSEN + 1.0, 2.0)))
		var x := sin(w) * r
		var z := cos(w) * r
		var frei := 1.0
		for f in freie_orte: # xz = Mitte, y = Radius
			frei = minf(frei, smoothstep(f.y * 0.8, f.y * 1.25, Vector2(x - f.x, z - f.z).length()))
		# am Nabelrand wird das Haar kürzer
		var lang := zufall.randf_range(0.28, 0.62) * smoothstep(Gelaende.INNEN, Gelaende.INNEN + 7.0, r) * frei
		if lang < 0.12:
			continue
		var kippe := atan2(x, z) + zufall.randfn(0.0, 0.7)
		var b := Basis(Vector3.UP, kippe)
		b = Basis(b.x, zufall.randf_range(-0.25, 0.35)) * b
		b = b.scaled_local(Vector3(1.0, lang, lang))
		var t := Transform3D(b, Vector3(x, gelaende.hoehe(x, z) - 0.03, z))
		var c := Vector2i(floori(x / FELD), floori(z / FELD))
		if not felder.has(c):
			felder[c] = []
		felder[c].append([t, zufall.randf()])
	for c: Vector2i in felder:
		var liste: Array = felder[c]
		var m := MultiMesh.new()
		m.transform_format = MultiMesh.TRANSFORM_3D
		m.use_custom_data = true
		m.mesh = netz
		m.instance_count = liste.size()
		for i in liste.size():
			m.set_instance_transform(i, liste[i][0])
			m.set_instance_custom_data(i, Color(liste[i][1], 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = m
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var y := gelaende.hoehe((c.x + 0.5) * FELD, (c.y + 0.5) * FELD)
		mi.custom_aabb = AABB(Vector3(c.x * FELD - 1, y - 4, c.y * FELD - 1), Vector3(FELD + 2, 9, FELD + 2))
		add_child(mi)

## Gebogener Halm aus zwei gekreuzten, spitz zulaufenden Streifen: 12 Dreiecke.
static func _halm() -> Mesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for s in 2:
		var quer := Vector3(1, 0, 0) if s == 0 else Vector3(0.25, 0, 0.97)
		var b := v.size()
		for r in 4:
			var t := r / 3.0
			var mitte := Vector3(0, t * (1.0 - 0.18 * t), 0.62 * t * t)
			var breit := 0.03 * (1.0 - 0.8 * t)
			v.append(mitte - quer * breit); v.append(mitte + quer * breit)
			var nr := Vector3(0, 0.3, -1).normalized() if s == 0 else Vector3(1, 0.3, 0).normalized()
			n.append(nr); n.append(nr)
			uv.append(Vector2(0, t)); uv.append(Vector2(1, t))
			if r > 0:
				var a := b + (r - 1) * 2
				ix.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v; a2[Mesh.ARRAY_NORMAL] = n; a2[Mesh.ARRAY_TEX_UV] = uv; a2[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	return m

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
