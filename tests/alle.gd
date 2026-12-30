extends Node
## Alle Regel-Tests. Aufruf: godot --headless --path . res://tests/alle.tscn

var _fehler := 0
var _geprueft := 0

func gleich(a: Variant, b: Variant, was: String) -> void:
	_geprueft += 1
	var ok: bool = is_equal_approx(a, b) if (a is float or b is float) else a == b
	if not ok:
		_fehler += 1
		printerr("FEHLER  %s: %s statt %s" % [was, a, b])

func wahr(x: bool, was: String) -> void:
	gleich(x, true, was)

func _ready() -> void:
	for m in get_method_list():
		if (m["name"] as String).begins_with("test_"):
			await call(m["name"])
	print("%d Prüfungen, %d Fehler" % [_geprueft, _fehler])
	get_tree().quit(1 if _fehler else 0)

func _frisch(spieler := 1) -> Spielstand:
	var s := Spielstand.new()
	s.schicht_beginnen(Spiel.bal, spieler)
	return s

func test_zahlen() -> void:
	gleich(Zahlen.kurz(0), "0", "null")
	gleich(Zahlen.kurz(9999.9), "9.999", "abrunden")
	gleich(Zahlen.kurz(12345), "12.345", "ausgeschrieben")
	gleich(Zahlen.kurz(1000000), "1,00 Mio.", "million genau")
	gleich(Zahlen.kurz(999999), "999.999", "bis zur Million ausgeschrieben")
	gleich(Zahlen.kurz(1999999), "1,99 Mio.", "nie aufrunden")
	gleich(Zahlen.kurz(4.69e38), "469 Sext.", "spät")
	gleich(Zahlen.kurz(2.5e12), "2,50 Bio.", "billion")
	gleich(Zahlen.kurz(1e60), "1,00e60", "riesig")
	gleich(Zahlen.zeit(3725), "1:02:05", "zeit")

func test_balancing_vollstaendig() -> void:
	var bekannt := Spiel.bal.grundwerte()
	for u in Spiel.bal.upgrades:
		for b: String in u["braucht"]:
			wahr(Spiel.bal.nach_id.has(b), "%s braucht %s" % [u["id"], b])
		for e: Dictionary in u["wirkung"]:
			wahr(e["op"] in ["mal", "plus", "frei"], "Wirkungsart " + str(e["op"]))
			if e["op"] == "mal":
				wahr(bekannt.has(e["wert"]) or int(u["schicht"]) > 1, "%s wirkt auf unbekannten Wert %s" % [u["id"], e["wert"]])

func test_kaufen() -> void:
	var b := Spiel.bal
	var s := _frisch()
	gleich(Kaeufe.status(b, s, "handsauger"), Kaeufe.Status.ZU_TEUER, "ohne Geld")
	gleich(Kaeufe.status(b, s, "motor"), Kaeufe.Status.RAETSEL, "ein Schritt weiter ist ???")
	gleich(Kaeufe.status(b, s, "grosses_maul"), Kaeufe.Status.VERSTECKT, "zwei Schritte weiter")
	wahr(not Kaeufe.kaufen(b, s, "handsauger"), "kauf ohne geld")
	s.geld = 1000.0
	wahr(Kaeufe.kaufen(b, s, "handsauger"), "kauf")
	gleich(s.geld, 1000.0 - float(b.nach_id["handsauger"]["preis"]), "abgebucht")
	wahr(not Kaeufe.kaufen(b, s, "handsauger"), "nicht doppelt")
	wahr(Kaeufe.kaufen(b, s, "motor"), "motor 1")
	var erwartet := roundf(float(b.nach_id["motor"]["preis"]) * float(b.nach_id["motor"]["preis_faktor"]))
	gleich(Kaeufe.preis(b, s, "motor"), erwartet, "preis steigt")
	var w := Kaeufe.werte(b, s, "x")
	gleich(w["saugkraft"], float(b.grundwerte()["saugkraft"]) * 1.3, "motor wirkt")
	gleich(w["handsauger"], 1.0, "freigeschaltet")

func test_duesenwahl() -> void:
	var b := Spiel.bal
	var s := _frisch()
	s.geld = 1e9
	for id: String in ["handsauger", "motor", "grosses_maul", "duese_breit"]:
		wahr(Kaeufe.kaufen(b, s, id), "kauft " + id)
	wahr(not Kaeufe.kaufen(b, s, "duese_lang"), "zweite Düse kostet nicht noch einmal")
	var g := b.grundwerte()
	gleich(Kaeufe.werte(b, s, "a")["saug_winkel_grad"], float(g["saug_winkel_grad"]) * 1.8, "breit gewählt")
	s.spieler_daten("b")["wahl"]["duese"] = "duese_lang"
	gleich(Kaeufe.werte(b, s, "b")["saug_reichweite"], float(g["saug_reichweite"]) * 2.0, "b hat lang")
	gleich(Kaeufe.werte(b, s, "b")["saug_winkel_grad"], float(g["saug_winkel_grad"]), "b ohne breit")
	gleich(Kaeufe.werte(b, s, "a")["saug_reichweite"], float(g["saug_reichweite"]), "a unverändert")

func test_muehle() -> void:
	var b := Spiel.bal
	var m := Muehlenwerk.new()
	var w := {"preis": 1.0, "schwung_bonus_max": 0.5}
	gleich(m.treffer(b, w, 1.0, 1.0), 1.0, "erster treffer ohne schwung")
	for i in 200:
		m.treffer(b, w, 1.0, 1.0)
	gleich(m.schwung, 1.0, "schwung gedeckelt")
	gleich(m.treffer(b, w, 1.0, 10.0), 15.0, "voller schwung zahlt 50 %")
	m.vergehen(b, 1.9)
	gleich(m.schwung, 1.0, "haltezeit")
	for i in 100:
		m.vergehen(b, 0.1)
	gleich(m.schwung, 0.0, "läuft aus")

func test_gutschrift_ist_anzeige() -> void:
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(9)
	Spiel.stand.stufen = {"handsauger": 1, "schwung": 1, "mahlwerk": 2}
	Spiel._werte_puffer.clear()
	var summe := [0.0]
	var hoeren := func(betrag: float, _m: float, _s: float) -> void: summe[0] += betrag
	Spiel.gutgeschrieben.connect(hoeren)
	for i in 137:
		Spiel.treffer_melden(1.0, 1.75)
	Spiel.gutgeschrieben.disconnect(hoeren)
	gleich(Spiel.stand.geld, summe[0], "Summe der Anzeigen ist der Kontostand")
	gleich(Spiel.stand.geraeumt, 137.0, "geräumt")
	Spiel.laeuft = false

func test_koop_faktoren() -> void:
	var b := Spiel.bal
	var s := _frisch(4)
	gleich(s.haare_duenn.size(), int(b.objekt("haar_duenn")["anzahl"]) * 4, "viermal so viele Haare")
	gleich(Kaeufe.preis(b, s, "handsauger"), roundf(float(b.nach_id["handsauger"]["preis"]) * 3.55), "Preis zu viert")

func test_tank() -> void:
	var t := Tank.new()
	t.fuellen({"menge": 29.0, "wert": 29.0, "farbe": Color.RED, "art": 0})
	wahr(t.platz_frei(30.0), "ein Platz frei")
	t.fuellen({"menge": 4.0, "wert": 7.0, "farbe": Color.BLUE, "art": 1})
	gleich(t.menge, 33.0, "Haar passt noch hinein")
	wahr(not t.platz_frei(30.0), "jetzt voll")
	var liste := t.als_liste()
	var u := Tank.new()
	u.aus_liste(JSON.parse_string(JSON.stringify(liste)))
	gleich(u.menge, 33.0, "gespeicherter Tank")
	var wert := 0.0
	while u.menge > 0.0:
		wert += u.entnehmen()["wert"]
	gleich(snappedf(wert, 0.001), 36.0, "Wert bleibt erhalten")

func test_speichern_laden() -> void:
	var s := _frisch(2)
	s.geld = 123.5
	s.stufen = {"handsauger": 1, "motor": 3}
	s.haare_duenn[4] = 0.0
	s.haare_dick[2] = -1.0
	s.nester[1] = 17.0
	s.knopf_rot = true
	s.ereignisse = {"schnarcher": true}
	s.spieler_daten("gastgeber")["wahl"]["duese"] = "duese_lang"
	Speicher.loeschen(98)
	wahr(Speicher.sichern(s, 98), "sichern")
	s.geld = 200.0
	wahr(Speicher.sichern(s, 98), "zweimal sichern")
	var l := Speicher.laden(98)
	gleich(JSON.stringify(l.als_daten()), JSON.stringify(s.als_daten()), "alles gleich nach dem Laden")
	# kaputte Datei: die Sicherung greift
	var f := FileAccess.open(Speicher.pfad(98), FileAccess.WRITE)
	f.store_string("{kaputt")
	f.close()
	l = Speicher.laden(98)
	wahr(l != null and is_equal_approx(l.geld, 123.5), "Sicherung geladen")
	Speicher.loeschen(98)
	wahr(Speicher.laden(98) == null, "gelöscht")
	gleich(Speicher.umwandeln({"version": 999}), {}, "neuere Version wird nicht angefasst")

func test_knopftafel() -> void:
	var gelegt := 0
	for brett in [1, 2, 3]:
		var l := TafelLage.new(Spiel.bal, brett)
		gelegt += l.knoepfe.size()
		for s in l.schichten:
			var orte: Dictionary = {}
			for u in l.knoepfe:
				if int(u["schicht"]) <= s:
					orte[u["id"]] = l.ort(u["id"], s)
			var ids := orte.keys()
			var eng := INF
			for i in ids.size():
				for j in range(i + 1, ids.size()):
					eng = minf(eng, (orte[ids[i]] as Vector2).distance_to(orte[ids[j]]))
			wahr(eng >= TafelLage.ABSTAND - 0.001, "Tafel %d, Schicht %d: Knöpfe berühren sich nicht (%.2f)" % [brett, s, eng])
	gleich(gelegt, Spiel.bal.upgrades.size(), "jedes Upgrade liegt auf einer Tafel")
	for u in Spiel.bal.upgrades:
		wahr(ResourceLoader.exists("res://assets/tafel/knoepfe/%s.png" % u["id"]), "Knopfbild %s" % u["id"])
		wahr(ResourceLoader.exists("res://assets/tafel/kreide/%s.png" % u["id"]), "Kreidebild %s" % u["id"])
