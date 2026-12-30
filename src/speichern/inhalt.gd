extends Node
## Hängt beim Start die großen Inhaltsdateien ein (Modelle, Bilder, Klänge), die neben dem Programm liegen.
## Muss als erster Autoload stehen, denn die nächsten laden schon Klänge. Beim Entwickeln gibt es inhalt.json nicht, dann passiert nichts.
## Welche Dateien dazugehören, schreibt werkzeuge/teilen.py beim Bauen hinein.

const LISTE := "res://inhalt.json"

func _init() -> void:
	if not FileAccess.file_exists(LISTE):
		return
	var teile: Array = JSON.parse_string(FileAccess.get_file_as_string(LISTE))["teile"]
	teile.reverse() # was schon da ist, gilt: erst das Programm, dann der neueste Teil
	var fehlt: PackedStringArray = []
	for t: Dictionary in teile:
		var pfad := _suchen(t["datei"], int(t["bytes"]))
		if pfad == "" or not ProjectSettings.load_resource_pack(pfad, false):
			fehlt.append(t["datei"])
	if fehlt.is_empty():
		return
	fehlt.reverse()
	OS.alert("Es fehlt noch: %s\n\nBitte lade die Datei aus dem Projektordner und lege sie in denselben Ordner wie Nabelschau.exe.\nLiegt sie schon dort, wurde sie nicht ganz geladen. Dann bitte noch einmal laden." % ", ".join(fehlt), "Nabelschau")
	OS.kill(OS.get_process_id())

## Neben dem Programm oder bis zu zwei Ordner darüber: So reicht es, die Datei neben die ZIP zu legen, die man entpackt
func _suchen(datei: String, gross: int) -> String:
	var ordner := OS.get_executable_path().get_base_dir()
	for i in 3:
		var p := ordner.path_join(datei)
		var f := FileAccess.open(p, FileAccess.READ)
		if f and f.get_length() == gross:
			return p
		ordner = ordner.get_base_dir()
	return ""
