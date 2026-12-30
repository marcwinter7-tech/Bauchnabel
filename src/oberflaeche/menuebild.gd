class_name MenueBild
extends Node3D
## Die lebende Spielwelt hinter dem Hauptmenü: ein langsamer Flug am Nabelrand entlang.
## Beim ersten Mal werden vorher alle Oberflächen übersetzt, damit das Spiel später nicht stockt.

signal fertig

var welt: Welt
var _uhr := 0.0

func _ready() -> void:
	await Aufwaermen.alles(get_tree())
	if not is_inside_tree() or Spiel.laeuft: # inzwischen wurde schon ein Spiel gestartet
		return
	Spiel.vorschau()
	welt = Welt.new()
	welt.autospieler = self
	add_child(welt)
	welt.ich.ansicht.visible = false
	welt.ich.gebunden = true
	_fahren(0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	fertig.emit()
	if Grafikwahl.noetig():
		add_child(Grafikwahl.new())

func _process(dt: float) -> void:
	if welt:
		_fahren(dt)

func _fahren(dt: float) -> void:
	_uhr += dt
	# pendelt am Rand hin und her, der Blick geht über den Nabel zu Bruno
	var w := sin(_uhr * 0.035) * 0.42
	var r := 38.0 + sin(_uhr * 0.05) * 2.0
	var x := sin(w) * r
	var z := cos(w) * r
	welt.ich.ort = Vector3(x, welt.gelaende.hoehe(x, z) + 1.6 + sin(_uhr * 0.11) * 0.5, z)
	welt.ich._hoehe_weich = welt.ich.ort.y
	welt.ich.blicke_zu(Vector3(-9.0 + sin(_uhr * 0.043) * 3.0, 3.4, 8.0))

func beenden() -> void:
	set_process(false)
