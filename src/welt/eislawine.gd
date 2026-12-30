class_name Eislawine
extends RefCounted
## Umbau aus Schaumkanone und Frostsprüher: linke Taste halten. Nach kurzem Anlauf rauscht Schaum 16 m weit den Hang
## hinunter und gefriert im Rutschen. Alles in der Bahn wird gelöst und mitgenommen, zurück bleibt eine Eisbahn.

const ANLAUF_S := 0.6
const TAKT_S := 0.15
const NEU_AB_M := 2.2                 # so weit muss man sich bewegen, bis eine neue Bahn entsteht
const NEU_AB_GRAD := 14.0
const TREIBT_M_S := 9.0

var sp: Spieler
var an := false                       # Schaum läuft
var anlauf := 0.0
var trifft := 0                       # so viele Brocken liegen gerade in der Bahn
var _uhr := 0.0
var _puffer := 0.0
var _bahn_uhr := 0.0
var _letzte := Vector3.INF
var _letzte_gier := 0.0

func _init(s: Spieler) -> void:
	sp = s

func zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["umbau"]

func kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * float(zahlen()["kraft_mal"])

func schritt(dt: float) -> void:
	var haelt := sp.werkzeug == "eislawine" and sp.steuerung.saugen and sp.welt.schichtwelt != null and sp.im_nabel()
	if sp.werkzeug == "eislawine" and sp.steuerung.saugen and not haelt and sp.steuerung.benutzen_neu:
		sp.welt.hinweis.emit("Die Eislawine braucht einen Hang im Nabel.")
	anlauf = minf(ANLAUF_S, anlauf + dt) if haelt else 0.0
	var war := an
	an = anlauf >= ANLAUF_S
	if haelt and not war and an:
		sp.ansicht.rueckstoss(Vector3(0, 0.5, 2.2), Vector3(1.3, 0, 0))
		sp.wackeln(0.4)
	if war and not an:
		Klang.spiele("eislawine_stopp", sp.ort)
	if not an:
		trifft = 0
		return
	_bahn_legen(dt)
	_puffer += kraft() * dt
	_uhr -= dt
	if _uhr > 0.0:
		return
	_uhr = TAKT_S
	_mitnehmen()
	var ziele := _in_der_bahn()
	trifft = ziele.size()
	if ziele.is_empty():
		_puffer = 0.0
		return
	var sw := sp.welt.schichtwelt
	if sw.hoehle:
		var kl := sw.brocken as Klumpen
		sw.frieren_melden(ziele, _puffer, _puffer / TAKT_S)
		for k in ziele: # die Lawine schiebt nach: Was Glas ist, zerspringt gleich
			if kl.gefroren(k):
				sw.schlag_melden(k)
	else:
		for k in ziele:
			sw.arbeit_melden(k, _puffer / ziele.size(), _puffer / ziele.size() / TAKT_S)
	_puffer = 0.0

func _hin() -> Vector3:
	return Vector3(-sin(sp.gier), 0, -cos(sp.gier))

func _in_der_bahn() -> PackedInt32Array:
	var aus := PackedInt32Array()
	var b := sp.welt.schichtwelt.brocken
	var hin := _hin()
	var breit := float(zahlen()["bahn_breite_m"]) * 0.5
	for k in b.liste.size():
		if not b.liste[k].frei:
			continue
		var o := b.ort(k)
		var d := o - sp.ort
		var g := b.groesse(b.liste[k])
		var vorn := d.dot(hin)
		if vorn < -0.5 or vorn > float(zahlen()["bahn_laenge_m"]) + g * 0.5 or absf(d.dot(hin.cross(Vector3.UP))) > breit + g * 0.6:
			continue
		if o.y - g > sp.welt.gelaende.hoehe(o.x, o.z) + 2.5: # hängt höher, als der Schaum reicht
			continue
		aus.append(k)
	return aus

## Loses rutscht auf der Lawine mit bis ans Ende der Bahn.
func _mitnehmen() -> void:
	var feld := sp.welt.fusselfeld
	var hin := _hin()
	var weit := float(zahlen()["bahn_laenge_m"])
	var breit := float(zahlen()["bahn_breite_m"]) * 0.5
	var n := 0
	for i in feld.im_kegel(sp.ort + hin * weit * 0.5, Vector3.UP, weit * 0.55, -1.0, weit):
		var d := feld.ort_von(i) - sp.ort
		var vorn := d.dot(hin)
		if vorn < 0.0 or vorn > weit - 1.5 or absf(d.dot(hin.cross(Vector3.UP))) > breit:
			continue
		n += 1
		if n > 60:
			return
		feld.zupfen(i, hin * maxf(0.0, TREIBT_M_S - feld.tempo_von(i).dot(hin)) * 0.45 + Vector3.UP * randf_range(0.2, 1.0))

func _bahn_legen(dt: float) -> void:
	_bahn_uhr -= dt
	var gedreht := absf(rad_to_deg(wrapf(sp.gier - _letzte_gier, -PI, PI)))
	if _bahn_uhr > 0.0 and _letzte.distance_to(sp.ort) < NEU_AB_M and gedreht < NEU_AB_GRAD:
		return
	_bahn_uhr = 1.0
	_letzte = sp.ort
	_letzte_gier = sp.gier
	sp.welt.schichtwelt.eisbahn_legen.rpc(sp.ort, sp.gier)
