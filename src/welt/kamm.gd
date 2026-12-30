class_name Kamm
extends RefCounted
## Scheitelschlag: linke Taste halten holt aus, Loslassen schlägt zu. Genau auf der Vier zerspringt die ganze Reihe.
## Nichts geht verloren: Der Kamm speichert die Arbeit seit dem letzten Schlag, höchstens vier Schläge lang.
## Einfach gedrückt halten schlägt von selbst im Takt, nur ohne Zuschlag und nur auf ein Haar.

const SCHLAG_S := 0.18                # so lange ist der Kamm nach einem Treffer unten

var sp: Spieler
var an := false
var ziel := -1
var ladung := 0.0                     # gespeicherte Arbeit in Sekunden
var schlagpause := 0.0
var _alter_schlag := 0

func _init(s: Spieler) -> void:
	sp = s

func wald() -> Stachelwald:
	return sp.welt.schichtwelt.brocken as Stachelwald if sp.welt.schichtwelt else null

func voll_s() -> float:
	return float(Haarspray.zahlen(Spiel.bal)["kamm"]["speicher_schlaege"]) * (Klang.takt.schlag_s() if Klang.takt.laeuft() else 0.625)

## 0 bis 1, für Hände und Fadenkreuz
func geholt() -> float:
	return clampf(ladung / voll_s(), 0.0, 1.0)

func schritt(dt: float) -> void:
	schlagpause = maxf(0.0, schlagpause - dt)
	var w := wald()
	var dran := sp.werkzeug == "kamm" and w != null
	var hielt := an
	an = dran and sp.steuerung.saugen
	ziel = w.im_blick(sp.auge(), sp.blick(), float(Haarspray.zahlen(Spiel.bal)["kamm"]["reichweite_m"])) if dran else -1
	if not dran:
		ladung = 0.0
		return
	var nr := floori(Klang.takt.schlag())
	if an:
		if not hielt:
			Klang.spiele_flach("kamm_hol")
			sp.ansicht.ausholen()
		ladung = minf(voll_s(), ladung + dt)
		if ladung >= voll_s() * 0.96 and nr != _alter_schlag and ziel >= 0:
			_schlagen(false)
			sp.ansicht.ausholen(0.25)
	elif hielt:
		_schlagen(true)
	_alter_schlag = nr

func _schlagen(selbst: bool) -> void:
	sp.ansicht.zuschlagen()
	schlagpause = SCHLAG_S
	if ziel < 0:
		Klang.spiele_flach("kamm_hol", 1.25, 0.6)
		return
	var hs := sp.welt.schichtwelt.haarspray
	var wie := sp.welt.takt.schlagen() if selbst else 0
	var reihe := selbst and hs.reihe_offen()
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	hs.schlag_melden(ziel, ladung * kraft * sp.welt.takt.schlag_mal(wie), reihe, wie)
	hs.getroffen_zeigen(ziel, reihe, wie)
	sp.ansicht.rueckstoss(Vector3(0.2, 0.5, 1.2) * (0.6 + geholt()), Vector3(0.9, 0.3, 0))
	sp.wackeln(0.12 + 0.2 * geholt() + (0.25 if reihe else 0.0))
	ladung = 0.0
