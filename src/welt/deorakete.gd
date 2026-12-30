class_name Deorakete
extends RefCounted
## Deo-Rakete: in der Luft Umschalt halten. Kurzer Schub in Blickrichtung, dahinter eine Wolke aus Blütenduft. Lädt am Boden nach.

const AB_S := 0.12                    # so lange muss man schon in der Luft sein
const DECKE := -71.0                  # aus der Fundgrube fliegt niemand hinaus

var sp: Spieler
var an := false
var fuellung := 1.0
var _taste := false
var _duft := 0.0

func _init(s: Spieler) -> void:
	sp = s

## true = der Schub trägt, die Schwerkraft zählt gerade nicht
func schritt(dt: float) -> bool:
	if not Spiel.frei("deorakete"):
		return false
	var z: Dictionary = Fundgrube.zahlen(Spiel.bal)["deorakete"]
	var neu := sp.steuerung.rutschen and not _taste
	_taste = sp.steuerung.rutschen
	if sp.am_boden:
		fuellung = minf(1.0, fuellung + dt / float(z["laedt_am_boden_s"]))
	if neu and not sp.am_boden and sp._luftzeit > AB_S:
		if fuellung > 0.12:
			an = true
			sp.geschleudert = false
			sp.kopfstoss(Vector3(0, -1.1, 0))
			sp.wackeln(0.3)
		else:
			Klang.spiele_flach("rakete_hustet")
			sp.welt.effekte.zeigen("bluete", sp.ort)
	if an and (not _taste or sp.am_boden or fuellung <= 0.0):
		an = false
		Klang.schleife("rakete_schub", 0.0)
		if fuellung <= 0.0:
			Klang.spiele_flach("rakete_hustet")
	if not an:
		return false
	fuellung = maxf(0.0, fuellung - dt / float(z["brennt_s"]))
	sp.tempo = sp.tempo.lerp(sp.blick() * float(z["schub_m_s"]), 1.0 - exp(-dt * 5.5))
	if sp.im_nabel() and sp.welt.schichtwelt.thema.fundgrube and sp.ort.y > DECKE:
		sp.tempo.y = minf(sp.tempo.y, -1.5)
	sp.wackeln(0.07)
	Klang.schleife("rakete_schub", 0.9, 0.85 + 0.3 * fuellung)
	_duft -= dt
	if _duft <= 0.0:
		_duft = 0.07
		sp.welt.effekte.zeigen("bluete", sp.ort + Vector3.UP * 0.7)
	return true
