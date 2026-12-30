class_name Ausgangsstand
extends RefCounted
## Der übliche Besitz zu Beginn einer Schicht, wie ihn der automatische Spieler beim Durchbruch davor hat.

const MIT_1 := ["handsauger", "motor", "tank", "mahlwerk", "schuhe", "rasierer", "klinge", "schwung", "grosses_maul", "duese_breit", "haarkatapult", "schwungmasse"]

static func setzen(nr: int, geld := 5300.0) -> void:
	var st := Spiel.stand
	for id: String in MIT_1:
		st.stufen[id] = int(Spiel.bal.nach_id[id]["stufen"])
	st.durchbruch = true
	st.schicht_nr = nr
	st.geld = geld
	for k in range(2, nr + 1):
		st.lage_beginnen(Spiel.bal, k)
