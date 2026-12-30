class_name Thema
extends RefCounted
## Woraus eine Schicht ab Nummer 2 besteht: Netze, Farben, Form der Oberfläche, Klänge. Mengen stehen in balancing.json.

## Eine Sorte Teil: Datei und Netznamen in drei Feinheiten, alle auf 1 m gerechnet.
class Sorte:
	var datei := ""
	var namen: Array = []         # nah, mittel, fern
	var stoff := ""
	var stoff_fern := ""
	var mass := 1.0               # so groß ist das Netz im Original
	var dicke := 1.0              # Höhe im Verhältnis zur Breite
	var flach := 1.0              # so viel flacher wird das Netz gezeichnet
	var art := ""                 # "keks", "zwieback", "chips", "kristall", "fussel"

	func netz(stufe: int) -> Mesh:
		return Thema._netz(datei, namen[stufe], mass)

const ROSTTOENE := [Color("6e2f14"), Color("9a4a1e"), Color("b9622a"), Color("4c2415"), Color("83401f")]

var nr := 2
var titel := ""
var unter := ""                    # zweite Zeile der Einblendung
var sorten: Array[Sorte] = []      # fünf Formen für die losen Teile
var grosse: Array[Sorte] = []      # die festen Brocken
var stein := false                 # hart: Risse, eigene Farbe des Netzes, kein Fussel
var schlamm := false               # zäh: löst sich mit Schaum und fließt davon
var fundgrube := false             # Metall und Spielzeug: Magnet statt Hammer, siehe geruempel.gd
var kaugummi := false              # klebt und friert: Klumpen hängen auch an Wand und Fäden, siehe klumpen.gd
var milben := false                # die Stadt: Häuser bleiben stehen, nur die Kruste geht, siehe stadt.gd und kruste.gd
var urnest := false                # Schicht 10: Kessel, in der Mitte der Urfussel, siehe nest.gd
var schlote := false               # Gas, Wind und Krustenplatten, siehe schlote.gd und platten.gd
var salz := false                  # Kristalle, die nur Licht schneidet, siehe kristalle.gd und lichtwerk.gd
var lack := false                  # Rockos Haarspraywald: Stachelhaare in Reihen, siehe stachelwald.gd
var zimmer := false                # Brunos Haus beim dritten Riesen: Möbel falten sich in den Beutel, siehe moebel.gd und zimmer.gd
var moor := false                  # Rockos Glitzermoor: Klumpen trocknen im Licht, siehe moor.gd
var wurm := false                  # Rockos Höhle des Ohrwurms: Klangwaben, die sein Hinterteil abbürstet, siehe wurmhoehle.gd
var rost := false                  # Rockos Piercingring: Platten sitzen am Ring, siehe piercingring.gd
var himmel := false                # Wolkenwolle: eine Insel im Freien, siehe wolkenwolle.gd und gewitterberge.gd
var festival := false              # Milben-Festival: Mottennester hängen über einer Menge, siehe festplatz.gd
var trichter := Vector2(5.2, 9.6)  # hier steht der erste Fangtrichter
var stoff_boden := "fussel_boden"  # der Grund zwischen den Teilen, siehe Look.BODEN
var je_m2 := 1.75                  # Teile auf der Oberfläche
var groesse := Vector2(0.85, 1.3)  # Meter
var groesse_mittel := Vector2(1.8, 2.3)
var klang_weg := "plopp_klein"
var klang_rutsch := "lawine"
var klang_bruch := "keks_bricht"   # ein Stück springt aus einem Fels
var tiefe := 28.0                  # so tief liegt der Nabelboden unter dem Rand
var rand := 19.4                   # bis hier reicht die Masse, dahinter steht die Wand
var frisch := -9.5                 # Höhe der frischen Oberfläche in der Mitte

const KRAM := [0, 1, 2, 4, 5]          # Formen des Kleinkrams: Münze, Schraube, Perle, Glöckchen, Bauklotz
const METALL := [0, 1, 3]              # Plätze in KRAM, die der Magnet mitnimmt
const MUENZEN := [Color("d9a441"), Color("b9c4cc"), Color("b5673c")] # Gold, Silber, Kupfer, wie im Glas zu sehen

const LACK := [Color("ff4fa0"), Color("1fb5bd"), Color("ffc93c"), Color("4a3a66"), Color("4a3a66")] # Spitzen in Pink, Petrol und Gelb, dazwischen Schwarz
const GLITZER := [Color("b04fe0"), Color("ff5fc0"), Color("6f7bff"), Color("e8c1ff"), Color("ffd76a")] # Pailletten im Moor
const HAUSRAT := [Color("d8674a"), Color("2f8f94"), Color("e6b64c"), Color("e9dcc4"), Color("8f6a4a"), Color("7f8fb8"), Color("c9a0a8")] # Socken, Bücher und Löffel aus Brunos Schränken
const FESTMUELL := [Color("fff0c8"), Color("ffd88a"), Color("ff8fb4"), Color("48b8bc"), Color("e8603c")] # Popcorn, Becher, Konfetti
const STAUB := [Color(1.0, 0.97, 0.94), Color(0.88, 0.86, 0.95), Color(1.0, 0.9, 0.88), Color(0.84, 0.92, 0.92)] # Milbenstadt: helle, staubige Töne

const FELLTON := [Color("8f9199"), Color("a9abb2"), Color("c6c5c4"), Color("75767f")]
const KESSEL_AB := 8.5                 # ab hier steigt der Boden rund zur Wand an
const KESSEL_HOCH := 6.5

static var _netze: Dictionary = {}

static func fuer(nr_: int) -> Thema:
	var t := Thema.new()
	t.nr = nr_
	match nr_:
		3:
			t.titel = "Schicht 3: Der Krümelbruch"
			t.unter = "Alte Kekse, Chips und Brotkrumen, hart wie Stein."
			t.stein = true
			t.sorten = [_stein("keks", 0), _stein("zwieback", 1), _stein("keks", 2), _stein("chips", 0), _stein("kristall", 0)]
			t.grosse = [_stein("keks", 0), _stein("zwieback", 3), _stein("keks", 1), _stein("chips", 1), _stein("keks", 3), _stein("zwieback", 1), _stein("keks", 2), _stein("chips", 0)]
			t.stoff_boden = "keks_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.55, 1.25)
			t.groesse_mittel = Vector2(1.5, 2.1)
			t.klang_weg = "keks_bricht"
			t.klang_rutsch = "geroell"
			t.tiefe = 42.0
			t.rand = 17.0
			t.frisch = -24.0
		4:
			t.titel = "Schicht 4: Der Schlammsee"
			t.unter = "Zäh, dunkel, und es blubbert. Dem Sauger bleibt er im Hals stecken."
			t.stein = true
			t.schlamm = true
			for k in 5:
				t.sorten.append(_stein("batzen", k % 4))
			for k in 4:
				var s := _stein("insel", k)
				s.flach = [0.62, 0.55, 0.58, 0.8][k]
				t.grosse.append(s)
			t.stoff_boden = "schlamm_boden"
			t.je_m2 = 1.35
			t.groesse = Vector2(0.45, 0.95)
			t.groesse_mittel = Vector2(1.4, 1.9)
			t.klang_weg = "schlamm_blase"
			t.klang_rutsch = "insel_sackt"
			t.tiefe = 56.0
			t.rand = 17.0
			t.frisch = -38.0
		5:
			t.titel = "Schicht 5: Die Kaugummihöhle"
			t.unter = "Alles klebt, alles federt. Und gefroren ist es wie Glas."
			t.stein = true
			t.kaugummi = true
			for k in 5:
				t.sorten.append(_stein("kugel", k % 4))
			for k in 4:
				t.grosse.append(_stein("klumpen", k))
			t.stoff_boden = "kaugummi_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.4, 0.8)
			t.groesse_mittel = Vector2(1.2, 1.7)
			t.klang_weg = "kugel_kullert"
			t.klang_rutsch = "faden_dehnt_sich"
			t.tiefe = 70.0
			t.rand = 17.0
			t.frisch = -67.6
		6:
			t.titel = "Schicht 6: Die Fundgrube"
			t.unter = "Alles, was Bruno je verloren hat. Es klimpert bei jedem Schritt."
			t.stein = true
			t.fundgrube = true
			for k: int in KRAM:
				t.sorten.append(_stein("kleinkram", k))
			for k in 4:
				t.grosse.append(_stein("geruempel", k))
			t.stoff_boden = "fundgrube_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.4, 0.72)
			t.groesse_mittel = Vector2(1.0, 1.35)
			t.klang_weg = "muenze"
			t.klang_rutsch = "muenzlawine"
			t.klang_bruch = "haufen_bricht"
			t.tiefe = 84.0
			t.rand = 17.0
			t.frisch = -80.0
		7:
			t.titel = "Schicht 7: Die Milbenstadt"
			t.unter = "Unter dem Staub klopft es. Hier wohnt jemand."
			t.stein = true
			t.milben = true
			for k: int in [0, 2, 4]: # drei Flusen, zwei Müllbündel mit Schleife und Fähnchen
				t.sorten.append(_sorte("staubfluse", ["FluseNah%d" % k, "FluseMittel%d" % k, "FluseFern%d" % k], "fluse", "fluse", 1.0))
			for k in 2:
				t.sorten.append(_sorte("staubfluse", ["BuendelNah%d" % k, "BuendelMittel%d" % k, "BuendelFern%d" % k], "fluse", "fluse", 1.0))
			t.grosse.append(_sorte("milbenkruste", ["KrusteDachNah0", "KrusteDachFern0", "KrusteDachFern0"], "milbenkruste", "milbenkruste", 1.0))
			t.stoff_boden = "milben_staub"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.4, 0.75)
			t.groesse_mittel = Vector2(0.95, 1.2)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "lawine"
			t.klang_bruch = "kruste_klopf"
			t.tiefe = 98.0
			t.rand = 19.2
			t.frisch = -96.5
			t.trichter = Vector2(-1.0, 4.6)
		8:
			t.titel = "Schicht 8: Die Pupsschlote"
			t.unter = "Dunkel, warm, und es macht pff. Der Wind trägt das Gas."
			t.stein = true
			t.schlote = true
			for k: int in [3, 0, 4, 1, 2]: # zwei flache Flocken, drei Klumpen
				var s := _stein("russ", k)
				s.dicke = 0.22 if k >= 3 else 0.8
				t.sorten.append(s)
			for k in 4:
				t.grosse.append(_stein("kruste", k))
			t.stoff_boden = "schlot_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.32, 0.6)
			t.groesse_mittel = Vector2(0.95, 1.25)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "kruste_faellt"
			t.klang_bruch = "kruste_hebt"
			t.tiefe = 112.0
			t.rand = 17.0
			t.frisch = -110.8
			t.trichter = Vector2(3.0, 2.4)
		10:
			t.titel = "Schicht 10: Das Nest des Urfussels"
			t.unter = "Ganz unten. Hier atmet etwas."
			t.urnest = true
			for k in 5:
				t.sorten.append(_sorte("fussel", ["FusselNah%d" % k, "FusselFern%d" % k, "Knubbel%d" % k], "fussel", "fussel", 1.0))
			for k in 3:
				t.grosse.append(_sorte("fusselballen", ["Ballen%d" % k, "Ballen%d" % k, "Ballen%dFern" % k], "fussel", "fussel", 1.0))
			t.je_m2 = 1.5
			t.groesse = Vector2(0.45, 0.85)
			t.groesse_mittel = Vector2(1.1, 1.6)
			t.klang_bruch = "fell_loest"
			t.tiefe = 140.0
			t.rand = 19.0
			t.frisch = -138.8
			t.trichter = Vector2(0.0, 9.4)
		9:
			t.titel = "Schicht 9: Die Salzkristalle"
			t.unter = "Ganz still. Nur Licht, Farben und ein Ton."
			t.stein = true
			t.salz = true
			for k in 5:
				t.sorten.append(_sorte("gestein_salzkorn", ["SalzkornNah%d" % k, "SalzkornFern%d" % k, "SalzkornFern%d" % k], "salzkorn", "salzkorn_fern", 1.0))
			for k in 5:
				t.grosse.append(_sorte("gestein_salz", ["SalzNah%d" % k, "SalzMittel%d" % k, "SalzFern%d" % k], "salz", "salz_fern", 1.0))
			t.stoff_boden = "salz_boden"
			t.je_m2 = 1.35
			t.groesse = Vector2(0.24, 0.5)
			t.groesse_mittel = Vector2(0.62, 0.86)
			t.klang_weg = "salz_ton_6"
			t.klang_rutsch = "salz_rutscht"
			t.klang_bruch = "salz_zerspringt"
			t.tiefe = 126.0
			t.rand = 17.0
			t.frisch = -125.0
			t.trichter = Vector2(3.0, 2.4)
		11:
			t.titel = "Schicht 11: Der Haarspraywald"
			t.unter = "Eins, zwei, drei, JETZT."
			t.stein = true
			t.lack = true
			for k in 5:
				t.sorten.append(_sorte("gestein_lacksplitter", ["LacksplitterNah%d" % k, "LacksplitterMittel%d" % k, "LacksplitterFern%d" % k], "lacksplitter", "lacksplitter", 1.25))
				t.sorten[-1].dicke = 0.4
			t.stoff_boden = "lack_boden"
			t.je_m2 = 1.35
			t.groesse = Vector2(0.35, 0.7)
			t.groesse_mittel = Vector2(1.0, 1.4)
			t.klang_weg = "lacksplitter"
			t.klang_rutsch = "splitter_rollen"
			t.klang_bruch = "stachel_riss"
			t.tiefe = 22.0
			t.rand = 17.0
			t.frisch = -20.9
			t.trichter = Vector2(1.6, 11.4)
		12:
			t.titel = "Schicht 12: Das Glitzermoor"
			t.unter = "Zwei Jahre Konfetti, und irgendwo darunter spielt Musik."
			t.stein = true
			t.moor = true
			for k: int in [0, 5, 0, 5, 0]: # Platzhalter, bis es gestein_paillette gibt: flache Scheiben, dazwischen Splitter
				t.sorten.append(_stein("kleinkram", 0) if k == 0 else _stein("kristall", 1))
			for k in 4: # Platzhalter, bis es gestein_glitzerklumpen gibt
				t.grosse.append(_stein("klumpen", k))
			t.stoff_boden = "moor_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.4, 0.75)
			t.groesse_mittel = Vector2(1.0, 1.4)
			t.klang_weg = "splitter_rollen"
			t.klang_rutsch = "splitter_rollen"
			t.klang_bruch = "klumpen_fump"
			t.tiefe = 42.0
			t.rand = 17.0
			t.frisch = -38.0
			t.trichter = Vector2(4.6, 11.4)
		16:
			t.titel = "Schicht 16: Die Höhle des Ohrwurms"
			t.unter = "Hier singt jemand. Schon ziemlich lange."
			t.stein = true
			t.wurm = true
			for k in 5: # drei Noten, zwei Wachskrümel
				t.sorten.append(_sorte("wurm", ["Note%d" % k, "Note%d" % k, "NoteFern%d" % k], "klangnote", "klangnote", 1.0))
			t.grosse.append(_sorte("wurm", ["Wabe0", "Wabe0", "WabeFern0"], "klangwabe", "klangwabe", 1.0))
			t.grosse[0].dicke = 0.3
			t.stoff_boden = "rillen_boden"
			t.je_m2 = 1.45
			t.groesse = Vector2(0.42, 0.72)
			t.groesse_mittel = Vector2(1.0, 1.35)
			t.klang_weg = "note_saug_0"
			t.klang_rutsch = "wabe_blatt_0"
			t.klang_bruch = "wabe_schub_0"
			t.tiefe = 122.0
			t.rand = 17.0
			t.frisch = -121.0
			t.trichter = Vector2(0.0, -14.7) # dort kreuzt sich sein Gang in der Mitte, außen bleibt Platz
		13:
			t.titel = "Schicht 13: Der Piercingring"
			t.unter = "Oben ist, wo die Füße sind."
			t.stein = true
			t.rost = true
			for n: String in ["Rostkrume%s0", "Rostkrume%s2", "Rostschuppe%s0", "Rostkrume%s4", "Rostschuppe%s1"]: # Krümel, dazwischen dünnes Laub
				var stoff := "rostkrume" if n.begins_with("Rostkrume") else "rostschuppe"
				t.sorten.append(_sorte("gestein_rostkrume", [n % "Nah", n % "Mittel", n % "Fern"], stoff, stoff, 1.0))
				t.sorten[-1].dicke = 0.6 if stoff == "rostkrume" else 0.2
			for k in 3:
				t.grosse.append(_sorte("gestein_rostplatte", ["RostfelsNah%d" % k, "RostfelsMittel%d" % k, "RostfelsFern%d" % k], "rostfels", "rostfels", 2.7))
				t.grosse[-1].dicke = 0.6
			t.stoff_boden = "rost_boden"
			t.je_m2 = 1.4
			t.groesse = Vector2(0.35, 0.65)
			t.groesse_mittel = Vector2(1.0, 1.4)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "splitter_rollen"
			t.klang_bruch = "rost_springt"
			t.tiefe = 56.0
			t.rand = 17.0
			t.frisch = -54.0
			t.trichter = Vector2(1.6, 11.4)
		17:
			t.titel = "Schicht 17: Brunos Schlafzimmer"
			t.unter = "Das war mal ein Horizont."
			t.stein = true
			t.zimmer = true
			for form: String in Moebelform.HAUSRAT:
				t.sorten.append(_sorte("moebelform", [form, form + "|grob", form + "|grob"], "hausrat", "hausrat", 1.0))
				t.sorten[-1].dicke = 0.4
			var s := _sorte("moebelform", ["schublade", "schublade|grob", "schublade|grob"], "moebel", "moebel", 1.0)
			t.grosse.append(s)
			t.stoff_boden = "zimmer_boden"
			t.je_m2 = 1.35
			t.groesse = Vector2(0.4, 0.75)
			t.groesse_mittel = Vector2(1.0, 1.4)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "lawine"
			t.klang_bruch = "falten_1"
			t.tiefe = 24.0
			t.rand = 17.0
			t.frisch = -22.9
			t.trichter = Hausplan.TRICHTER # vor dem Haus, so bleibt das Zimmer ein Zimmer
		19:
			WolkenPlatzhalter.anmelden()
			t.titel = "Schicht 19: Die Wolkenwolle"
			t.unter = "Hier ist zum ersten Mal ganz viel Platz."
			t.himmel = true
			for k in 5: # drei Flocken, zwei Ballen
				var name := "Watte%s" if k < 3 else "Ballen%s"
				t.sorten.append(_sorte("wolken", [name % "Nah%d" % k, name % "Fern%d" % k, name % "Fern%d" % k], "watte", "watte", 1.0))
			t.grosse.append(_sorte("wolken", ["GewitterNah0", "GewitterFern0", "GewitterFern0"], "gewitter", "gewitter", 1.0))
			t.stoff_boden = "wolken_boden"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.55, 1.0)
			t.groesse_mittel = Vector2(1.5, 2.0)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "lawine"
			t.klang_bruch = "gewitter_schub_0"
			t.tiefe = 96.0
			t.rand = 17.0
			t.frisch = -90.0
			t.trichter = Vector2(3.0, 3.4)
		15:
			t.titel = "Schicht 15: Das Milben-Festival"
			t.unter = "Alle sind da. Und die Motten klauen, was nicht festgebunden ist."
			t.stein = true
			t.festival = true
			# Platzhalter, bis es gestein_festmuell gibt: Popcorn, Becher, Kronkorken und verschnürte Säcke
			t.sorten = [_stein("kugel", 0), _stein("kleinkram", 4), _stein("kugel", 2), _stein("kleinkram", 0)]
			t.sorten.append(_sorte("staubfluse", ["BuendelNah0", "BuendelMittel0", "BuendelFern0"], "fluse", "fluse", 1.0))
			t.grosse.append(_stein("kugel", 0)) # nur für Maße, die Nester zeichnet mottennester.gd
			t.stoff_boden = "samtwiese"
			t.je_m2 = 1.5
			t.groesse = Vector2(0.35, 0.7)
			t.groesse_mittel = Vector2(0.95, 1.3)
			t.klang_weg = "plopp_klein"
			t.klang_rutsch = "lawine"
			t.klang_bruch = "nest_schub_0"
			t.tiefe = 98.0
			t.rand = 17.0
			t.frisch = -95.6
			t.trichter = Vector2(3.4, 9.4)
		_:
			if nr_ == 2:
				t.titel = "Schicht 2: Das Fusseltal"
				t.unter = "Ein ganzes Tal voller Fusseln. Und irgendwo darunter ein Ring."
			for k in 5:
				t.sorten.append(_sorte("fussel", ["FusselNah%d" % k, "FusselFern%d" % k, "Knubbel%d" % k], "fussel", "fussel", 1.0))
			for k in 3:
				t.grosse.append(_sorte("fusselballen", ["Ballen%d" % k, "Ballen%d" % k, "Ballen%dFern" % k], "fussel", "fussel", 1.0))
	return t

static func _sorte(datei: String, namen: Array, stoff: String, stoff_fern: String, mass: float) -> Sorte:
	var s := Sorte.new()
	s.datei = datei
	s.namen = namen
	s.stoff = stoff
	s.stoff_fern = stoff_fern
	s.mass = mass
	s.art = stoff
	return s

static func _stein(art: String, k: int) -> Sorte:
	var gross := art.capitalize()
	var s := _sorte("gestein_" + art, [gross + "Nah%d" % k, gross + "Mittel%d" % k, gross + "Fern%d" % k], art, art + "_fern", 2.0)
	s.dicke = {"keks": 0.6, "zwieback": 0.55, "chips": 0.32, "kristall": 1.0, "insel": 0.42, "batzen": 0.4, "kugel": 1.0, "klumpen": 0.85, "geruempel": 0.95, "kleinkram": 0.5, "russ": 0.8, "kruste": 0.28}[art]
	return s

## Netz auf 1 m Größe gebracht. "Knubbel" sind grobe Kugeln für ferne Fusseln.
static func _netz(datei: String, name: String, mass: float) -> Mesh:
	var k := datei + "/" + name
	if _netze.has(k):
		return _netze[k]
	var m: Mesh
	if datei == "moebelform": # Platzhalter aus dem Programm statt aus Blender
		m = Moebelform.netz(name.get_slice("|", 0), not name.contains("|"))
	elif name.begins_with("Note"):
		m = WurmPlatzhalter.note(int(name[-1]), name.contains("Fern"))
	elif name.begins_with("Wabe"):
		m = WurmPlatzhalter.wabe(int(name[-1]), not name.contains("Fern"))
	elif name.begins_with("Knubbel"):
		m = Fusselfeld.knubbel(int(name[-1]))
	elif datei == "wolken":
		m = WolkenPlatzhalter.netz(name)
	else:
		m = Look.netz(datei, name)
		if mass != 1.0:
			var klein := ArrayMesh.new()
			for f in m.get_surface_count():
				var a := m.surface_get_arrays(f)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				for i in v.size():
					v[i] /= mass
				a[Mesh.ARRAY_VERTEX] = v
				klein.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m = klein
	_netze[k] = m
	return m

func farbe(z: RandomNumberGenerator) -> Color:
	if schlamm:
		return Color("6b4527").lerp(Color("8a5c34"), z.randf())
	if kaugummi:
		return Look.kaugummi_farbe(z)
	if fundgrube:
		return MUENZEN[mini(2, int(z.randf() * 3.0))]
	if urnest: # sehr alt, grau und silbrig, dazwischen Reste aus allen Schichten
		return Look.fussel_farbe(z) if z.randf() < 0.14 else FELLTON[mini(3, int(z.randf() * 4.0))]
	if milben:
		return STAUB[mini(3, int(z.randf() * 4.0))]
	if salz:
		return Color(Look.SALZ_TOENE[mini(6, int(z.randf() * 7.0))])
	if schlote:
		return Color("4a403c").lerp(Color("2c2624"), z.randf())
	if lack:
		return (LACK[mini(4, int(z.randf() * 5.0))] as Color).srgb_to_linear() * z.randf_range(1.1, 1.6)
	if wurm:
		return Color("ffb638").srgb_to_linear() * 1.25 if z.randf() < 0.34 else (Color("3a1d10").lerp(Color("5a2f16"), z.randf()))
	if himmel:
		return Color.WHITE.lerp(Color(0.86, 0.91, 1.0), z.randf())
	if zimmer:
		return (HAUSRAT[mini(HAUSRAT.size() - 1, int(z.randf() * HAUSRAT.size()))] as Color).srgb_to_linear() * z.randf_range(0.9, 1.25)
	if moor:
		return (GLITZER[mini(4, int(pow(z.randf(), 1.4) * 5.0))] as Color).srgb_to_linear() * z.randf_range(0.9, 1.4)
	if rost:
		return ROSTTOENE[mini(ROSTTOENE.size() - 1, int(z.randf() * ROSTTOENE.size()))]
	if festival:
		return (FESTMUELL[mini(4, int(pow(z.randf(), 1.3) * 5.0))] as Color).srgb_to_linear()
	return Look.keks_farbe(z.randf()) if stein else Look.fussel_farbe(z)

## Damit wird das Netz eingefärbt: Steine bringen ihre Farbe selbst mit, nur Gold bleibt Gold.
func toenung(f: Color, gold: bool) -> Color:
	return f if not stein or kaugummi or lack or moor or wurm or rost or zimmer or festival else (Color(2.2, 1.35, 0.3) if gold else Color.WHITE)

## Münzen gibt es in drei Metallen, alles andere behält seine Farbe.
static func muenzton(f: Color) -> Color:
	if f.b > 0.6:
		return Color(0.95, 1.15, 1.9)
	return Color.WHITE if f.g > 0.5 else Color(0.92, 0.62, 0.62)

## Fester Grund unter der Masse, ab Schicht 5.
func grund(x: float, z: float) -> float:
	if not urnest:
		return -tiefe
	var r := maxf(0.0, sqrt(x * x + z * z) - KESSEL_AB) / (rand - KESSEL_AB)
	return -tiefe + KESSEL_HOCH * r * r

## Höhe der frischen Oberfläche.
func oberflaeche(x: float, z: float) -> float:
	if urnest: # der Nestwall: ein lockerer Ring, in der Mitte und am Trichter flach
		var r := sqrt(x * x + z * z)
		var w := atan2(x, z)
		var wall := exp(-pow((r - 12.6 - 0.8 * sin(w * 3.0)) / 2.6, 2.0)) * (1.5 + 0.5 * sin(w * 5.0 + 1.0))
		wall *= smoothstep(0.12, 0.45, absf(w))
		return grund(x, z) + 0.35 + wall + 0.12 * sin(x * 1.3) * cos(z * 1.1)
	if nr == 9: # eine dünne Schicht Körner auf glattem Grund
		return Look.salz_hoehe(x, z) + 0.5
	if nr == 8:
		return _krater(x, z)
	if nr == 6:
		return _duenen(x, z)
	if nr == 5:
		return _hoehle(x, z)
	if lack:
		return _gekaemmt(x, z)
	if moor:
		return _wackelpudding(x, z)
	if wurm:
		return _schnecke(x, z)
	if rost:
		return _staubkringel(x, z)
	if himmel:
		return _bruch(x, z) # drei Bänke mit einer Rampe, dieselbe Form wie im Steinbruch
	if zimmer:
		return _flusen(x, z)
	if festival:
		return _festwiese(x, z)
	return _becken(x, z) if nr == 4 else (_bruch(x, z) if nr == 3 else _tal(x, z))

## Fusseltal: Hügel im Kreis, in der Mitte eine Mulde, zum Eingang (+Z) eine sanfte Rutsche.
func _tal(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var w := atan2(x, z)
	var h := frisch + 4.2 * smoothstep(5.0, 11.0, r)
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0 + sin(k * 2.7) * 0.22
		var d := Vector2(x - sin(a) * (11.5 + 2.2 * sin(k * 1.9)), z - cos(a) * (11.5 + 2.2 * sin(k * 1.9))).length()
		h += (3.2 + 1.8 * sin(k * 4.1)) * exp(-d * d / (9.0 + 3.0 * cos(k * 3.3)))
	h += 0.35 * sin(x * 1.7 + z * 0.6) * cos(z * 1.4 - x * 0.4)
	return lerpf(h, lerpf(-7.5, -1.6, smoothstep(6.0, 19.0, r)), smoothstep(0.42, 0.12, absf(w)) * smoothstep(4.0, 9.0, r))

## Krümelbruch: drei Terrassen wie in einem Steinbruch, eine Rampe windet sich hinunter, zwei Schutthalden an der Wand.
func _bruch(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var w := atan2(x, z)
	var beule := 0.9 * sin(w * 3.0 + 0.6) + 0.6 * sin(w * 5.0 + 2.0)
	var h := frisch
	h += 2.3 * smoothstep(4.6, 6.6, r + beule)
	h += 2.5 * smoothstep(8.9, 11.0, r + beule * 0.8)
	h += 2.6 * smoothstep(13.2, 15.2, r + beule * 0.6)
	var rampe := frisch + 7.4 * fposmod(w / TAU + 0.1, 1.0)
	h = lerpf(h, rampe, 0.75 * smoothstep(1.7, 0.4, absf(r - 10.0)))
	for q: Vector3 in [Vector3(11.5, -8.5, 3.4), Vector3(-13.0, 3.0, 2.8), Vector3(-3.0, -13.0, 2.2)]:
		h += q.z * exp(-Vector2(x - q.x, z - q.y).length_squared() / 11.0)
	return h + 0.18 * sin(x * 1.9) * cos(z * 1.7)

## Fundgrube: zwei lange Dünen mit flachem Anstieg und steiler Seite. Ihre Kämme treffen sich in der Mitte.
func _duenen(x: float, z: float) -> float:
	var a := _kamm(z * 0.92 + x * 0.38 + 3.0 - 2.2 * sin(x * 0.21 + 0.6)) * (6.6 + 1.2 * sin(x * 0.17 + 2.0))
	var b := _kamm(-x * 0.95 + z * 0.3 + 5.5 - 1.8 * sin(z * 0.24)) * 5.4 * smoothstep(-5.0, 3.0, z)
	var c := _kamm(-(z * 0.8 - x * 0.6) - 11.0) * 4.2
	var rand_hoch := 1.6 * smoothstep(11.0, 17.0, sqrt(x * x + z * z))
	return -82.4 + maxf(maxf(a, b), c) + rand_hoch + 0.1 * sin(x * 2.1 + z * 0.7) * cos(z * 1.6)

static func _kamm(d: float) -> float:
	return pow(clampf(1.0 + d / 11.0, 0.0, 1.0), 1.35) if d < 0.0 else pow(clampf(1.0 - d / 5.8, 0.0, 1.0), 1.25)

## Kaugummihöhle: weiche Wellen, zum Rand hin etwas höher.
func _hoehle(x: float, z: float) -> float:
	return -68.8 + 1.1 * sin(x * 0.27 + 1.0) * sin(z * 0.23 + 0.4) + 0.5 * sin(x * 0.6) * cos(z * 0.5) + (x * x + z * z) * 0.010

const SCHLOTGRUND := -112.0

## Kraterland: weiche Wellen, um jeden Schlot ein ebener Fuß mit einer flachen Rinne, in der das Gas liegen bleibt.
static func _krater(x: float, z: float) -> float:
	var h := SCHLOTGRUND + 0.9 + 0.7 * sin(x * 0.24 + 1.0) * sin(z * 0.21 + 0.4) + 0.35 * sin(x * 0.55) * cos(z * 0.5) + (x * x + z * z) * 0.008
	for q: Array in Look.SCHLOTE:
		var d := Vector2(x - q[0], z - q[1]).length()
		h = lerpf(h, SCHLOTGRUND + 1.2, smoothstep(5.0, 2.2, d)) - 0.5 * exp(-pow((d - 5.2) / 1.6, 2.0))
	return h

## Die Haut darunter: dieselben Wellen, nur flacher. Die Schlote stehen fest darauf.
static func schlothaut(x: float, z: float) -> float:
	var h := SCHLOTGRUND + 0.12 * sin(x * 0.31) * cos(z * 0.27) + (x * x + z * z) * 0.0035
	for q: Array in Look.SCHLOTE:
		h = lerpf(h, SCHLOTGRUND + 1.2, smoothstep(5.0, 2.2, Vector2(x - q[0], z - q[1]).length()))
	return minf(h, _krater(x, z))

const ENTE := Vector2(-6.0, -4.6)
const RAMPEN := [0.3, 2.3]             # Richtungen, in denen man bequem hinauf- und hinunterläuft

## Schlammsee: vier Terrassen laufen als Ringe um die Wand, zwei Rampen verbinden sie, für die Ente gibt es einen Absatz.
func _becken(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var w := atan2(z, x)
	var q := r + 0.8 * sin(w * 3.0 + 1.0) + 0.4 * sin(w * 7.0)
	var h := -50.5 + 0.5 * smoothstep(3.0, 4.5, r) + 4.0 * smoothstep(5.2, 6.9, q) + 4.0 * smoothstep(9.4, 11.1, q) + 4.5 * smoothstep(13.0, 14.8, q)
	var hang := lerpf(-50.0, -37.6, clampf((r - 3.6) / 12.0, 0.0, 1.0))
	for a: float in RAMPEN:
		h = lerpf(h, hang, smoothstep(2.6, 1.5, absf(angle_difference(atan2(x, z), a)) * r) * smoothstep(2.6, 4.0, r))
	h = lerpf(h, -46.6, smoothstep(6.2, 4.4, Vector2((x - ENTE.x) * 0.8, z - ENTE.y).length()))
	return h + 0.22 * sin(x * 0.9) * sin(z * 0.8) * smoothstep(2.6, 4.0, r)

## Haarspraywald: ein flacher Lackfilm. Zwischen den Reihen liegen die Splitter in Wällen, wie vom Kamm geschoben.
func _gekaemmt(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var wall := 0.5 + 0.5 * cos((r - 5.7) * TAU / 2.55)
	return frisch - 0.45 + 0.75 * wall + 0.25 * sin(atan2(x, z) * 9.0 + r * 0.7) + 0.5 * smoothstep(12.0, 17.0, r)

## Brunos Haus: Hausrat und Staub, knöcheltief in der Mitte, zu den Außenwänden hin in Wehen
func _flusen(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	return frisch - 0.35 + 0.25 * sin(x * 0.55 + 1.3) * cos(z * 0.5) + 0.18 * sin(x * 1.1 - z * 0.8) + 0.9 * smoothstep(9.0, 16.5, r)

## Glitzermoor: weite, weiche Wellen wie Wackelpudding, am Rand etwas höher
func _wackelpudding(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	return frisch - 0.3 + 0.35 * sin(x * 0.42 + 0.7) * cos(z * 0.38) + 0.2 * sin(x * 0.9 - z * 0.7) + 0.7 * smoothstep(12.0, 17.0, r)

## Höhle des Ohrwurms: Die Noten liegen in flachen Wellen, die sich wie Rillen um die Säule drehen. An der Säule selbst liegt nichts.
func _schnecke(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	var w := atan2(x, z)
	var h := frisch - 0.35 + 0.42 * sin(r * 1.35 - w * 2.0) + 0.7 * smoothstep(11.5, 17.0, r)
	return lerpf(-tiefe, h, smoothstep(Ohrwurm.SAEULE_R + 0.3, Ohrwurm.SAEULE_R + 1.6, r))

## Piercingring: eine flache Mulde aus Roststaub, in Kringeln gelegt wie Sand auf einer klingenden Platte
func _staubkringel(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	return frisch - 0.2 + 0.22 * cos(r * 1.9 + 0.6 * sin(atan2(x, z) * 6.0)) + 0.9 * smoothstep(9.0, 17.0, r)

## Festwiese: eine weite, sanfte Senke. Zum Rand steigt sie an wie die Ränge eines Stadions, dort steht die Menge.
func _festwiese(x: float, z: float) -> float:
	var r := sqrt(x * x + z * z)
	return frisch - 0.25 + 0.3 * sin(x * 0.31 + 1.1) * cos(z * 0.27) + 0.12 * sin(x * 0.8 + z * 0.6) + 2.6 * smoothstep(9.0, 17.5, r)
