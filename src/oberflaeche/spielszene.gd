extends Node
## Eine laufende Partie: Welt, Anzeige, Tafel und Pausenmenü.

@onready var welt: Welt = $Welt
var anzeige: Anzeige
var tafel: Tafel
var pause: Pausenmenue

func _ready() -> void:
	Steuerung.tasten_anlegen()
	anzeige = Anzeige.new()
	anzeige.welt = welt
	add_child(anzeige)
	tafel = Tafel.new()
	add_child(tafel)
	pause = Pausenmenue.new()
	add_child(pause)
	pause.zum_menue.connect(func() -> void:
		Spiel.sichern()
		Spiel.laeuft = false
		Netz.trennen()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred("res://src/oberflaeche/start.tscn"))
	if welt.autospieler == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Netz.getrennt.connect(func(grund: String) -> void:
		pause.oeffnen(grund))
	if Netz.verbunden and not Spiel.bin_gastgeber():
		welt.welt_anfragen.rpc_id(1)
	if Spiel.stand.spielzeit < 1.0:
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			anzeige.einblenden("Der Haardschungel", "Ganz unten im Nabel steckt Brunos Ehering. Heute ist Hochzeit."))

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("tafel") and not pause.visible:
		tafel.umschalten()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("menue"):
		if tafel.visible:
			tafel.schliessen()
		else:
			pause.umschalten()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("benutzen"):
		if tafel.visible:
			tafel.schliessen()
		elif not pause.visible and welt.lager.an_tafel(welt.ich.ort, welt.ich.blick()):
			tafel.oeffnen()

func _notification(was: int) -> void:
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT and welt and welt.autospieler == null and not Netz.verbunden and pause and not pause.visible and not tafel.visible:
		pause.oeffnen()
