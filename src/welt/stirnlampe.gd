class_name Stirnlampe
extends SpotLight3D
## Lampe am Helm: geht unten im Nabel langsam an, damit man in der Tiefe sieht, was man tut.

const AB := -8.0          # ab dieser Höhe glimmt sie auf
const VOLL := -20.0
const STAERKE := 3.2
const REFLEKTOR := 1.35   # wer Taschenspiegel hat, steckt in den anderen Schichten einen hinter die Lampe
const WEIT := 20.0

var spieler: Spieler

func _init(s: Spieler) -> void:
	spieler = s
	position = Vector3(-0.15, 0.35, 0.1)
	rotation.x = -0.06
	light_color = Color("ffe6c2")
	light_specular = 0.35
	spot_range = WEIT
	spot_angle = 52.0
	spot_attenuation = 0.55
	spot_angle_attenuation = 1.6
	light_energy = 0.0
	visible = false

func _process(dt: float) -> void:
	var mal := REFLEKTOR if Spiel.frei("spiegel") and Spiel.stand.schicht_nr != 9 else 1.0
	light_energy = lerpf(light_energy, smoothstep(AB, VOLL, spieler.ort.y) * STAERKE * mal, 1.0 - exp(-dt * 2.5))
	spot_range = WEIT * mal
	visible = light_energy > 0.02
