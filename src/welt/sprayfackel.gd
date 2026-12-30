class_name Sprayfackel
extends RefCounted
## Haarspray-Fackel: linke Taste halten, eine neun Meter lange, pinke Flamme. Sie springt auf die Nachbarhaare über.
## Wer zu nah steht, hat Ruß im Visier. Selbst schuld.

const TAKT_S := 0.15
const ZU_NAH := 2.1
const RUSS_NACH_S := 1.4

var sp: Spieler
var an := false
var ziel := -1
var flamme: Froststrahl
var _uhr := 0.0
var _puffer := 0.0
var _nah := 0.0
var _russ := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	var w := sp.welt.schichtwelt.brocken as Stachelwald if sp.welt.schichtwelt else null
	var dran := sp.werkzeug == "sprayfackel" and w != null
	var war := an
	an = dran and sp.steuerung.saugen
	if an != war:
		Klang.spiele_flach("spray_schuettelt" if an else "spray_aus", 1.0, 0.6)
	Klang.schleife("spray_flamme", 1.0 if an else 0.0)
	_flamme_zeigen()
	_russ = maxf(0.0, _russ - dt)
	var weit := float(Haarspray.zahlen(Spiel.bal)["fackel"]["reichweite_m"])
	ziel = w.im_blick(sp.auge(), sp.blick(), weit) if dran else -1
	if not an:
		_nah = 0.0
		return
	_puffer += Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * dt * sp.welt.takt.arbeit_mal()
	_uhr -= dt
	if _uhr <= 0.0:
		if ziel >= 0:
			sp.welt.schichtwelt.haarspray.feuer_melden(ziel, _puffer)
		_uhr = TAKT_S
		_puffer = 0.0
	var da := ziel >= 0 and Vector2(w.liste[ziel].x - sp.ort.x, w.liste[ziel].z - sp.ort.z).length() < ZU_NAH
	_nah = _nah + dt if da else 0.0
	if _nah > RUSS_NACH_S and _russ <= 0.0:
		_russ = Russblende.DAUER + 20.0
		sp.welt.verrusst.emit()

func _flamme_zeigen() -> void:
	if flamme == null:
		if not an:
			return
		flamme = Froststrahl.new()
		flamme.zur_flamme()
		sp.welt.add_child(flamme)
	var m := sp.muendung()
	var o: Vector3 = m["ort"]
	flamme.zeigen(an, o + Vector3.UP * sp.welt.gelaende.versatz(o.x, o.z), sp.blick(), "sprayflamme")
