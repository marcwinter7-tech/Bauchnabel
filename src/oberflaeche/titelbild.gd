class_name Titelbild
extends Control
## Die lebendige Szene hinter Hauptmenü und Ladebalken. In Blender gerechnete Ebenen, die sich gegeneinander bewegen,
## dazu Figuren als Bildfolgen. Keine 3D-Welt, deshalb auch auf schwachen Rechnern flüssig.
## Alles hängt an Brunos Atem: Er holt Luft, der Bauch hebt sich, er pustet, und Haare, Fusseln und Putzleute fliegen.
## Maße: Bildpunkte eines Schirms von 1920 x 1080, (0, 0) ist die Mitte. Bilder und lage.json entstehen in werkzeuge/titel.

signal bereit
signal ausgepustet # Bruno fängt an zu pusten

const ORT := "res://assets/titel/"
const SCHRIFTZUG := "res://assets/texturen/schriftzug.webp"
const SCHRIFTZUG_ORT := Rect2(75, 60, 750, 141.5)
const EBENEN := ["zimmer", "kopf", "brust", "bauch", "berg"]
const TIEFE := {"zimmer": 0.2, "kopf": 0.38, "brust": 0.6, "bauch": 0.8, "berg": 1.15, "vorn": 2.3} # wie stark eine Ebene der Maus folgt
const HEBT := {"zimmer": 0.0, "kopf": 3.0, "brust": 9.0, "bauch": 13.0, "berg": 15.0, "vorn": 17.0} # so weit hebt sie der Atem
const FOLGT := Vector2(13.0, 8.0)
# Ein Atemzug, passend zum Klang "schnarchen" (5,7 s): einatmen, kurz halten, pusten, Ruhe
const ZUG := 7.4
const EIN := Vector2(0.1, 2.05)
const AUS := Vector2(2.45, 4.9)
const NASE := Vector2(277, -204)
const NASENLOCH := Vector2(240, -158)
const MUND := Vector2(284, -60)
const BACKEN := [Vector2(127, -194), Vector2(460, -216)]
const MUENDUNG := Vector2(-146, -172)      # vom Fuß des roten Putzers aus
const BLAU_GRIFF := Vector2(97, -119)      # hier klebt der Blaue mit seinem Sauger am Haar
const FIGUREN := {"gelb": [Vector2(409, 256), 20.0 / 1.2], "schrubbi": [Vector2(561, 372), 20.0], "rot": [Vector2(60, 330), 20.0]}

static var da: Titelbild
static var _uhr := ZUG - 1.2 # läuft vom Menü in den Ladebildschirm weiter. Der erste Atemzug kommt gleich nach dem Start

var fertig := false
var sog := 0.0                 # 0 bis 1: der Rote saugt mit aller Kraft (beim Losspielen)
var _lage: Dictionary = {}
var _warten: Array[String] = []
var _bilder: Dictionary = {}
var _buehne: Node2D
var _vorhang: ColorRect
var _knoten: Dictionary = {}   # Name -> Node2D, das sich mit seiner Ebene bewegt
var _stoffe: Dictionary = {}
var _haare_hinten: TitelHaare
var _haare_vorn: TitelHaare
var _flug: TitelFusseln
var _blase: Sprite2D
var _blase_da := 0.0
var _blase_weg := 0.0          # so lange ist sie nach dem Platzen fort
var _blau_dreh := -0.4
var _blau_tempo := 0.0
var _maus := Vector2.ZERO      # geglättet, -1 bis 1
var _zucken := 0.0
var _schluck := 0.0
var _huepf := 0.0
var _huepf_tempo := 0.0
var _pustet := false
var _schnarcht := false
var _bild_uhr := 0.0

## Holt die laufende Szene ab, wenn es schon eine gibt. So geht sie ohne Sprung vom Menü in den Ladebildschirm über.
static func holen() -> Titelbild:
	if is_instance_valid(da) and not da.is_queued_for_deletion():
		if da.get_parent():
			da.get_parent().remove_child(da)
		return da
	da = Titelbild.new()
	return da

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	var grund := ColorRect.new()
	grund.color = Stil.FILZ
	grund.set_anchors_preset(PRESET_FULL_RECT)
	grund.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(grund)
	_buehne = Node2D.new()
	_buehne.visible = false
	add_child(_buehne)
	_vorhang = ColorRect.new() # blendet weg, sobald alle Bilder da sind
	_vorhang.color = Stil.FILZ
	_vorhang.set_anchors_preset(PRESET_FULL_RECT)
	_vorhang.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_vorhang)
	_lage = JSON.parse_string(FileAccess.get_file_as_string(ORT + "lage.json"))
	for n: String in EBENEN + ["kopf_weht", "brust_weht", "bauch_weht", "rot", "gelb", "blau", "schrubbi", "fusseln", "haar"]:
		ResourceLoader.load_threaded_request(ORT + n + ".webp") # im Hintergrund, das Menü ist sofort bedienbar
		_warten.append(n)

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _exit_tree() -> void:
	Klang.schleife("sauger_zug", 0.0)

# ---------- Aufbau ----------

func _abholen() -> void:
	for n: String in _warten.duplicate():
		var pfad := ORT + n + ".webp"
		if ResourceLoader.load_threaded_get_status(pfad) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_bilder[n] = ResourceLoader.load_threaded_get(pfad)
			_warten.erase(n)
			return # höchstens eines je Bild
	if _warten.is_empty():
		_aufbauen()

func _aufbauen() -> void:
	fertig = true
	for n: String in EBENEN:
		var k := Node2D.new()
		_buehne.add_child(k)
		_knoten[n] = k
		var s := _flaeche(_bilder[n], Rect2(_lage[n][0], _lage[n][1], _lage[n][2], _lage[n][3]))
		if _bilder.has(n + "_weht"):
			var m := ShaderMaterial.new()
			m.shader = preload("res://src/oberflaeche/titel_ebene.gdshader")
			m.set_shader_parameter("weht", _bilder[n + "_weht"])
			m.set_shader_parameter("gr", Vector2(_lage[n][2], _lage[n][3]))
			if n == "kopf":
				var ecke := Vector2(_lage[n][0], _lage[n][1])
				m.set_shader_parameter("gesicht", true)
				m.set_shader_parameter("backe_l", BACKEN[0] - ecke)
				m.set_shader_parameter("backe_r", BACKEN[1] - ecke)
				m.set_shader_parameter("nase", NASE - ecke)
				m.set_shader_parameter("grob", 1.7)
				m.set_shader_parameter("richtung", Vector2(-0.15, 0.95))
			s.material = m
			_stoffe[n] = m
		k.add_child(s)
	_blase = Sprite2D.new()
	_blase.texture = _punkt(Color.WHITE, 8, false)
	_blase.material = ShaderMaterial.new()
	(_blase.material as ShaderMaterial).shader = preload("res://src/oberflaeche/titel_blase.gdshader")
	_knoten["kopf"].add_child(_blase)
	for n: String in FIGUREN:
		_knoten["berg"].add_child(_figur(n, FIGUREN[n][0], true))
	_flug = TitelFusseln.new()
	_flug.bild = _bilder["fusseln"]
	_flug.nase = MUND
	_buehne.add_child(_flug)
	_haare_hinten = TitelHaare.new()
	_haare_hinten.bild = _bilder["haar"]
	_haare_hinten.dazu(Vector2(-660, 640), -1.05, 480.0, 19.0, 0.62)
	_haare_hinten.modulate = Color(0.85, 0.68, 0.6)
	_buehne.add_child(_haare_hinten)
	var blau := _figur("blau", Vector2.ZERO, false)
	_buehne.add_child(blau)
	_haare_vorn = TitelHaare.new()
	_haare_vorn.bild = _bilder["haar"]
	var z := RandomNumberGenerator.new()
	z.seed = 12
	for i in 8: # links unten ein Büschel, rechts unten ein paar einzelne, nah vor den Augen und deshalb dunkel
		_haare_vorn.dazu(Vector2(-990 + i * 38 + z.randf_range(-16, 16), 640), z.randf_range(-1.55, -1.15), z.randf_range(200, 390), z.randf_range(9, 15), z.randf_range(0.35, 1.0))
	for i in 4:
		_haare_vorn.dazu(Vector2(800 + i * 52 + z.randf_range(-20, 20), 650), z.randf_range(-2.0, -1.65), z.randf_range(190, 310), z.randf_range(9, 14), z.randf_range(-1.0, -0.45))
	_haare_vorn.modulate = Color(0.62, 0.5, 0.47)
	_buehne.add_child(_haare_vorn)
	_schritt(0.0)
	_buehne.visible = true
	var tw := create_tween()
	tw.tween_property(_vorhang, "color:a", 0.0, 0.45)
	tw.tween_callback(_vorhang.queue_free)
	bereit.emit()

static func _flaeche(t: Texture2D, r: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = t
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.position = r.position
	s.scale = r.size / t.get_size()
	return s

static func _punkt(farbe: Color, gr: int, weich := true) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([farbe, Color(farbe, 0.0) if weich else farbe])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = gr
	t.height = gr
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

## Der Drehpunkt liegt an den Füßen, darunter ein weicher Schatten.
func _figur(n: String, ort: Vector2, schatten: bool) -> Node2D:
	var l: Dictionary = _lage[n]
	var gr := Vector2(l["gr"][0], l["gr"][1])
	var k := Node2D.new()
	k.position = ort
	if schatten:
		var d := Sprite2D.new()
		d.texture = _punkt(Color(0.02, 0.06, 0.12, 0.62), 64)
		d.scale = Vector2(gr.y * 0.42, gr.y * 0.13) / 64.0
		d.position = Vector2(gr.y * 0.03, -4)
		d.name = "Schatten"
		k.add_child(d)
	var f := Node2D.new()
	f.name = "Koerper"
	k.add_child(f)
	var s := Sprite2D.new()
	s.texture = _bilder[n]
	s.region_enabled = false
	s.centered = false
	s.position = -Vector2(l["fuss"][0], l["fuss"][1])
	# Das Sammelbild deckt die Fläche EINER Figur, welcher Ausschnitt dran ist, sagt der Shader
	s.scale = gr / s.texture.get_size()
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/oberflaeche/titel_figur.gdshader")
	m.set_shader_parameter("raster", Vector2(l["spalten"], l["zeilen"]))
	m.set_shader_parameter("bilder", float(l["bilder"]))
	m.set_shader_parameter("hart", 1.0 if n in ["schrubbi", "blau"] else 0.0)
	s.material = m
	f.add_child(s)
	_knoten[n] = k
	_stoffe[n] = m
	return k

# ---------- Bewegung ----------

func _process(dt: float) -> void:
	if not fertig:
		_abholen()
		return
	_schritt(minf(dt, 0.05))

static func _glatt(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func _schritt(dt: float) -> void:
	_uhr += dt
	_bild_uhr += dt
	var t := fmod(_uhr, ZUG)
	var ein := _glatt(EIN.x, EIN.y, t)
	var voll := ein * (1.0 - _glatt(AUS.x, AUS.y, t))                                      # wie viel Luft in Bruno ist
	var boe := _glatt(AUS.x, AUS.x + 0.35, t) * (1.0 - _glatt(AUS.x + 0.9, AUS.y + 0.2, t)) # wie stark er gerade pustet
	_takt(t)
	var ruhig := 1.0 if Einstellungen.hole("wackeln") else 0.35
	# Bühne füllt jedes Seitenverhältnis
	var m := maxf(size.x / 1920.0, size.y / 1080.0)
	_buehne.position = size * 0.5
	_buehne.scale = Vector2(m, m)
	var maus_da := (get_local_mouse_position() - size * 0.5) / m
	var ziel := (maus_da / Vector2(960, 540)).clamp(-Vector2.ONE, Vector2.ONE) if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE else Vector2.ZERO
	_maus = _maus.lerp(ziel, 1.0 - exp(-dt * 3.2))
	var fahrt := Vector2(sin(_uhr * 0.23), sin(_uhr * 0.17 + 1.0) * 0.6) * 0.55 - _maus
	for n: String in EBENEN:
		_knoten[n].position = fahrt * FOLGT * TIEFE[n] * ruhig - Vector2(0, HEBT[n] * voll)
	var vorn: Vector2 = fahrt * FOLGT * TIEFE["vorn"] * ruhig - Vector2(0, HEBT["vorn"] * voll)
	_knoten["kopf"].rotation = 0.006 * (voll - 0.5) + _zucken * 0.01 * sin(_uhr * 31.0)
	for n: String in ["kopf", "brust", "bauch"]:
		_stoffe[n].set_shader_parameter("zeit", _uhr)
	_stoffe["kopf"].set_shader_parameter("boe", boe * 11.0)
	_stoffe["kopf"].set_shader_parameter("ruhe", 1.1)
	_stoffe["kopf"].set_shader_parameter("backen", 0.02 * voll + 0.11 * boe)
	_stoffe["kopf"].set_shader_parameter("einatmen", _glatt(EIN.x, EIN.x + 0.6, t) * (1.0 - _glatt(EIN.y - 0.3, EIN.y + 0.2, t)))
	_stoffe["kopf"].set_shader_parameter("zucken", _zucken * sin(_uhr * 38.0))
	_stoffe["brust"].set_shader_parameter("boe", boe * 9.0)
	_stoffe["bauch"].set_shader_parameter("boe", boe * 13.0)
	_stoffe["bauch"].set_shader_parameter("ruhe", 2.6)
	_zucken = move_toward(_zucken, 0.0, dt * 1.6)
	_blase_schritt(dt, voll, t)
	_figuren_schritt(dt, boe, voll)
	var druck := Input.get_last_mouse_velocity() * (1.0 / m)
	_haare_hinten.position = _knoten["berg"].position
	_haare_hinten.schritt(dt, _uhr, boe, maus_da - _haare_hinten.position, druck)
	_haare_vorn.position = vorn
	_haare_vorn.schritt(dt, _uhr, boe, maus_da - vorn, druck)
	_blau_schritt(dt, boe)
	_flug.ziel = _knoten["berg"].position + _knoten["rot"].position + MUENDUNG
	_flug.nase = MUND + _knoten["kopf"].position
	_flug.sog = sog
	_schluck = minf(1.0, _schluck + _flug.schritt(dt, _uhr, boe, maus_da, druck) * 0.35)

## Was genau einmal je Atemzug passiert
func _takt(t: float) -> void:
	if t < 1.0 and not _schnarcht:
		_schnarcht = true
		if sog <= 0.0:
			Klang.spiele_flach("schnarchen", 1.0, 0.42)
	elif t > 5.0:
		_schnarcht = false
	if t > AUS.x and t < AUS.x + 1.0 and not _pustet:
		_pustet = true
		_flug.pusten()
		_huepf_tempo = -330.0 # die Böe hebt den Gelben von den Füßen
		ausgepustet.emit()
	elif t < 1.0:
		_pustet = false

func _blase_schritt(dt: float, voll: float, _t: float) -> void:
	_blase_weg = maxf(0.0, _blase_weg - dt)
	var soll := 0.0 if _blase_weg > 0.0 else 0.22 + 0.78 * (1.0 - voll)
	_blase_da = lerpf(_blase_da, soll, 1.0 - exp(-dt * 5.0))
	var r := 58.0 * _blase_da
	_blase.visible = _blase_weg <= 0.0 and r > 2.0
	_blase.scale = Vector2(r, r * (1.0 + 0.03 * sin(_uhr * 4.0))) * 2.0 / 8.0
	_blase.position = NASENLOCH + Vector2(-r * 0.55, r * 0.72)
	(_blase.material as ShaderMaterial).set_shader_parameter("zeit", _uhr)

func _figuren_schritt(dt: float, boe: float, voll: float) -> void:
	for n: String in FIGUREN:
		_stoffe[n].set_shader_parameter("bild", fmod(_bild_uhr * float(FIGUREN[n][1]) * (1.0 + (0.8 * sog if n == "rot" else 0.0)), float(_lage[n]["bilder"])))
	# Der Rote stemmt sich gegen seinen Sauger und ruckt bei jedem Fussel
	_schluck = move_toward(_schluck, 0.0, dt * 5.0)
	var rot: Node2D = _knoten["rot"].get_node("Koerper")
	rot.rotation = 0.03 * sin(_uhr * 1.9) + 0.05 * boe - 0.07 * _schluck - 0.12 * sog
	rot.scale = Vector2(1.0 + 0.035 * _schluck, 1.0 - 0.035 * _schluck) + Vector2(0.006, 0.006) * sin(_uhr * 47.0) * (0.3 + sog)
	# Der Gelbe hebt ab, landet und federt nach
	var gelb: Node2D = _knoten["gelb"].get_node("Koerper")
	_huepf_tempo += 560.0 * dt
	_huepf += _huepf_tempo * dt
	if _huepf > 0.0:
		_huepf = 0.0
		_huepf_tempo = -_huepf_tempo * 0.36 if _huepf_tempo > 60.0 else 0.0
	gelb.position.y = _huepf
	gelb.rotation = -0.10 * boe * minf(1.0, -_huepf / 30.0) + 0.02 * sin(_uhr * 2.3)
	var schatten: Sprite2D = _knoten["gelb"].get_node("Schatten")
	schatten.modulate.a = clampf(1.0 + _huepf / 130.0, 0.25, 1.0)
	var schrubbi: Node2D = _knoten["schrubbi"].get_node("Koerper")
	schrubbi.position.y = -absf(sin(_uhr * 4.2)) * 7.0 * (1.0 - boe)
	schrubbi.rotation = 0.05 * sin(_uhr * 2.1) - 0.06 * boe + 0.02 * voll

## Der Blaue hat sich am Haar festgesaugt und weht bei jedem Schnarcher wie eine Fahne
func _blau_schritt(dt: float, boe: float) -> void:
	var k: Node2D = _knoten["blau"]
	var spitze := _haare_hinten.punkt(0, 0.93)
	k.position = _haare_hinten.position + spitze
	var haengt := -0.42 + 0.14 * sin(_uhr * 1.1)
	var soll := lerpf(haengt, 0.92 + 0.12 * sin(_uhr * 13.0), minf(1.0, boe * 1.25))
	_blau_tempo += ((soll - _blau_dreh) * 26.0 - _blau_tempo * 3.4) * dt
	_blau_dreh += _blau_tempo * dt
	k.rotation = _blau_dreh
	(k.get_node("Koerper") as Node2D).position = -BLAU_GRIFF
	_stoffe["blau"].set_shader_parameter("bild", fmod(_bild_uhr * (13.0 + 16.0 * boe), float(_lage["blau"]["bilder"])))

# ---------- Anfassen ----------

## Klick in die Szene. Gibt zurück, ob etwas getroffen wurde.
func antippen(ort: Vector2) -> bool:
	if not fertig:
		return false
	var p := (ort - size * 0.5) / _buehne.scale.x
	var im_kopf: Vector2 = p - _knoten["kopf"].position
	if _blase.visible and im_kopf.distance_to(_blase.position) < 58.0 * _blase_da + 10.0:
		_blase_weg = 2.6
		_blase_da = 0.0
		_zucken = 1.0
		_flug.spritzen(p, 9)
		Klang.spiele_flach("blase_platzt", 1.25, 0.7)
		return true
	if im_kopf.distance_to(NASE) < 85.0:
		_zucken = 1.0
		Klang.spiele_flach("blase_zittert", 1.0, 0.6)
		return true
	if _flug.stupsen(p):
		Klang.spiele_flach("plopp_klein", 1.0, 0.8)
		return true
	return false

## Wo die Düse des Roten auf dem Bildschirm ist
func duese() -> Vector2:
	if not fertig:
		return size * Vector2(0.45, 0.65)
	return _buehne.position + _flug.ziel * _buehne.scale.x

## Fusselchen, die von einer Stelle des Bildschirms abfliegen (Knopf berührt)
func abstauben(ort: Vector2, anzahl := 4) -> void:
	if fertig:
		_flug.spritzen((ort - size * 0.5) / _buehne.scale.x, anzahl)

## Der Name des Spiels mit weichem Schlagschatten, liegt über allem anderen.
static func schriftzug() -> Control:
	var c := Control.new()
	c.mouse_filter = MOUSE_FILTER_IGNORE
	c.position = SCHRIFTZUG_ORT.position
	c.size = SCHRIFTZUG_ORT.size
	c.pivot_offset = SCHRIFTZUG_ORT.size * 0.5
	for schatten: bool in [true, false]:
		var t := TextureRect.new()
		t.texture = load(SCHRIFTZUG)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.position = Vector2(5, 9) if schatten else Vector2.ZERO
		t.size = SCHRIFTZUG_ORT.size
		if schatten:
			t.modulate = Color(0.03, 0.08, 0.09, 0.5)
		c.add_child(t)
	return c
