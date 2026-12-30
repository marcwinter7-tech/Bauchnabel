class_name Hemd
extends Node3D
## Brunos weißes Hemd über dem Bauch, vorn ein Spalt zwischen zwei Knöpfen, dahinter die Hochzeit.
## Aussehen und Maße kommen von Look, hier steht nur, wie es fällt und wie viel Licht hereinkommt.

var _bild: Node3D
var _hinten: Node3D

func _ready() -> void:
	_bild = Look.hemd_bauen(self)
	senken(1.0)

## 0 = hängt noch hoch über allem, 1 = liegt über dem Bauch
func senken(u: float) -> void:
	_bild.position.y = (1.0 - u) * 70.0
	_bild.visible = u > 0.0

## Was man durch den Spalt sieht: "hochzeit" oder "rocko"
func dahinter(was: String) -> void:
	if _hinten:
		_hinten.queue_free()
	_hinten = Look.hemd_ausblick(self, was)

func licht(an: float) -> void:
	Look.hemd_licht(_bild, an)
