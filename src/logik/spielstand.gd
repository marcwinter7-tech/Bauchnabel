class_name Spielstand
extends RefCounted
## Alles, was gespeichert wird. Keine Anzeige, keine 3D-Objekte.

const VERSION := 2

var geld := 0.0
var verdient := 0.0
var spielzeit := 0.0
var stufen: Dictionary = {}
var spieler: Dictionary = {}        # Profil -> {"wahl": {gruppe: id}, "tank": []}
var spielerzahl_preis := 1          # Koop-Faktor für Preise
var schicht_nr := 1                 # tiefste erreichte Schicht
var nieser := 0                     # Zahl der Großen Nieser
var letzter_knopf := 0.0            # Spielzeit, als zuletzt etwas Neues angenäht wurde
var perlmutt := 0                   # Perlmuttknöpfe, Währung für Umbauten
var funde: Dictionary = {}          # Fundstück -> Anzahl
var lagen: Dictionary = {}          # Schicht ab 2 -> Zustand, siehe lage_beginnen()
var fussel_gesamt := 0              # Zähler für die Statistik

# --- Schicht 1 (Haardschungel) ---
var spielerzahl_menge := 1          # steht seit Beginn der Schicht fest
var geraeumt := 0.0
var gesamt := 0.0
var lose := 0                       # lose Fusseln beim Speichern
var haare_duenn: PackedFloat32Array = []   # Rest-Schnittpunkte, 0 = gefällt und liegt, -1 = weg
var haare_dick: PackedFloat32Array = []
var nester: PackedFloat32Array = []        # Rest-Fusseln, 0 = weg
var knopf_rot := false
var ereignisse: Dictionary = {}     # id -> true
var zeit_seit_sauger := -1.0
var durchbruch := false
var seit_nachrieseln := 0.0
var flaum := ""                     # gemähte Stellen, klein gepackt

func schicht_beginnen(bal: Balancing, anzahl_spieler: int) -> void:
	spielerzahl_menge = anzahl_spieler
	spielerzahl_preis = anzahl_spieler
	var f := bal.koop_menge(anzahl_spieler)
	geraeumt = 0.0
	gesamt = 0.0
	for name: String in bal.start()["objekte"]:
		var o := bal.objekt(name)
		gesamt += roundf(float(o["anzahl"]) * f) * (float(o["fussel"]) + float(o.get("laesst_fallen_fussel", 0)))
	lose = int(roundf(float(bal.objekt("fussel_lose")["anzahl"]) * f))
	haare_duenn = _voll(bal, "haar_duenn", "schnittpunkte", f)
	haare_dick = _voll(bal, "haar_dick", "schnittpunkte", f)
	nester = _voll(bal, "fusselnest", "fussel", f)
	ereignisse = {}
	zeit_seit_sauger = -1.0
	durchbruch = false

func _voll(bal: Balancing, name: String, feld: String, f: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(roundf(float(bal.objekt(name)["anzahl"]) * f)))
	a.fill(maxf(1.0, float(bal.objekt(name)[feld])))
	return a

## Tausende Haare als kurzer Text: s steht, l liegt, w weg.
static func _packen(a: PackedFloat32Array) -> String:
	var b := PackedByteArray()
	b.resize(a.size())
	for i in a.size():
		b[i] = 115 if a[i] > 0.0 else (108 if a[i] == 0.0 else 119)
	return b.get_string_from_ascii()

static func _auspacken(t: String) -> PackedFloat32Array:
	var b := t.to_ascii_buffer()
	var a := PackedFloat32Array()
	a.resize(b.size())
	for i in b.size():
		a[i] = 1.0 if b[i] == 115 else (0.0 if b[i] == 108 else -1.0)
	return a

## Legt eine Schicht ab Nummer 2 frisch an. Die Welt füllt Masse und Brocken selbst ein und meldet sie beim Speichern.
func lage_beginnen(bal: Balancing, nr: int) -> void:
	lagen[nr] = {"geraeumt": 0.0, "noetig": float(bal.schicht(nr)["masse"]) * bal.koop_menge(spielerzahl_preis), "spieler": spielerzahl_preis,
		"verdient": 0.0, "zeit": 0.0, "durchbruch": false, "welt": {}}

func lage() -> Dictionary:
	return lagen.get(schicht_nr, {})

## Fortschritt der tiefsten Schicht, 0 bis 1. 1 = bereit für den Durchbruch
func anteil(bal: Balancing) -> float:
	if schicht_nr >= 2:
		return clampf(float(lage()["geraeumt"]) / maxf(1.0, float(lage()["noetig"])), 0.0, 1.0)
	return clampf(geraeumt / maxf(1.0, gesamt * float(bal.start()["durchbruch_anteil"])), 0.0, 1.0)

func geraeumt_buchen(nr: int, menge: float) -> void:
	if nr <= 1:
		geraeumt += menge
	elif lagen.has(nr):
		lagen[nr]["geraeumt"] += menge

## Ist die tiefste Schicht schon durchbrochen? Nur so bei der letzten, die es im Spiel bisher gibt.
func unten_offen() -> bool:
	return durchbruch if schicht_nr <= 1 else bool(lage()["durchbruch"])

func spieler_daten(profil: String) -> Dictionary:
	if not spieler.has(profil):
		spieler[profil] = {"wahl": {}, "tank": []}
	return spieler[profil]

func als_daten() -> Dictionary:
	return {
		"version": VERSION, "geld": geld, "verdient": verdient, "spielzeit": spielzeit,
		"stufen": stufen.duplicate(), "spieler": spieler.duplicate(true),
		"spielerzahl_preis": spielerzahl_preis, "schicht_nr": schicht_nr, "fussel_gesamt": fussel_gesamt,
		"nieser": nieser, "letzter_knopf": letzter_knopf, "perlmutt": perlmutt, "funde": funde.duplicate(), "lagen": _lagen_text(),
		"schicht1": {
			"spielerzahl_menge": spielerzahl_menge, "geraeumt": geraeumt, "gesamt": gesamt, "lose": lose,
			"haare_duenn": _packen(haare_duenn), "haare_dick": Array(haare_dick), "nester": Array(nester),
			"knopf_rot": knopf_rot, "ereignisse": ereignisse.duplicate(), "zeit_seit_sauger": zeit_seit_sauger,
			"durchbruch": durchbruch, "seit_nachrieseln": seit_nachrieseln,
			"flaum": flaum,
		},
	}

func _lagen_text() -> Dictionary:
	var aus := {}
	for nr: int in lagen:
		aus[str(nr)] = (lagen[nr] as Dictionary).duplicate(true)
	return aus

static func aus_daten(d: Dictionary) -> Spielstand:
	var s := Spielstand.new()
	s.geld = float(d.get("geld", 0.0))
	s.verdient = float(d.get("verdient", 0.0))
	s.spielzeit = float(d.get("spielzeit", 0.0))
	for id: String in d.get("stufen", {}):
		s.stufen[id] = int(d["stufen"][id])
	s.spieler = (d.get("spieler", {}) as Dictionary).duplicate(true)
	s.spielerzahl_preis = int(d.get("spielerzahl_preis", 1))
	s.schicht_nr = int(d.get("schicht_nr", 1))
	s.fussel_gesamt = int(d.get("fussel_gesamt", 0))
	s.nieser = int(d.get("nieser", 0))
	s.letzter_knopf = float(d.get("letzter_knopf", 0.0))
	s.perlmutt = int(d.get("perlmutt", 0))
	for id: String in d.get("funde", {}):
		s.funde[id] = int(d["funde"][id])
	for nr: String in d.get("lagen", {}):
		s.lagen[int(nr)] = (d["lagen"][nr] as Dictionary).duplicate(true)
	var a: Dictionary = d.get("schicht1", {})
	s.spielerzahl_menge = int(a.get("spielerzahl_menge", 1))
	s.geraeumt = float(a.get("geraeumt", 0.0))
	s.gesamt = float(a.get("gesamt", 0.0))
	s.lose = int(a.get("lose", 0))
	s.haare_duenn = _auspacken(str(a.get("haare_duenn", "")))
	s.haare_dick = PackedFloat32Array(a.get("haare_dick", []))
	s.nester = PackedFloat32Array(a.get("nester", []))
	s.knopf_rot = bool(a.get("knopf_rot", false))
	s.ereignisse = (a.get("ereignisse", {}) as Dictionary).duplicate()
	s.zeit_seit_sauger = float(a.get("zeit_seit_sauger", -1.0))
	s.durchbruch = bool(a.get("durchbruch", false))
	s.seit_nachrieseln = float(a.get("seit_nachrieseln", 0.0))
	s.flaum = str(a.get("flaum", ""))
	return s
