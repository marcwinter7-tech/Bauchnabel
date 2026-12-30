class_name Rockobuehne
extends Node3D
## Was man bei Rocko vom Bauch aus sieht: glatte Haut, der Raum hinter der Bühne, Rocko auf dem Sofa und seine Lederjacke.
## Den Raum malt Look.riese_setzen als Rundbild in den Himmel, das Gesicht liegt genau davor.

const JACKE_S := 6.0                  # so lang ist die Bewegung "oeffnen"

var gesicht := RockosGesicht.new()
var _jacke: AnimationPlayer
var _puls := 0.0

func aufbauen() -> void:
	name = "Rockobuehne"
	Klang.takt.geschlagen.connect(func(_nr: int) -> void: gesicht.schlag())
	add_child(gesicht)
	var j := Modelle.laden("lederjacke")
	for m: MeshInstance3D in Look.netze(j):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(j)
	_jacke = j.find_child("AnimationPlayer", true, false)
	jacke(1.0)

## 0 = zu, der Nabel liegt im Dunkeln. 1 = ganz offen, die Kanten liegen links und rechts am Horizont.
func jacke(offen: float) -> void:
	_jacke.play("oeffnen")
	_jacke.seek(clampf(offen, 0.0, 1.0) * JACKE_S, true)
	_jacke.pause()

func _process(dt: float) -> void:
	_puls = move_toward(_puls, 0.0, dt * 1.6)
	if Klang.takt.laeuft() and Klang.takt.phase() < 0.12:
		_puls = 1.0
	gesicht.takt = _puls
	Look.takt_setzen(_puls)
