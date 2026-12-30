class_name Presse
extends RefCounted
## Handpresse: Taste halten, der Tankinhalt wird zu Knäueln. Lässt man los oder schießt man, passiert nichts.

signal fertig(stueck: int, stufe: int)
signal zu_wenig

var sp: Spieler
var fortschritt := 0.0            # 0 bis 1
var _gesperrt := false            # erst loslassen, dann noch einmal

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	var f: Dictionary = Spiel.bal.roh["fusion"]
	var hoechste := int(Spiel.wert("fusionsstufe"))
	if Spiel.frei("selbstpresser") and hoechste > 0:
		_von_selbst(dt, f, hoechste)
		return
	if not sp.steuerung.pressen or hoechste < 1 or sp.steuerung.schiessen:
		fortschritt = move_toward(fortschritt, 0.0, dt * 4.0)
		_gesperrt = _gesperrt and sp.steuerung.pressen
		return
	if _gesperrt:
		return
	if sp.tank.pressbar(hoechste, float(f["stueck_je_stufe"])) < 1:
		_gesperrt = true
		zu_wenig.emit()
		return
	fortschritt += dt / float(f["press_s"])
	if fortschritt >= 1.0:
		_gesperrt = true
		_druecken(f, hoechste)

## Selbstpresser: Er presst nebenher, während man saugt. F presst sofort.
func _von_selbst(dt: float, f: Dictionary, hoechste: int) -> void:
	_gesperrt = _gesperrt and sp.steuerung.pressen
	if sp.tank.pressbar(hoechste, float(f["stueck_je_stufe"])) < 1:
		fortschritt = 0.0
		if sp.steuerung.pressen and not _gesperrt:
			_gesperrt = true
			zu_wenig.emit()
		return
	if sp.steuerung.schiessen and not sp.steuerung.pressen:
		return # nicht mitten in der Salve
	fortschritt += dt / float(f["press_s"])
	if fortschritt >= 1.0 or (sp.steuerung.pressen and not _gesperrt):
		_gesperrt = sp.steuerung.pressen
		_druecken(f, hoechste)

func _druecken(f: Dictionary, hoechste: int) -> void:
	fortschritt = 0.0
	var n := sp.tank.pressen(hoechste, float(f["stueck_je_stufe"]), float(f["wert_faktor"]))
	var stufe := 0
	for t in sp.tank.inhalt:
		stufe = maxi(stufe, Tank.stufe_von(t["art"]))
	fertig.emit(n, stufe)
