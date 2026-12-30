extends Node
## Alle Geräusche laufen über diese Stelle (Autoload "Klang").
## Die Welt ruft nur Namen auf: Klang.spiele("schnitt", ort). Welche Datei dahinter steckt,
## steht in assets/klaenge/klaenge.json: {"name": {"dateien": [...], "db": 0, "streuung": 0.05, "bus": "Effekte"}}

const TABELLE := "res://assets/klaenge/klaenge.json"
const STIMMEN := 40

var _tabelle: Dictionary = {}
var _dateien: Dictionary = {}
var _raum: Array[AudioStreamPlayer3D] = []
var _flach: Array[AudioStreamPlayer] = []
var _schleifen: Dictionary = {}
var _naechste := 0
var musik := Musik.new()
var _zuletzt: Dictionary = {}
var _naechste_flach := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(TABELLE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABELLE))
		if d is Dictionary:
			_tabelle = d
	add_child(musik)
	for i in STIMMEN:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"Effekte"
		p.unit_size = 9.0
		p.max_distance = 140.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_raum.append(p)
	for i in 12:
		var q := AudioStreamPlayer.new()
		q.bus = &"Effekte"
		add_child(q)
		_flach.append(q)

func kennt(name: String) -> bool:
	return _tabelle.has(name)

func _datei(name: String) -> AudioStream:
	if not _tabelle.has(name):
		return null
	var liste: Array = _tabelle[name]["dateien"]
	if liste.is_empty():
		return null
	# nie zweimal dieselbe Fassung hintereinander
	var nr := randi() % liste.size()
	if liste.size() > 1 and nr == int(_zuletzt.get(name, -1)):
		nr = (nr + 1) % liste.size()
	_zuletzt[name] = nr
	var pfad: String = "res://assets/klaenge/" + str(liste[nr])
	if not _dateien.has(pfad):
		_dateien[pfad] = load(pfad) if ResourceLoader.exists(pfad) else null
		var w := _dateien[pfad] as AudioStreamWAV
		if w and _tabelle[name].get("schleife", false):
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(roundf(w.get_length() * w.mix_rate))
	return _dateien[pfad]

## Geräusch an einem Ort. tonhoehe 1.0 = normal, staerke 0..1.
func spiele(name: String, ort: Vector3, tonhoehe := 1.0, staerke := 1.0) -> void:
	var s := _datei(name)
	if s == null:
		return
	var p := _raum[_naechste]
	_naechste = (_naechste + 1) % _raum.size()
	var t: Dictionary = _tabelle[name]
	p.stream = s
	p.global_position = ort
	p.volume_db = float(t.get("db", 0.0)) + linear_to_db(clampf(staerke, 0.01, 1.5))
	p.pitch_scale = clampf(tonhoehe * (1.0 + randf_range(-1.0, 1.0) * float(t.get("streuung", 0.04))), 0.05, 8.0)
	p.play()

## Geräusch ohne Ort, für Oberfläche und eigenes Werkzeug.
func spiele_flach(name: String, tonhoehe := 1.0, staerke := 1.0) -> void:
	var s := _datei(name)
	if s == null:
		return
	var p := _flach[_naechste_flach]
	_naechste_flach = (_naechste_flach + 1) % _flach.size()
	var t: Dictionary = _tabelle[name]
	p.stream = s
	p.bus = StringName(str(t.get("bus", "Effekte")))
	p.volume_db = float(t.get("db", 0.0)) + linear_to_db(clampf(staerke, 0.01, 1.5))
	p.pitch_scale = clampf(tonhoehe * (1.0 + randf_range(-1.0, 1.0) * float(t.get("streuung", 0.04))), 0.05, 8.0)
	p.play()

## Dauergeräusch: jeden Frame mit gewünschter Stärke und Tonhöhe aufrufen, 0 = weich ausblenden.
## ab = Stelle in Sekunden, falls der Klang zu einer Bewegung passen muss.
func schleife(name: String, staerke: float, tonhoehe := 1.0, ab := 0.0) -> void:
	if not _schleifen.has(name):
		var s := _datei(name)
		if s == null:
			return
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.bus = StringName(str(_tabelle[name].get("bus", "Effekte")))
		p.volume_db = -80.0
		add_child(p)
		_schleifen[name] = p
	var pl: AudioStreamPlayer = _schleifen[name]
	pl.pitch_scale = clampf(tonhoehe, 0.05, 8.0)
	if staerke <= 0.002:
		if pl.playing:
			pl.stop()
		return
	pl.volume_db = float(_tabelle[name].get("db", 0.0)) + linear_to_db(staerke)
	if not pl.playing:
		pl.play(ab)

func alle_schleifen_aus() -> void:
	for p: AudioStreamPlayer in _schleifen.values():
		p.stop()
