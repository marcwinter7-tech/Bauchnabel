class_name Kugelwerfer
extends RefCounted
## Discokugel in der Hand: linke Taste wirft sie auf. Hängt sie, hält man die linke Taste auf sie, und sie leuchtet mit voller Kraft.
## Linke Taste woandershin hängt sie um, rechte Taste holt sie zurück.

const WEIT := 24.0
const FREI_S := 0.2                   # so lange holt die Animation aus
const MELDEN_S := 0.15

var sp: Spieler
var an := false                       # leuchtet gerade eine Kugel an
var ziel := 0                         # Spieler, dem die Kugel im Blick gehört
var benutzt := false
var _vorher := false
var _wurf := -1.0
var _pause := 0.0
var _melde := 0.0

func _init(s: Spieler) -> void:
	sp = s

func moor() -> Moor:
	return sp.welt.schichtwelt.moor if sp.welt.schichtwelt else null

func eigene_haengt() -> bool:
	var m := moor()
	return m != null and m.kugeln.liste.has(sp.id) and not m.kugeln.liste[sp.id].laser

func schritt(dt: float) -> void:
	_pause -= dt
	_melde -= dt
	var m := moor()
	var dran := sp.werkzeug == "discokugel" and m != null and sp.im_nabel()
	if not dran:
		an = false
		ziel = 0
		_wurf = -1.0
		_vorher = sp.steuerung.saugen
		return
	if _wurf >= 0.0:
		_wurf += dt
		if _wurf >= FREI_S:
			_wurf = -1.0
			benutzt = true
			m.kugel_werfen(sp.muendung()["ort"], wurfziel())
		return
	ziel = m.kugeln.im_blick(sp.auge(), sp.blick())
	var druck := sp.steuerung.saugen
	an = druck and ziel != 0
	if an:
		if _melde <= 0.0:
			_melde = MELDEN_S
			m.leuchten(ziel, sp.welt.takt.arbeit_mal())
	elif druck and not _vorher and _pause <= 0.0:
		_pause = 0.9
		_wurf = 0.0
		sp.ansicht.schuss()
	if sp.steuerung.schiessen and _pause <= 0.0 and eigene_haengt():
		_pause = 0.6
		sp.ansicht.anim("holen")
		m.kugel_holen()
	_vorher = druck

## Dorthin, wo der Blick auf Wand, Moor oder ins Freie trifft
func wurfziel() -> Vector3:
	var p := sp.auge()
	for k in 48:
		p += sp.blick() * (WEIT / 48.0)
		if Vector2(p.x, p.z).length() > 14.0 or p.y < sp.welt.gelaende.hoehe(p.x, p.z) or p.y > sp.auge().y + 9.0:
			break
	return moor().kugeln.platz(p)
