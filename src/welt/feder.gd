class_name Feder
extends RefCounted
## Gedämpfte Feder für Nachschwingen: Kamera, Werkzeuge, Trichter, Zahlen.

var x := Vector3.ZERO
var v := Vector3.ZERO
var ziel := Vector3.ZERO
var haerte := 160.0
var daempfung := 14.0

func _init(h := 160.0, d := 14.0) -> void:
	haerte = h
	daempfung = d

func schritt(dt: float) -> Vector3:
	var rest := minf(dt, 0.1)
	while rest > 0.0:
		var t := minf(rest, 0.008)
		v += ((ziel - x) * haerte - v * daempfung) * t
		x += v * t
		rest -= t
	return x

func stoss(kraft: Vector3) -> void:
	v += kraft
