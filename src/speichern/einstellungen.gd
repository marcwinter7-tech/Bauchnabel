extends Node
## Einstellungen des Spielers (Autoload "Einstellungen"), getrennt vom Spielstand.

signal geaendert
signal grafik_geaendert           # nur bei Grafik und Farben, denn darauf wird viel neu gerechnet

const PFAD := "user://einstellungen.cfg"
const SPARPAUSE_S := 0.5          # so lange nach der letzten Änderung wird gespeichert
const STANDARD := {
	"maus": 1.0, "maus_umkehren": false, "sichtfeld": 80.0, "wackeln": true, "atmen": true, "name": "",
	"laut_gesamt": 0.8, "laut_effekte": 1.0, "laut_musik": 0.7, "laut_ohrwurm": 1.0,
	"laut_sauger": 1.0, "laut_plopp": 1.0, "laut_werkzeug": 1.0, "laut_schritte": 1.0, "laut_welt": 1.0, "laut_muehle": 1.0, "laut_geld": 1.0,
	"laut_bruno": 1.0, "laut_nieser": 1.0, "laut_helfer": 1.0, "laut_fahrt": 1.0, "laut_umgebung": 1.0, "laut_menue": 1.0, "laut_rest": 1.0,
	"ton_geraet": "Default", "ton_hintergrund": true, "ton_hall": true, "ton_nacht": false, "ton_mono": false, "ruhiger_horizont": false,
	"fensterart": 0, "fenstergroesse": 1, "bildschirm": -1, "bildsperre": 1, "fps_grenze": 0, "fps_hintergrund": 0, "zaehler": 0,
	"taktring": true, "taktkreis": true, "klang_versatz_ms": 0.0, # Rockos Takt, siehe taktgefuehl.gd
	"ruhiger_flug": false, "dichter_boden": false, # Schicht 19, siehe flug.gd und himmelsblick.gd
	"gelernt": {}, # Hinweise, die schon einmal da waren, siehe anzeige.gd
	"helligkeit": 1.0, "kontrast": 1.0, "farbkraft": 1.0,
	"qualitaet": 2, "grafik_eigen": {},
}
enum { VOLLBILD, VOLLBILD_ALLEIN, FENSTER }
const FENSTERGROESSEN := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3200, 1800)]
const GRAFIK := ["qualitaet", "grafik_eigen", "helligkeit", "kontrast", "farbkraft"]
const SCHIRM := ["fensterart", "fenstergroesse", "bildschirm", "bildsperre"]

var werte: Dictionary = STANDARD.duplicate(true)
var _sichern_in := -1.0
var _hinten := false              # ein anderes Programm ist vorn
var _laedt := false
var _nacht: AudioEffectCompressor
var _mono: AudioEffectStereoEnhance

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var c := ConfigFile.new()
	if c.load(PFAD) == OK:
		aus_datei(c)
	get_tree().node_added.connect(_neuer_knoten)
	anwenden()

## Übernimmt nur, was es gibt und was vom richtigen Typ ist. Ältere Dateien kannten nur "vollbild" und "vsync".
func aus_datei(c: ConfigFile) -> void:
	for k: String in STANDARD:
		var v: Variant = c.get_value("spiel", k, STANDARD[k])
		if typeof(v) == typeof(STANDARD[k]):
			werte[k] = v
	if not c.has_section_key("spiel", "fensterart") and c.get_value("spiel", "vollbild", true) == false:
		werte["fensterart"] = FENSTER
	if not c.has_section_key("spiel", "bildsperre") and c.get_value("spiel", "vsync", true) == false:
		werte["bildsperre"] = 0
	var eigen := {}
	for k: Variant in werte["grafik_eigen"]:
		if k is String and Grafik.EINZEL.has(k) and werte["grafik_eigen"][k] is int:
			eigen[k] = werte["grafik_eigen"][k]
	werte["grafik_eigen"] = eigen

func setzen(name: String, wert: Variant) -> void:
	mehrere_setzen({name: wert})

## Nur aufschreiben, ohne Grafik und Ton neu einzustellen
func merken(name: String, wert: Variant) -> void:
	werte[name] = wert
	_sichern_in = SPARPAUSE_S

func mehrere_setzen(neu: Dictionary) -> void:
	var anders: Array[String] = []
	for k: String in neu:
		if werte[k] != neu[k]:
			werte[k] = neu[k]
			anders.append(k)
	if anders.is_empty():
		return
	_sichern_in = SPARPAUSE_S
	if anders.any(func(k: String) -> bool: return k in GRAFIK):
		_grafik()
	if anders.any(func(k: String) -> bool: return k in SCHIRM):
		_bildschirm()
	_bremse()
	_ton()
	geaendert.emit()

func hole(name: String) -> Variant:
	return werte[name]

func _process(dt: float) -> void:
	if _sichern_in >= 0.0:
		_sichern_in -= dt
		if _sichern_in < 0.0:
			sichern()

func sichern() -> void:
	_sichern_in = -1.0
	var c := ConfigFile.new()
	for k: String in werte:
		c.set_value("spiel", k, werte[k])
	c.save(PFAD)

func _exit_tree() -> void:
	if _sichern_in >= 0.0:
		sichern()

func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT or was == NOTIFICATION_APPLICATION_FOCUS_IN:
		_hinten = was == NOTIFICATION_APPLICATION_FOCUS_OUT
		_bremse()
		_ton()

func anwenden() -> void:
	_ton()
	_grafik()
	_bremse()
	_bildschirm()

# ---------- Ton ----------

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

## So viel lauter oder leiser soll dieser Klang sein, in dB. 0 = wie gedacht.
func gruppe_db(name: String, bus: String) -> float:
	return linear_to_db(maxf(0.0001, werte["laut_" + Klanggruppen.von(name, bus)]))

func _ton() -> void:
	_lautstaerken()
	AudioServer.set_bus_mute(0, _hinten and not werte["ton_hintergrund"])
	var g: String = werte["ton_geraet"]
	if not g in AudioServer.get_output_device_list():
		g = "Default" # Kopfhörer abgezogen
	if AudioServer.output_device != g:
		AudioServer.output_device = g
	# Beide hängen erst am Ausgang, wenn sie jemand haben will: vor der Begrenzung, die immer als Letztes kommt
	if werte["ton_nacht"] and _nacht == null:
		_nacht = AudioEffectCompressor.new()
		_nacht.threshold = -26.0
		_nacht.ratio = 5.0
		_nacht.gain = 7.0
		_nacht.attack_us = 4000.0
		_nacht.release_ms = 280.0
		AudioServer.add_bus_effect(0, _nacht, 0)
	if werte["ton_mono"] and _mono == null:
		_mono = AudioEffectStereoEnhance.new()
		_mono.pan_pullout = 0.0
		AudioServer.add_bus_effect(0, _mono, 0)
	for paar: Array in [[_nacht, "ton_nacht"], [_mono, "ton_mono"]]:
		for i in AudioServer.get_bus_effect_count(0):
			if paar[0] != null and AudioServer.get_bus_effect(0, i) == paar[0]:
				AudioServer.set_bus_effect_enabled(0, i, werte[paar[1]])

# ---------- Bild ----------

func _grafik() -> void:
	Grafik.anwenden(get_tree().root)
	for p: GPUParticles3D in get_tree().root.find_children("*", "GPUParticles3D", true, false):
		Grafik.teilchen_anpassen(p)
	grafik_geaendert.emit()

func _neuer_knoten(n: Node) -> void:
	if n is GPUParticles3D and float(Grafik.wert("teilchen")) < 1.0:
		Grafik.teilchen_anpassen(n)

## Beim Laden wartet jeder kleine Schritt auf ein Bild, darum gilt dann keine Bremse.
func laden_ohne_bremse(an: bool) -> void:
	_laedt = an
	_bremse()
	_sperre()

func _bremse() -> void:
	var g: int = werte["fps_grenze"]
	var h: int = werte["fps_hintergrund"]
	if _hinten and h > 0:
		g = h if g == 0 else mini(g, h)
	Engine.max_fps = 0 if _laedt else g

func _sperre() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if _laedt else
		[DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE, DisplayServer.VSYNC_MAILBOX][clampi(werte["bildsperre"], 0, 3)])

func _bildschirm() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("editor") or "--fenster" in OS.get_cmdline_user_args():
		return
	fenster_stellen()

func fenster_stellen() -> void:
	_sperre()
	var schirm: int = werte["bildschirm"]
	if schirm >= DisplayServer.get_screen_count():
		schirm = -1 # zweiter Bildschirm ist nicht mehr da
	var art: int = werte["fensterart"]
	var soll := {VOLLBILD: DisplayServer.WINDOW_MODE_FULLSCREEN, VOLLBILD_ALLEIN: DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN}.get(art, DisplayServer.WINDOW_MODE_WINDOWED) as DisplayServer.WindowMode
	if schirm >= 0 and schirm != DisplayServer.window_get_current_screen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED) # im Vollbild lässt sich das Fenster nicht verschieben
		DisplayServer.window_set_current_screen(schirm)
	if DisplayServer.window_get_mode() != soll:
		DisplayServer.window_set_mode(soll)
	if art == FENSTER:
		var platz := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
		var g: Vector2i = FENSTERGROESSEN[clampi(werte["fenstergroesse"], 0, FENSTERGROESSEN.size() - 1)]
		g = Vector2i(mini(g.x, platz.size.x), mini(g.y, platz.size.y))
		DisplayServer.window_set_size(g)
		DisplayServer.window_set_position(platz.position + (platz.size - g) / 2)
