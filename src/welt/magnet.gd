class_name Magnet
extends RefCounted
## Magnet: linke Taste halten. Das Metall im Haufen steht auf, zittert und löst sich Schub für Schub, alles Lose fliegt in den Schwarm.
## Rechte Taste wirft den Schwarm.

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

func schritt(dt: float) -> void:
	var sw := sp.welt.schichtwelt
	var s := schwarm()
	var dran := sp.werkzeug == "magnet" and s != null
	an = dran and sp.steuerung.saugen and _wurf < 0.0
	var vorher := anlauf
	anlauf = move_toward(anlauf, 1.0 if an else 0.0, dt / (0.3 if an else 0.45))
	if vorher > 0.0 or anlauf > 0.0:
		Klang.schleife("magnet_summt", anlauf * 0.8, 0.85 + 0.2 * anlauf + (0.06 if ziel >= 0 else 0.0))
		Look.magnet_setzen(sp.muendung()["ort"] if anlauf > 0.0 else Vector3(0, -999, 0))
	if not dran:
		ziel = -1
		_steht = 0.0
		_wurf = -1.0
		return
	_werfen(s, dt)
	var weite := float(Fundgrube.zahlen(Spiel.bal)["magnet"]["reichweite_m"])
	var neu := sw.brocken.im_blick(sp.auge(), sp.blick(), weite)
	if neu != ziel:
		ziel = neu
		_steht = 0.0
	_sammeln(s, dt, weite)
	if not an or ziel < 0:
		_steht = 0.0
		return
	sw.brocken.zieht_an(ziel, sp.ort)
	_steht += dt
	if _steht < float(Fundgrube.zahlen(Spiel.bal)["magnet"]["aufrichten_s"]):
		return
	sp.wackeln(0.05)
	_puffer += Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * dt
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
