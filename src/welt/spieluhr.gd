class_name Spieluhr
extends RefCounted
## Gegenmelodie: linke Taste halten kurbelt, und der Ohrwurm kriecht rückwärts dorthin, wohin man schaut.
## Schlecht gezielt kostet nie etwas: Berührt er nichts, geht die Kraft in die nächste Wabe (siehe wurmhoehle.gd).

const MELDEN_S := 0.25
const DREHT_JE_S := 1.1               # Umdrehungen der Kurbel
const FANG_M := 3.2                   # so nah am Blickpunkt zieht eine Wabe das Ziel an sich

var sp: Spieler
var an := false
var ziel := Vector3.INF               # Punkt in der Höhle
var wabe := -1                        # darauf zielt man
var _puffer := 0.0
var _melde := 0.0

func _init(s: Spieler) -> void:
	sp = s

func hoehle() -> Wurmhoehle:
	return sp.welt.schichtwelt.wurmhoehle if sp.welt.schichtwelt else null

func schritt(dt: float) -> void:
	var h := hoehle()
	var dran := sp.werkzeug == "spieluhr" and h != null and sp.im_nabel() and h.kurbelbar()
	var hielt := an
	an = dran and sp.steuerung.saugen
	wabe = -1
	ziel = Vector3.INF
	if dran:
		ziel = zielpunkt()
		wabe = _wabe_bei(ziel)
		if wabe >= 0:
			ziel = h.waben.ort(wabe)
	Klang.schleife("kurbel", 0.8 if an else 0.0, sp.welt.takt.arbeit_mal())
	if an:
		_puffer += dt
	_melde -= dt
	if _melde <= 0.0 and _puffer > 0.0 or hielt and not an and _puffer > 0.0:
		_melde = MELDEN_S
		h.kurbeln_melden(ziel, _puffer, sp.welt.takt.arbeit_mal())
		_puffer = 0.0

func _wabe_bei(p: Vector3) -> int:
	var w := hoehle().waben
	var best := FANG_M
	var aus := -1
	for k in w.liste.size():
		if w.steht(k) and w.ort(k).distance_to(p) < best:
			best = w.ort(k).distance_to(p)
			aus = k
	return aus

## Wo der Blick auf Boden, Wand oder Säule trifft
func zielpunkt() -> Vector3:
	var p := sp.auge()
	var g := sp.welt.gelaende
	for k in 80:
		var neu := p + sp.blick() * 0.5
		var weit := Vector2(neu.x, neu.z).length()
		if weit > 16.8 or weit < Ohrwurm.SAEULE_R + 0.2 or neu.y < g.hoehe(neu.x, neu.z) or neu.y > sp.auge().y + 14.0:
			break
		p = neu
	return p
