class_name Stimmgabel
extends RefCounted
## Stimmgabel und ihr Umbau, das Klangprisma: linke Taste halten, die Zinken liegen am Metall, und der Rost beginnt zu tanzen.
## In einem Schwingungsbauch hilft der ganze Ring mit, daneben geht alles in eine Platte. Verteilt wird beim Gastgeber (piercingring.gd).

const MELDEN_S := 0.15

var sp: Spieler
var an := false
var ziel := -1                        # Platte oder Fels
var bauch := -1                       # in diesem Bauch angesetzt, -1 = daneben
var ton := 0.0                        # schwillt in den ersten zwei Sekunden an, nur zu hören und zu sehen
var _offen := 0.0                     # Arbeit seit der letzten Meldung
var _uhr := 0.0

func _init(s: Spieler) -> void:
	sp = s

func ring() -> Piercingring:
	return sp.welt.schichtwelt.piercing if sp.welt.schichtwelt else null

static func art_von(profil: String) -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, profil, "ton")

func reichweite() -> float:
	return float(Piercing.zahlen(Spiel.bal)["hoher_ton"]["radius_m"]) if art_von(Spiel.profil) == "hoher_ton" else float(Piercing.zahlen(Spiel.bal)["gabel"]["reichweite_m"])

func schritt(dt: float) -> void:
	var r := ring()
	var dran := sp.werkzeug in ["stimmgabel", "klangprisma"] and r != null and not r.laeuten.laeuft()
	var hoch := art_von(Spiel.profil) == "hoher_ton"
	ziel = r.rost.im_blick_durch(sp.auge(), sp.blick(), reichweite(), hoch) if dran else -1
	var hielt := an
	an = dran and sp.steuerung.saugen and (ziel >= 0 or r.ereignisse.falsch() or art_von(Spiel.profil) == "tiefer_ton")
	if an and not hielt:
		Klang.spiele_flach("gabel_pling")
		sp.ansicht.rueckstoss(Vector3(0, 0.1, -0.5), Vector3(-0.2, 0, 0))
	ton = move_toward(ton, 1.0 if an else 0.0, dt / (float(Piercing.zahlen(Spiel.bal)["gabel"]["einschwingen_s"]) if an else 0.35))
	bauch = r.bauch_bei(ziel) if an else -1
	_klingen(hoch)
	if not an:
		_offen = 0.0
		return
	sp.wackeln(0.05 + 0.07 * ton)
	_offen += dt * sp.welt.takt.arbeit_mal()
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = MELDEN_S
		var kraft := Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"])
		var b := sp.blick()
		r.gabel_melden(ziel, _offen * kraft, sp.werkzeug == "klangprisma", atan2(b.x, b.z), art_von(Spiel.profil) == "tiefer_ton")
		_offen = 0.0

func _klingen(hoch: bool) -> void:
	var tief := art_von(Spiel.profil) == "tiefer_ton"
	var name := "gabel_tief" if tief else "gabel_hoch" if hoch else "gabel_ton"
	var laut := ton * (1.0 if bauch >= 0 else 0.55)
	for n: String in ["gabel_ton", "gabel_tief", "gabel_hoch"]:
		Klang.schleife(n, laut if n == name and an else 0.0, 1.0 if bauch >= 0 or tief else 1.06)
	Klang.schleife("rost_surrt", 0.8 * ton if an and ziel >= 0 else 0.0, 0.9 + 0.3 * ton)
