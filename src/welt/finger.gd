class_name Finger
extends Node3D
## Einmal je Schicht kratzt sich Bruno: Es wird dunkel, ein riesiger Finger kommt und zieht eine Furche durchs Tal.

const KOMMT_S := 6.0
const KRATZT_S := 3.4
const GEHT_S := 3.0
const DICK := 3.0
const LOSE := 60                  # so viele Teile liegen danach in der Furche

var welt: Welt
var vorbei := false
var _t := -1.0
var _bild: Node3D
var _letzte := -99.0
var _winkel := 0.0
var _licht_alt := 1.0

func laeuft() -> bool:
	return _t >= 0.0

func starten() -> void:
	if vorbei:
		return
	vorbei = true
	_t = 0.0
	_letzte = -99.0
	_winkel = 0.5
	if _bild == null:
		_bild = Modelle.laden("finger")
		if _bild == null:
			_bild = _formen()
		add_child(_bild)
	_bild.visible = true
	_licht_alt = welt.kulisse.sonne().light_energy
	Klang.spiele_flach("finger_kommt")
	welt.hinweis.emit("Achtung, Bruno kratzt sich!")

func _formen() -> Node3D:
	var n := Node3D.new()
	var haut := Look.material("haut")
	# Fingerkuppe nach unten, der Rest verschwindet im Himmel
	var profil: Array = []
	for k in 14:
		var a := k / 13.0 * PI * 0.5
		profil.append(Vector2(sin(a) * DICK, DICK - cos(a) * DICK))
	profil.append_array([Vector2(DICK * 0.97, 9.0), Vector2(DICK * 1.12, 12.0), Vector2(DICK * 1.02, 15.0), Vector2(DICK * 1.15, 40.0), Vector2(DICK * 1.2, 90.0)])
	profil.reverse()
	Platzhalter.teil(n, Fangtrichter._drehen(profil, 40), haut, Vector3.ZERO)
	var nagel := SphereMesh.new()
	nagel.radius = 1.0; nagel.height = 2.0
	var mi := Platzhalter.teil(n, nagel, Look.stoff("Rosa"), Vector3(0, 3.4, -DICK * 0.72), Vector3(0.12, 0, 0))
	mi.scale = Vector3(2.0, 2.9, 1.0)
	return n

## Bahn der Fingerspitze quer durchs Tal, neben dem Knoten vorbei
func _bahn(f: float) -> Vector2:
	return Vector2(lerpf(-15.0, 15.0, f), 9.0 - 3.0 * sin(f * PI)).rotated(_winkel)

func _process(dt: float) -> void:
	if _t < 0.0:
		return
	_t += dt
	var m := welt.schichtwelt.masse
	var dunkel := smoothstep(0.0, 3.0, _t) * (1.0 - smoothstep(KOMMT_S + KRATZT_S, KOMMT_S + KRATZT_S + GEHT_S, _t))
	welt.kulisse.sonne().light_energy = _licht_alt * (1.0 - 0.6 * dunkel)
	var f := clampf((_t - KOMMT_S) / KRATZT_S, 0.0, 1.0)
	var p := _bahn(f)
	var h := welt.gelaende.hoehe(p.x, p.y) - 1.6
	var hoch := 70.0 * pow(1.0 - clampf(_t / KOMMT_S, 0.0, 1.0), 2.0)
	if _t > KOMMT_S + KRATZT_S:
		hoch = 80.0 * pow((_t - KOMMT_S - KRATZT_S) / GEHT_S, 2.0)
	_bild.position = Vector3(p.x, h + hoch, p.y)
	var richtung := (_bahn(minf(1.0, f + 0.02)) - _bahn(maxf(0.0, f - 0.02))).normalized()
	_bild.rotation = Vector3(0, atan2(-richtung.x, -richtung.y), 0)
	_bild.rotate_object_local(Vector3.RIGHT, 0.45 * smoothstep(0.0, 1.0, _t / KOMMT_S))
	if f > 0.0 and f < 1.0:
		welt.ich.wackeln(0.55)
		if p.distance_to(Vector2(_letzte, _letzte)) > 0.0 and Engine.get_process_frames() % 2 == 0:
			# schiebt auf, was im Weg liegt: vor sich her und zur Seite
			var weg := m.nehmen(p.x, p.y, 14.0, 2.6)
			for s: float in [-1.0, 1.0]:
				var q := p + richtung.orthogonal() * s * 4.2 + richtung * 1.5
				if Masse.liegt_drin(q.x, q.y):
					m.schuetten(q.x, q.y, weg * 0.5, 1.8)
				else:
					m.schuetten(p.x + richtung.x * 3.0, p.y + richtung.y * 3.0, weg * 0.5, 2.0)
			if randf() < 0.3:
				welt.effekte.zeigen("staub", Vector3(p.x, h + 2.0, p.y))
		var d := Vector2(welt.ich.ort.x, welt.ich.ort.z) - p
		if d.length() < DICK + 1.2 and welt.ich.am_boden: # sanft zur Seite, ohne Schaden
			welt.ich.schleudern(Vector3(d.normalized().x * 7.0, 4.0, d.normalized().y * 7.0))
	if _t >= KOMMT_S and _t - dt < KOMMT_S:
		Klang.spiele_flach("finger_kratzt")
	if _t >= KOMMT_S + KRATZT_S and _t - dt < KOMMT_S + KRATZT_S and Spiel.bin_gastgeber():
		_furche_fuellen()
	if _t > KOMMT_S + KRATZT_S + GEHT_S:
		_t = -1.0
		_bild.visible = false
		welt.kulisse.sonne().light_energy = _licht_alt

func _furche_fuellen() -> void:
	welt.schichtwelt.furche.rpc(welt.fusselfeld.kennungen_holen(LOSE))

## In der Furche liegen danach lose Ballen offen da.
func furche(basis: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 99
	var t := welt.schichtwelt.thema
	var flocke := Spiel.bal.flocke(t.nr)
	var wert := float(Spiel.bal.schicht(t.nr)["wert"])
	for k in LOSE:
		var p := _bahn(z.randf()) + Vector2(z.randfn(0, 1.0), z.randfn(0, 1.0))
		var menge := flocke * 12.0
		var o := Vector3(p.x, welt.gelaende.hoehe(p.x, p.y) + 1.0 + z.randf() * 2.0, p.y)
		welt.fusselfeld.anlegen(o, Vector3(z.randf_range(-2, 2), 3, z.randf_range(-2, 2)), menge, menge * wert, t.farbe(z), Tank.art_fuer(0, t.nr), basis + k)
