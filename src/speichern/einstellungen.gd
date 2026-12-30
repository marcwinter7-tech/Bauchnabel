extends Node
## Einstellungen des Spielers (Autoload "Einstellungen"), getrennt vom Spielstand.

signal geaendert

const PFAD := "user://einstellungen.cfg"
const STANDARD := {
	"maus": 1.0, "maus_umkehren": false, "sichtfeld": 80.0,
	"laut_gesamt": 0.8, "laut_effekte": 1.0, "laut_musik": 0.7, "laut_ohrwurm": 1.0,
	"wackeln": true, "atmen": true, "vollbild": true, "qualitaet": 2, "vsync": true, "name": "",
	"taktring": true, "taktkreis": true, "klang_versatz_ms": 0.0, # Rockos Takt, siehe taktgefuehl.gd
	"gelernt": {}, # Hinweise, die schon einmal da waren, siehe anzeige.gd
}

var werte: Dictionary = STANDARD.duplicate()

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(PFAD) == OK:
		for k: String in STANDARD:
			var v: Variant = c.get_value("spiel", k, STANDARD[k])
			if typeof(v) == typeof(STANDARD[k]):
				werte[k] = v
	anwenden()

func setzen(name: String, wert: Variant) -> void:
	merken(name, wert)
	anwenden()
	geaendert.emit()

## Nur aufschreiben, ohne Grafik und Ton neu einzustellen
func merken(name: String, wert: Variant) -> void:
	werte[name] = wert
	var c := ConfigFile.new()
	for k: String in werte:
		c.set_value("spiel", k, werte[k])
	c.save(PFAD)

func hole(name: String) -> Variant:
	return werte[name]

## 0 = alles normal, 1 = nur noch Bruno ist zu hören. Kurz vor dem Großen Nieser verstummt die Welt.
var stille := 0.0

func verstummen(anteil: float) -> void:
	if absf(anteil - stille) > 0.004 or (anteil != stille and anteil in [0.0, 1.0]):
		stille = anteil
		_lautstaerken()

func _lautstaerken() -> void:
	for paar: Array in [["Master", "laut_gesamt"], ["Effekte", "laut_effekte"], ["Nieser", "laut_effekte"], ["Musik", "laut_musik"], ["Ohrwurm", "laut_ohrwurm"]]:
		var bus := AudioServer.get_bus_index(paar[0])
		if bus >= 0:
			var rest := 1.0 if paar[0] in ["Master", "Nieser", "Ohrwurm"] else 1.0 - stille
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, werte[paar[1]] * rest)))

func anwenden() -> void:
	_lautstaerken()
	Grafik.anwenden(get_tree().root)
	if DisplayServer.get_name() == "headless" or OS.has_feature("editor") or "--fenster" in OS.get_cmdline_user_args():
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if werte["vollbild"] else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if werte["vsync"] else DisplayServer.VSYNC_DISABLED)
