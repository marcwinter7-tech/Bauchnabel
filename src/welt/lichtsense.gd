class_name Lichtsense
extends RefCounted
## Umbau aus Rasierer und Laserpointer: linke Taste halten und 4 s laden, dann mäht ein breiter Lichtstreifen alles auf Kniehöhe.
## Eine Sekunde lang steht noch alles, dann rutscht es.

const TREFFER_S := 0.20               # hier schneidet die Animation
const MINDESTENS := 0.2
const WEIT_M := 13.0

var sp: Spieler
var ladung := 0.0                     # 0 bis 1
var gemaeht := 0
var _schwung := -1.0
var _wucht := 0.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Salzkristalle.zahlen(Spiel.bal)["umbau"]

func laedt() -> bool:
	return ladung > 0.0 and _schwung < 0.0

func schritt(dt: float) -> void:
	var dran := sp.werkzeug == "lichtsense"
	if _schwung >= 0.0:
		var war := _schwung
		_schwung += dt
		if war < TREFFER_S and _schwung >= TREFFER_S:
			_maehen()
		if _schwung > 0.65:
			_schwung = -1.0
	elif dran and sp.steuerung.saugen:
		if ladung == 0.0:
			Klang.spiele_flach("sense_laedt")
		ladung = minf(1.0, ladung + dt / float(zahlen()["laden_s"]))
		sp.wackeln(0.03 * ladung)
		if ladung >= 1.0:
			_ausholen()
	elif ladung > 0.0:
		if ladung >= MINDESTENS and dran:
			_ausholen()
		else:
			ladung = 0.0

func _ausholen() -> void:
	_wucht = ladung
	ladung = 0.0
	_schwung = 0.0
	sp.ansicht.zuschlagen("schwung")

func _maehen() -> void:
	gemaeht += 1
	sp.wackeln(0.4 * _wucht)
	sp.ansicht.rueckstoss(Vector3(1.4, 0, 0.6) * _wucht, Vector3(0, -1.2, 0.8) * _wucht)
	Klang.spiele_flach("sense")
	var sw := sp.welt.schichtwelt
	if sw == null or not sp.im_nabel():
		return
	var hin := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	sw.maehen.rpc(sp.ort, hin, _wucht)
	var breit := float(zahlen()["breite_m"])
	var ziele := []
	for k in sw.brocken.liste.size():
		var b := sw.brocken.liste[k]
		if b.frei and b.rest > 0.0 and Salzkristalle.im_streifen(sw.brocken.ort(k), sp.ort, hin, WEIT_M, breit, sw.brocken.groesse(b) * 0.5):
			ziele.append(k)
	sw.auf_alle(ziele, Lichtwerk.kraft_von(Spiel.profil) * float(zahlen()["laden_s"]) * float(zahlen()["kraft_mal"]) * _wucht, 1.0)
