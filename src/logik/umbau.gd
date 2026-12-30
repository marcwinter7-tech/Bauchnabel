class_name Umbau
extends RefCounted
## Umbauten: Aus zwei Werkzeugen wird ein drittes. Bezahlt mit Perlmuttknöpfen, die beiden alten behält man.

## Diese gibt es im Spiel schon. Die anderen zeigt die Bank als Schattenriss.
const GEBAUT := ["eislawine", "splitterschlag", "milben_mineure", "blubberbombe", "lichtsense", "schatztornado", "haarhurrikan", "discolaser", "klangprisma", "zuckerwattenmaschine", "mottenschwarm"]

static func liste(bal: Balancing) -> Array:
	return bal.roh["umbauten"]

static func eintrag(bal: Balancing, id: String) -> Dictionary:
	for u: Dictionary in liste(bal):
		if u["id"] == id:
			return u
	return {}

static func hat(stand: Spielstand, id: String) -> bool:
	return stand.umbauten.has(id)

## Was zum Bauen fehlt, als Satz. Leer = es kann losgehen.
static func fehlt(bal: Balancing, stand: Spielstand, id: String) -> String:
	var u := eintrag(bal, id)
	if u.is_empty() or hat(stand, id):
		return "Schon gebaut."
	if Kaeufe.stufe(stand, "umbaubank") < 1:
		return "Dafür braucht ihr die Umbaubank."
	if stand.tiefste < int(u["schicht"]) or id not in GEBAUT:
		return "Ab Schicht %d" % int(u["schicht"])
	for w: String in u["aus"]:
		if Kaeufe.stufe(stand, w) < 1:
			return "Es fehlt: %s" % bal.nach_id[w]["name"]
	if stand.perlmutt < int(u["knoepfe"]):
		return "Es fehlen %d Perlmuttknöpfe." % (int(u["knoepfe"]) - stand.perlmutt)
	return ""

static func bauen(bal: Balancing, stand: Spielstand, id: String) -> bool:
	if fehlt(bal, stand, id) != "":
		return false
	stand.perlmutt -= int(eintrag(bal, id)["knoepfe"])
	stand.umbauten.append(id)
	return true

## Welchen Umbau trägt dieser Spieler? Ohne eigene Wahl den zuletzt gebauten.
static func getragen(stand: Spielstand, profil: String) -> String:
	if stand.umbauten.is_empty():
		return ""
	var eigene: String = stand.spieler_daten(profil).get("umbau", "")
	return eigene if stand.umbauten.has(eigene) else stand.umbauten[-1]
