class_name Tanzflaeche
extends Node3D
## Wo das Moor trocken ist, wachsen aus dem Boden runde Platten zusammen. Zeichnen tut sie der Stoff "moor_boden" selbst.
## Hier steht, wo jede Platte liegt, welche Farbe und welchen Ton sie hat und welche gerade leuchtet.

const MASS := 1.5                     # Größe einer Platte, wie plattenmass im Stoff
const AN_S := 0.15
const AUS_S := 0.6
const GLIMMT := 0.16                  # so schwach leuchtet eine trockene Platte immer
const FERTIG := 0.6                   # ab so trocken zählt sie als Platte
const BILD_N := 128                   # Punkte des Farbbilds über ±20 m
const FARBEN := [Color("ff4fa0"), Color("ffb02e"), Color("36d6ff"), Color("8f6bff"), Color("5cff9d"), Color("ff6b3d"), Color("f4ff5c"), Color("4f7bff")]

var welt: Welt
var karte: Trockenkarte
var plaetze: Array[Vector2] = []
var vorgabe := PackedInt32Array()     # Tanzwettbewerb: diese Platten leuchten der Reihe nach vor
var _zelle: Dictionary = {}           # Feld des Rasters -> Platte
var _an := PackedFloat32Array()
var _soll := PackedFloat32Array()     # so lange leuchtet sie noch voll
var _unter: Dictionary = {}           # Spieler -> Platte
var _karte_bild: Image
var _karte_textur: ImageTexture
var _farb_bild: Image
var _farb_textur: ImageTexture

func aufbauen(w: Welt, t: Trockenkarte) -> void:
	welt = w
	karte = t
	name = "Tanzflaeche"
	for j in range(-13, 13):
		for i in range(-13, 13):
			var p := mitte(Vector2(i, j)) * MASS
			if p.length() < welt.schichtwelt.thema.rand - 0.5:
				_zelle[Vector2i(i, j)] = plaetze.size()
				plaetze.append(p)
	_an.resize(plaetze.size())
	_soll.resize(plaetze.size())
	_karte_bild = Image.create_from_data(Trockenkarte.N, Trockenkarte.N, false, Image.FORMAT_L8, karte.bytes())
	_karte_textur = ImageTexture.create_from_image(_karte_bild)
	_farb_bild = Image.create_empty(BILD_N, BILD_N, false, Image.FORMAT_RGBA8)
	for k in plaetze.size():
		_malen(k)
	_farb_textur = ImageTexture.create_from_image(_farb_bild)
	var s: ShaderMaterial = Look.material("moor_boden")
	s.set_shader_parameter("karte", _karte_textur)
	s.set_shader_parameter("karte_halb", Trockenkarte.HALB)
	s.set_shader_parameter("farben", _farb_textur)
	s.set_shader_parameter("plattenmass", MASS)
	s.set_shader_parameter("schwappen", 1.0)

## Mitte der Platte in diesem Feld, in Platten gerechnet. Muss zu pmitte() in moor.gdshaderinc passen.
static func mitte(i: Vector2) -> Vector2:
	var h := _streu(Vector3(i.x, i.y, 5.0))
	return i + Vector2(0.5, 0.5) + (Vector2(h.x, h.y) - Vector2(0.5, 0.5)) * 0.62

static func _streu(p: Vector3) -> Vector3:
	p = _bruch(p * Vector3(0.1031, 0.1030, 0.0973))
	p += Vector3.ONE * p.dot(Vector3(p.y, p.x, p.z) + Vector3.ONE * 33.33)
	return _bruch(Vector3(p.x + p.y, p.x + p.x, p.y + p.x) * Vector3(p.z, p.y, p.x))

static func _bruch(p: Vector3) -> Vector3:
	return p - p.floor()

## Welcher der acht Töne, zugleich die Farbe. Nachbarn klingen verschieden.
func ton(k: int) -> int:
	return (k * 3 + int(plaetze[k].y * 2.0) + 64) % Glitzermoor.PLATTEN

func platte_bei(p: Vector3) -> int:
	var q := Vector2(p.x, p.z) / MASS
	var best := INF
	var aus := -1
	for i in range(-1, 2):
		for j in range(-1, 2):
			var k: int = _zelle.get(Vector2i(floori(q.x) + i, floori(q.y) + j), -1)
			if k >= 0 and plaetze[k].distance_squared_to(q * MASS) < best:
				best = plaetze[k].distance_squared_to(q * MASS)
				aus = k
	return aus

func ist_platte(k: int) -> bool:
	return k >= 0 and karte.trocken(plaetze[k].x, plaetze[k].y) > FERTIG

func leuchten(k: int, dauer := 0.25) -> void:
	if ist_platte(k):
		_soll[k] = maxf(_soll[k], dauer)

func _process(dt: float) -> void:
	for id: int in welt.spieler:
		var s: Spieler = welt.spieler[id]
		var k := platte_bei(s.ort) if s.im_nabel() and s.ort.y < welt.gelaende.hoehe(s.ort.x, s.ort.z) + 0.5 else -1
		if ist_platte(k):
			_soll[k] = maxf(_soll[k], 0.1)
			if int(_unter.get(id, -1)) != k:
				Klang.spiele("platte_%d" % ton(k), Vector3(plaetze[k].x, s.ort.y, plaetze[k].y), 1.0, 0.8 if s.lokal else 0.5)
		_unter[id] = k
	var neu := false
	for k in plaetze.size():
		if _soll[k] > 0.0 or _an[k] > 0.0:
			_soll[k] = maxf(0.0, _soll[k] - dt)
			_an[k] = move_toward(_an[k], 1.0 if _soll[k] > 0.0 else 0.0, dt / (AN_S if _soll[k] > 0.0 else AUS_S))
			_malen(k)
			neu = true
	if neu:
		_farb_textur.update(_farb_bild)
	if karte.geaendert:
		karte.geaendert = false
		_karte_bild.set_data(Trockenkarte.N, Trockenkarte.N, false, Image.FORMAT_L8, karte.bytes())
		_karte_textur.update(_karte_bild)
	Look.material("moor_boden").set_shader_parameter("welle", fposmod(Klang.takt.schlag(), 400.0) if Klang.takt.laeuft() else Time.get_ticks_msec() * 0.0015)

## Der Stoff liest die Farbe in der Mitte der Platte, die Punkte ringsum gehören mit dazu, weil er weich dazwischen liest.
func _malen(k: int) -> void:
	var f: Color = FARBEN[ton(k)]
	f.a = lerpf(GLIMMT, 1.0, _an[k])
	var p := (plaetze[k] / (2.0 * Trockenkarte.HALB) + Vector2(0.5, 0.5)) * BILD_N - Vector2(0.5, 0.5)
	for j in 2:
		for i in 2:
			_farb_bild.set_pixel(clampi(floori(p.x) + i, 0, BILD_N - 1), clampi(floori(p.y) + j, 0, BILD_N - 1), f)
