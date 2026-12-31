class_name Update
extends Node
## Holt beim Start die neueste Fassung, setzt sie neben dem Programm zusammen und tauscht sie erst aus, wenn jedes Byte stimmt.
## Geladen wird nur, was im eigenen Programm noch nicht steckt. Was dazugehört, schreibt werkzeuge/veroeffentlichen.py.
## Geht irgendetwas schief, bleibt das alte Programm, wie es ist, und das Spiel startet normal.

enum { NICHTS, GESCHEITERT, NEUSTART }

const FASSUNG := "res://fassung.json" # gibt es nur im fertigen Paket: {"nr", "name", "ort"}
const ABLAGE := "user://update"
const MERKER := ABLAGE + "/merker.cfg"
const SPERRE := ABLAGE + "/laeuft"
const HAPPEN := 8 << 20               # so viel holt eine Anfrage, nach einem Abbruch geht höchstens das verloren
const LUECKE := 1 << 18               # bis hierhin lädt es Unnötiges lieber mit, statt neu anzufragen
const NACHSEHEN_S := 5.0
const STOCKT_S := 20.0
const BLOCK := 4 << 20
const KOPF := 4096                   # hier steht die Länge des Programms, das ändert sich immer
const VORHER := "-vorher"             # so heißt das alte Programm, bis das neue einmal gestartet ist
const SCHLUESSEL := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAuE2Kyjy7+jpAYcidLLlh
aaNrxqTi7AHZ6onc0hsl/DSXdQOMvbNQv/YqU/5otNYBWVWpkn5+gK+Nvl+Jd5Nh
nfmufiH7KaExvh9Yhsv/WEQPeEEd2IDX0Td2Ir85uolcyetCBDxBTThyFpE4qfHR
a5DfEsU9+8h3VWcxMMZGtTwkqYhK1NdLtFevxvhnNM/dhv/RUhfYQfHVjwg8DaE9
A7Roit6e7lI6g+1hMP6n7cw+H17wGdek53BMRWuAv8/HiVY/BamCDNuTeR37fhfa
5TNAN10Kdp/p5Zr5+xt+y3D9m6REVJENHHxrhkt5xORbDbuGx32eHqNNHq1tTsIk
Z6Wtn0O/I1KDeM3cdxk/srhrwWqHXRaHnU84xGY18lLRkw4RlN25GGTKR44iHNpo
QVuBe/6M0FD6u93QtjjppSlbtcJU/ljGa5ana2lGCG5MkcHc0jqXoZb701ggJk+x
7TDRc0bVADCeGwU2TJvrJkYnYB0wqCz1vhMwm+YnAkQjAgMBAAE=
-----END PUBLIC KEY-----"""

signal gefunden                       # ab hier lohnt sich eine Anzeige

static var meldung := ""              # steht danach im Hauptmenü

var geladen := 0
var zu_laden := 0
var baut := 0.0                       # Anteil beim Zusammensetzen
var abbrechen := false
var eigene := {}
var _http: HTTPRequest
var _neueste := {}

static func fassung() -> Dictionary:
	if not FileAccess.file_exists(FASSUNG):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FASSUNG))
	return d if d is Dictionary else {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.accept_gzip = false          # sonst passen die Teilstücke nicht
	_http.download_chunk_size = 1 << 18
	add_child(_http)

## Der ganze Ablauf. NEUSTART heißt: Das neue Programm läuft schon an, dieses hier soll sich beenden.
func alles() -> int:
	eigene = fassung()
	if eigene.is_empty() or "ohne_update" in OS.get_cmdline_user_args():
		return NICHTS
	DirAccess.make_dir_recursive_absolute(ABLAGE)
	var c := ConfigFile.new()
	c.load(MERKER)
	var versuch := int(c.get_value("update", "versuch", 0))
	if versuch > 0 and int(eigene["nr"]) >= versuch:
		c.set_value("update", "versuch", 0)
		c.save(MERKER)
		_leeren()
		meldung = "Update eingebaut: Stand %s" % eigene["name"]
	_aufraeumen()
	if _anderer_laedt():
		return NICHTS
	_neueste = await _nachsehen()
	if _neueste.is_empty() or int(_neueste["nr"]) <= int(eigene["nr"]) or int(_neueste["nr"]) == versuch or abbrechen:
		return NICHTS
	gefunden.emit()
	var fehler := await _holen()
	_freigeben()
	if abbrechen:
		meldung = "Ohne Update gestartet. Beim nächsten Start lädt es weiter."
		return NICHTS
	if fehler == "":
		return NEUSTART
	push_warning("Update: " + fehler)
	meldung = "Das Update hat nicht geklappt (%s). Du spielst mit dem alten Stand weiter." % fehler
	return GESCHEITERT

func _nachsehen() -> Dictionary:
	var a := await _anfrage(str(eigene["ort"]) + "stand.json", [], NACHSEHEN_S)
	if a[0] != 200:
		return {}
	return geprueft((a[1] as PackedByteArray).get_string_from_utf8())

## Nur was mit unserem Schlüssel unterschrieben ist, gilt. Sonst könnte jemand mit Zugang zur Ablage fremde Programme verteilen.
static func geprueft(text: String) -> Dictionary:
	var h: Variant = JSON.parse_string(text)
	if not (h is Dictionary and h.get("daten") is String and h.get("unterschrift") is String):
		return {}
	var k := CryptoKey.new()
	if k.load_from_string(SCHLUESSEL, true) != OK:
		return {}
	var summe := (h["daten"] as String).sha256_buffer()
	if not Crypto.new().verify(HashingContext.HASH_SHA256, summe, Marshalls.base64_to_raw(h["unterschrift"]), k):
		return {}
	var d: Variant = JSON.parse_string(h["daten"])
	return d if d is Dictionary and d.has_all(["nr", "name", "plan", "plan_sha256", "plan_bytes"]) else {}

## Leer heißt: alles da und ausgetauscht. Sonst, was nicht ging.
func _holen() -> String:
	var a := await _anfrage(str(eigene["ort"]) + str(_neueste["plan"]), [], 60.0)
	var roh: PackedByteArray = a[1]
	if a[0] != 200:
		return "keine Verbindung"
	if _sha(roh) != _neueste["plan_sha256"]:
		return "die Liste kam beschädigt an"
	var plan: Dictionary = JSON.parse_string(roh.decompress(int(_neueste["plan_bytes"]), FileAccess.COMPRESSION_ZSTD).get_string_from_utf8())
	var programm := OS.get_executable_path()
	var ordner := programm.get_base_dir()
	var da := vorrat(programm)
	var bauen: Array[Dictionary] = []
	var braucht := {}                  # Paket -> Stücke darin
	var platz := 0
	for d: Dictionary in plan["dateien"]:
		if d.has("ende") and Inhalt.vorhanden(d):
			continue
		var hier := ordner.path_join(d["name"])
		if d["name"] != "Nabelschau.exe" and not d.has("ende") and FileAccess.file_exists(hier) and FileAccess.get_sha256(hier) == d["sha256"]:
			continue
		platz += int(d["groesse"])
		bauen.append(d)
		for s: Array in d["stuecke"]:
			if da.has(s[2]):
				continue
			if int(s[3]) < 0:
				return "dafür musst du die ZIP-Datei einmal neu laden"
			var p: String = plan["pakete"][int(s[3])]
			if not braucht.has(p):
				braucht[p] = []
			braucht[p].append([int(s[4]), int(s[4]) + int(s[5])])
	var d := DirAccess.open(ordner)
	if d == null:
		return "der Spielordner lässt sich nicht öffnen"
	if d.get_space_left() < platz + (200 << 20):
		return "auf der Festplatte ist zu wenig Platz"
	var probe := FileAccess.open(ordner.path_join("Nabelschau.schreibprobe"), FileAccess.WRITE)
	if probe == null:
		return "im Spielordner darf nichts gespeichert werden"
	probe.close()
	d.remove("Nabelschau.schreibprobe")
	var teile := {}                    # Paket -> [[von, bis, Datei], ...]
	for p: String in braucht:
		teile[p] = []
		for r: Array in happen(braucht[p]):
			zu_laden += r[1] - r[0]
			teile[p].append([r[0], r[1], "%s/%s_%d_%d.teil" % [ABLAGE, p.get_basename(), r[0], r[1]]])
	for p: String in teile:
		for t: Array in teile[p]:
			var fehler := await _teil_holen(p, t)
			if abbrechen or fehler != "":
				return fehler
	var faden := Thread.new()
	faden.start(_bauen.bind(bauen, plan["pakete"], da, teile, programm))
	while faden.is_alive():
		_sperren()
		await get_tree().process_frame
	var fehler: String = faden.wait_to_finish()
	if fehler != "":
		return fehler
	if abbrechen:
		return ""
	return await _tauschen(bauen, programm)

## Fasst Stücke zu Anfragen zusammen: Nachbarn zusammen, keine viel größer als ein Happen.
static func happen(stuecke: Array) -> Array:
	stuecke.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var l := []
	for s: Array in stuecke:
		if not l.is_empty() and s[0] <= l[-1][1] + LUECKE and s[1] - l[-1][0] <= HAPPEN:
			l[-1][1] = maxi(l[-1][1], s[1])
		elif l.is_empty() or s[1] > l[-1][1]:
			l.append(s.duplicate())
	return l

func _teil_holen(paket: String, t: Array) -> String:
	var gross: int = t[1] - t[0]
	if FileAccess.file_exists(t[2]) and _laenge(t[2]) == gross:
		geladen += gross
		return ""
	var vorher := geladen
	for versuch in 3:
		if abbrechen:
			return ""
		_sperren()
		var a := await _anfrage(str(eigene["ort"]) + paket, ["Range: bytes=%d-%d" % [t[0], t[1] - 1]], 0.0, vorher)
		var b: PackedByteArray = a[1]
		if a[0] == 200 and b.size() >= t[1]: # ein Zwischenspeicher im Netz hat die ganze Datei geschickt
			b = b.slice(t[0], t[1])
		if a[0] in [200, 206] and b.size() == gross:
			var f := FileAccess.open(t[2] + ".neu", FileAccess.WRITE)
			if f == null or not f.store_buffer(b):
				return "das Geladene ließ sich nicht speichern"
			f.close()
			DirAccess.rename_absolute(t[2] + ".neu", t[2])
			geladen = vorher + gross
			return ""
		geladen = vorher
		if versuch < 2 and not abbrechen:
			await get_tree().create_timer(1.0 + 2.0 * versuch).timeout
	return "die Verbindung ist abgerissen"

## [Antwortcode, Inhalt]; Code 0 heißt keine Verbindung. frist 0: so lange, wie noch etwas ankommt.
func _anfrage(adresse: String, kopf: Array, frist: float, ab := -1) -> Array:
	_http.timeout = frist
	var antwort := []
	var fertig := func(ergebnis: int, code: int, _k: PackedStringArray, b: PackedByteArray) -> void:
		antwort.append_array([code if ergebnis == HTTPRequest.RESULT_SUCCESS else 0, b])
	_http.request_completed.connect(fertig, CONNECT_ONE_SHOT)
	if _http.request(adresse, PackedStringArray(kopf)) != OK:
		_http.request_completed.disconnect(fertig)
		return [0, PackedByteArray()]
	var zuletzt := 0
	var seit := Time.get_ticks_msec()
	while antwort.is_empty():
		await get_tree().process_frame
		var n := _http.get_downloaded_bytes()
		if n != zuletzt:
			zuletzt = n
			seit = Time.get_ticks_msec()
			if ab >= 0:
				geladen = ab + n
		if antwort.is_empty() and (abbrechen or (frist <= 0.0 and Time.get_ticks_msec() - seit > STOCKT_S * 1000.0)):
			_http.cancel_request()
			_http.request_completed.disconnect(fertig)
			return [0, PackedByteArray()]
	return antwort

## Was im eigenen Programm steckt: Fingerabdruck -> [Ort, Länge]. Das Verzeichnis der Paketdaten kennt die Fingerabdrücke schon.
static func vorrat(programm: String) -> Dictionary:
	var l := {}
	var f := FileAccess.open(programm, FileAccess.READ)
	if f == null:
		return l
	f.seek_end(-12)
	var gross := f.get_64()
	if f.get_32() != 0x43504447:
		return l
	var start := f.get_length() - 12 - gross
	for ort in range(KOPF, start, HAPPEN): # der Motor selbst, in Scheiben
		var laenge := mini(HAPPEN, start - ort)
		l[_md5(f, ort, laenge)] = [ort, laenge]
	f.seek(start + 24)
	var dateien := start + f.get_64()
	var verzeichnis := start + f.get_64()
	for r: Array in [[0, KOPF], [start, 112], [verzeichnis, f.get_length() - verzeichnis]]: # auch das kann gleich geblieben sein
		l[_md5(f, r[0], r[1])] = r
	f.seek(verzeichnis)
	for i in f.get_32():
		f.seek(f.get_position() + 4 + f.get_32()) # der Name zählt nicht, seek rechnet ab dem Ende der Länge
		var ort := dateien + f.get_64()
		var laenge := f.get_64()
		l[f.get_buffer(16).hex_encode()] = [ort, laenge]
		f.get_32()
	return l

static func _md5(f: FileAccess, ort: int, laenge: int) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	f.seek(ort)
	while laenge > 0:
		h.update(f.get_buffer(mini(BLOCK, laenge)))
		laenge -= BLOCK
	return h.finish().hex_encode()

static func _sha(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()

static func _laenge(pfad: String) -> int:
	var f := FileAccess.open(pfad, FileAccess.READ)
	return f.get_length() if f else -1

static func _neuer_name(d: Dictionary, programm: String) -> String:
	return (programm if d["name"] == "Nabelschau.exe" else programm.get_base_dir().path_join(d["name"])) + ".neu"

## Läuft in einem eigenen Faden: neue Dateien neben die alten schreiben und nachrechnen.
func _bauen(dateien: Array[Dictionary], pakete: Array, da: Dictionary, teile: Dictionary, programm: String) -> String:
	var alt := FileAccess.open(programm, FileAccess.READ)
	var gesamt := 0.0
	for d in dateien: gesamt += 2.0 * float(d["groesse"])
	var getan := 0.0
	for d in dateien:
		var ziel := _neuer_name(d, programm)
		var f := FileAccess.open(ziel, FileAccess.WRITE)
		if f == null:
			return "im Spielordner darf nichts gespeichert werden"
		for s: Array in d["stuecke"]:
			if abbrechen:
				f.close()
				DirAccess.remove_absolute(ziel)
				return ""
			var ort := int(s[0])
			if ort > f.get_position():
				var leer := PackedByteArray()
				leer.resize(ort - f.get_position()) # dazwischen stehen nur Nullen
				f.store_buffer(leer)
			var laenge := int(s[1])
			if da.has(s[2]):
				alt.seek(da[s[2]][0])
				var rest := laenge
				while rest > 0:
					f.store_buffer(alt.get_buffer(mini(BLOCK, rest)))
					rest -= BLOCK
			else:
				var b := _stueck(teile[pakete[int(s[3])]], s)
				if b.size() != laenge:
					_leeren()
					return "ein Teil kam beschädigt an"
				f.store_buffer(b)
			getan += laenge
			baut = getan / gesamt
		var ging := f.get_error() == OK
		f.close()
		if not ging:
			return "das Schreiben ist fehlgeschlagen"
		var h := HashingContext.new()
		h.start(HashingContext.HASH_SHA256)
		var p := FileAccess.open(ziel, FileAccess.READ)
		while p and p.get_position() < p.get_length():
			var b := p.get_buffer(BLOCK)
			h.update(b)
			getan += b.size()
			baut = minf(1.0, getan / gesamt)
		if p == null or h.finish().hex_encode() != d["sha256"]:
			if p: p.close()
			DirAccess.remove_absolute(ziel)
			_leeren()
			return "die neue Fassung war beschädigt"
	return ""

## Ein geladenes Stück, ausgepackt. Leer, wenn es nicht stimmt.
static func _stueck(teile: Array, s: Array) -> PackedByteArray:
	for t: Array in teile:
		if t[0] <= int(s[4]) and t[1] >= int(s[4]) + int(s[5]):
			var f := FileAccess.open(t[2], FileAccess.READ)
			if f == null:
				break
			f.seek(int(s[4]) - t[0])
			var b := f.get_buffer(int(s[5]))
			if int(s[5]) != int(s[1]):
				b = b.decompress(int(s[1]), FileAccess.COMPRESSION_ZSTD)
			var h := HashingContext.new()
			h.start(HashingContext.HASH_MD5)
			h.update(b)
			if h.finish().hex_encode() == s[2]:
				return b
			break
	return PackedByteArray()

## Ein laufendes Programm lässt sich unter Windows nicht löschen, aber umbenennen. Klappt der zweite Schritt nicht, kommt das alte zurück.
func _tauschen(dateien: Array[Dictionary], programm: String) -> String:
	for d in dateien:
		if d["name"] != "Nabelschau.exe":
			var n := _neuer_name(d, programm)
			if await _umbenennen(n, n.trim_suffix(".neu")) != OK:
				return "eine Datei ist gesperrt"
	var neu := programm + ".neu"
	var alt := _vorher(programm)
	if FileAccess.file_exists(alt):
		DirAccess.remove_absolute(alt)
	if OS.has_feature("linux"):
		FileAccess.set_unix_permissions(neu, FileAccess.get_unix_permissions(programm))
	var c := ConfigFile.new()
	c.load(MERKER)
	c.set_value("update", "versuch", int(_neueste["nr"]))
	c.save(MERKER)
	var ging := await _umbenennen(programm, alt) == OK
	if ging and await _umbenennen(neu, programm) != OK:
		await _umbenennen(alt, programm)
		ging = false
	if ging:
		var args := PackedStringArray()
		if not OS.get_cmdline_user_args().is_empty():
			args.append("--")
			args.append_array(OS.get_cmdline_user_args())
		if OS.create_process(programm, args) > 0:
			return ""
		await _umbenennen(programm, neu)
		await _umbenennen(alt, programm)
	c.set_value("update", "versuch", 0)
	c.save(MERKER)
	return "das Spiel ist noch in einem anderen Fenster offen oder gesperrt"

func _umbenennen(von: String, nach: String) -> int:
	var e := FAILED
	for i in 15: # Virenprüfer halten neue Dateien gern kurz fest
		e = DirAccess.rename_absolute(von, nach)
		if e == OK:
			break
		await get_tree().create_timer(0.2).timeout
	return e

static func _vorher(programm: String) -> String:
	var endung := programm.get_extension()
	return programm.get_basename() + VORHER + ("." + endung if endung != "" else "")

## Reste eines früheren Updates. Das alte Programm beendet sich vielleicht gerade erst, dann klappt es beim nächsten Start.
func _aufraeumen() -> void:
	var programm := OS.get_executable_path()
	if programm.get_basename().ends_with(VORHER):
		return
	var weg := [_vorher(programm)]
	for n in DirAccess.get_files_at(programm.get_base_dir()):
		if n.ends_with(".neu"):
			weg.append(programm.get_base_dir().path_join(n))
	for p: String in weg:
		for i in 10:
			if not FileAccess.file_exists(p) or DirAccess.remove_absolute(p) == OK:
				break
			await get_tree().create_timer(0.5).timeout

static func _leeren() -> void:
	for n in DirAccess.get_files_at(ABLAGE):
		if n.get_extension() == "teil" or n.ends_with(".teil.neu"):
			DirAccess.remove_absolute(ABLAGE.path_join(n))

## Zwei offene Spiele sollen nicht zugleich dasselbe Programm austauschen.
func _anderer_laedt() -> bool:
	return FileAccess.file_exists(SPERRE) and Time.get_unix_time_from_system() - float(FileAccess.get_file_as_string(SPERRE)) < STOCKT_S + 10.0

var _gesperrt := 0

func _exit_tree() -> void:
	_freigeben() # auch wenn jemand das Fenster mittendrin schließt

func _freigeben() -> void:
	if _gesperrt > 0:
		DirAccess.remove_absolute(SPERRE)
	_gesperrt = 0

func _sperren() -> void:
	if Time.get_ticks_msec() - _gesperrt < 3000 and _gesperrt > 0:
		return
	_gesperrt = Time.get_ticks_msec()
	var f := FileAccess.open(SPERRE, FileAccess.WRITE)
	if f:
		f.store_string(str(Time.get_unix_time_from_system()))
