extends "res://tests/durchspielen.gd"
## Nimmt auf, was man im Spiel wirklich hört, während der automatische Spieler spielt. Läuft in Echtzeit, darum ohne --fixed-fps.
## godot --headless --path . res://werkzeuge/klang/mitschnitt.tscn -- datei=/tmp/ton.wav [ab=20] [dauer=60] [musik=1] [schicht=3]

var _rekorder := AudioEffectRecord.new()
var _spanne := 0.0

func _ready() -> void:
	super()
	AudioServer.add_bus_effect(0, _rekorder)
	if _arg.get("musik", "1") == "0":
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Musik"), true)

func _process(dt: float) -> void:
	super(dt)
	_spanne += dt
	var ab := float(_arg.get("ab", "20"))
	if _spanne > ab and not _rekorder.is_recording_active() and _spanne < ab + 1.0:
		_rekorder.set_recording_active(true)
	if _spanne > ab + float(_arg.get("dauer", "60")):
		var w := _rekorder.get_recording()
		_rekorder.set_recording_active(false)
		print("Mitschnitt ", _arg["datei"], " ", w.save_to_wav(_arg["datei"]), " Bilder je Sekunde ", Engine.get_frames_per_second())
		get_tree().quit()
