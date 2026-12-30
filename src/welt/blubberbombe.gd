class_name Blubberbombe
extends RefCounted
## Umbau aus Schaumkanone und Gasballon: linke Taste vier Sekunden halten, dann schweben zwölf Seifenblasen voller Gas los.

const MINDESTENS := 0.15

var sp: Spieler
var ladung := 0.0
var _pause := 0.0

func _init(s: Spieler) -> void:
	sp = s

func schritt(dt: float) -> void:
	_pause = maxf(0.0, _pause - dt)
	var dran := sp.werkzeug == "blubberbombe"
	if dran and sp.steuerung.saugen and _pause <= 0.0:
		ladung = minf(1.0, ladung + dt / float(Pupsschlote.zahlen(Spiel.bal)["umbau"]["laden_s"]))
		if ladung >= 1.0:
			_los()
	elif ladung > 0.0:
		if dran and ladung >= MINDESTENS:
			_los()
		ladung = 0.0

func laedt() -> bool:
	return ladung > 0.0

func _los() -> void:
	var z: Dictionary = Pupsschlote.zahlen(Spiel.bal)["umbau"]
	var arbeit := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(z["kraft_mal"]) * float(z["laden_s"]) * ladung
	ladung = 0.0
	_pause = 0.5
	sp.ansicht.anim("los")
	sp.ansicht.rueckstoss(Vector3(0, 0.5, 1.8), Vector3(1.0, 0, 0))
	if sp.welt.schichtwelt == null or not sp.im_nabel():
		Klang.spiele_flach("ui_nein")
		return
	Klang.spiele_flach("blase_plopp", 0.8)
	sp.welt.schichtwelt.blasen.blubbern(sp.muendung()["ort"], sp.blick(), arbeit)
