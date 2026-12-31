class_name Riesenfinger
extends Node3D
## Brunos Finger unter freiem Himmel: das bekannte Modell, dazu Handrücken und Arm, die schräg nach oben im Licht verschwinden.

const KNICK := 15.7                   # hier, am Pflaster, krümmt er sich

var wind := GPUParticles3D.new()
var _bild: Node3D
var _krumm := 0.0

func _ready() -> void:
	_bild = Modelle.laden("finger")
	add_child(_bild)
	var haut := Look.material("haut")
	var profil: Array = [Vector2(3.75, 0.0), Vector2(4.1, 5.0), Vector2(5.4, 13.0), Vector2(8.0, 24.0), Vector2(9.0, 40.0), Vector2(7.4, 62.0), Vector2(8.6, 130.0)]
	var arm := Formen.teil(_bild, Fangtrichter._drehen(profil, 40), haut, Vector3(0, 24.6, 0.4), Vector3(0.16, 0, 0))
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for k in 3: # die übrigen Finger, eingerollt neben ihm
		var m := CapsuleMesh.new()
		m.radius = 3.6
		m.height = 17.0
		Formen.teil(_bild, m, haut, Vector3([-7.4, 7.2, 13.6][k], 38.0 + k, 6.5), Vector3(1.15, 0, 0))
	for k in 3: # Die Sonne steht hinter ihm, ohne Licht von vorn wäre er ein schwarzer Schatten
		var l := OmniLight3D.new()
		l.light_color = Color("ffe2c4")
		l.light_energy = 5.0
		l.light_specular = 0.2
		l.omni_range = 30.0
		l.omni_attenuation = 0.7
		l.position = Vector3(sin(k * TAU / 3.0) * 15.0, 7.0, cos(k * TAU / 3.0) * 15.0)
		add_child(l)
	add_child(wind)
	wind.visible = false

func stellen(o: Vector3) -> void:
	position = o

func kruemmen(k: float) -> void:
	_krumm = k
	_bild.rotation = Vector3(-0.10 * k, 0, 0.03 * k)

## Lage eines Rings, der so weit über der Fingerspitze sitzt
func am_finger(hoehe: float) -> Transform3D:
	return Transform3D(_bild.global_basis, _bild.global_transform * Vector3(0, hoehe, 0.3))
