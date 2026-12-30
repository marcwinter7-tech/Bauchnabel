class_name Riese
extends RefCounted
## Welcher Riese gerade dran ist und welche Schichten zu ihm gehören. Wem eine Schicht gehört, steht in balancing.json ("riese").
## Eine Runde beginnt immer ganz oben beim Riesen, der gerade schläft: bei Bruno in Schicht 1, bei Rocko in Schicht 11.

const BRUNO := 1
const ROCKO := 2
const GROESSTER := 3
const BAUSTELLE := [ROCKO, GROESSTER]  # Riesen mit Platzhaltern. Sobald die echten Modelle da sind, hier streichen
const GEBAUT_BIS := {ROCKO: 13, GROESSTER: 19}        # so weit sind die Riesen nach Bruno gebaut. Für ihn gilt Spiel.LETZTE_SCHICHT

## Bis zu welchem Riesen das Spiel geht. Marc am 31.12.2026: erst Bruno als fertiges Spiel. Zum Weitermachen auf ROCKO stellen, dann springt
## ein Stand am Ende von Brunos Finale wirklich hinüber. Alles von verschlossenen Riesen bleibt unsichtbar, auch im Admin-Modus.
static var offen_bis := BRUNO

static func offen(riese: int) -> bool:
	return riese <= offen_bis

static func von_schicht(bal: Balancing, nr: int) -> int:
	return int(bal.schicht(nr)["riese"])

## Nach dem Nieser, der auf die letzte Schicht eines Riesen folgt, beginnt die nächste Runde beim nächsten.
static func nummer(bal: Balancing, stand: Spielstand) -> int:
	return nach_nieser(bal, stand.nieser)

static func nach_nieser(bal: Balancing, nieser: int) -> int:
	if nieser == 0:
		return BRUNO
	var l: Array = bal.roh["nieswurz"]["niesreiz_voll_nach_schicht"]
	return von_schicht(bal, int(l[mini(nieser, l.size()) - 1]) + 1)

static func erste_schicht(bal: Balancing, riese: int) -> int:
	for l: Dictionary in bal.roh["schichten"]:
		if int(l["riese"]) == riese:
			return int(l["nr"])
	return 1

## Beim Riesen dieser Runde ist das die oberste Schicht.
static func beginnt_in(bal: Balancing, stand: Spielstand) -> int:
	return erste_schicht(bal, nummer(bal, stand))

## Hier wird noch gebaut: Normale Spieler kommen erst nach Schicht 10 hierher, im Admin-Modus darf man schon schauen.
static func baustelle(bal: Balancing, nr: int) -> bool:
	return von_schicht(bal, nr) in BAUSTELLE

static func gebaut(bal: Balancing, nr: int) -> bool:
	return offen(von_schicht(bal, nr)) and nr <= int(GEBAUT_BIS.get(von_schicht(bal, nr), 0)) if von_schicht(bal, nr) != BRUNO else nr <= Spiel.LETZTE_SCHICHT

## Geht es unter dieser Schicht noch weiter? Unter der letzten eines Riesen liegt nichts mehr, da hilft nur der Nieser.
static func geht_tiefer(bal: Balancing, nr: int) -> bool:
	return nr < (bal.roh["schichten"] as Array).size() and von_schicht(bal, nr + 1) == von_schicht(bal, nr) and gebaut(bal, nr + 1)

## Ist hier alles geschafft, was es bisher zu spielen gibt? Unter Schicht 10 kommt immer Brunos Finale, dort gibt es keinen Hinweis.
static func schluss(bal: Balancing, stand: Spielstand) -> bool:
	var nr := stand.schicht_nr
	return nr != Nieser.BRUNO_ENDE and stand.nieser > 0 and stand.unten_offen() and not gebaut(bal, mini(nr + 1, (bal.roh["schichten"] as Array).size()))

## Wer schläft gerade unter einem?
static func heisst(bal: Balancing, stand: Spielstand) -> String:
	return ["Bruno", "Rocko", "Der Größte"][clampi(nummer(bal, stand), 1, 3) - 1]

## Viele Texte gelten bei jedem Riesen gleich. Bei Rocko steht dann auch sein Name darin.
static func beim_namen(text: String) -> String:
	if Spiel.stand == null or text.contains("Euer Bruno"):
		return text
	match nummer(Spiel.bal, Spiel.stand):
		ROCKO: return text.replace("Bruno", "Rocko")
		GROESSTER: # dort geht es oft wirklich um Bruno, darum nur, was der Riese unter einem gerade selbst tut
			for q: Array in OHNE_NAMEN:
				text = text.replace(q[0], q[1])
	return text

const OHNE_NAMEN := [["Bruno hat Hunger", "Der Riese hat Hunger"], ["Brunos Magen", "Sein Magen"], ["Bruno lacht", "Der Riese lacht"], ["Bruno ist noch", "Der Riese ist noch"],
	["Bruno schnappt", "Der Riese schnappt"], ["Bruno kitzeln!", "Den Riesen kitzeln!"], ["Bruno in der Nase", "Den Riesen in der Nase"], ["Auf Brunos Bauch trommeln", "Auf den Bauch trommeln"],
	["Bruno hat nichts gespürt", "Er hat nichts gespürt"], ["Bruno zieht sein Shirt", "Der Riese zieht sein Hemd"], ["Bruno kratzt sich", "Der Riese kratzt sich"], ["Brunos Nase", "seine Nase"],
	["niest Bruno", "niest der Riese"], ["Bruno brummt", "Er brummt"], ["Bruno holt", "Der Riese holt"], ["wenn Bruno schnieft", "wenn der Riese schnieft"]]

static func bei_rocko() -> bool:
	return Spiel.stand != null and nummer(Spiel.bal, Spiel.stand) == ROCKO

## Bei Rocko und beim dritten Riesen wachsen auf dem Bauch keine Haare.
static func glatt() -> bool:
	return bei_rocko() or bei_groesstem()

static func bei_groesstem() -> bool:
	return Spiel.stand != null and nummer(Spiel.bal, Spiel.stand) == GROESSTER

## Name der Welt für Haut, Licht und Himmel, siehe Look.RIESEN
static func look() -> String:
	return "rocko" if bei_rocko() else "groesster" if bei_groesstem() else "bruno"

## Geld im Umschlag, mit dem jede Runde bei diesem Riesen beginnt. Bei Bruno steckt keins drin.
static func umzugsgeld(bal: Balancing, riese: int) -> float:
	return float(bal.roh["nieswurz"]["umzugsgeld"].get(str(riese), 0.0))
