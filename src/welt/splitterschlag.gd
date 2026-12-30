class_name Splitterschlag
extends RefCounted
## Umbau aus Presslufthammer und Frostsprüher: linke Taste halten und 4 s laden, dann ein einziger Schlag.
## Alles in 6 m Umkreis gefriert und zerspringt. Früher loslassen schlägt schwächer zu.

const TREFFER_S := 0.16               # so lange holt die Animation aus
const MINDESTENS := 0.15              # darunter zählt es als vertippt
const VORN_M := 3.0

var sp: Spieler
var ladung := 0.0                     # 0 bis 1
var _schlag := -1.0
var _wucht := 0.0
var _voll := false
var _rinne := 0.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Fundgrube.zahlen(Spiel.bal)["umbau"]

func laedt() -> bool:
	return ladung > 0.0 and _schlag < 0.0

func schritt(dt: float) -> void:
	var dran := sp.werkzeug == "splitterschlag"
	if _schlag >= 0.0:
		var war := _schlag
		_schlag += dt
		if war < TREFFER_S and _schlag >= TREFFER_S:
			_treffen()
		if _schlag > 0.45:
			_schlag = -1.0
		return
	if dran and sp.steuerung.saugen:
		if ladung == 0.0:
			Klang.spiele("frost_start", sp.auge(), 0.8)
		ladung = minf(1.0, ladung + dt / float(zahlen()["laden_s"]))
		sp.wackeln(0.02 + 0.1 * ladung)
		_rinne -= dt
		if _rinne <= 0.0:
			_rinne = lerpf(0.35, 0.1, ladung)
			sp.welt.effekte.zeigen("eisstaub", sp.muendung()["ort"])
		if ladung >= 1.0 and not _voll:
			_voll = true
			Klang.spiele("frost_voll", sp.auge())
			_ausholen() # voll geladen schlägt er von selbst zu
	elif ladung > 0.0:
		if ladung >= MINDESTENS and dran:
			_ausholen()
		else:
			ladung = 0.0

func _ausholen() -> void:
	_wucht = ladung
	ladung = 0.0
	_voll = false
	_schlag = 0.0
	sp.ansicht.zuschlagen()

func _treffen() -> void:
	var sw := sp.welt.schichtwelt
	var vorn := Vector3(-sin(sp.gier), 0, -cos(sp.gier))
	var o := sp.ort + vorn * VORN_M
	o.y = sp.welt.gelaende.hoehe(o.x, o.z)
	sp.tempo += Vector3.UP * 3.5 * _wucht - vorn * 2.0 * _wucht
	sp.wackeln(0.5 + 0.7 * _wucht)
	sp.ansicht.rueckstoss(Vector3(0, 0.8, 2.6) * _wucht, Vector3(1.6, 0, 0) * _wucht)
	if sw == null or not sp.im_nabel():
		Klang.spiele("splitterschlag", o)
		return
	sw.splittern.rpc(o, _wucht)
	var weit := float(zahlen()["radius_m"])
	var ziele := PackedInt32Array()
	for k in sw.brocken.liste.size():
		var b := sw.brocken.liste[k]
		if b.frei and sw.brocken.ort(k).distance_to(o) < weit + sw.brocken.groesse(b) * 0.7:
			ziele.append(k)
	if ziele.is_empty():
		return
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(zahlen()["kraft_mal"])
	var arbeit := kraft * float(zahlen()["laden_s"]) * _wucht
	if sw.hoehle:
		sw.frieren_melden(ziele, arbeit, kraft)
		for k in ziele:
			if (sw.brocken as Klumpen).gefroren(k):
				sw.schlag_melden(k)
	else:
		for k in ziele:
			sw.arbeit_melden(k, arbeit / ziele.size(), kraft / ziele.size())
