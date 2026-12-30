class_name Frost
extends RefCounted
## Frostsprüher: linke Taste halten. Eisblumen wandern über den Klumpen, voll gefroren ist er Glas.
## Rechte Taste schnippt einen Eiswürfel hin: Ein Treffer, alles zerspringt.

const TAKT_S := 0.12
const WURF_WEIT := 22.0
const WURF_TEMPO := 30.0

var sp: Spieler
var an := false
var ziel := -1
var gemerkt := 0.0                    # wie voll das Ziel ist, für die Anzeige
var _puffer := 0.0
var _uhr := 0.0
var _wurf_uhr := 0.0

func _init(s: Spieler) -> void:
	sp = s

func art() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "frost")

func _werte() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["frost"]

func weite() -> float:
	return float(_werte()["lanze_reichweite_m"] if art() == "eislanze" else _werte()["reichweite_m"])

func kraft() -> float:
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])

func klumpen() -> Klumpen:
	return sp.welt.schichtwelt.brocken as Klumpen if sp.welt.schichtwelt else null

func schritt(dt: float) -> void:
	_wurf_uhr -= dt
	var kl := klumpen()
	var dran := sp.werkzeug == "frost"
	an = dran and sp.steuerung.saugen
	ziel = kl.im_blick(sp.auge(), sp.blick(), weite()) if dran and kl else -1
	gemerkt = clampf(kl.liste[ziel].arbeit, 0.0, 1.0) if ziel >= 0 else 0.0
	if not dran or kl == null:
		return
	if sp.steuerung.schiessen and _wurf_uhr <= 0.0:
		_schnippen(kl)
	if not an:
		return
	_puffer += kraft() * dt
	_uhr -= dt
	if _uhr > 0.0:
		return
	var ziele := _getroffen(kl)
	if not ziele.is_empty():
		sp.welt.schichtwelt.frieren_melden(ziele, _puffer, _puffer / maxf(TAKT_S - _uhr, 0.001))
	_uhr = TAKT_S
	_puffer = 0.0

func _getroffen(kl: Klumpen) -> PackedInt32Array:
	var aus := PackedInt32Array()
	if art() != "eisnebel":
		if ziel >= 0:
			aus.append(ziel)
		return aus
	var breit := float(_werte()["nebel_breite_m"]) * 0.5
	for k in kl.liste.size():
		if not kl.liste[k].frei or kl.gefroren(k) and k != ziel:
			continue
		var d := kl.ort(k) - sp.auge()
		var vorn := d.dot(sp.blick())
		var g := kl.groesse(kl.liste[k])
		if vorn > 0.0 and d.length() - g < weite() + 1.0 and (d - sp.blick() * vorn).length() - g < breit * clampf(vorn / weite(), 0.25, 1.0):
			aus.append(k)
	return aus

## Wen ein Wurf treffen würde: den gefrorenen Klumpen in Blickrichtung, auch weiter weg als der Strahl reicht.
func glas_im_blick(kl: Klumpen) -> int:
	var bestes := -1
	var note := INF
	for k in kl.liste.size():
		if not kl.gefroren(k):
			continue
		var d := kl.ort(k) - sp.auge()
		var vorn := d.dot(sp.blick())
		var quer := (d - sp.blick() * vorn).length()
		if vorn > 0.0 and vorn < WURF_WEIT and quer < kl.groesse(kl.liste[k]) + 0.8 and quer * 2.0 + vorn * 0.2 < note:
			note = quer * 2.0 + vorn * 0.2
			bestes = k
	return bestes

func _schnippen(kl: Klumpen) -> void:
	var k := glas_im_blick(kl)
	if k < 0:
		return # dann nimmt die rechte Taste wie immer den Sauger
	_wurf_uhr = 0.35
	sp.ansicht.rueckstoss(Vector3(0.1, 0.3, 1.0), Vector3(0.8, 0.2, 0))
	Klang.spiele_flach("eis_wurf")
	var o: Vector3 = sp.muendung()["ort"]
	sp.welt.schichtwelt.hoehle.wurf_zeigen(o, kl.ort(k), kl.ort(k).distance_to(o) / WURF_TEMPO)
	sp.get_tree().create_timer(kl.ort(k).distance_to(o) / WURF_TEMPO, false).timeout.connect(func() -> void:
		if sp.welt.schichtwelt and sp.welt.schichtwelt.hoehle:
			sp.welt.schichtwelt.schlag_melden(k))
