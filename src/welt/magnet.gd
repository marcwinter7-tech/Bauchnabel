class_name Magnet
extends RefCounted
## Magnet: linke Taste halten. Das Metall im Haufen steht auf, zittert und löst sich Schub für Schub, alles Lose fliegt in den Schwarm.
## Rechte Taste wirft den Schwarm. Greifstrahl: ein Riesending als Abrissbirne. Magnetsturm: der Schwarm kreist um einen und schmirgelt.

const SAMMEL_S := 0.12                # so oft wird nach losem Metall gesucht
const JE_MAL := 4                     # so viele Teile stehen dabei höchstens auf
const STREIFT := 2.6                  # so weit nimmt der Schwarm im Vorbeilaufen mit
const WURF_S := 0.18                  # so lange holt die Animation aus

var sp: Spieler
var an := false
var anlauf := 0.0                     # 0 bis 1, Brummen
var ziel := -1                        # Nummer des Haufens
var _steht := 0.0                     # so lange zieht er schon an diesem Haufen
var _puffer := 0.0
var _uhr := 0.0
var _sammel_uhr := 0.0
var _wurf := -1.0
var _taste := false

func _init(s: Spieler) -> void:
	sp = s

func schwarm() -> Schwarm:
	return sp.welt.schichtwelt.schwarm if sp.welt.schichtwelt else null

func art() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "magnet")

func stuermt() -> bool:
	return an and art() == "magnetsturm"

## Alle Haufen, die der Sturm gerade streift
func _im_sturm(sw: Schichtwelt) -> PackedInt32Array:
	var l := PackedInt32Array()
	var r := float(Fundgrube.zahlen(Spiel.bal)["magnetsturm"]["radius_m"])
	for k in sw.brocken.liste.size():
		var b := sw.brocken.liste[k]
		if b.frei and sw.brocken.ort(k).distance_to(sp.ort + Vector3.UP) < r + sw.brocken.groesse(b) * 0.8:
			l.append(k)
	return l

func _stuermen(sw: Schichtwelt, dt: float) -> void:
	var ziele := _im_sturm(sw)
	ziel = ziele[0] if not ziele.is_empty() else -1
	if ziele.is_empty():
		_puffer = 0.0
		return
	for k in ziele:
		sw.brocken.zieht_an(k, sp.ort)
	sp.wackeln(0.05)
	_puffer += _kraft() * dt
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.12
		for k in ziele:
			sw.arbeit_melden(k, _puffer / ziele.size(), _puffer / ziele.size() / 0.12)
		_puffer = 0.0
		var o := sw.brocken.ort(ziele[randi() % ziele.size()])
		sp.welt.effekte.zeigen("funken", o.lerp(sp.ort + Vector3.UP, 0.4))

func _kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	var s := schwarm()
	var dran := sp.werkzeug == "magnet" and s != null
	an = dran and sp.steuerung.saugen and _wurf < 0.0
	var vorher := anlauf
	anlauf = move_toward(anlauf, 1.0 if an else 0.0, dt / (0.3 if an else 0.45))
	if vorher > 0.0 or anlauf > 0.0:
		Klang.schleife("magnet_summt", anlauf * 0.8, 0.85 + 0.2 * anlauf + (0.06 if ziel >= 0 else 0.0))
		Klang.schleife("sturm_schmirgelt", anlauf if ziel >= 0 and art() == "magnetsturm" else 0.0)
		Look.magnet_setzen(sp.muendung()["ort"] if anlauf > 0.0 else Vector3(0, -999, 0))
	if sw and sw.birne and (not dran or art() != "greifstrahl"):
		sw.birne.schwingen(dt, false, -1, 0.0)
	if not dran:
		ziel = -1
		_steht = 0.0
		_wurf = -1.0
		return
	_werfen(s, dt)
	var weite := float(Fundgrube.zahlen(Spiel.bal)["magnet"]["reichweite_m"])
	var neu := sw.brocken.im_blick(sp.auge(), sp.blick(), weite)
	if stuermt():
		_sammeln(s, dt, weite)
		_stuermen(sw, dt)
		return
	if neu != ziel:
		ziel = neu
		_steht = 0.0
	_sammeln(s, dt, weite)
	if art() == "greifstrahl":
		if ziel >= 0:
			sw.brocken.zieht_an(ziel, sp.ort)
		sw.birne.schwingen(dt, an, ziel, _kraft())
		return
	if not an or ziel < 0:
		_steht = 0.0
		return
	sw.brocken.zieht_an(ziel, sp.ort)
	_steht += dt
	if _steht < float(Fundgrube.zahlen(Spiel.bal)["magnet"]["aufrichten_s"]):
		return
	sp.wackeln(0.05)
	_puffer += _kraft() * dt
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.1
		sw.arbeit_melden(ziel, _puffer, _puffer / 0.1)
		_puffer = 0.0

## Loses Metall im Kegel vor dem Magneten, und was man beim Laufen streift.
func _sammeln(s: Schwarm, dt: float, weite: float) -> void:
	_sammel_uhr -= dt
	var da := s.von(sp.id).size()
	if _sammel_uhr > 0.0 or da >= Schwarm.hoechstens() or (not an and da == 0) or _wurf >= 0.0:
		return
	_sammel_uhr = SAMMEL_S
	var feld := sp.welt.fusselfeld
	var funde := feld.im_kegel(sp.auge(), sp.blick(), weite, 0.82, STREIFT) if an else feld.im_kegel(sp.ort + Vector3.UP * 0.6, sp.blick(), STREIFT, -1.0)
	var nummern := PackedInt64Array()
	for i in funde:
		if nummern.size() >= mini(JE_MAL, Schwarm.hoechstens() - da):
			break
		if feld.metall(i) and (an or feld._z[i] != Fusselfeld.Z.DECKE):
			nummern.append(feld.kennung(i))
	s.anfragen(nummern)

func _werfen(s: Schwarm, dt: float) -> void:
	var gedrueckt := sp.steuerung.schiessen
	if gedrueckt and not _taste and _wurf < 0.0 and not s.von(sp.id).is_empty():
		_wurf = 0.0
		sp.ansicht.schuss()
	_taste = gedrueckt
	if _wurf < 0.0:
		return
	var vorher := _wurf
	_wurf += dt
	if vorher < WURF_S and _wurf >= WURF_S:
		s.werfen()
		sp.ansicht.rueckstoss(Vector3(0, 0.3, -1.6))
		sp.wackeln(0.35)
	if _wurf > 0.45:
		_wurf = -1.0
