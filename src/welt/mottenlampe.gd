class_name Mottenlampe
extends RefCounted
## Mottenlampe: linke Taste halten und auf ein Nest leuchten. Die Motten kommen heraus und folgen dem Lichtfleck samt Beute.
## Loslassen: Licht aus, alles fällt. Der Umbau Mottenschwarm ist dieselbe Lampe mit zwölf Reitern.

const MELDEN_S := 0.2

var sp: Spieler
var an := false
var ziele := PackedInt32Array()       # Nester, die gerade im Licht stehen
var _puffer := 0.0
var _uhr := 0.0
var _hell := 0.0
var _strahl: SpotLight3D
var _linse: Node3D
var _hatte_glut := false
var _heiss := 99.0                    # Sekunden, seit der letzte Glutkern gepresst wurde
var _glutlicht: OmniLight3D

func _init(s: Spieler) -> void:
	sp = s

func platz() -> Festplatz:
	return sp.welt.schichtwelt.festplatz if sp.welt.schichtwelt else null

func _kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * Festival.kraft_mal(Spiel.bal, sp.werkzeug == "mottenschwarm")

func schritt(dt: float) -> void:
	_glutkern(dt)
	var dran := sp.werkzeug in Mottenzug.LAMPEN
	var vorher := an
	an = dran and sp.steuerung.saugen
	if an != vorher:
		Klang.spiele_flach("lampe_an" if an else "lampe_aus")
		sp.ansicht.rueckstoss(Vector3(0, 0.1, 0.25), Vector3(0.12, 0, 0))
	_hell = move_toward(_hell, 1.0 if an else 0.0, dt / (0.12 if an else 0.07))
	if _hell > 0.0 or vorher:
		Klang.schleife("lampe_summt", 0.5 * _hell)
		_leuchten()
	if _hell <= 0.0 and _strahl:
		_strahl.visible = false
	ziele = PackedInt32Array()
	var p := platz()
	if not an or p == null or not sp.im_nabel():
		if vorher and p:
			p.zug.fallen_lassen()
		_puffer = 0.0
		Klang.schleife("nest_raschelt", 0.0)
		return
	var z: Dictionary = Festival.zahlen(Spiel.bal)["lampe"]
	var nester := sp.welt.schichtwelt.brocken as Mottennester
	ziele = nester.im_kegel(sp.auge(), sp.blick(), float(z["reichweite_m"]), deg_to_rad(float(z["kegel_grad"]) * 0.5))
	for k in ziele:
		nester.im_licht(k)
	Klang.schleife("nest_raschelt", 0.0 if ziele.is_empty() else 0.35 + 0.5 * Festival.raschelt(nester.liste[ziele[0]].arbeit))
	if ziele.is_empty():
		_puffer = 0.0
		_uhr = 0.0
		return
	_puffer += _kraft() * dt
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = MELDEN_S
		var teile := Festival.licht_teilen(_puffer, ziele)
		for k: int in teile:
			sp.welt.schichtwelt.arbeit_melden(k, teile[k], _kraft())
		_puffer = 0.0

## Weiches, warmes Licht: ein Scheinwerfer an der Kamera, die Linse glüht
func _leuchten() -> void:
	if _strahl == null:
		_strahl = SpotLight3D.new()
		_strahl.light_color = Color(1.0, 0.78, 0.46)
		_strahl.spot_range = 17.0
		_strahl.spot_angle = 17.0
		_strahl.spot_angle_attenuation = 0.8
		_strahl.spot_attenuation = 0.5
		_strahl.light_specular = 0.2
		_strahl.position = Vector3(0.18, -0.16, -0.3)
		sp.kamera.add_child(_strahl)
	_strahl.visible = true
	_strahl.light_energy = 7.0 * _hell
	_linse = sp.ansicht.find_child("Linse", true, false) as Node3D if _linse == null or not is_instance_valid(_linse) else _linse
	if _linse:
		_linse.visible = _hell > 0.3

## Ein Glutkern im Sauger leuchtet, kühlt in zwanzig Sekunden zum ruhigen Glimmen ab und lockt Motten an, auch ohne Lampe.
func _glutkern(dt: float) -> void:
	var da := false
	for t: Dictionary in sp.tank.inhalt:
		if Tank.stufe_von(t["art"]) >= Festival.GLUT_STUFE:
			da = true
			break
	_heiss += dt
	if da != _hatte_glut:
		_hatte_glut = da
		if da:
			_heiss = 0.0
			Klang.spiele_flach("glut_zischt")
		if platz():
			platz().zug.glut_melden(da)
	if da and _glutlicht == null:
		_glutlicht = OmniLight3D.new()
		_glutlicht.light_color = Color(1.0, 0.46, 0.14)
		_glutlicht.omni_range = float(Festival.zahlen(Spiel.bal)["glutkern"]["leuchtet_m"])
		_glutlicht.position = Vector3(0.25, -0.3, -0.7)
		sp.kamera.add_child(_glutlicht)
	if _glutlicht == null:
		return
	var h := Festival.hitze(Spiel.bal, _heiss)
	var soll := (0.5 + 1.6 * h) * (1.0 + 0.12 * sin(_heiss * 9.0) * h) if da else 0.0
	_glutlicht.light_energy = move_toward(_glutlicht.light_energy, soll, dt * 4.0)
	_glutlicht.visible = _glutlicht.light_energy > 0.01
	Klang.schleife("glut", (0.2 + 0.5 * h) if da else 0.0)
