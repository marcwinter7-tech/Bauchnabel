class_name RockoWahl
extends BildAndenken
## Bild 6: Die Wahl, ohne Zeitdruck. Die Küche ist dunkel, nur die Lampe über dem Herd brennt noch, und Rocko schläft mit dem Kopf
## auf dem Tisch. Regeln und Umbaubank wie bei Bruno. Der Wurm kommt auch dann mit, wenn ihn niemand wählt.

func _von() -> String:
	return "Rocko"

## Ganz vorn am Nabelrand: Hinter dem Kissen sieht man in die dunkle Küche.
func _wo() -> Vector2:
	return Vector2(0.3, 22.6)

func _vorn() -> float:
	return 0.0

func _abstand() -> float:
	return 2.5

func _raum() -> void:
	var a: Ausguck = f.ausguck_holen()
	a.rundbild("muttis_kueche_herd")
	a.jacke(0.62)
	a.licht(0.45, Color("ffb765"))
	a.helligkeit(1.0)
	f.blende.farbe(Color("0c0806"), 0.0, 2.0)
	f.ton["kueche"] = [0.8, 1.0]
	f.ton["atem"] = [0.7, 0.8]
	f.glas_holen().visible = false

func _dinge_holen() -> void:
	kissen = WurmPlatzhalter.holen("andenken_2")
	for n: String in ["Andenken_plektrum", "Andenken_glas", "Andenken_plakat"]:
		_dinge.append(kissen.find_child(n, true, false) as Node3D)
	welt.haarfeld.raeumen(Vector3(_wo().x, 0, _wo().y), 3.6)
	var wurm := Wurmfigur.new()
	_dinge[1].find_child("Wurm", true, false).add_child(wurm)
	wurm.gross = Wurmglas.WURM
	wurm.miene = "schlafen"
	wurm.legen(Wurmfigur.rolle_legen(0.19, 0.14), 0.016)

func _begruessen() -> void:
	f.hinweis("Rocko schläft. Jemand hat ihm eine Decke umgelegt. Eins davon dürft ihr behalten.")

func schritt(dt: float) -> void:
	super(dt)
	welt.gelaende.luft = 0.10 * sin(f.t * TAU / 5.2)
	if int(f.t / 5.2) != int(f.vorher / 5.2) and int(f.t / 5.2) % 2 == 1:
		Klang.spiele_flach("rocko_schnarcht_%d" % (int(f.t / 5.2) % 3), 0.9, 0.35)

func enden() -> void:
	super()
	welt.gelaende.luft = 0.0
	f.glas.visible = true
