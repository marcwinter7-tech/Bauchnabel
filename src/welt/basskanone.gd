class_name Basskanone
extends RefCounted
## Basskanone und ihr Umbau, die Donnerwolke. Linke Taste halten: Die Membran zieht sich zurück, höchstens vier Schläge lang.
## Loslassen: WUMM. Kurz und lang ist gleich viel wert, denn gezählt wird die Zeit. Rechte Taste: Monitorboxen (Rückkopplung).

const MINDESTENS_S := 0.10
const RUECKSTOSS_S := 0.09            # so lange bremst der Boden den Rückstoß, siehe Spieler._laufen

var sp: Spieler
var an := false
var ladung := 0.0                     # Sekunden Arbeit in der Membran
var schuesse := 0
var treffer := 0                      # davon auf dem Schlag
var _alter_schlag := 0
var _rechts := false
var _pause := 0.0

func _init(s: Spieler) -> void:
	sp = s

static func in_der_hand(s: Spieler) -> bool:
	return s.werkzeug in ["basskanone", "donnerwolke"]

func voll_s() -> float:
	return Boxengraben.voll_s(Spiel.bal, Klang.takt.schlag_s() if Klang.takt.laeuft() else 0.46875)

## 0 bis 1, für Hände, Fadenkreuz und Klang
func geladen() -> float:
	return clampf(ladung / voll_s(), 0.0, 1.0)

func schritt(dt: float) -> void:
	_pause = maxf(0.0, _pause - dt)
	var sw := sp.welt.schichtwelt
	var dran := in_der_hand(sp) and sw != null and sp.im_nabel() and not (sw.graben and sw.graben.aufelf.laeuft())
	var hielt := an
	an = dran and sp.steuerung.saugen
	var nr := floori(Klang.takt.schlag())
	Klang.schleife("kanone_laedt", (0.35 + 0.65 * geladen()) if an else 0.0, 0.8 + 0.45 * geladen())
	if not dran:
		ladung = 0.0
		_rechts = sp.steuerung.schiessen
		return
	if an:
		ladung = minf(voll_s(), ladung + dt)
		sp.wackeln(0.10 * geladen())
		if ladung >= voll_s() * 0.97 and nr != _alter_schlag: # wer einfach gedrückt hält, schießt von selbst weiter
			_los(false)
	elif hielt and ladung >= MINDESTENS_S:
		_los(true)
	elif not an:
		ladung = 0.0
	_alter_schlag = nr
	if sp.steuerung.schiessen and not _rechts and Spiel.frei("rueckkopplung"):
		sw.druck.boxen.hinstellen(sp)
	_rechts = sp.steuerung.schiessen

func _los(selbst: bool) -> void:
	var sw := sp.welt.schichtwelt
	var wie := sp.welt.takt.schlagen() if selbst else 0
	var voll := geladen()
	var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
	var luft := Klang.takt.laeuft() and Boxengraben.in_der_luft(Spiel.bal, Klang.takt.phase(), Klang.takt.schlag_s())
	sw.druck.schiessen(sp.muendung()["ort"], sp.blick(), ladung * kraft * sp.welt.takt.schlag_mal(wie), voll, luft, sp.werkzeug == "donnerwolke")
	schuesse += 1
	treffer += int(wie > 0)
	ladung = 0.0
	sp.ansicht.zuschlagen("los")
	sp.ansicht.rueckstoss(Vector3(0, 0.7, 2.6) * (0.4 + 0.6 * voll), Vector3(1.6 * voll, 0.2, 0))
	sp.wackeln(0.25 + 0.55 * voll)
	sp.kopfstoss(Vector3(0, 0.5, 1.6) * voll)
	var hinten := -(sp.blick() * Vector3(1, 0, 1)).normalized()
	var weit := float(Boxengraben.zahlen(Spiel.bal)["kanone"]["rueckstoss_m"]) * voll
	if sp.am_boden and not sp.sitzt and sw.druck.darf_schieben(sp, hinten, weit + 0.3):
		sp.tempo += hinten * weit / RUECKSTOSS_S
