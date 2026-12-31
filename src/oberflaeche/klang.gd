extends Node
## Alle Geräusche laufen über diese Stelle (Autoload "Klang").
## Die Welt ruft nur Namen auf: Klang.spiele("schnitt", ort). Welche Datei dahinter steckt,
## steht in assets/klaenge/klaenge.json: {"name": {"dateien": [...], "db": 0, "streuung": 0.05, "bus": "Welt"}}
## Freiwillig dazu: "leiter": [Halbtöne] steigt bei schneller Wiederholung, "duckt": 0..1 senkt die Musik solange auf diesen Anteil,
## "gruppe": Schleifen mit demselben Namen laufen im selben Takt, egal wann sie dazukommen.
## Busse: "Welt" bekommt den Hall des Nabels, "Hand" bleibt trocken (eigenes Werkzeug, Menüs), beide laufen in "Effekte".
## "Ohrwurm" läuft in "Welt" und hat einen eigenen Regler.

const TABELLE := "res://assets/klaenge/klaenge.json"
const STIMMEN := 40
const STIMMEN_FLACH := 24
const GLEICHE := 7              # so viele gleiche Klänge höchstens auf einmal, danach verstummt der älteste davon
const WEICHEN_S := 0.2          # so weich blendet er dabei aus, ein harter Schnitt klingt abgehackt
const IM_SELBEN_MOMENT := 3     # mehr gleiche Klänge auf einen Schlag hört man nicht einzeln, sie würden nur dröhnen und andere verdrängen
const MOMENT_MS := 40
const LADEN_ZUGLEICH := 2       # so viele Dateien laden Nebenfäden vor, das Bild wartet nie darauf
const LADEN_PAUSE_MS := 8       # dazwischen Luft lassen, sonst kommt auf vollen Rechnern die Musik aus dem Takt
const LEITER_S := 1.6           # nach dieser Pause beginnt eine Tonleiter von vorn
const VERGESSEN_S := 0.3        # so lange klingt ein Dauergeräusch weiter, wenn es niemand mehr anfordert

var musik := Musik.new()
var takt := Taktuhr.new()
var wurm := Wurmlied.new()
var _tabelle: Dictionary = {}
var _dateien: Dictionary = {}
var _offen: Array[String] = []  # noch nicht geladene Dateien
var _unterwegs: Array[String] = [] # laden gerade die Nebenfäden
var _laden_ab := 0
var _raum: Array[AudioStreamPlayer3D] = []
var _flach: Array[AudioStreamPlayer] = []
var _wer_raum: Array[String] = []
var _wer_flach: Array[String] = []
var _seit_raum: PackedInt64Array = []
var _seit_flach: PackedInt64Array = []
var _regler_raum := PackedFloat32Array() # was der Regler der Klanggruppe beim Start dazugab, in dB
var _regler_flach := PackedFloat32Array()
var _schleifen: Dictionary = {} # Name -> [Spieler, Soll, Ist, Grundlautstärke, Einstieg, Alter der letzten Anforderung]
var unbekannt: Dictionary = {} # Name -> wie oft ihn jemand rief, obwohl es ihn nicht gibt (für tests)
var _einmalig: Dictionary = {} # Dauergeräusch -> dieselbe Aufnahme ohne Schleife
var _klingt_aus: Dictionary = {} # Spieler -> [Aufnahme, Lautstärke]: Dauergeräusche, die nur kurz erklingen
var _weicht: Dictionary = {}    # Spieler -> Lautstärke beim Ausblenden, weil derselbe Klang zu oft läuft
var _eben: Dictionary = {}      # Name -> [Beginn des Moments, wie oft seitdem]
var vergessen: Dictionary = {}  # Name -> wie oft ein Dauergeräusch niemand abgestellt hat (für tests/dauerton.gd)
var _zuletzt: Dictionary = {}
var _leitern: Dictionary = {}   # Name -> [Stufe, Zeitpunkt]
var _hall: AudioEffectReverb
var _hall_ist := 0.0
var _hall_soll := 0.0
var _hall_bus := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(TABELLE):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABELLE))
		if d is Dictionary:
			_tabelle = d
	for name: String in _tabelle:
		for datei: String in _tabelle[name]["dateien"]:
			_offen.append(name + "/" + datei)
	_offen.reverse()
	add_child(musik)
	add_child(takt)
	add_child(wurm)
	for i in STIMMEN:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"Welt"
		p.unit_size = 9.0
		p.max_distance = 140.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_raum.append(p)
	for i in STIMMEN_FLACH:
		var q := AudioStreamPlayer.new()
		add_child(q)
		_flach.append(q)
	_wer_raum.resize(STIMMEN)
	_seit_raum.resize(STIMMEN)
	_regler_raum.resize(STIMMEN)
	_wer_flach.resize(STIMMEN_FLACH)
	_seit_flach.resize(STIMMEN_FLACH)
	_regler_flach.resize(STIMMEN_FLACH)
	Einstellungen.geaendert.connect(_nachregeln)
	_hall_bus = AudioServer.get_bus_index(&"Welt")
	if _hall_bus >= 0:
		_hall = AudioServer.get_bus_effect(_hall_bus, 0) as AudioEffectReverb

func _process(dt: float) -> void:
	if not _offen.is_empty() or not _unterwegs.is_empty():
		_vorladen()
	for name: String in _schleifen.keys(): # eine Gruppe legt unterwegs neue an
		_schleife_schritt(name, _schleifen[name], dt)
	if not _klingt_aus.is_empty():
		_ausklingen()
	if not _weicht.is_empty():
		_weichen(dt)
	var hall_soll := _hall_soll if Einstellungen.hole("ton_hall") else 0.0
	if _hall and _hall_ist != hall_soll:
		_hall_ist = move_toward(_hall_ist, hall_soll, dt * 0.35)
		_hall.wet = _hall_ist
		AudioServer.set_bus_effect_enabled(_hall_bus, 0, _hall_ist > 0.004)

## Lädt nach und nach alle Klänge, solange noch niemand sie braucht. So stockt beim ersten Abspielen nichts.
func _vorladen() -> void:
	for i in range(_unterwegs.size() - 1, -1, -1):
		var paar := _unterwegs[i].split("/")
		if ResourceLoader.load_threaded_get_status("res://assets/klaenge/" + paar[1]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_unterwegs.remove_at(i)
			_laden(paar[0], paar[1])
	if Time.get_ticks_msec() < _laden_ab:
		return
	_laden_ab = Time.get_ticks_msec() + LADEN_PAUSE_MS
	while _unterwegs.size() < LADEN_ZUGLEICH and not _offen.is_empty():
		var naechste: String = _offen.pop_back()
		var paar := naechste.split("/")
		var pfad := "res://assets/klaenge/" + paar[1]
		if not _dateien.has(paar[1]) and ResourceLoader.exists(pfad) and ResourceLoader.load_threaded_request(pfad) == OK:
			_unterwegs.append(naechste)

func _laden(name: String, datei: String) -> AudioStream:
	if not _dateien.has(datei):
		var pfad := "res://assets/klaenge/" + datei
		var w: AudioStream
		if ResourceLoader.load_threaded_get_status(pfad) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			w = ResourceLoader.load_threaded_get(pfad) as AudioStream
		elif ResourceLoader.exists(pfad):
			w = load(pfad) as AudioStream
		if w is AudioStreamWAV and _tabelle[name].get("schleife", false):
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(roundf(w.get_length() * w.mix_rate))
		elif w is AudioStreamOggVorbis:
			w.loop = _tabelle[name].get("schleife", false)
		_dateien[datei] = w
	return _dateien[datei]

func kennt(name: String) -> bool:
	return _tabelle.has(name)

func _datei(name: String) -> AudioStream:
	if not _tabelle.has(name):
		unbekannt[name] = int(unbekannt.get(name, 0)) + 1
		return null
	var liste: Array = _tabelle[name]["dateien"]
	if liste.is_empty():
		return null
	# nie zweimal dieselbe Fassung hintereinander
	var nr := randi() % liste.size()
	if liste.size() > 1 and nr == int(_zuletzt.get(name, -1)):
		nr = (nr + 1) % liste.size()
	_zuletzt[name] = nr
	return _laden(name, liste[nr])

## Zu viele gleiche Klänge auf einen Schlag? Dann bleibt der neue stumm.
func _gedraenge(name: String) -> bool:
	var jetzt := Time.get_ticks_msec()
	var e: Array = _eben.get_or_add(name, [jetzt, 0])
	if jetzt - e[0] > MOMENT_MS:
		e[0] = jetzt
		e[1] = 0
	e[1] += 1
	return e[1] > IM_SELBEN_MOMENT

## Sucht eine Stimme: zuerst eine freie. Läuft derselbe Klang schon zu oft, blendet sein ältester aus,
## sind alle belegt, weicht der Klang, der schon am weitesten durch ist. So reißt ein Regen aus Plopps nie eine Melodie ab.
func _stimme(spieler: Array, wer: Array[String], seit: PackedInt64Array, name: String) -> int:
	var jetzt := Time.get_ticks_msec()
	var frei := -1
	var gleiche := 0
	var aelteste := -1
	var fast_fertig := 0
	var weiteste := -1.0
	for i in spieler.size():
		var p: Node = spieler[i]
		if not p.playing:
			frei = i
			continue
		var geht := _weicht.has(p)
		if wer[i] == name and not geht:
			gleiche += 1
			if aelteste < 0 or seit[i] < seit[aelteste]:
				aelteste = i
		var anteil := 2.0 if geht else float(jetzt - seit[i]) / maxf(1.0, p.stream.get_length() * 1000.0)
		if anteil > weiteste:
			weiteste = anteil
			fast_fertig = i
	if gleiche >= GLEICHE:
		if frei < 0:
			return aelteste
		_weicht[spieler[aelteste]] = spieler[aelteste].volume_db
		_klingt_aus.erase(spieler[aelteste])
	return frei if frei >= 0 else fast_fertig

func _weichen(dt: float) -> void:
	for p: Node in _weicht.keys():
		p.volume_db -= 40.0 * dt / WEICHEN_S
		if not p.playing or p.volume_db < _weicht[p] - 40.0:
			p.stop()
			_weicht.erase(p)

var lachgas := false            # alle Stimmen rutschen zwei Oktaven hoch
const STIMMHAFT := ["milbe_", "chor_", "bruno_", "koenigin_", "reitmilbe_", "schrubbi_", "laeufer_huch"]

## Schicht 9: Alles Laute tritt zurück, damit man das Salz hört. 0 = normal, 1 = ein Drittel leiser.
var andacht := 0.0
const ANDACHT := ["salz_", "laser_", "spiegel_", "raum_", "koerner_", "segel", "schlund", "regenbogen", "traenen", "sense", "peitsche_", "bruno_", "milben_schhh", "fuenf_toene", "scheibe_", "urfussel_", "augen_", "ui_"]

func _andacht_db(name: String) -> float:
	if andacht <= 0.0:
		return 0.0
	for a: String in ANDACHT:
		if name.begins_with(a):
			return 0.0
	return linear_to_db(1.0 - 0.34 * andacht)

func _stimme_mal(name: String) -> float:
	if lachgas:
		for a: String in STIMMHAFT:
			if name.begins_with(a):
				return 4.0
	return 1.0

func _hoehe(name: String, t: Dictionary, tonhoehe: float) -> float:
	var h := tonhoehe * (1.0 + randf_range(-1.0, 1.0) * float(t.get("streuung", 0.04)))
	if t.has("leiter"):
		var jetzt := Time.get_ticks_msec()
		var l: Array = _leitern.get(name, [-1, -100000])
		var stufe: int = 0 if jetzt - int(l[1]) > LEITER_S * 1000.0 else mini(int(l[0]) + 1, t["leiter"].size() - 1)
		_leitern[name] = [stufe, jetzt]
		h *= pow(2.0, float(t["leiter"][stufe]) / 12.0)
	return clampf(h * _stimme_mal(name), 0.05, 8.0)

## Einstellung des Spielers für die Gruppe, zu der dieser Klang gehört
func _regler(name: String) -> float:
	return Einstellungen.gruppe_db(name, str(_tabelle[name].get("bus", "Welt")))

## Ein Regler wurde bewegt: Auch was gerade klingt, wird sofort lauter oder leiser.
func _nachregeln() -> void:
	for teil: Array in [[_raum, _wer_raum, _regler_raum], [_flach, _wer_flach, _regler_flach]]:
		var regler: PackedFloat32Array = teil[2]
		for i in regler.size():
			if teil[0][i].playing:
				var neu := _regler(teil[1][i])
				teil[0][i].volume_db += neu - regler[i]
				regler[i] = neu
		if teil[0] == _raum:
			_regler_raum = regler
		else:
			_regler_flach = regler

const EINMAL_S := 3.0                  # so lange erklingt ein Dauergeräusch höchstens, wenn es nur einmal gerufen wird
const EINMAL_AUS_S := 0.7

## Ein Dauergeräusch, das jemand nur einmal ruft, liefe sonst für immer: Es bekommt eine Aufnahme ohne Schleife und klingt aus.
func _einmal(name: String, s: AudioStream, p: Node) -> AudioStream:
	_klingt_aus.erase(p)
	_weicht.erase(p)
	if not _tabelle[name].get("schleife", false):
		return s
	if not _einmalig.has(name):
		var k: AudioStream = s.duplicate()
		if k is AudioStreamWAV:
			k.loop_mode = AudioStreamWAV.LOOP_DISABLED
		elif k is AudioStreamOggVorbis:
			k.loop = false
		_einmalig[name] = k
	return _einmalig[name]

func _ausklingen() -> void:
	for p: Node in _klingt_aus.keys():
		var a: Array = _klingt_aus[p]
		var rest: float = (minf(EINMAL_S, a[0].get_length()) - p.get_playback_position()) / EINMAL_AUS_S
		if not p.playing or rest <= 0.0:
			p.stop()
			_klingt_aus.erase(p)
		elif rest < 1.0:
			p.volume_db = a[1] + linear_to_db(rest)

## Geräusch an einem Ort. tonhoehe 1.0 = normal, staerke 0..1.
func spiele(name: String, ort: Vector3, tonhoehe := 1.0, staerke := 1.0) -> void:
	var s := _datei(name)
	if s == null or _gedraenge(name):
		return
	var i := _stimme(_raum, _wer_raum, _seit_raum, name)
	var p := _raum[i]
	_wer_raum[i] = name
	_seit_raum[i] = Time.get_ticks_msec()
	var t: Dictionary = _tabelle[name]
	p.stream = _einmal(name, s, p)
	p.bus = StringName(str(t.get("bus", "Welt")))
	p.global_position = ort
	_regler_raum[i] = _regler(name)
	p.volume_db = float(t.get("db", 0.0)) + linear_to_db(clampf(staerke, 0.01, 1.5)) + _regler_raum[i] + _andacht_db(name)
	p.pitch_scale = _hoehe(name, t, tonhoehe)
	p.play()
	if p.stream != s:
		_klingt_aus[p] = [p.stream, p.volume_db]

## Geräusch ohne Ort, für Oberfläche und eigenes Werkzeug.
func spiele_flach(name: String, tonhoehe := 1.0, staerke := 1.0) -> void:
	var s := _datei(name)
	if s == null or _gedraenge(name):
		return
	var i := _stimme(_flach, _wer_flach, _seit_flach, name)
	var p := _flach[i]
	_wer_flach[i] = name
	_seit_flach[i] = Time.get_ticks_msec()
	var t: Dictionary = _tabelle[name]
	p.stream = _einmal(name, s, p)
	p.bus = StringName(str(t.get("bus", "Welt")))
	_regler_flach[i] = _regler(name)
	p.volume_db = float(t.get("db", 0.0)) + linear_to_db(clampf(staerke, 0.01, 1.5)) + _regler_flach[i] + _andacht_db(name)
	p.pitch_scale = _hoehe(name, t, tonhoehe)
	p.play()
	if p.stream != s:
		_klingt_aus[p] = [p.stream, p.volume_db]
	if t.has("duckt"):
		musik.leiser(float(t["duckt"]), s.get_length() * 0.7)

## Dauergeräusch: jeden Frame mit gewünschter Stärke und Tonhöhe aufrufen, 0 = weich ausblenden.
## Wer aufhört zu rufen (Ding verschwunden, Pause), dessen Geräusch verklingt nach VERGESSEN_S von selbst.
## ab = Stelle in Sekunden, falls der Klang zu einer Bewegung passen muss.
func schleife(name: String, staerke: float, tonhoehe := 1.0, ab := 0.0) -> void:
	var l: Array = _schleifen.get(name, [])
	if l.is_empty():
		if staerke <= 0.002: # noch nie gehört und auch jetzt nicht gewünscht
			return
		l = _anlegen(name)
		if l.is_empty():
			return
	l[1] = staerke if staerke > 0.002 else 0.0
	l[4] = ab
	l[5] = 0.0
	if l[1] > 0.0:
		(l[0] as AudioStreamPlayer).pitch_scale = clampf(tonhoehe, 0.05, 8.0)

## An welcher Stelle ein Dauergeräusch gerade ist, in Sekunden. -1 = läuft nicht
func stelle(name: String) -> float:
	var l: Array = _schleifen.get(name, [])
	if l.is_empty() or l[1] <= 0.0 or not (l[0] as AudioStreamPlayer).playing:
		return -1.0
	return (l[0] as AudioStreamPlayer).get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()

func _anlegen(name: String) -> Array:
	var s := _datei(name)
	if s == null:
		return []
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = StringName(str(_tabelle[name].get("bus", "Welt")))
	p.volume_db = -80.0
	add_child(p)
	_schleifen[name] = [p, 0.0, 0.0, float(_tabelle[name].get("db", 0.0)), 0.0, 0.0]
	return _schleifen[name]

## Lautstärke gleitet, damit An und Aus nie knacken: schnell da, etwas langsamer weg.
func _schleife_schritt(name: String, l: Array, dt: float) -> void:
	l[5] += minf(dt, 0.05) # ein Ruckler ist kein Vergessen
	if l[1] > 0.0 and l[5] > VERGESSEN_S:
		l[1] = 0.0
		if not get_tree().paused:
			vergessen[name] = int(vergessen.get(name, 0)) + 1
	var soll: float = l[1]
	var ist: float = l[2]
	if soll == 0.0 and ist == 0.0:
		return
	ist = lerpf(ist, soll, 1.0 - exp(-dt * (26.0 if soll > ist else 11.0)))
	if soll == 0.0 and ist < 0.003:
		ist = 0.0
	l[2] = ist
	var p: AudioStreamPlayer = l[0]
	var t: Dictionary = _tabelle[name]
	if ist == 0.0:
		p.volume_db = -80.0
		if not t.has("gruppe"):
			p.stop()
		elif not _gruppe(t["gruppe"]).any(func(n: String) -> bool: return _schleifen.has(n) and _schleifen[n][2] > 0.0):
			for n: String in _gruppe(t["gruppe"]):
				if _schleifen.has(n):
					(_schleifen[n][0] as AudioStreamPlayer).stop()
		return
	p.volume_db = float(l[3]) + linear_to_db(ist) + _regler(name) + _andacht_db(name)
	if not p.playing:
		if t.has("gruppe"): # alle auf einmal, die übrigen stumm: nur so bleiben sie auf die Millisekunde zusammen
			for n: String in _gruppe(t["gruppe"]):
				if _schleifen.has(n) or not _anlegen(n).is_empty():
					(_schleifen[n][0] as AudioStreamPlayer).play()
		else:
			p.play(l[4])
	if t.has("duckt"):
		musik.leiser(lerpf(1.0, float(t["duckt"]), minf(1.0, soll)), 0.3)

func _gruppe(name: String) -> Array:
	return _tabelle.keys().filter(func(n: String) -> bool: return _tabelle[n].get("gruppe", "") == name)

## Eine Schicht verschwindet: Alle Dauergeräusche klingen aus. Was noch da ist, ruft seines im nächsten Bild wieder.
func loslassen() -> void:
	for l: Array in _schleifen.values():
		l[1] = 0.0

func alle_schleifen_aus() -> void:
	for l: Array in _schleifen.values():
		l[1] = 0.0
		l[2] = 0.0
		(l[0] as AudioStreamPlayer).stop()

## Wie viel Hall die Umgebung hat: 0 draußen auf dem Bauch, bis etwa 0.3 tief im Nabel.
func hall(staerke: float) -> void:
	_hall_soll = clampf(staerke, 0.0, 0.6)
