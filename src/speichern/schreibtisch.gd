class_name Schreibtisch
extends RefCounted
## Legt unter Windows einmal ein Icon auf den Schreibtisch. Updates tauschen das Programm an derselben Stelle aus, das Icon stimmt also weiter.
## Wer es löscht, bekommt kein neues; liegt das Spiel in einem anderen Ordner, zeigt es danach dorthin.

const MERKER := "user://schreibtisch.cfg"

static func icon_anlegen() -> void:
	var programm := OS.get_executable_path()
	if not OS.has_feature("windows") or OS.has_feature("editor") or programm.get_file().to_lower() != "nabelschau.exe":
		return
	var c := ConfigFile.new()
	c.load(MERKER)
	if c.get_value("icon", "programm", "") == programm:
		return
	var antwort := []
	if OS.execute("powershell.exe", ["-NoProfile", "-NonInteractive", "-Command", befehl(programm.replace("/", "\\"))], antwort) == 0:
		c.set_value("icon", "programm", programm)
		c.save(MERKER)

static func befehl(programm: String) -> String:
	var p := "'%s'" % programm.replace("'", "''")
	return "$ErrorActionPreference='Stop'; $l=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Nabelschau.lnk')); " \
		+ "$l.TargetPath=%s; $l.WorkingDirectory=(Split-Path %s); $l.IconLocation=%s+',0'; $l.Save()" % [p, p, p]
