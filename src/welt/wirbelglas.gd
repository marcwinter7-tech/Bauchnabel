class_name Wirbelglas
extends RefCounted
## Wirbelsturm im Glas und seine beiden Umbauten Schatztornado und Haarhurrikan: linke Taste halten lädt, loslassen wirft.
## Der letzte eigene Sturm läuft dorthin, wohin man schaut, solange man die Taste wieder hält.

const HOLT_AUS_S := 0.18
const MINDESTENS_S := 0.5             # kürzer gehalten zerspringt nichts

var sp: Spieler
var ladung := 0.0                     # Sekunden Arbeit im Glas
var _wurf := -1.0
var _melden := 0.0

func _init(s: Spieler) -> void:
	sp = s

func dran() -> bool:
	return sp.werkzeug in Stuerme.BAUTEN

func an() -> bool:
	return dran() and sp.steuerung.saugen and _wurf < 0.0 and stuerme() != null

func stuerme() -> Stuerme:
	return sp.welt.schichtwelt.stuerme if sp.welt.schichtwelt else null

func voll_s() -> float:
	return float(Urnest.zahlen(Spiel.bal)["umbau"]["laden_s"] if sp.werkzeug == "schatztornado" else Urnest.zahlen(Spiel.bal)["wirbel"]["arbeit_speicher_s"])

func anteil() -> float:
	return clampf(ladung / voll_s(), 0.0, 1.0)

func kraft() -> float:
	var mal := float({"schatztornado": Urnest.zahlen(Spiel.bal), "haarhurrikan": Haarspray.zahlen(Spiel.bal)}.get(sp.werkzeug, {}).get("umbau", {}).get("kraft_mal", 1.0))
	return Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) * mal

func art() -> String:
	return Kaeufe.gewaehlt(Spiel.bal, Spiel.stand, Spiel.profil, "sturm")

func schritt(dt: float) -> void:
	var s := stuerme()
	if not dran() or s == null:
		if ladung > 0.0:
			ladung = 0.0
			Klang.schleife("glas_klappert", 0.0)
		_wurf = -1.0
		return
	var halten := sp.steuerung.saugen
	if _wurf >= 0.0:
		_wurf += dt
		if _wurf >= HOLT_AUS_S:
			_wurf = -1.0
			_werfen(s)
	elif halten:
		var vorher := ladung
		ladung = minf(voll_s(), ladung + dt)
		if vorher < voll_s() and ladung >= voll_s():
			Klang.spiele_flach("glocke_klein", 1.3, 0.5)
		sp.wackeln(0.10 * anteil())
	elif ladung >= MINDESTENS_S:
		_wurf = 0.0
		sp.ansicht.anim("werfen")
	else:
		ladung = 0.0
	Klang.schleife("glas_klappert", 0.35 + 0.65 * anteil() if halten and _wurf < 0.0 else 0.0, 0.8 + 0.6 * anteil())
	_melden -= dt
	if halten and _melden <= 0.0:
		_melden = 0.1
		s.lenken(sp)

func _werfen(s: Stuerme) -> void:
	var weit := float(Urnest.zahlen(Spiel.bal)["wirbel"]["wurf_m"])
	var ziel := s.blickziel(sp, weit)
	var m: Vector3 = sp.muendung()["ort"]
	sp.kopfstoss(Vector3(0, -0.4, 0.8))
	s.werfen(m, ziel, kraft() * ladung, kraft(), art(), sp.werkzeug)
	ladung = 0.0
