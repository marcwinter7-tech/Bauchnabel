class_name Grundlehren
extends RefCounted
## Die braunen Lehrzeilen der ersten drei Schichten: erste Handgriffe und jedes neue Können.
## Jede verschwindet, sobald es einmal geklappt hat, und kommt nicht wieder. Spätere Schichten stehen in schichtlehren.gd.

const HOECHSTENS_S := 25.0              # wer etwas nicht ausprobieren mag, wird nicht weiter damit behelligt
const FADEN_S := 9.0
const LADEN_S := 1.4                    # so lange nach dem letzten Fussel gilt: Er hat genug und sucht die Mühle

var welt: Welt
var schon: Dictionary                   # gehört der Anzeige und kommt in den Spielstand
var _gelaufen_m := 0.0
var _ort := Vector3.INF
var _menge := 0.0
var _seit_griff := 0.0
var _gesaugt_s := 0.0
var _geschossen_s := 0.0
var _uhr: Dictionary = {}

func _init(w: Welt, gelernt: Dictionary) -> void:
	welt = w
	schon = gelernt
	w.ich.presse.fertig.connect(func(_n: int, _s: int) -> void: schon["handpresse"] = true)

func mitschreiben(dt: float) -> void:
	var s := welt.ich
	if _ort != Vector3.INF:
		_gelaufen_m += minf(1.0, Vector2(s.ort.x - _ort.x, s.ort.z - _ort.z).length())
	_ort = s.ort
	_seit_griff = 0.0 if s.tank.menge > _menge else _seit_griff + dt
	_menge = s.tank.menge
	if s.werkzeug == "sauger":
		_gesaugt_s += dt if s.steuerung.saugen else 0.0
		_geschossen_s += dt if s.steuerung.schiessen else 0.0
	if _gesaugt_s > 2.0 and _geschossen_s > 0.4:
		schon["sauger"] = true
	if s.steuerung.rutschen and s.im_nabel() and Kaeufe.stufe(Spiel.stand, "wollsocken") > 0:
		schon["wollsocken"] = true
	if s.steuerung.trichter_neu and s.im_nabel() and Spiel.wert("fangtrichter") >= 2.0:
		schon["zweiter_fangtrichter"] = true
	if not s._sprung_frei:
		schon["doppelsprung"] = true
	if welt.rakete.spannt():
		schon["rotzrakete"] = true

## Mit bloßen Händen bis zum Handsauger, dann der Sauger selbst
func anfang() -> String:
	var st := Spiel.stand
	var s := welt.ich
	if st.stufen.is_empty() and st.verdient < 40.0:
		if st.geld >= Kaeufe.preis(Spiel.bal, st, "handsauger"):
			return "Tab drücken und den Handsauger kaufen"
		if s.tank.menge >= Spiel.wert("hand_tragen") or s.tank.menge > 0.0 and _seit_griff > LADEN_S:
			return "Zur Mühle schauen und rechte Maustaste halten: hineinwerfen"
		return "W, A, S, D: laufen.  Linke Maustaste halten: Fusseln aufheben" if _gelaufen_m < 4.0 else "Linke Maustaste halten: Fusseln aufheben"
	if Spiel.frei("handsauger") and not schon.has("sauger") and st.zeit_seit_sauger >= 0.0 and st.zeit_seit_sauger < 90.0:
		return "Linke Maustaste halten: saugen.  Rechte: in die Mühle schießen"
	return ""

## Neues Können aus Schicht 1 bis 3, das man sonst nur einmal kurz beim Kauf gesagt bekäme
func koennen(dt: float) -> String:
	var st := Spiel.stand
	var s := welt.ich
	var unten := s.im_nabel()
	for d: Array in [
		["faden", 1, st.nieser == 0 and st.schicht_nr == 1 and not unten and st.anteil(Spiel.bal) > 0.03, "Der Wollfaden oben füllt sich, je mehr ihr aufräumt. Ist er voll, geht es eine Schicht tiefer"],
		["handpresse", 2, unten and s.tank.menge >= 100.0, "F halten: Je 100 Fusseln im Tank werden ein Knäuel, 2,5-mal so viel wert"],
		["wollsocken", 2, unten, "Umschalt halten: Hänge hinunterrutschen und dabei weitersaugen"],
		["zweiter_fangtrichter", 2, unten, "T drücken: Der zweite Trichter kommt dorthin, wo du hinschaust"],
		["doppelsprung", 3, true, "In der Luft noch einmal Leertaste drücken: Doppelsprung"],
		["rotzrakete", 3, true, "Q halten: Seil spannen. Loslassen: dorthin fliegen, wo du hinschaust"],
	]:
		var id: String = d[0]
		if schon.has(id) or not d[2] or st.tiefste > int(d[1]) + 2 or id != "faden" and Kaeufe.stufe(st, id) <= 0:
			continue
		_uhr[id] = float(_uhr.get(id, 0.0)) + dt
		if _uhr[id] > (FADEN_S if id == "faden" else HOECHSTENS_S):
			schon[id] = true
		return d[3]
	return ""
