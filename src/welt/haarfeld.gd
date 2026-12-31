class_name Haarfeld
extends Node3D
## Alle zählenden Haare: Tausende dünne und die dicken Baumhaare.
## Jedes Haar ist eine Kurve aus 12 Punkten in einer Textur. Gezeichnet wird alles mit wenigen Aufrufen,
## gerechnet werden nur Haare, die gerade fallen oder eingesaugt werden.

signal gefaellt(nr: int, dick: bool, ort: Vector3)
signal aufgeschlagen(nr: int, dick: bool, ort: Vector3)
signal gepackt(nr: int, spieler: int)
signal verschluckt(nr: int, spieler: int)

enum Z { STEHT, KIPPT, SCHWINGT, LIEGT, SOG, WEG }

const PUNKTE := 12
const RASTER := 64
const ZELLE := 2.0
const BLOECKE := 14              # Kacheln je Sorte, damit nur Sichtbares gezeichnet wird

class Haar:
	var nr := 0
	var dick := false
	var platz := 0               # Nummer innerhalb der Sorte, für den Spielstand
	var zustand := Z.STEHT
	var wurzel := Vector3.ZERO
	var laenge := 5.0
	var dicke := 0.1
	var rest := 1.0              # Rest-Schnittpunkte
	var zufall := 0.0
	var ruhe: PackedVector3Array # stehende Form
	var p: PackedVector3Array
	var alt: PackedVector3Array
	var ziel: PackedVector3Array # liegende Form (dünne Haare)
	var uhr := 0.0
	var neigung := 0.0
	var neig_tempo := 0.0
	var fall_richtung := Vector3.FORWARD
	var schuettel := 0.0
	var markiert := 0.0
	var wind := 1.0
	var einzug := 0.0
	var ab := 0.0
	var spieler := 0
	var dauer := 1.0
	var weg := 0.0               # schon eingesaugter Anteil
	var block := 0
	var im_block := 0
	var glatt := false           # Rasierhobel: hier bleibt kein Stoppel stehen

var gelaende: Gelaende
var muendungen: Dictionary = {}
var haare: Array[Haar] = []
var dicke: Array[Haar] = []
var _bewegt: Array[Haar] = []
var _mat: ShaderMaterial
var _bild: Image
var _textur: ImageTexture
var _geaendert := false
var _mm: Array[MultiMesh] = []
var _bloecke: Array[MultiMeshInstance3D] = []
var _mm_stoppel: MultiMesh
static var _stoppelstoff: ShaderMaterial
var _stehend: Dictionary = {}    # Zelle -> Array[Haar] der dünnen
var _liegend: Dictionary = {}    # Zelle -> Array[Haar], ein liegendes Haar steht in mehreren Zellen
var _matte: Dictionary = {}      # Zelle -> wie viele Haare dort schon liegen

func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://src/welt/haar.gdshader")
	_licht(_mat)
	Einstellungen.grafik_geaendert.connect(_grafik)

func _grafik() -> void:
	for b in _bloecke:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if int(Grafik.wert("haarschatten")) >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _licht(m: ShaderMaterial) -> void:
	for k: String in ["licht_oben", "licht_unten"]:
		m.set_shader_parameter(k, Look.material("haar").get_shader_parameter(k))

func material() -> ShaderMaterial:
	return _mat

## Röhre entlang +Y: UV.y längs. Dicke 1 = Radius 1. Wurzel verdickt, Spitze läuft aus.
static func netz(ringe: int, seiten: int) -> Mesh:
	var v := PackedVector3Array(); var n := PackedVector3Array()
	var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for r in ringe + 1:
		var t := float(r) / ringe
		var rad := (1.0 - 0.88 * pow(t, 1.7)) * (1.0 + 0.35 * exp(-t * 22.0))
		for k in seiten:
			var w := TAU * k / seiten
			v.append(Vector3(cos(w) * rad, 0, sin(w) * rad))
			n.append(Vector3(cos(w), 0.0, sin(w)))
			uv.append(Vector2(float(k) / seiten, t))
		if r > 0:
			for k in seiten:
				var a := (r - 1) * seiten + k
				var c := (r - 1) * seiten + (k + 1) % seiten
				ix.append_array([a, a + seiten, c, c, a + seiten, c + seiten])
	var m := v.size()
	v.append(Vector3.ZERO); n.append(Vector3.DOWN); uv.append(Vector2.ZERO)
	for k in seiten:
		ix.append_array([m, k, (k + 1) % seiten])
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = v; a2[Mesh.ARRAY_NORMAL] = n; a2[Mesh.ARRAY_TEX_UV] = uv; a2[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	return mesh

# ---------- Aufbau ----------

func _zelle(p: Vector3) -> int:
	return (clampi(int(p.z / ZELLE) + RASTER / 2, 0, RASTER - 1)) * RASTER + clampi(int(p.x / ZELLE) + RASTER / 2, 0, RASTER - 1)

func pflanzen(wurzel: Vector3, dick: bool, platz: int, zufall: RandomNumberGenerator, rest: float, laengen: Vector2) -> Haar:
	var h := Haar.new()
	h.nr = haare.size()
	h.dick = dick
	h.platz = platz
	h.wurzel = wurzel
	h.rest = rest
	h.zufall = zufall.randf()
	h.laenge = zufall.randf_range(11.0, 15.0) if dick else zufall.randf_range(laengen.x, laengen.y)
	h.dicke = zufall.randf_range(0.24, 0.32) if dick else zufall.randf_range(0.045, 0.075)
	var aussen := Vector3(wurzel.x, 0, wurzel.z).normalized()
	# gemeinsame Wuchsrichtung: vom Nabel weg und im Wirbel zur Seite
	var wuchs := aussen.rotated(Vector3.UP, 0.75 + 0.25 * sin(wurzel.x * 0.15) + zufall.randfn(0.0, 0.3))
	h.ruhe.resize(PUNKTE)
	var q := wurzel + Vector3.DOWN * 0.15
	var schritt := h.laenge / (PUNKTE - 1)
	var steil := zufall.randf_range(1.05, 1.4) if not dick else zufall.randf_range(1.2, 1.5)
	var legen := zufall.randf_range(2.4, 4.4)
	var haengen := zufall.randf_range(0.1, 0.32)
	for i in PUNKTE:
		h.ruhe[i] = q
		var t := float(i) / (PUNKTE - 1)
		var w: float
		if dick:
			w = steil - 1.15 * pow(t, 1.4) # hoher Bogen wie ein Baum
		else:
			w = steil * exp(-t * legen) - haengen * t # steigt auf und legt sich über die Nachbarn
		var seitlich := wuchs.rotated(Vector3.UP, 0.25 * sin(t * 3.0 + h.zufall * 6.0))
		q += (seitlich * cos(w) + Vector3.UP * sin(w)) * schritt
		if not dick and i > 2:
			q.y = maxf(q.y, gelaende.hoehe(q.x, q.z) + 0.35 + h.zufall * 0.4)
	h.p = h.ruhe.duplicate()
	haare.append(h)
	if dick:
		dicke.append(h)
	else:
		_dazu(_stehend, _zelle(wurzel), h)
	return h

## Haar, das nicht zählt und von außen geformt wird (Lianen, Wurzelhaar).
func sonderhaar(wurzel: Vector3, staerke: float) -> Haar:
	var h := Haar.new()
	h.nr = haare.size()
	h.dick = true
	h.platz = -1
	h.wurzel = wurzel
	h.dicke = staerke
	h.zufall = fposmod(wurzel.x * 0.37 + wurzel.z * 0.11, 1.0)
	h.wind = 0.0
	h.p.resize(PUNKTE)
	h.p.fill(wurzel)
	haare.append(h)
	return h

func formen(h: Haar) -> void:
	if _bild:
		_schreiben(h)

func zeigen(h: Haar, da: bool) -> void:
	if da:
		_mm[h.block].set_instance_transform(h.im_block, Transform3D(Basis(), h.wurzel))
	else:
		_verbergen(h)

func ausblenden(h: Haar) -> void:
	h.zustand = Z.WEG
	_verbergen(h)

## Nach dem letzten pflanzen() aufrufen: legt Textur und Zeichenblöcke an.
func fertigstellen() -> void:
	_bild = Image.create(PUNKTE, maxi(1, haare.size() + 16), false, Image.FORMAT_RGBAH)
	for h in haare:
		_schreiben(h)
	_textur = ImageTexture.create_from_image(_bild)
	_mat.set_shader_parameter("punkte", _textur)
	var netze: Array[Mesh] = [netz(18, 4), netz(40, 9)]
	for sorte in 2:
		var bloecke: Array = []
		for b in BLOECKE:
			bloecke.append([])
		for h in haare:
			if int(h.dick) == sorte:
				var w := clampf(Gelaende.winkel(h.wurzel.x, h.wurzel.z) / Gelaende.HALBWINKEL * 0.5 + 0.5, 0.0, 0.999)
				var aussen := 1 if Vector2(h.wurzel.x, h.wurzel.z).length() > 34.0 else 0
				bloecke[int(w * (BLOECKE / 2)) * 2 + aussen].append(h)
		for b in BLOECKE:
			var liste: Array = bloecke[b]
			var m := MultiMesh.new()
			m.transform_format = MultiMesh.TRANSFORM_3D
			m.use_custom_data = true
			m.mesh = netze[sorte]
			m.instance_count = liste.size()
			var kasten := AABB()
			for i in liste.size():
				var h: Haar = liste[i]
				h.block = _mm.size()
				h.im_block = i
				m.set_instance_transform(i, Transform3D(Basis(), h.wurzel))
				m.set_instance_custom_data(i, Color(h.nr % 64, h.nr / 64, 0, 0))
				kasten = AABB(h.wurzel, Vector3.ZERO) if i == 0 else kasten.expand(h.wurzel)
			_mm.append(m)
			if liste.is_empty():
				continue
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = m
			mi.material_override = _mat
			mi.custom_aabb = kasten.grow(15.0)
			add_child(mi)
			_bloecke.append(mi)
	_grafik()
	_mm_stoppel = MultiMesh.new()
	_mm_stoppel.transform_format = MultiMesh.TRANSFORM_3D
	_mm_stoppel.use_custom_data = true
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.86; zyl.bottom_radius = 1.3; zyl.height = 1.0; zyl.radial_segments = 7; zyl.rings = 1
	_mm_stoppel.mesh = zyl
	_mm_stoppel.instance_count = haare.size()
	if not _stoppelstoff: # einmal für alle Welten, look.gd merkt ihn sich für die Glattrasur
		_stoppelstoff = ShaderMaterial.new()
		_stoppelstoff.shader = load("res://src/welt/stoppel.gdshader")
		Look.glatt_anmelden(_stoppelstoff)
	_licht(_stoppelstoff)
	var si := MultiMeshInstance3D.new()
	si.multimesh = _mm_stoppel
	si.material_override = _stoppelstoff
	si.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(si)
	for h in haare:
		_mm_stoppel.set_instance_transform(h.nr, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -300, 0)))
		if h.zustand != Z.STEHT:
			_stoppel_setzen(h)
		if h.zustand == Z.WEG:
			_verbergen(h)

func leeren() -> void:
	for k in get_children():
		k.queue_free()
	haare.clear(); dicke.clear(); _bewegt.clear(); _mm.clear(); _bloecke.clear()
	_stehend.clear(); _liegend.clear(); _matte.clear()

func _schreiben(h: Haar) -> void:
	var a := [h.dicke, h.zufall, h.wind, h.einzug, h.ab, h.markiert, h.schuettel, 0.0, 0.0, 0.0, 0.0, 0.0]
	for i in PUNKTE:
		var q := h.p[i] - h.wurzel
		_bild.set_pixel(i, h.nr, Color(q.x, q.y, q.z, a[i]))
	_geaendert = true

func _verbergen(h: Haar) -> void:
	_mm[h.block].set_instance_transform(h.im_block, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -300, 0)))

## Hier war der Rasierhobel: Der Stoppel verschwindet, auch der, den ein später gefälltes Haar hinterließe.
func glaetten(h: Haar) -> void:
	if not h.glatt:
		h.glatt = true
		_mm_stoppel.set_instance_transform(h.nr, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -300, 0)))

func _stoppel_setzen(h: Haar) -> void:
	if h.glatt:
		return
	var hoch := 0.55 if h.dick else 0.2
	var r := (h.ruhe[1] - h.ruhe[0]).normalized()
	var seite := r.cross(Vector3.FORWARD).normalized()
	var b := Basis(seite * h.dicke, r * hoch, seite.cross(r) * h.dicke)
	_mm_stoppel.set_instance_transform(h.nr, Transform3D(b, h.wurzel + r * hoch * 0.5 - Vector3.UP * 0.03))
	_mm_stoppel.set_instance_custom_data(h.nr, Color(h.zufall, 0, 0, 0))

static func _dazu(raster: Dictionary, z: int, h: Haar) -> void:
	if not raster.has(z):
		raster[z] = [] as Array[Haar]
	(raster[z] as Array[Haar]).append(h)

func _merken(h: Haar) -> void:
	if not _bewegt.has(h):
		_bewegt.append(h)

func markieren(h: Haar, an: bool) -> void:
	h.markiert = 1.0 if an else 0.0
	_schreiben(h)

# ---------- Suchen ----------

## Baumhaar vor dem Spieler, das angeschaut wird.
func baum_vor(ort: Vector3, richtung: Vector3, weite: float) -> Haar:
	var bestes: Haar = null
	var beste := weite
	var flach := Vector3(richtung.x, 0, richtung.z).normalized()
	for h in dicke:
		if h.zustand != Z.STEHT:
			continue
		var d := h.wurzel - ort
		d.y = 0
		var l := d.length()
		if l < beste and (l < 0.6 or d.dot(flach) > l * 0.8):
			beste = l
			bestes = h
	return bestes

## Stehende dünne Haare in einem Rechteck vor dem Spieler, die nächsten zuerst.
func duenne_vor(ort: Vector3, richtung: Vector3, weite: float, breite: float, hoechstens: int) -> Array[Haar]:
	var flach := Vector3(richtung.x, 0, richtung.z).normalized()
	var quer := Vector3(-flach.z, 0, flach.x)
	var funde: Array = []
	var mitte := ort + flach * weite * 0.5
	var r := int(ceilf((maxf(weite, breite) * 0.5 + 0.7) / ZELLE))
	var cx := int(mitte.x / ZELLE)
	var cz := int(mitte.z / ZELLE)
	for z in range(maxi(-RASTER / 2, cz - r - 1), mini(RASTER / 2, cz + r + 2)):
		for x in range(maxi(-RASTER / 2, cx - r - 1), mini(RASTER / 2, cx + r + 2)):
			var c := (z + RASTER / 2) * RASTER + x + RASTER / 2
			if not _stehend.has(c):
				continue
			for h: Haar in _stehend[c]:
				var d := h.wurzel - ort
				var vor := d.x * flach.x + d.z * flach.z
				if vor < -0.5 or vor > weite or absf(d.x * quer.x + d.z * quer.z) > breite * 0.5:
					continue
				funde.append([vor + absf(d.x * quer.x + d.z * quer.z) * 0.6, h])
	funde.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var aus: Array[Haar] = []
	for f: Array in funde:
		if aus.size() >= hoechstens:
			break
		aus.append(f[1])
	return aus

## Wie viele Haare rund um den Spieler noch stehen (bremst beim Laufen).
func dichte(ort: Vector3) -> int:
	var n := 0
	var c := _zelle(ort)
	for z: int in [-RASTER, 0, RASTER]:
		for x in range(-1, 2):
			if _stehend.has(c + z + x):
				for h: Haar in _stehend[c + z + x]:
					var dx := h.wurzel.x - ort.x
					var dz := h.wurzel.z - ort.z
					if dx * dx + dz * dz < 1.7:
						n += 1
	return n

## Liegende Haare im Saugkegel, die nächsten zuerst.
func liegende_im_kegel(ort: Vector3, richtung: Vector3, weite: float, cos_winkel: float, hoechstens: int) -> Array[Haar]:
	var funde: Dictionary = {}
	var r := int(ceilf(weite / ZELLE))
	var cx := int(ort.x / ZELLE)
	var cz := int(ort.z / ZELLE)
	for z in range(cz - r, cz + r + 1):
		for x in range(cx - r, cx + r + 1):
			var c := (z + RASTER / 2) * RASTER + x + RASTER / 2
			if not _liegend.has(c):
				continue
			for h: Haar in _liegend[c]:
				if h.zustand != Z.LIEGT or funde.has(h):
					continue
				for i in PUNKTE:
					var d := h.p[i] - ort
					var l := d.length()
					if l < weite and (l < 2.0 or d.dot(richtung) > l * cos_winkel):
						funde[h] = l
						break
	var liste: Array[Haar] = []
	liste.assign(funde.keys())
	liste.sort_custom(func(a: Haar, b: Haar) -> bool: return funde[a] < funde[b])
	if liste.size() > hoechstens:
		liste.resize(hoechstens)
	return liste

func _austragen_liegend(h: Haar) -> void:
	for i: int in [0, 3, 6, 9, 11]:
		var c := _zelle(h.p[i])
		if _liegend.has(c):
			(_liegend[c] as Array[Haar]).erase(h)

func _eintragen_liegend(h: Haar) -> void:
	var schon: Dictionary = {}
	for i: int in [0, 3, 6, 9, 11]:
		var c := _zelle(h.p[i])
		if not schon.has(c):
			schon[c] = true
			_dazu(_liegend, c, h)

# ---------- Schneiden und Fallen ----------

## Zieht Schnittpunkte ab. true = Haar ist gefällt.
func schneiden(h: Haar, kraft: float, von: Vector3) -> bool:
	if h.zustand != Z.STEHT:
		return false
	if h.dick:
		h.rest -= kraft
		h.schuettel = 1.0
		_merken(h)
		if h.rest > 0.001:
			return false
	faellen(h, von)
	return true

func faellen(h: Haar, von: Vector3) -> void:
	h.rest = 0.0
	h.zustand = Z.KIPPT
	h.uhr = 0.0
	h.markiert = 0.0
	h.ab = 0.03
	var weg := h.wurzel - von
	weg.y = 0
	var haengt := h.ruhe[PUNKTE - 1] - h.wurzel
	haengt.y = 0
	if h.dick:
		h.neigung = 0.0
		h.neig_tempo = 0.0
		h.fall_richtung = (weg.normalized() * 1.1 + haengt.normalized() * 0.8).normalized()
		h.alt = h.p.duplicate()
	else:
		(_stehend[_zelle(h.wurzel)] as Array[Haar]).erase(h)
		# Dominosteine: weiter weg fällt später
		h.uhr = -minf(weg.length() * 0.05, 0.25) - h.zufall * 0.06
		h.dauer = 0.42 + h.zufall * 0.16
		h.ziel = _liegeform(h, weg.normalized())
	_stoppel_setzen(h)
	_merken(h)
	gefaellt.emit(h.nr, h.dick, h.wurzel)

## Wie ein dünnes Haar am Boden liegt: leicht geschwungen, auf den Haaren, die dort schon liegen.
func _liegeform(h: Haar, weg: Vector3) -> PackedVector3Array:
	var c := _zelle(h.ruhe[5])
	var lagen := int(_matte.get(c, 0))
	_matte[c] = lagen + 1
	var hoch := h.dicke + minf(lagen * 0.028, 0.5) * (0.4 + 0.6 * h.zufall)
	var aus := PackedVector3Array()
	aus.resize(PUNKTE)
	var r := (h.ruhe[PUNKTE - 1] - h.wurzel) * Vector3(1, 0, 1)
	r = (r.normalized() + weg * 0.35).normalized()
	var q := h.wurzel + r * 0.35
	var schritt := h.laenge / (PUNKTE - 1)
	for i in PUNKTE:
		var t := float(i) / (PUNKTE - 1)
		aus[i] = Vector3(q.x, gelaende.hoehe(q.x, q.z) + hoch + 0.05 * sin(t * 9.0 + h.zufall * 20.0), q.z)
		q += r.rotated(Vector3.UP, 0.55 * sin(t * 4.2 + h.zufall * TAU)) * schritt
	return aus

## Aus dem Spielstand: liegt schon.
func hinlegen(h: Haar) -> void:
	h.rest = 0.0
	h.ab = 0.03
	h.wind = 0.0
	if not h.dick:
		(_stehend[_zelle(h.wurzel)] as Array[Haar]).erase(h)
	h.p = _liegeform(h, Vector3.ZERO)
	h.zustand = Z.LIEGT
	_eintragen_liegend(h)

## Aus dem Spielstand: schon eingesaugt.
## Hier wird gebaut: Haare im Umkreis verschwinden, ohne gemäht zu sein.
func raeumen(ort: Vector3, radius: float) -> void:
	for h in haare:
		if h.zustand == Z.STEHT and _ragt_hinein(h, ort, radius):
			if not h.dick:
				(_stehend[_zelle(h.wurzel)] as Array[Haar]).erase(h)
			ausblenden(h)

## Wurzelt hier oder hängt in Kopfhöhe quer durch den Platz.
static func _ragt_hinein(h: Haar, ort: Vector3, radius: float) -> bool:
	if Vector2(h.wurzel.x - ort.x, h.wurzel.z - ort.z).length() < radius:
		return true
	for p in h.ruhe:
		if p.y < h.wurzel.y + 4.0 and Vector2(p.x - ort.x, p.z - ort.z).length() < radius * 0.85:
			return true
	return false

func entfernen(h: Haar) -> void:
	if not h.dick:
		(_stehend[_zelle(h.wurzel)] as Array[Haar]).erase(h)
	h.zustand = Z.WEG
	h.rest = -1.0

## Ohne Aufhebens auf den Stand eines anderen bringen: 0 = liegt, unter 0 = eingesaugt
func nachholen(h: Haar, rest: float) -> void:
	if h.zustand == Z.STEHT and rest <= 0.0:
		_stoppel_setzen(h)
		if rest < 0.0:
			entfernen(h)
		else:
			hinlegen(h)
	elif rest < 0.0 and h.zustand in [Z.KIPPT, Z.SCHWINGT, Z.LIEGT]:
		if h.zustand == Z.LIEGT:
			_austragen_liegend(h)
		h.zustand = Z.WEG
	h.rest = rest
	if h.zustand == Z.WEG:
		_verbergen(h)
	else:
		_schreiben(h)

# ---------- Einsaugen ----------

func ansaugen(h: Haar, spieler: int, dauer: float) -> bool:
	if h.zustand != Z.LIEGT or not muendungen.has(spieler):
		return false
	_austragen_liegend(h)
	var c := _zelle(h.ruhe[5])
	_matte[c] = maxi(0, int(_matte.get(c, 1)) - 1)
	h.zustand = Z.SOG
	h.spieler = spieler
	h.uhr = 0.0
	h.weg = 0.0
	h.dauer = dauer
	var m: Vector3 = muendungen[spieler]["ort"]
	if h.p[PUNKTE - 1].distance_squared_to(m) < h.p[0].distance_squared_to(m):
		h.p.reverse() # das nähere Ende wird gepackt
	h.alt = h.p.duplicate()
	_merken(h)
	gepackt.emit(h.nr, spieler)
	return true

func _process(dt: float) -> void:
	schritt(minf(dt, 0.04))

func schritt(dt: float) -> void:
	if not _bewegt.is_empty():
		var bleibt: Array[Haar] = []
		for h in _bewegt:
			h.schuettel = maxf(0.0, h.schuettel - dt * 4.5)
			var weiter := true
			match h.zustand:
				Z.STEHT: weiter = h.schuettel > 0.0
				Z.KIPPT:
					if h.dick: _kippen(h, dt)
					else: weiter = _sinken(h, dt)
				Z.SCHWINGT: weiter = _schwingen(h, dt)
				Z.SOG: weiter = _einsaugen(h, dt)
				_: weiter = false
			if h.zustand != Z.WEG:
				_schreiben(h)
			if weiter:
				bleibt.append(h)
		_bewegt = bleibt
	if _geaendert and _textur:
		_geaendert = false
		_textur.update(_bild)

## Dünnes Haar: kurzer Ruck nach oben, dann fällt es, die Spitze zuletzt, und federt einmal nach.
func _sinken(h: Haar, dt: float) -> bool:
	h.uhr += dt
	if h.uhr < 0.0:
		return true
	h.wind = maxf(0.0, 1.0 - h.uhr * 5.0)
	var fertig := true
	for i in PUNKTE:
		var t := float(i) / (PUNKTE - 1)
		var x := (h.uhr - t * 0.16) / h.dauer
		if x < 1.35:
			fertig = false
		var f := clampf(x, 0.0, 1.0)
		f = f * f
		var q := h.ruhe[i].lerp(h.ziel[i], f)
		q.y += 0.35 * sin(clampf(x * 3.0, 0.0, 1.0) * PI) * (1.0 - t)           # Ruck beim Schnitt
		if x > 1.0:
			q.y += 0.3 * t * sin(clampf((x - 1.0) / 0.35, 0.0, 1.0) * PI)       # Nachfedern
		h.p[i] = q
	if fertig:
		h.zustand = Z.LIEGT
		h.p = h.ziel
		h.ziel = PackedVector3Array()
		_eintragen_liegend(h)
		if h.zufall < 0.2:
			aufgeschlagen.emit(h.nr, false, h.p[6])
		return false
	return true

func _kippen(h: Haar, dt: float) -> void:
	h.uhr += dt
	# Knick, kurzes Zögern, dann fällt es immer schneller wie ein Baum
	if h.uhr < 0.3:
		h.neigung = 0.06 * sin(minf(h.uhr / 0.16, 1.0) * PI * 0.5) + 0.012 * sin(h.uhr * 60.0) * (0.3 - h.uhr) / 0.3
		h.neig_tempo = 0.4
	else:
		h.neig_tempo += (13.0 / h.laenge) * sin(h.neigung + 0.16) * 3.4 * dt
		h.neigung += h.neig_tempo * dt
	h.wind = maxf(0.0, 0.6 - h.neigung)
	var achse := Vector3.UP.cross(h.fall_richtung).normalized()
	var fuss := h.wurzel + Vector3.UP * 0.5
	var beruehrt := false
	for i in PUNKTE:
		var t := float(i) / (PUNKTE - 1)
		var w := h.neigung - h.neig_tempo * t * t * 0.16 # die Spitze hinkt hinterher
		var q := fuss + (h.ruhe[i] - h.wurzel).rotated(achse, w)
		h.alt[i] = h.p[i]
		var boden := gelaende.hoehe(q.x, q.z) + h.dicke
		if q.y < boden:
			q.y = boden
			if i > 3:
				beruehrt = true
		h.p[i] = q
	if beruehrt and h.neigung > 0.5:
		h.zustand = Z.SCHWINGT
		h.uhr = 0.0
		h.wind = 0.0
		aufgeschlagen.emit(h.nr, true, h.p[7])
		for i in PUNKTE: # Wucht: die Spitze schlägt noch einmal hoch
			var v := ((h.p[i] - h.alt[i]) / maxf(dt, 0.001)).limit_length(9.0)
			v.y = absf(v.y) * 0.25 * i / PUNKTE
			h.alt[i] = h.p[i] - v * dt

func _schwingen(h: Haar, dt: float) -> bool:
	h.uhr += dt
	_seil(h, dt, 13.0, h.laenge / (PUNKTE - 1), -1, 0.965)
	var ruhe := 0.0
	for i in PUNKTE:
		ruhe = maxf(ruhe, h.p[i].distance_squared_to(h.alt[i]))
	if h.uhr > 2.5 or (h.uhr > 0.6 and ruhe < pow(0.12 * dt, 2.0)):
		h.zustand = Z.LIEGT
		_eintragen_liegend(h)
		return false
	return true

## Seil mit etwas Steifigkeit. fest = Index eines festgehaltenen Punkts oder -1.
func _seil(h: Haar, dt: float, schwere: float, seg: float, fest: int, daempfung: float) -> void:
	var d := pow(daempfung, dt * 60.0)
	for i in PUNKTE:
		if i == fest:
			continue
		var v := (h.p[i] - h.alt[i]) * d
		h.alt[i] = h.p[i]
		h.p[i] += v + Vector3(0, -schwere * dt * dt, 0)
	for durchgang in 5:
		for i in PUNKTE - 1:
			_abstand(h, i, i + 1, seg, 1.0, fest)
		for i in PUNKTE - 2:
			_abstand(h, i, i + 2, seg * 1.96, 0.35, fest)
	for i in PUNKTE:
		if i == fest:
			continue
		var q := h.p[i]
		var boden := gelaende.hoehe(q.x, q.z) + h.dicke
		if q.y < boden:
			q.y = boden
			h.alt[i] = h.alt[i].lerp(q, 0.55) # Reibung
			h.alt[i].y = q.y
		h.p[i] = q

func _abstand(h: Haar, a: int, b: int, soll: float, kraft: float, fest: int) -> void:
	var d := h.p[b] - h.p[a]
	var l := d.length()
	if l < 0.0001:
		return
	var k := d * ((l - soll) / l * 0.5 * kraft)
	if a == fest:
		h.p[b] -= k * 2.0
	elif b == fest:
		h.p[a] += k * 2.0
	else:
		h.p[a] += k
		h.p[b] -= k

## Wie Spaghetti: Ein Ende klebt an der Düse, das Haar gleitet der Länge nach hinein, das Ende peitscht.
func _einsaugen(h: Haar, dt: float) -> bool:
	h.uhr += dt
	var m: Dictionary = muendungen.get(h.spieler, {})
	if m.is_empty():
		h.zustand = Z.WEG
		_verbergen(h)
		return false
	var ziel: Vector3 = m["ort"]
	var vorn: Vector3 = m["richtung"]
	var packen := 0.15 if h.dick else 0.1
	h.einzug = 1.0
	if h.uhr < packen:
		var t := h.uhr / packen
		h.p[0] = h.alt[0].lerp(ziel, t * t)
	else:
		h.p[0] = ziel
	var t2 := clampf((h.uhr - packen) / h.dauer, 0.0, 1.0)
	var fort := t2 * (0.6 + 0.4 * t2) # wird schneller, je weniger übrig ist
	var rest := maxf(1.0 - fort, 0.015)
	var vorher := maxf(1.0 - h.weg, 0.015)
	h.weg = fort
	h.ab = 0.03 + 0.97 * fort
	var seg := h.laenge * rest / (PUNKTE - 1)
	# Das verschluckte Stück: alle Punkte rutschen auf dem Haar nach vorn ...
	var schub := clampf(1.0 - rest / vorher, 0.0, 1.0)
	if schub > 0.0:
		for i in range(1, PUNKTE):
			var x := (i / 11.0 * (1.0 - schub) + schub) * 11.0
			var k := mini(int(x), PUNKTE - 2)
			h.p[i] = h.p[k].lerp(h.p[k + 1], x - k)
	# ... und jeder folgt seinem Vordermann im festen Abstand
	var quer := vorn.cross(Vector3.UP).normalized()
	var peitsche := (0.5 + 5.0 * smoothstep(0.55, 1.0, fort)) * dt * (1.6 if h.dick else 1.0)
	for i in range(1, PUNKTE):
		var t := i / 11.0
		var q := h.p[i]
		q.y -= 5.0 * dt * t
		q += (quer * sin(h.uhr * 38.0 - t * 7.0 + h.zufall * 6.0) + Vector3.UP * cos(h.uhr * 31.0 - t * 6.0)) * peitsche * t * 2.4
		var davor := h.p[i - 1]
		if i == 1: # kurz vor der Düse zeigt das Haar gerade hinein
			q = q.lerp(davor + vorn * seg, 0.45)
		var d := q - davor
		var l := d.length()
		q = davor + d * (seg / maxf(l, 0.0001))
		var boden := gelaende.hoehe(q.x, q.z) + h.dicke
		if q.y < boden:
			q.y = boden
		h.p[i] = q
	if t2 >= 1.0:
		h.zustand = Z.WEG
		h.rest = -1.0
		_verbergen(h)
		verschluckt.emit(h.nr, h.spieler)
		return false
	return true
