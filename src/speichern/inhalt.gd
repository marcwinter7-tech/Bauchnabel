extends Node
## Hängt beim Start die großen Inhaltsdateien ein (Modelle, Bilder, Klänge), die neben dem Programm liegen.
## Muss als erster Autoload stehen, denn die nächsten laden schon Klänge. Beim Entwickeln gibt es inhalt.json nicht, dann passiert nichts.
## Welche Dateien dazugehören, schreibt werkzeuge/teilen.py beim Bauen hinein.

const LISTE := "res://inhalt.json"
const ENDE := 65536

func _init() -> void:
	if not FileAccess.file_exists(LISTE):
		return
	var teile: Array = JSON.parse_string(FileAccess.get_file_as_string(LISTE))["teile"]
	teile.reverse() # was schon da ist, gilt: erst das Programm, dann der neueste Teil
	var fehlt: PackedStringArray = []
	var falsch: PackedStringArray = []
	for t: Dictionary in teile:
		var gefunden := _suchen(t["datei"])
		var passend := gefunden.filter(func(p: String) -> bool: return _passt(p, t))
		if not passend.is_empty() and ProjectSettings.load_resource_pack(passend[0], false):
			continue
		fehlt.insert(0, t["datei"])
		falsch.append_array(gefunden)
	if fehlt.is_empty():
		return
	OS.alert(meldung(fehlt, falsch), "Nabelschau")
	OS.kill(OS.get_process_id())

static func meldung(fehlt: PackedStringArray, falsch: PackedStringArray) -> String:
	var s := "Zum Spielen fehlt noch:\n\n      %s\n\n" % "\n      ".join(fehlt)
	if not falsch.is_empty():
		s += "Diese Datei hier ist zu alt oder wurde nicht ganz geladen. Bitte lösche sie:\n\n      %s\n\n" % "\n      ".join(falsch).replace("/", "\\" if OS.has_feature("windows") else "/")
	return s + "So geht es:\n1. Lade die fehlende Datei aus dem Projektordner. Sie liegt dort neben der ZIP-Datei.\n2. Lass sie einfach im Ordner Downloads liegen oder lege sie neben Nabelschau.exe.\n3. Warte, bis sie ganz geladen ist, und starte Nabelschau.exe noch einmal."

## Für Updates: Liegt diese Inhaltsdatei schon irgendwo, wo sie der nächste Start findet?
static func vorhanden(t: Dictionary) -> bool:
	return _suchen(t["name"]).any(func(p: String) -> bool: return _passt(p, {"bytes": t["groesse"], "ende": t["ende"]}))

static func _passt(pfad: String, t: Dictionary) -> bool:
	var f := FileAccess.open(pfad, FileAccess.READ)
	if not f or f.get_length() != int(t["bytes"]):
		return false
	f.seek_end(-ENDE)
	var h := HashingContext.new()
	h.start(HashingContext.HASH_MD5)
	h.update(f.get_buffer(ENDE))
	return h.finish().hex_encode() == t["ende"]

## Neben dem Programm, bis zu zwei Ordner darüber (dort liegt die ZIP), in Downloads und auf dem Schreibtisch.
## Zweimal Geladenes heißt bei Windows "Nabelschau-Inhalt-1 (1).pck", das gilt auch.
static func _suchen(datei: String) -> Array[String]:
	var hier := OS.get_executable_path().get_base_dir()
	var ordner: Array[String] = [hier, hier.get_base_dir(), hier.get_base_dir().get_base_dir(),
		OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)]
	var stamm := datei.get_basename()
	var l: Array[String] = []
	for o in ordner:
		if o == "" or not DirAccess.dir_exists_absolute(o):
			continue
		for n in DirAccess.get_files_at(o):
			var p := o.path_join(n)
			if n.get_extension() == "pck" and (n == datei or n.begins_with(stamm + " (")) and p not in l:
				l.append(p)
	return l
