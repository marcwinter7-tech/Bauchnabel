class_name Kitzelfeder
extends RefCounted
## Werkzeug Kitzelfeder: linke Taste halten und über Haut streichen. Bruno muss lachen, sobald die Anzeige voll ist.

const WEIT := 3.8
const STRICH_S := 0.6

var sp: Spieler
var an := false                       # streicht gerade über Haut
var punkt := -1                       # dieser Kicherpunkt wird getroffen
var trifft := Vector3.INF
var _uhr := 0.0
var _kichert := 1.5

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	if sp.werkzeug != "feder":
		an = false
		punkt = -1
		return
	trifft = _haut()
	an = sp.steuerung.saugen and trifft != Vector3.INF
	punkt = sp.welt.kitzel.punkt_bei(trifft) if trifft != Vector3.INF else -1
	if not an:
		_uhr = 0.0
		return
	sp.welt.kitzel.streichen(dt, punkt)
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = STRICH_S
		Klang.spiele_flach("feder", 1.0 + 0.004 * sp.welt.kitzel.regel.anzeige)
		sp.welt.effekte.zeigen("flusen", trifft)
		sp.ansicht.rueckstoss(Vector3(randf_range(-0.3, 0.3), 0.15, 0.2), Vector3(0.2, randf_range(-0.4, 0.4), 0))
	_kichert -= dt * (2.2 if punkt >= 0 else 1.0)
	if _kichert <= 0.0 and sp.welt.kitzel.regel.pause <= 0.0:
		_kichert = randf_range(2.6, 4.5)
		sp.welt.kitzel.kichern(trifft)

## Die Stelle auf nackter Haut, auf die der Blick zeigt
func _haut() -> Vector3:
	var g := sp.welt.gelaende
	var p := sp.auge()
	for k in 13:
		p += sp.blick() * (WEIT / 13.0)
		if sp.im_nabel():
			if g.wand_weg(p, 0.2).distance_to(p) > 0.01:
				return p
			if p.y < g.hoehe(p.x, p.z): # in der Stadt sind auch die Stufen Haut, der Boden nicht
				return p if g.stadt and g.hoehe(p.x, p.z) > sp.ort.y + 1.5 else Vector3.INF
		elif p.y <= g.hoehe(p.x, p.z):
			return p
	return Vector3.INF
