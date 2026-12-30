class_name Wicklerkreisel
extends Node3D
## Lockenwickler: Ein gepresstes Teil schießt als bunte Spule in die Mühle und tanzt dort zehn Sekunden. Solange fällt der Schwung nicht.

const AB_S := 0.45                    # so lange trudelt er am Ende aus

var welt: Welt
var _bild: Node3D
var _farbe := 0
var _rest := 0.0
var _ort := Vector3.ZERO
var _dreh := 0.0

func aufbauen() -> void:
	name = "Wicklerkreisel"
	welt.fusselfeld.getroffen.connect(_getroffen)

func _getroffen(_wer: int, teil: Dictionary, _wo: Vector3, trichter_nr: int) -> void:
	if not Spiel.frei("lockenwickler") or Tank.stufe_von(teil["art"]) < 1:
		return
	_rest = float(Haarspray.zahlen(Spiel.bal)["wickler"]["schwung_haelt_s"])
	Spiel.muehlenwerk.kreisel = _rest
	_ort = welt.fusselfeld.trichter[trichter_nr] if trichter_nr < welt.fusselfeld.trichter.size() else welt.fusselfeld.trichter[0]
	if _bild == null:
		_bild = Modelle.laden("lockenwickler")
		add_child(_bild)
	_farbe = (_farbe + 1) % 3
	for k in 3:
		(_bild.find_child("Wickler_%d" % k, true, false) as Node3D).visible = k == _farbe
	_bild.visible = true

func _process(dt: float) -> void:
	if _rest <= 0.0:
		return
	_rest -= dt
	var kraft := clampf(_rest / 3.0, 0.0, 1.0)
	_dreh += dt * lerpf(6.0, 26.0, kraft)
	var a := _dreh * 0.09
	var kippt := 0.12 + 0.5 * (1.0 - kraft)
	var o := _ort + Vector3(cos(a) * 0.55, 0.55 + 0.1 * absf(sin(_dreh * 0.4)), sin(a) * 0.55)
	_bild.global_transform = Transform3D(Basis(Vector3(cos(a * 1.7), 0, sin(a * 1.7)), kippt) * Basis(Vector3.UP, _dreh), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z))
	_bild.scale = Vector3.ONE * clampf(_rest / AB_S, 0.01, 1.0)
	var weit := welt.ich.ort.distance_to(_ort)
	Klang.schleife("wickler_kreisel", kraft * clampf(1.3 - weit / 22.0, 0.0, 1.0), 0.8 + 0.4 * kraft)
	if _rest <= 0.0:
		_bild.visible = false
		Klang.schleife("wickler_kreisel", 0.0)
