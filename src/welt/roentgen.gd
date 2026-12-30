class_name Roentgen
extends RefCounted
## Röntgenbrille (X): auf- und absetzen. Mit ihr wird alles durchscheinend, der Inhalt jedes Haufens leuchtet in seiner Farbe und Form.

const AUF_S := 0.35                   # ab dann sitzt sie auf der Nase
const BLENDE_S := 0.3

var sp: Spieler
var an := false
var _seit := 9.0
var _stand := 0.0
var _fuer: Brocken                    # welche Haufen gerade durchleuchtet sind

func _init(s: Spieler) -> void:
	sp = s

func tempo_mal() -> float:
	return float(Fundgrube.zahlen(Spiel.bal)["roentgen"]["lauftempo_mal"]) if an else 1.0

func schritt(dt: float) -> void:
	_seit += dt
	if sp.steuerung.brille_neu and Spiel.frei("roentgen") and _seit > 0.5:
		an = not an
		_seit = 0.0
		sp.ansicht.brille(an)
		Klang.spiele_flach("roentgen_auf" if an else "roentgen_ab")
	var ziel := 1.0 if an and _seit >= AUF_S or an and _stand > 0.0 else 0.0
	if _stand != ziel:
		_stand = move_toward(_stand, ziel, dt / BLENDE_S)
		Look.roentgen_setzen(_stand)
	var br: Brocken = sp.welt.schichtwelt.brocken if sp.welt.schichtwelt and _stand > 0.5 else null
	if br != _fuer:
		if is_instance_valid(_fuer) and _fuer is Geruempel:
			(_fuer as Geruempel).roentgen(false)
		_fuer = br
		if br is Geruempel:
			(br as Geruempel).roentgen(true)
