class_name Rucksackblase
extends Node3D
## Die Kaugummiblase am Rucksack (Blasenflug). Hängt an jedem Spieler, den man sieht, auch über dem eigenen Kopf.

var sp: Spieler
var _modell: Node3D
var _ap: AnimationPlayer
var _da := false

func _process(_dt: float) -> void:
	var an := sp.kleben.blase > 0.0 if sp.lokal else sp.figur.blase
	if an == _da:
		return
	_da = an
	if _modell == null:
		_modell = Modelle.laden("rucksackblase")
		add_child(_modell)
		_ap = _modell.find_child("AnimationPlayer", true, false)
		position = Vector3(0, 1.25, 0.25)
	_modell.visible = true
	_ap.stop()
	if an:
		_ap.play("wachsen")
		_ap.queue("schweben")
	else:
		_ap.play("platzen")
		await _ap.animation_finished
		if not _da:
			_modell.visible = false
