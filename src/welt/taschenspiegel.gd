class_name Taschenspiegel
extends RefCounted
## Taschenspiegel: linke Taste setzt einen auf Boden, Wand oder Kristall. Gehalten dreht er sich so,
## dass das Licht dorthin fällt, wohin man schaut. Noch einmal darauf dreht ihn wieder, rechte Taste nimmt ihn zurück.

const REICHT := 14.0

var sp: Spieler
var haelt := -1                       # Nummer des Spiegels, den man gerade dreht
var gesetzt := 0                      # für die Hinweise
var gedreht_s := 0.0
var _links := false
var _rechts := false
var _wartet := 0.0

func _init(s: Spieler) -> void:
	sp = s

func werk() -> Spiegelwerk:
	return sp.welt.schichtwelt.licht.spiegel if sp.welt.schichtwelt and sp.welt.schichtwelt.licht else null

func schritt(dt: float) -> void:
	var w := werk()
	var st := sp.steuerung
	var links_neu := st.saugen and not _links
	var rechts_neu := st.schiessen and not _rechts
	_links = st.saugen
	_rechts = st.schiessen
	_wartet = maxf(0.0, _wartet - dt)
	if w == null or sp.werkzeug != "taschenspiegel" or not sp.im_nabel():
		if haelt >= 0 and w:
			w.loslassen(haelt)
		haelt = -1
		return
	if haelt >= 0:
		if st.saugen and w.dreht(haelt, sp.auge(), sp.blick(), dt):
			gedreht_s += dt
		else:
			w.loslassen(haelt)
			haelt = -1
	elif links_neu:
		var nr := w.im_blick(sp.auge(), sp.blick(), REICHT)
		if nr >= 0:
			haelt = nr if w.greifen(nr) else -1
		else:
			var o := w.stelle(sp.auge(), sp.blick(), REICHT)
			if o.is_empty():
				Klang.spiele_flach("ui_nein")
			else:
				w.setzen(o)
				gesetzt += 1
				_wartet = 0.6
				sp.ansicht.anim("setzen")
	elif st.saugen and _wartet > 0.0 and w.frisch >= 0: # gleich weiter gehalten: der neue Spiegel hängt noch an der Hand
		haelt = w.frisch if w.greifen(w.frisch) else -1
		w.frisch = -1
	elif rechts_neu:
		var nr := w.im_blick(sp.auge(), sp.blick(), REICHT)
		if nr >= 0:
			w.nehmen(nr)
			sp.ansicht.greifen()
