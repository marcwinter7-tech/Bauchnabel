class_name Klanggruppen
extends RefCounted
## Welcher Regler in den Einstellungen für welchen Klang gilt. Entschieden wird nach dem Anfang des Klangnamens, der längste
## passende gewinnt. Neue Klänge landen dadurch meist von selbst richtig, alles Unbekannte hört auf "rest".

## Reihenfolge wie in den Einstellungen: [Kennung, Name, Erklärung, Hörprobe]
const LISTE := [
	["sauger", "Sauger und Schuss", "Das Brummen des Saugers, wenn er läuft, und das Schießen in die Mühle.", "schuss"],
	["plopp", "Einsaugen (Plopp)", "Das Ploppen, wenn etwas im Rüssel verschwindet.", "plopp_gross"],
	["werkzeug", "Andere Werkzeuge", "Schere, Rasierer, Harke, Hammer, Schaum und alles, was später dazukommt.", "schere"],
	["schritte", "Schritte und Sprünge", "Laufen, Springen, Landen und Rutschen.", "schritt"],
	["welt", "Haare, Brocken, Schlamm", "Wenn Haare umfallen, Haufen rutschen und Brocken zerbrechen.", "haar_schlaegt_auf"],
	["muehle", "Fusselmühle und Presse", "Das Klappern der Mühle im Lager und das Pressen der Fusseln.", "presse_fertig"],
	["geld", "Geld, Käufe und Funde", "Münzen, neue Knöpfe an der Tafel und gefundene Schätze.", "kauf"],
	["bruno", "Der Riese", "Bruno atmet, schnarcht, kichert, und sein Magen knurrt.", "bruno_kichert"],
	["nieser", "Großer Nieser", "Der Große Nieser mit allem Getöse. Der darf laut sein, muss aber nicht.", "nase_schnieft"],
	["helfer", "Helfer und Milben", "Alle Helfer, die im Laufe des Spiels dazukommen.", "schrubbi_piep"],
	["fahrt", "Fahrzeuge und Raketen", "Boot, Saugmobil, Rakete und Seilbahn.", "boot_paddel"],
	["umgebung", "Wind und Lagerfeuer", "Alles, was leise im Hintergrund läuft.", "hemd_faellt"],
	["menue", "Menüs", "Klicken und Rascheln in Menüs und an der Tafel.", "ui_klick"],
	["rest", "Alles Übrige", "Seltene Klänge, die nirgends sonst hingehören.", "werfen"],
]
const BUSSE := {"Nieser": "nieser"} # dieser Weg zählt vor dem Namen

const ANFAENGE := {
	"sauger": ["sauger", "schuss", "tank_", "rueckspuelen", "motor_auf", "spaghetti"],
	"plopp": ["plopp", "schluck", "haar_schluerfen", "nest_schluck", "fussel_weg", "note_saug", "verstopft", "glomp", "mampfen"],
	"werkzeug": ["werkzeug", "aufheben", "schere", "rasierer", "hobel", "hammer_schlag", "harke", "trichter", "pumpe", "brause", "magnet", "sturm_schmirgelt", "feder", "angel", "laser", "peitsche", "frost", "eis_", "eislawine", "schaum", "splitterschlag", "greif_kracht", "haken", "klatsch_ab", "roentgen", "spray", "kamm_", "gabel", "sense", "filter", "ballon_", "kanone_", "funke", "pfiff", "reifen", "glatt_ping", "roellchen", "graben", "salve", "plektrum", "lasso", "helm", "schnipp", "pulver", "fernbedienung", "beutel", "loch_", "komet", "kordel", "schnur", "kugel_wurf", "seil_", "zeitlupe", "blitz", "barometer", "visier", "kissen_erinnert", "lampe_", "solo", "duett", "spot", "fresser", "getriebe", "staubsalve", "horizont", "gummi_dehnt", "luft_", "schirm_auf", "rueckkopplung", "dose_", "foen", "volle_ladung", "wickeln", "wickler_", "glut", "bausch_", "klang_prisma", "koffer_", "regler"],
	"schritte": ["schritt", "landen", "springen", "rutsch", "springfeder", "federsprung", "moor_schritt", "schlamm_schritt", "schlamm_eintauchen", "kau_schritt", "salz_schritt", "lack_schritt", "rost_schritt", "mikro_schritt", "watte_schritt", "schuh_", "laeufer", "trappeln", "gleiten", "aufstehen", "fliegen_", "dive_", "welle_traegt"],
	"welt": ["haar_", "fussel_faellt", "nest_", "lawine", "geroell", "knaeuel", "halmfahrt", "knoten", "faden", "keks", "chip", "popcorn", "rieseln", "reis", "wurzel", "insel", "spiegel", "flutwelle", "schlamm", "stoepsel", "strudel", "abfluss", "splitter", "klumpen", "kau_", "kugel_", "blase", "riesenblase", "muenzlawine", "haufen", "kette", "kruste", "salz", "segel", "scheibe", "glas_", "stachel", "glanz", "lacksplitter", "tolle", "scherbe", "baum_faellt", "platsch", "moor", "platte", "rost", "glocke", "schlot", "gas_", "surf", "bombe", "mantel", "wabe", "planet", "falten", "stern", "pock", "flut", "box_", "tropfen", "naht_auf", "ziehen", "ring_", "regenbogenfussel", "koerner", "bohne", "knall", "korken", "fell_loest", "traenen", "matsch", "stampfer", "stein_faellt", "alles_trocknet", "boden_schach", "rums", "kabel_", "kram_", "moebel_", "kissen_platzt", "paket_", "buegel_", "treppenhaus", "dachlawine", "handtuch", "limo", "postkarte", "brief_", "sofa", "konfetti", "amboss_"],
	"muehle": ["muehle", "presse", "spannen", "spieluhr", "kurbel", "metronom"],
	"geld": ["muenz", "kasse", "kauf", "geldregen", "klingel", "fund", "gebot", "auktion", "hauptgewinn", "naht_", "bereit", "rueckkauf", "hatschi_nehmen", "knistern_gold", "grossfund", "schloss", "schluessel", "riegel", "luke", "feilschen", "handschlag", "kugel_auf", "kugel_klack", "matroschka", "murmel", "uhr", "ritter", "kreisel", "karte_teil", "knopf_klackt", "regenbogen", "stich_", "buchstabe", "wunsch"],
	"bruno": ["atem", "magenknurren", "knurren", "schnarch", "bruno", "finger", "rocko", "mutti", "riese3", "seufzer", "hand_", "trommel", "bauch", "nase", "schweiss", "lachen", "stimme", "spieler_lacht", "letztes_schnarchen", "telefon", "ha_eigen", "taschentuch", "augen_auf", "echo_ohr", "schnipsen", "wecker_", "tuerklingel"],
	"helfer": ["schrubbi", "milbe", "chor", "koenigin", "band_", "buersten", "eimerkette", "reitmilbe", "mineur", "haus_", "laufrad", "ente", "maus", "ur_", "urfussel", "junges", "wirbel", "motte", "strickmilbe", "seilschaft", "roadies", "menge", "publikum", "jubel", "applaus", "freund", "glocke_klein", "sirene", "kapelle", "schwarm", "familie", "kind", "schaf", "schwarzes", "hirte", "froesche", "gaeste", "hauruck", "hau_ruck", "wurm", "mosh", "stricknadeln", "klatschen", "ballons_", "bitte_sehr", "besetzt", "husten", "schunkeln", "zugabe", "garderobe", "huete", "stand_", "soundcheck", "echoantwort", "laterne_an"],
	"fahrt": ["boot", "mobil", "rakete", "bahn", "fahrt", "auto_", "strassenbahn", "moped", "dreirad", "riesenrad", "flieger"],
	"umgebung": ["wind", "feuer", "regen", "flattern", "shirt", "hemd", "gewitter", "hagel", "raum_stille", "tunnel", "kueche", "draussen", "schlund", "traum", "leeres_zimmer", "mond_haengt", "schnuppe", "strom_", "licht_hoch", "hebebuehne"],
	"menue": ["ui_", "tafel_", "umbau", "schalter", "stoppuhr", "kreide"],
}

static var _gemerkt: Dictionary = {}

static func von(name: String, bus: String) -> String:
	if BUSSE.has(bus):
		return BUSSE[bus]
	if not _gemerkt.has(name):
		var beste := "rest"
		var laenge := 0
		for g: String in ANFAENGE:
			for a: String in ANFAENGE[g]:
				if a.length() > laenge and name.begins_with(a):
					laenge = a.length()
					beste = g
		_gemerkt[name] = beste
	return _gemerkt[name]
