class_name Harke
extends RefCounted
## Fusselharke: linke Taste halten, einhaken, rückwärts laufen. Löst große Brocken Schub für Schub.

signal eingehakt(ort: Vector3)
signal losgelassen

const REICHWEITE := 5.0

var sp: Spieler
var an := false
var ziel := -1                    # Nummer des Brockens
var _puffer := 0.0
var _uhr := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	if sp.werkzeug != "harke" or sw == null or not sp.steuerung.saugen:
		if an:
			an = false
			losgelassen.emit()
		ziel = sw.brocken.im_blick(sp.auge(), sp.blick(), REICHWEITE) if sp.werkzeug == "harke" and sw else -1
		return
	if not an or ziel < 0 or not sw.brocken.liste[ziel].frei or sp.ort.distance_to(sw.brocken.ort(ziel)) > REICHWEITE + 5.0:
		var neu := sw.brocken.im_blick(sp.auge(), sp.blick(), REICHWEITE)
		if neu < 0:
			ziel = -1
			if an:
				an = false
				losgelassen.emit()
			return
		if neu != ziel or not an:
			ziel = neu
			an = true
			eingehakt.emit(sw.brocken.ort(ziel))
	# Wer sich mit dem Körper dagegenstemmt, löst schneller
	var hilfe := 1.25 if sp.steuerung.laufen.y < -0.1 else 1.0
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * hilfe
	_puffer += kraft * dt
	_uhr -= dt
	sw.brocken.zieht_an(ziel, sp.ort)
	if _uhr <= 0.0:
		_uhr = 0.1
		sw.arbeit_melden(ziel, _puffer, kraft)
		_puffer = 0.0
