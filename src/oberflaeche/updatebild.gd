extends Control
## Allererste Szene: sieht nach einem Update, zeigt beim Laden einen Balken und geht dann von selbst weiter.
## Das Titelbild dahinter lädt schon mit, das Hauptmenü übernimmt es. Ohne Update merkt man von hier nichts.

const MENUE := "res://src/oberflaeche/start.tscn"

var nur_zeigen := false               # für Bilder: nicht nachsehen, nicht weitergehen
var _update: Update
var _tafel: Control
var _text: Label
var _klein: Label
var _balken: ProgressBar

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not Update.fassung().is_empty():
		WorkerThreadPool.add_task(Schreibtisch.icon_anlegen)
	_update = Update.new()
	add_child(_update)
	_update.gefunden.connect(_zeigen)
	var bild := Titelbild.holen()
	add_child(bild)
	if nur_zeigen:
		_zeigen()
		return
	var was := await _update.alles()
	if was == Update.NEUSTART:
		_text.text = "Fertig! Das Spiel startet gleich neu …"
		_klein.text = ""
		_balken.value = 1.0
		await get_tree().create_timer(0.6).timeout
		get_tree().quit()
		return
	remove_child(bild) # bleibt am Leben, das Hauptmenü holt es sich
	get_tree().change_scene_to_file.call_deferred(MENUE)

func _zeigen() -> void:
	_tafel = Control.new()
	_tafel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tafel)
	var teile := Ladebild.balken(_tafel, "Ein Update ist da!")
	_text = teile[0]
	_balken = teile[1]
	_klein = Stil.schrift("Esc: ohne Update spielen", 22, Stil.CREME, false, 10)
	_klein.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.get_parent().add_child(_klein)
	_tafel.modulate.a = 0.0
	create_tween().tween_property(_tafel, "modulate:a", 1.0, 0.3)

func _process(_dt: float) -> void:
	if _tafel == null or _update.zu_laden == 0 and _update.baut == 0.0 or _balken.value >= 1.0:
		return
	if _update.baut > 0.0:
		_text.text = "Update wird eingebaut …"
		_balken.value = 0.8 + 0.19 * _update.baut
	else:
		_text.text = "Update wird geladen: %s von %s MB" % [_mb(_update.geladen), _mb(_update.zu_laden)]
		_balken.value = 0.8 * _update.geladen / _update.zu_laden

static func _mb(b: int) -> String:
	return ("%.1f" % (b / 1e6)).replace(".", ",") if b < 10e6 else str(roundi(b / 1e6))

func _unhandled_key_input(e: InputEvent) -> void:
	if _tafel and e.is_pressed() and (e as InputEventKey).keycode == KEY_ESCAPE:
		_update.abbrechen = true
