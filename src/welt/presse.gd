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
		fortschritt = 0.0
		_gesperrt = true
		var n := sp.tank.pressen(hoechste, float(f["stueck_je_stufe"]), float(f["wert_faktor"]))
		var stufe := 0
		for t in sp.tank.inhalt:
			stufe = maxi(stufe, Tank.stufe_von(t["art"]))
		fertig.emit(n, stufe)
