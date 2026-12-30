class_name Verstopfung
extends RefCounted
## In der Kaugummihöhle bleibt etwa alle 20 Sekunden ein Batzen im Rohr stecken: 1,5 s geht nichts, dann schießt er heraus.
## Rechte Taste pustet ihn sofort frei. Mit der Antihaft-Düse passiert es nie wieder.

var sp: Spieler
var rest := 0.0                       # Sekunden, bis er von selbst herauskommt
var _gesaugt := 0.0
var _gesperrt := false                # die rechte Taste erst loslassen, bevor sie wieder schießt
var _mal := 0

func _init(s: Spieler) -> void:
	sp = s

func klemmt() -> bool:
	return rest > 0.0

## Darf gerade geschossen werden? Der Klick, der freipustet, soll nicht gleich den Tank leeren.
func sperrt() -> bool:
	_gesperrt = _gesperrt and sp.steuerung.schiessen
	return klemmt() or _gesperrt

func schritt(dt: float, saugt: bool) -> void:
	var z: Dictionary = Kaugummi.zahlen(Spiel.bal)["verstopft"]
	if rest > 0.0:
		rest -= dt
		if sp.steuerung.schiessen:
			_gesperrt = true
			rest = 0.0
		if rest <= 0.0 or sp.werkzeug != "sauger":
			_frei()
		return
	if not saugt or Spiel.frei("antihaft") or sp.welt.schichtwelt == null or not sp.welt.schichtwelt.thema.kaugummi or not sp.im_nabel():
		return
	_gesaugt += dt
	if _gesaugt < float(z["nach_saugen_s"]):
		return
	_gesaugt = randf_range(-2.0, 2.0)
	rest = float(z["dauer_s"])
	_mal += 1
	sp.ansicht.beule("verstopfen")
	sp.ansicht.rueckstoss(Vector3(0.2, 0.3, 1.4), Vector3(1.0, 0.3, 0))
	Klang.spiele_flach("verstopft")
	if _mal in [1, 3, 6]:
		sp.welt.hinweis.emit("Kaugummi im Rohr! Rechte Maustaste: freipusten")

func _frei() -> void:
	rest = 0.0
	sp.ansicht.beule("frei")
	sp.ansicht.rueckstoss(Vector3(0, 0.6, 2.4), Vector3(1.6, 0, 0))
	sp.wackeln(0.3)
	Klang.spiele_flach("verstopft_frei")
	var m: Vector3 = sp.muendung()["ort"]
	sp.welt.effekte.zeigen("kaugummi", m + sp.blick() * 0.5)
