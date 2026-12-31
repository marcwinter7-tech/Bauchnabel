extends "res://tests/durchspielen.gd"
## Nimmt auf, was man im Spiel wirklich hört, während der automatische Spieler spielt. Läuft in Echtzeit, darum ohne --fixed-fps.
## godot --headless --path . res://werkzeuge/klang/mitschnitt.tscn -- datei=/tmp/ton.wav [ab=20] [dauer=60] [musik=1] [schicht=3] [roh=1: vor dem Begrenzer, Spitzen über 0 dB zeigen, wie hart er arbeitet]
## Daneben entsteht datei.json: jeder einzelne Klang mit Zeit, Lautstärke und wen er verdrängt hat (tests/klangpruefung.gd).

var _rekorder := AudioEffectRecord.new()
var _spanne := 0.0
var _start := 0
var _ohr := Klangpruefung.new()

func _ready() -> void:
	add_child(_ohr)
	super()
	AudioServer.add_bus_effect(0, _rekorder, 0 if _arg.has("roh") else -1)
	if _arg.get("musik", "1") == "0":
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Musik"), true)

func _process(dt: float) -> void:
	super(dt)
	_spanne += dt
	var ab := float(_arg.get("ab", "20"))
	if _spanne > ab and not _rekorder.is_recording_active() and _spanne < ab + 1.0:
		_rekorder.set_recording_active(true)
		_ohr.folge.clear()
		_ohr.strom.clear()
		_start = Time.get_ticks_msec()
	if _spanne > ab + float(_arg.get("dauer", "60")):
		var w := _rekorder.get_recording()
		_rekorder.set_recording_active(false)
		print("Mitschnitt ", _arg["datei"], " ", w.save_to_wav(_arg["datei"]), " Bilder je Sekunde ", Engine.get_frames_per_second())
		var f := FileAccess.open(str(_arg["datei"]).get_basename() + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"start": _start, "folge": _ohr.folge, "strom": _ohr.strom, "unbekannt": Klang.unbekannt, "vergessen": Klang.vergessen}))
		f.close()
		get_tree().quit()
