extends Node
## Alle Regel-Tests. Aufruf: godot --headless --path . res://tests/alle.tscn [-- nur=umzug,takt]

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
	Riese.offen_bis = Riese.GROESSTER # die Regeln aller Riesen; wie es mit verschlossenem Rocko läuft, prüft test_rocko_zu
	var nur := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nur="):
			nur = a.trim_prefix("nur=").split(",")
	for m in get_method_list():
		if (m["name"] as String).begins_with("test_") and (nur.is_empty() or Array(nur).any(func(n: String) -> bool: return (m["name"] as String).contains(n))):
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
	gleich(Zahlen.knapp(9999.0), "9.999", "knapp ausgeschrieben")
	gleich(Zahlen.knapp(62285.0), "62 Tsd.", "knapp Tausender")
	gleich(Zahlen.knapp(885427.0), "885 Tsd.", "knapp Hunderttausender")
	gleich(Zahlen.zeit(3725), "1:02:05", "zeit")

func test_update() -> void:
	gleich(Update.fassung(), {}, "beim Entwickeln sucht es nie nach Updates")
	gleich(Update.happen([[900000, 900100], [0, 100], [100, 250]]), [[0, 250], [900000, 900100]], "Nachbarn zusammen, Fernes getrennt")
	gleich(Update.happen([[0, 100], [200, 9 << 20]]), [[0, 100], [200, 9 << 20]], "keine Anfrage viel größer als ein Happen")
	gleich(Update.geprueft('{"daten": "{\\"nr\\": 9}", "unterschrift": "AAAA"}'), {}, "ohne unsere Unterschrift gilt nichts")
	gleich(Update.geprueft("<html>"), {}, "Unsinn statt der Liste")
	wahr(Schreibtisch.befehl("C:\\Marc's Spiele\\Nabelschau.exe").contains("'C:\\Marc''s Spiele\\Nabelschau.exe'"), "Hochkomma im Ordnernamen")

func test_internetadressen() -> void:
	for a: String in ["84.123.45.67", "100.63.1.1", "172.32.0.1", "192.0.1.1"]: wahr(Freigabe.oeffentlich(a), a + " ist von außen erreichbar")
	for a: String in ["", "0.0.0.0", "10.1.2.3", "192.168.178.20", "172.16.0.1", "172.31.9.9", "100.64.0.1", "100.127.3.4", "192.0.0.2", "169.254.1.1", "127.0.0.1", "fe80::1", "Unsinn"]: wahr(not Freigabe.oeffentlich(a), a + " ist es nicht")
	gleich(Freigabe.zerlegen(" 84.123.45.67 \n"), ["84.123.45.67", Netz.PORT], "mit Leerzeichen kopiert")
	gleich(Freigabe.zerlegen("84.123.45.67:24518"), ["84.123.45.67", 24518], "mit Port")
	gleich(Freigabe.zerlegen("marc.myfritz.net"), ["marc.myfritz.net", Netz.PORT], "Name statt Zahlen")
	for a: String in ["", "  ", "hallo", "84.123.45.67:x", "84.123.45.67:99999", "84.123 45.67"]: gleich(Freigabe.zerlegen(a), [], "keine Adresse: " + a)

func test_meldungen() -> void:
	var m := Meldungen.new()
	var lang := "Fünf Risse glühen. Hämmert sie auf, oder werft Sprengbrause hinein!"
	m.melden("", "Achtung!")
	m.melden("", lang)
	gleich(m.jetzt["text"], lang, "Kurzes weicht sofort")
	m.schritt(1.0, false)
	m.melden("", "Knacks!")
	gleich(m.jetzt["text"], lang, "ein langer Satz bleibt, bis man ihn lesen konnte")
	m.schritt(Meldungen.lesezeit(lang), false)
	gleich(m.jetzt.get("text", ""), "Knacks!", "danach kommt der wartende")
	m.schritt(9.0, false)
	wahr(m.jetzt.is_empty(), "und geht wieder")
	m.melden("Handpresse", "F halten", true)
	for k in 200:
		m.schritt(0.1, true)
	m.melden("", "Bruno schnarcht")
	gleich(m.jetzt["titel"], "Handpresse", "hinter der Knopftafel läuft keine Erklärung ab")
	m.schritt(Meldungen.VERFALL_S + 0.1, true)
	m.schritt(20.0, false)
	wahr(m.jetzt.is_empty(), "was nur gerade eben zählte, kommt nicht verspätet")
	for k in Meldungen.BEKANNT_AB:
		m.melden("", "%d Knäuel gepresst" % (10 + k))
	gleich(m.jetzt["dauer"], Meldungen.BEKANNT_S, "Bekanntes steht nur kurz da")

func test_tastenliste() -> void:
	for z: Array in Tastenliste.TASTEN:
		wahr(z[2] in ["", "nieser", "umbau"] or Spiel.bal.nach_id.has(z[2]), "Taste %s gehört zu einem Kauf (%s)" % [z[0], z[2]])
	gleich(Anzeige.ohne_namen("Harke: an den Brocken gehen", "Fusselharke"), "An den Brocken gehen", "Name nicht doppelt")
	gleich(Anzeige.ohne_namen("Q halten: Seil spannen", "Rotzrakete"), "Q halten: Seil spannen", "Tasten bleiben stehen")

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
	gleich(Kaeufe.bahn(3.0, 6.0, 1.5), 3.0, "schmale bahn wächst voll")
	wahr(Kaeufe.bahn(7.0, 6.0, 1.5) > 6.0 and Kaeufe.bahn(1300.0, 6.0, 1.5) < 16.0, "breite bahn wächst weiter, aber langsam")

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
	var w := b.grundwerte()
	w.merge({"preis": 1.0, "schwung_bonus_max": 0.5}, true)
	gleich(m.treffer(b, w, 1.0, 1.0), 1.0, "erster treffer ohne schwung")
	for i in 200:
		m.treffer(b, w, 1.0, 1.0)
	gleich(m.schwung, 1.0, "schwung gedeckelt")
	gleich(m.treffer(b, w, 1.0, 10.0), 15.0, "voller schwung zahlt 50 %")
	m.vergehen(b, Kaeufe.werte(b, _frisch(), "x"), 1.9)
	gleich(m.schwung, 1.0, "haltezeit")
	for i in 100:
		m.vergehen(b, Kaeufe.werte(b, _frisch(), "x"), 0.1)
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

func test_ueberstufen_und_angebot() -> void:
	var b := Spiel.bal
	var s := _frisch()
	s.spielerzahl_preis = 1
	gleich(Kaeufe.hoechststufe(b, s, "motor"), 4, "Motor in Schicht 1")
	s.schicht_nr = 2
	s.lage_beginnen(b, 2)
	s.tiefste = 2
	gleich(Kaeufe.hoechststufe(b, s, "motor"), 5, "Motor in Schicht 2")
	s.stufen = {"handsauger": 1, "motor": 5}
	var u: Dictionary = b.nach_id["motor"]
	gleich(Kaeufe.preis(b, s, "motor"), roundf(float(u["preis"]) * pow(float(u["preis_faktor"]), 3) * pow(float(u["preis_faktor_spaet"]), 2) * 4.0), "eine Überstufe kostet das Vierfache")
	wahr(Kaeufe.status(b, s, "motor") != Kaeufe.Status.FERTIG, "Stufen enden nie")
	var voll := Kaeufe.preis(b, s, "rucksacksauger")
	s.spielzeit = 1000.0
	s.letzter_knopf = 1000.0 - float(b.roh["angebot"]["wartezeit_s"]) - float(b.roh["angebot"]["halbierung_s"])
	gleich(Kaeufe.preis(b, s, "rucksacksauger"), voll * 0.5, "Sonderangebot halbiert")
	gleich(Kaeufe.muerbe(b, s), 1.0, "nicht mürbe, solange es etwas zu kaufen gibt")
	for x in b.upgrades:
		if Kaeufe.ist_einmalig(x) and int(x["schicht"]) <= 2:
			s.stufen[x["id"]] = 1
	s.letzter_knopf = 1000.0 - 180.0 - 120.0
	gleich(Kaeufe.muerbe(b, s), 4.0, "mürbe zählt vierfach")

func test_groesse_und_meilensteine() -> void:
	var b := Spiel.bal
	var s := _frisch()
	s.stufen = {"handsauger": 1, "rucksacksauger": 1}
	var w := Kaeufe.werte(b, s, "x")
	gleich(w["tank"], 160.0, "Rucksacksauger vervierfacht den Tank")
	gleich(w["saugkraft"], 40.0, "und die Saugkraft")
	gleich(w["schussrate"], 104.0, "und das Schusstempo")
	s.stufen["saugerklasse"] = 10
	gleich(Kaeufe.werte(b, s, "x")["tank"], 160.0 * pow(1.12, 10) * 1.4, "zehnte Stufe wirkt zusätzlich 1,4-fach")
	s.stufen = {"handsauger": 1, "tank": 5}
	gleich(Kaeufe.werte(b, s, "x")["tank"], 40.0 * pow(1.4, 4) * 1.3, "späte Tankstufen")

func test_pressen_hoert_auf() -> void:
	# Was schon gepresst ist, darf nicht endlos als pressbar gelten, auch nicht bei krummen Resten
	var t := Tank.new()
	for k in 60:
		t.fuellen({"menge": 99.99999 if k == 0 else 33.3333333, "wert": 1.0, "farbe": Color.WHITE, "art": 0})
	for runde in 4:
		if t.pressbar(2, 100.0) == 0:
			break
		wahr(t.pressen(2, 100.0, 2.5) > 0, "pressbar heißt: es kommt etwas heraus")
	gleich(t.pressbar(2, 100.0), 0, "nach dem Pressen ist nichts mehr pressbar")

func test_helfer() -> void:
	var w := Spiel.bal.grundwerte()
	w["saugkraft"] = 1000.0
	gleich(Helfer.rate(w, 1), 0.0, "ohne Schrubbi keine Leistung")
	w["helfer_anteil"] = 0.18
	w["helfer_tempo"] = 1.1
	gleich(Helfer.rate(w, 1), 198.0, "Schrubbi und Schrubbine nach Formel")
	wahr(Helfer.rate(w, 4) > 3.0 * Helfer.rate(w, 1), "mit mehr Spielern mehr")
	w["tank"] = 20000.0
	w["fusionsstufe"] = 2.0
	gleich(Helfer.wertfaktor(Spiel.bal, w), 6.25, "Helfer pressen mit")
	w["tank"] = 5000.0
	gleich(Helfer.wertfaktor(Spiel.bal, w), 2.5, "aber nur, was ein Tank hergibt")

## Ein Fussel von oben im vollen Tank einer tiefen Schicht machte aus einer Ladung hunderttausend winzige Stücke, dann stand das Spiel.
func test_pressen_gemischt() -> void:
	for kleiner_zuletzt: bool in [true, false]:
		var t := Tank.new()
		var gross := {"menge": 60.0 * Spiel.bal.flocke(10), "wert": 6.0e13, "farbe": Color.RED, "art": Tank.art_fuer(2, 10)}
		var klein := {"menge": 3.0, "wert": 3.0, "farbe": Color.BLUE, "art": Tank.art_fuer(1, 1)}
		t.fuellen(gross if kleiner_zuletzt else klein)
		t.fuellen(klein if kleiner_zuletzt else gross)
		var vorher := t.menge
		wahr(t.pressen(1, 100.0, 2.5) > 0, "gemischt gepresst")
		wahr(t.inhalt.size() < 80, "gemischt bleiben es wenige Stücke, nicht %d" % t.inhalt.size())
		gleich(t.inhalt.reduce(func(x: float, e: Dictionary) -> float: return x + e["menge"], 0.0) / vorher, 1.0, "gemischt geht nichts verloren")
		gleich(Tank.schicht_von(t.inhalt[0]["art"]), 10, "die Knäuel gehören zur Schicht mit der größten Menge")
	# Ein Spielstand, in dem es schon passiert ist: 20000 Krümel, die sich noch dazu für Fusseln von ganz oben halten
	var liste := [[1.0, 5.0, "ffffff", Tank.ROELLCHEN], [Spiel.bal.flocke(10), 9.0, "ff0000", Tank.art_fuer(2, 10)]]
	for k in 20000:
		liste.append([Spiel.bal.flocke(10) * 0.003, 2.0, "0000ff", Tank.art_fuer(0, 1, 1)])
	var alt := Tank.new()
	alt.aus_liste(liste)
	wahr(alt.inhalt.size() < 80, "alter Stand lädt wenige Stücke, nicht %d" % alt.inhalt.size())
	gleich(alt.inhalt[0]["art"], Tank.ROELLCHEN, "Röllchen bleibt")
	gleich(alt.inhalt.reduce(func(x: float, e: Dictionary) -> float: return x + e["menge"], 0.0) / alt.menge, 1.0, "Menge bleibt")
	gleich(snappedf(alt.inhalt.reduce(func(x: float, e: Dictionary) -> float: return x + e["wert"], 0.0), 0.01), 40014.0, "Wert bleibt")
	alt.pressen(2, 100.0, 2.5)
	wahr(alt.inhalt.size() <= Tank.HOECHSTENS + 80, "noch einmal gepresst bleiben es wenige, nicht %d" % alt.inhalt.size())

func test_pressen() -> void:
	var t := Tank.new()
	for i in 60:
		t.fuellen({"menge": 4.18, "wert": 10.0, "farbe": Color.RED, "art": Tank.art_fuer(0, 2)})
	gleich(t.inhalt.size(), 60, "eine Flocke bleibt ein Stück")
	var menge := t.menge
	gleich(t.pressen(1, 100.0, 2.5), 2, "zwei Knäuel aus 250 Fusseln")
	var m := 0.0
	var w := 0.0
	for x in t.inhalt:
		m += x["menge"]
		w += x["wert"]
	gleich(m, menge, "Menge bleibt beim Pressen gleich")
	gleich(w, 600.0 + 1.5 * 600.0 * 200.0 / 250.8, "nur das Gepresste ist 2,5-mal so viel wert")
	gleich(Tank.stufe_von(t.inhalt[0]["art"]), 1, "Knäuel ist Stufe 1")
	gleich(Tank.schicht_von(t.inhalt[0]["art"]), 2, "Knäuel weiß, woher es stammt")
	gleich(t.pressen(1, 100.0, 2.5), 0, "Rest reicht nicht")
	var grob := Tank.new()
	for i in 24:
		grob.fuellen({"menge": 500.0, "wert": 1.0, "farbe": Color.RED, "art": Tank.art_fuer(0, 3)})
	gleich(grob.inhalt.size(), 240, "große Teile werden zu Flocken der Schicht")
	grob.pressen(2, 100.0, 2.5)
	gleich(Tank.stufe_von(grob.inhalt[0]["art"]), 2, "genug für einen Superfussel")

func test_masse() -> void:
	var m := Masse.new()
	m.anlegen(func(_x: float, _z: float) -> float: return -20.0, func(x: float, _z: float) -> float: return -5.0 - 2.5 * signf(x), 5000.0)
	gleich(roundf(m.flocken()), 5000.0, "so viele Flocken wie bestellt")
	m.beruhigen()
	gleich(roundf(m.flocken()), 5000.0, "Rutschen verliert nichts")
	var weg := 0.0
	for i in 300:
		weg += m.nehmen(3.0, 2.0, 2.0)
		m.schritt(0.03)
	wahr(absf(m.flocken() + weg - 5000.0) < 0.5, "was weg ist, fehlt genau")
	m.lockern(0, 0, 8.0, 2.0)
	for i in 100:
		m.schritt(0.03)
	wahr(absf(m.flocken() + weg - 5000.0) < 0.5, "eine Lawine verliert nichts")
	var t := m.packen()
	var h := m.hoehe(1.3, 2.7)
	m.nehmen(1.3, 2.7, 30.0)
	wahr(m.auspacken(t), "lesbar")
	wahr(absf(m.hoehe(1.3, 2.7) - h) < 0.02, "gespeicherter Hang kommt genauso zurück")

func test_doppelte_kennung() -> void:
	var f := Fusselfeld.new()
	f.gelaende = Gelaende.new()
	add_child(f)
	var alt := f.anlegen(Vector3(3, 2, 30), Vector3.ZERO, 1.0, 1.0, Color.RED, 0, 1_005_000)
	var neu := f.anlegen(Vector3(9, 2, 30), Vector3.ZERO, 1.0, 1.0, Color.BLUE, 0, 1_005_000)
	wahr(f.kennung(alt) != f.kennung(neu), "gleiche Nummer aus zwei Schichten: das alte Teil bekommt eine neue")
	wahr(f.ist_lose(f.kennung(alt)) and f.ist_lose(f.kennung(neu)), "beide lassen sich einsaugen")
	var k := f.kennung(neu)
	f._entfernen(alt)
	wahr(f.ist_lose(k), "ist das alte weg, bleibt das neue einsaugbar")
	f.queue_free()

func test_alter_spielstand() -> void:
	var d := _frisch().als_daten()
	d["version"] = 1
	d["schicht1"]["durchbruch"] = true
	d["schicht_nr"] = 1
	d.erase("lagen")
	var s := Spielstand.aus_daten(Speicher.umwandeln(d))
	gleich(s.schicht_nr, 2, "wer durch war, steht jetzt in Schicht 2")
	wahr(s.lage().has("noetig"), "Schicht 2 ist angelegt")

func test_haarkatapult_weg() -> void:
	var d := _frisch().als_daten()
	d["version"] = 3
	d["stufen"] = {"schuhe": 2, "haarkatapult": 1}
	d["hoechst"] = {"haarkatapult": 1, "motor": 4}
	var s := Spielstand.aus_daten(Speicher.umwandeln(d))
	gleich(s.stufen, {"schuhe": 2}, "das Haarkatapult fällt weg, der Rest bleibt")
	gleich(s.hoechst, {"motor": 4}, "auch beim Rückkauf")

func test_weiter_nach_altem_ende() -> void:
	# Ein älteres Programm endete nach Schicht 3. Wer dort fertig war, steht nach dem Laden in Schicht 4.
	var vorher := Spiel.stand
	var platz := Spiel.platz
	var s := _frisch()
	s.schicht_nr = 3
	for k in [2, 3]: s.lage_beginnen(Spiel.bal, k)
	s.tiefste = 3; s.geschafft = 3
	s.lagen[3]["durchbruch"] = true
	wahr(Speicher.sichern(s, 97), "abgelegt")
	wahr(Spiel.spiel_laden(97), "geladen")
	gleich(Spiel.stand.schicht_nr, 4, "geht in Schicht 4 weiter")
	wahr(not Spiel.stand.unten_offen(), "Schicht 4 beginnt von vorn")
	Speicher.loeschen(97)
	Spiel.laeuft = false
	Spiel.stand = vorher; Spiel.platz = platz

func test_schwungspeicher() -> void:
	var w := {"schwungspeicher": 1.0}
	gleich(Fundgrube.feder_plus(Spiel.bal, w, 1000.0, 1.0), 300.0, "30 % der Einnahme wandern in die Feder")
	gleich(Fundgrube.feder_plus(Spiel.bal, w, 1000.0, 0.8), 0.0, "ohne vollen Schwung nichts")
	gleich(Fundgrube.feder_plus(Spiel.bal, {}, 1000.0, 1.0), 0.0, "ohne Knopf nichts")
	var vorher := Spiel.stand
	Spiel.stand = _frisch()
	Spiel.stand.feder = 500.0
	Spiel.stand.feder_zeit = 12.0
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(Spiel.stand.als_daten())))
	gleich([t.feder, t.feder_zeit], [500.0, 12.0], "Feder übersteht das Laden")
	var geld := Spiel.stand.geld
	Spiel.feder_loslassen()
	gleich([Spiel.stand.geld - geld, Spiel.stand.feder, Spiel.stand.feder_zeit], [500.0, 0.0, 0.0], "loslassen zahlt alles auf einmal aus")
	Spiel.feder_loslassen()
	gleich(Spiel.stand.geld - geld, 500.0, "leere Feder zahlt nichts")
	Spiel.stand = vorher

func test_doppelter_boden() -> void:
	var w := {"doppelter_boden": 1.0}
	wahr(Fundgrube.noch_einer(Spiel.bal, w, 1, 0.1), "einer von fünf hat noch einen")
	wahr(not Fundgrube.noch_einer(Spiel.bal, w, 1, 0.5), "die anderen nicht")
	wahr(not Fundgrube.noch_einer(Spiel.bal, w, 4, 0.0), "höchstens vier ineinander")
	wahr(not Fundgrube.noch_einer(Spiel.bal, {}, 1, 0.0), "nur mit Knopf")

func test_basar() -> void:
	var b := Spiel.bal
	var vorher := Spiel.stand
	Spiel.stand = _frisch()
	var s := Spiel.stand
	s.tiefste = 3
	s.funde = {"wuerfel": 4, "hemdknopf": 2, "murmel": 1}
	gleich(Basar.doppelte(s), 4, "vier Doppelte")
	wahr(Basar.tauschen(b, s) and s.perlmutt == 1, "drei Doppelte geben einen Knopf")
	gleich([s.funde.size(), Basar.doppelte(s)], [3, 1], "das Album bleibt voll")
	wahr(not Basar.tauschen(b, s) and s.perlmutt == 1, "mit einem Doppelten geht nichts")
	Basar.wechseln(b, s, 0.5)
	gleich(s.basar["angebot"]["art"], "fund", "zuerst ein Fund")
	wahr(not s.funde.has(s.basar["angebot"]["id"]), "einer, der noch fehlt")
	wahr(Basar.kaufen(b, s).is_empty(), "zu wenig Doppelte, kein Kauf")
	s.funde["wuerfel"] = 9
	var neu := Basar.kaufen(b, s)
	wahr(s.funde.get(neu["id"], 0) == 1 and s.basar["angebot"].is_empty(), "gekauft und im Album")
	Basar.wechseln(b, s, 0.0)
	Basar.kaufen(b, s)
	gleich(s.basar["hut"], "erbse", "dann ein Hut, er sitzt sofort")
	wahr(Basar.waehlen(s, "hut", "") and not Basar.waehlen(s, "hut", "party"), "abnehmen geht, fremde Hüte nicht")
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich([t.basar["huete"], int(t.basar["nr"])], [["erbse"], 1], "übersteht das Laden")
	s.basar["huete"] = Basar.HUETE.keys()
	s.basar["farben"] = Basar.FARBEN.keys()
	for id in Basar.fehlende(s):
		s.funde[id] = 1
	wahr(Basar.ziehen(s, 5, 0.9).is_empty(), "alles da: ausverkauft")
	# Feilschen
	s.stufen["zunft_der_haendler"] = 1
	Spiel._werte_puffer.clear()
	var geld := s.geld
	Spiel.fund_auszahlen(1000.0, "wuerfel")
	gleich([s.geld, s.angebote.size()], [geld, 1], "die Zunft legt jeden Fund auf den Tisch")
	Spiel._einschlag_anfragen("wuerfel", 1000.0, true)
	gleich(s.geld - geld, 1250.0, "im grünen Feld ein Viertel mehr")
	Spiel.fund_auszahlen(1000.0, "wuerfel")
	Spiel._einschlag_anfragen("wuerfel", 1000.0, false)
	gleich(s.geld - geld, 2100.0, "daneben 15 % weniger")
	Spiel._einschlag_anfragen("wuerfel", 1000.0, true)
	gleich(s.geld - geld, 2100.0, "ein zweiter Handschlag zahlt nichts")
	var trifft := 0
	for k in 700:
		trifft += int(Feilschen.trifft(b, "wuerfel", 1234.0, k * 0.01))
	wahr(trifft > 60 and trifft < 200, "das Feld ist zu treffen, aber nicht blind")
	Spiel.stand = vorher
	Spiel._werte_puffer.clear()

func test_versteigerung() -> void:
	var b := Spiel.bal
	var summe := 0.0
	for k in 1000:
		summe += Versteigerung.ausgang(b, (k + 0.5) / 1000.0)
	wahr(absf(summe / 1000.0 - 1.15) < 0.003, "im Schnitt 15 % mehr")
	gleich([Versteigerung.ausgang(b, 0.1), Versteigerung.ausgang(b, 0.6), Versteigerung.ausgang(b, 0.95)], [1.5, 1.0, 0.5], "drei Ausgänge")
	gleich([Versteigerung.schritt(b, 90.0), Versteigerung.schritt(b, 44.0), Versteigerung.schritt(b, 0.0)], [0, 3, 5], "sechs Gebote in 90 s")
	var vorher := Spiel.stand
	Spiel.stand = _frisch()
	var geld := Spiel.stand.geld
	Spiel.fund_auszahlen(1000.0, "zinnsoldat")
	gleich(Spiel.stand.geld - geld, 1000.0, "ohne Knopf zahlt der Fund sofort")
	Spiel.stand.stufen["versteigerung"] = 1
	Spiel._werte_puffer.clear()
	Spiel.fund_auszahlen(1000.0, "zinnsoldat")
	gleich([Spiel.stand.geld - geld, Spiel.stand.angebote.size()], [1000.0, 1], "mit Knopf wartet er auf die Entscheidung")
	Spiel._auktionen_altern(Versteigerung.BEDENKEN_S + 0.1)
	gleich([Spiel.stand.geld - geld, Spiel.stand.angebote.size()], [2000.0, 0], "keine Entscheidung heißt normal verkaufen")
	Spiel.fund_auszahlen(1000.0, "medaille")
	Spiel._versteigern_anfragen()
	gleich([Spiel.stand.angebote.size(), Spiel.stand.auktionen.size()], [0, 1], "H bringt ihn unter den Hammer")
	var mal := float(Spiel.stand.auktionen[0][3])
	Spiel._auktionen_altern(40.0)
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(Spiel.stand.als_daten())))
	gleich([t.auktionen[0][0], float(t.auktionen[0][2]), float(t.auktionen[0][3])], ["medaille", 50.0, mal], "Ausgang steht fest und übersteht das Laden")
	Spiel._auktionen_altern(51.0)
	gleich([Spiel.stand.geld - geld, Spiel.stand.auktionen.size(), Spiel.stand.funde.get("medaille", 0)], [2000.0 + 1000.0 * mal, 0, 1], "der Hammer zahlt aus und der Fund zählt")
	for k in 8:
		Spiel.fund_auszahlen(10.0, "medaille")
	gleich(Spiel.stand.angebote.size(), Versteigerung.PLAETZE, "nie mehr als sechs zugleich, der Rest wird verkauft")
	Spiel.stand = vorher
	Spiel._werte_puffer.clear()

func test_museum() -> void:
	var belegt := {}
	for nr: int in Fundstuecke.ARTEN:
		var riese := Riese.von_schicht(Spiel.bal, nr)
		for a: Array in Fundstuecke.ARTEN[nr]:
			var k := Museum.fach(a[0], riese)
			wahr(k >= 0 and k < 2 * Museum.FAECHER and not belegt.has([riese, k]), "eigenes Fach für %s" % a[0])
			belegt[[riese, k]] = true
	gleich(Museum.fach("buehnenpass"), -1, "Rockos Funde stehen nicht in Brunos Regal")
	gleich(Museum.fach("grossfund_uhr"), -1, "Großfunde passen nicht ins Regal")

func test_hauruck() -> void:
	var takt := float(Hauruck.zahlen(Spiel.bal)["takt_s"])
	wahr(Hauruck.im_takt(takt * 3.0 + 0.1, takt) and Hauruck.im_takt(takt * 3.0 - 0.1, takt), "knapp daneben zählt")
	wahr(not Hauruck.im_takt(takt * 3.5, takt), "zwischen den Schlägen nicht")
	var z := 0.0
	var t := 0.0
	while z < 1.0:
		z += Hauruck.zug(Spiel.bal, 0.02); t += 0.02
	wahr(absf(t - 12.0) < 0.1, "ohne Takt 12 s")
	z = 0.0; t = 0.0
	while z < 1.0: # jeder Schlag sitzt
		var n := int(t / takt)
		z += Hauruck.zug(Spiel.bal, 0.02); t += 0.02
		if int(t / takt) != n: z += Hauruck.ruck(Spiel.bal, 1)
	wahr(t > 5.5 and t < 7.5, "im Takt gut doppelt so schnell")
	gleich(Hauruck.faellig(Spiel.bal, [], 0.1), "", "noch keiner fällig")
	gleich(Hauruck.faellig(Spiel.bal, [], 0.13), "uhr", "erst die Uhr")
	gleich(Hauruck.faellig(Spiel.bal, ["uhr"], 0.3), "ritter", "dann der Ritter")
	gleich(Hauruck.faellig(Spiel.bal, ["uhr", "ritter", "kreisel"], 0.9), "", "alle geborgen")

## Rollt eine Fussel weg, bleiben ihre Flöckchen liegen. Auch die müssen in den Sauger, ohne die anderen.
func test_milbe_ohne_hut() -> void:
	var ohne := Milbenvolk._ohne_hut()
	var mit := Look.netz("milbe_fern", "Fern_zylinder")
	wahr(ohne.surface_get_array_index_len(0) > mit.surface_get_array_index_len(0) * 0.6, "Körper ist noch ganz")
	wahr(ohne.get_aabb().size.y < mit.get_aabb().size.y - 0.05 and ohne.get_aabb().size.y > 0.4, "Zylinder ist ab")

## Zwischen zwei Hindernissen, die sich überlappen, darf niemand festklemmen
func test_nicht_eingeklemmt() -> void:
	var w := Welt.new()
	w._hindernisse = [Vector3(0, 2.0, 0), Vector3(3.0, 2.0, 0)]
	w.haarfeld = Haarfeld.new()
	for start: Vector3 in [Vector3(1.5, 0, 0.2), Vector3(1.2, 0, 0.0), Vector3(1.9, 0, -0.4)]:
		for hin: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			var p := start
			for k in 400:
				p = w.hindernisse_weg(p + hin * 1.0 / 60.0, 0.4, false, p, Spieler.SCHUB_GEHT / 60.0)
			wahr(absf(p.z) > 4.0, "läuft aus der Klemme: %s" % p)
	gleich(w.hindernisse_weg(Vector3(-2.2, 0, 0), 0.4, false, Vector3(-2.5, 0, 0), 0.02).x, -2.4, "von außen bleibt es fest")
	w.haarfeld.free()
	w.free()

func test_flocken_einsaugbar() -> void:
	var b := Beifussel.new()
	b.gelaende = Gelaende.new()
	b.muendungen = {1: {"ort": Vector3(0, 6, 30), "richtung": Vector3.DOWN}}
	add_child(b)
	b.streuen([[7, Vector3(4, 0, 30), Color.RED], [8, Vector3(12, 0, 30), Color.BLUE]])
	var je: int = b._liegend[7].size()
	var o := Vector3(4, b.gelaende.hoehe(4, 30) + 1.6, 30)
	gleich(b.im_sog(o, Vector3.DOWN, 4.0, 0.0, 1, 999), je, "alle Flöckchen der weggerollten Fussel kommen mit")
	gleich(b.im_sog(o, Vector3.DOWN, 4.0, 0.0, 1, 999), 0, "und keines zweimal")
	b._flug.clear()
	b.mitreissen(7, 1)
	b.mitreissen(8, 1)
	gleich(b._flug.size(), je, "die andere Fussel nimmt nur ihre eigenen mit")
	b.queue_free()

func test_riesenmurmel() -> void:
	var z: Dictionary = Fundgrube.zahlen(Spiel.bal)["murmel"]
	var zeiten: Array[float] = []
	for kraft: float in z["mehr_schieber_mal"]:
		var s := float(z["weg_m"]); var v := 0.0; var t := 0.0
		while s > 0.0 and t < 99.0:
			var n := Riesenmurmel.rollen(s, v, kraft, z["weg_m"], z["schieben_s"], 0.02)
			s = n[0]; v = n[1]; t += 0.02
		zeiten.append(t)
	wahr(zeiten[0] > 22.0 and zeiten[0] < 28.0, "allein etwa 25 s, hier %.1f" % zeiten[0])
	wahr(zeiten[3] > 11.0 and zeiten[3] < 15.0, "zu viert etwa 13 s, hier %.1f" % zeiten[3])
	var s := 10.0; var v := 0.0
	for k in 3000:
		var n := Riesenmurmel.rollen(s, v, 0.0, z["weg_m"], z["schieben_s"], 0.02)
		s = n[0]; v = n[1]
	wahr(s > 10.0 and s <= float(z["weg_m"]), "ohne Schieben schaukelt sie am Kamm zurück, aber nie weiter als zum Start")

func test_grosser_nieser() -> void:
	var b := Spiel.bal
	var s := _frisch()
	gleich(Nieser.hatschis_fuer(b, 25.0e6, 1.0), 10, "Basis")
	gleich(Nieser.hatschis_fuer(b, 50.0e6, 2.0), 10, "zu zweit geteilt")
	wahr(not Nieser.bereit(b, s), "am Anfang kitzelt nichts")
	for id: String in ["handsauger", "motor", "tank", "rasierer", "presslufthammer", "pfefferkanone"]:
		s.stufen[id] = 1
	s.stufen["motor"] = 6
	s.schicht_nr = 3; s.geschafft = 2
	for k in [2, 3]: s.lage_beginnen(b, k)
	wahr(s.tiefste < 3, "angelegt ist noch nicht betreten")
	s.tiefste = 3
	wahr(Nieser.reiz(b, s) < 0.7, "zwei von drei Schichten")
	s.geschafft = 3
	wahr(Nieser.bereit(b, s), "nach Schicht 3 bereit")
	gleich(Nieser.reiz(b, s), 1.0, "Anzeige voll")
	s.verdient = 22.0e6; s.geld = 5.0e6; s.funde = {"ring": 2}; s.perlmutt = 6; s.knopf_rot = true
	var gesamt := s.gesamt
	var preis_neu := float(b.nach_id["motor"]["preis"])
	var plus := Nieser.neue_runde(b, s)
	gleich(plus, 10, "erster Nieser bringt etwa zehn")
	gleich(s.hatschi_frei, 10, "frei")
	gleich(s.nieser, 1, "gezählt")
	gleich(s.geld, Nieser.startgeld(b, s), "nur das Startgeld ist da")
	gleich(Kaeufe.stufe(s, "presslufthammer"), 1, "Können bleibt")
	gleich(Kaeufe.stufe(s, "motor"), 0, "Stufen fallen ab")
	gleich(s.hoechst["motor"], 6, "höchste Stufe gemerkt")
	gleich(Kaeufe.preis(b, s, "motor"), maxf(1.0, roundf(preis_neu * 0.02)), "Rückkauf für zwei Prozent")
	wahr(Kaeufe.status(b, s, "presslufthammer") == Kaeufe.Status.FERTIG, "Tafel bleibt offen")
	wahr(s.funde.size() == 1 and s.perlmutt == 6 and s.knopf_rot, "Funde und Knöpfe bleiben")
	wahr(s.gesamt < gesamt * 0.36 and s.gesamt > gesamt * 0.25, "Schicht 1 nur dünn eingestaubt")
	wahr(Speicher.probe_hinlegen("nieser"), "Probestand liegt bei")
	var probe := Speicher.laden(Speicher.PROBE_PLATZ)
	wahr(probe != null and Nieser.bereit(b, probe) and Kaeufe.stufe(probe, "pfefferkanone") == 1, "Probestand steht kurz vor dem Nieser")
	var alt_stand := Spiel.stand
	Spiel.stand = s
	s.geld = 0.0
	Spiel.durchbruch_ausloesen()
	wahr(s.geld < 1000.0, "Belohnung für Schicht 1 zählt nur das Geld dieser Runde")
	Spiel.stand = alt_stand
	s.schicht_nr = 1; s.durchbruch = false
	s.lage_beginnen(b, 2)
	s.tiefste = 2
	gleich(s.lagen[2]["noetig"], float(b.schicht(2)["masse"]) * 0.3, "Schicht 2 auch")
	gleich(Kaeufe.werte(b, s, "gastgeber")["preis"] / (1.0 + float(b.start()["knopf_rot"]["bonus_preis"])) / b.grundwerte()["preis"], 2.0, "zehn Hatschis: +100 Prozent")
	wahr(Nieser.reiz(b, s) < 0.01, "Niesreiz wieder leer")
	gleich(Nieser.ertrag(b, s), 1, "dieselbe Runde lohnt nicht noch einmal")
	var r := Nieser.rueckkaeufe(b, s)
	gleich(r.size(), 6 + 1, "alle Stufen von Motor und Tank stehen zum Rückkauf")
	wahr(Nieser.kaufen(b, s, "warm_angezogen"), "Nieswurz wächst")
	gleich(s.hatschi_frei, 6, "vier Hatschis gesteckt")
	gleich(s.hatschi_gesamt, 10, "der Bonus bleibt")
	wahr(not Nieser.kaufen(b, s, "offene_falten"), "zu teuer")
	gleich(Nieser.startstufen(b, s), 3, "drei Gratis-Stufen")
	Nieser.stufen_schenken(b, s, 3)
	gleich(Kaeufe.stufe(s, "motor"), 3, "geschenkt")
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	for f: String in ["nieser", "hatschi_gesamt", "hatschi_frei", "nieswurz", "hoechst", "tiefste", "geschafft", "runde_ab"]:
		gleich(str(t.get(f)), str(s.get(f)), "übersteht Speichern und Laden: " + f)

## Zu zweit kommt die neue Welt manchmal vor dem Ende des eigenen Niesers an. Auch dann muss das weiße Bild wieder aufgehen.
func test_nieserblende_ohne_ende() -> void:
	await get_tree().process_frame # vorher baut der Baum noch
	var b := Nieserblende.holen(get_tree())
	b.weiss(0.3)
	Spiel.runde_neu.emit(0)
	wahr(b._uhr >= 0.0 and b._neu_seit >= 0 and b._flaeche.color.a == 1.0, "die Blende läuft von selbst weiter")
	b._weg()

func test_kaugummi() -> void:
	for ziel_voll in [false, true]:
		for nachbarn in [0, 1, 4]:
			var v := Kaugummi.frost_teilen(100.0, true, ziel_voll, nachbarn)
			gleich(v.x + v.y, 100.0, "Frost geht nie verloren und wird nie mehr")
	gleich(Kaugummi.frost_teilen(170.0, true, false, 2).x, 100.0, "das Ziel spürt die Kette nicht")
	gleich(Kaugummi.frost_teilen(50.0, false, false, 3), Vector2(50, 0), "ohne Knopf wandert nichts")
	var n := {0: [1, 2], 1: [0, 3], 2: [0], 3: [1, 4], 4: [3]}
	gleich(Kaugummi.kette(0, n, func(_k: int) -> bool: return true, 2).size(), 4, "zwei Schritte weit")
	gleich(Kaugummi.kette(0, n, func(k: int) -> bool: return k != 1, 9).size(), 2, "Weiches hält die Kette auf")
	gleich(Kaugummi.geloest(0.49), 0.06, "ein Viertel abgeknackt")
	gleich(Kaugummi.geloest(1.0), 0.18, "höchstens drei Stücke vorab")

func test_umbaubank() -> void:
	var b := Spiel.bal
	var s := _frisch()
	s.tiefste = 5
	s.perlmutt = 3
	wahr(Umbau.fehlt(b, s, "eislawine") != "", "ohne Bank geht nichts")
	s.stufen = {"umbaubank": 1, "schaumkanone": 1}
	wahr(not Umbau.bauen(b, s, "eislawine"), "ein Elternteil fehlt")
	s.stufen["frostsprueher"] = 1
	s.perlmutt = 2
	wahr(not Umbau.bauen(b, s, "eislawine"), "zwei Knöpfe reichen nicht")
	s.perlmutt = 5
	wahr(Umbau.bauen(b, s, "eislawine"), "gebaut")
	gleich(s.perlmutt, 2, "kostet genau drei Perlmuttknöpfe")
	gleich(Kaeufe.stufe(s, "schaumkanone") + Kaeufe.stufe(s, "frostsprueher"), 2, "beide Eltern bleiben")
	wahr(not Umbau.bauen(b, s, "eislawine"), "nur einmal")
	gleich(Umbau.getragen(s, "gastgeber"), "eislawine", "liegt gleich auf Taste 5")
	for u: Dictionary in Umbau.liste(b):
		wahr(u["aus"].size() == 2 and int(u["knoepfe"]) >= 3, "Bauplan vollständig: " + str(u["id"]))
		for e: String in u["aus"]:
			wahr(b.nach_id.has(e) or not Umbau.eintrag(b, e).is_empty(), "%s braucht %s" % [u["id"], e])
	Nieser.neue_runde(b, s)
	gleich(s.umbauten.size(), 1, "Umbauten überstehen den Nieser")
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(t.umbauten, s.umbauten, "und das Speichern")

func test_nachwirkung() -> void:
	var b := Spiel.bal
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for id: String in Nachwirkung.GEBAUT:
		wahr(not Nachwirkung.eintrag(b, id).is_empty(), "steht im Balancing: " + id)
	var s := _frisch()
	s.nachwirkung.assign(["echo"])
	for k in 20:
		Nachwirkung.ziehen(s, z)
		wahr(s.nachwirkung_wahl.size() == 3 and s.nachwirkung_wahl[0] != s.nachwirkung_wahl[1] and s.nachwirkung_wahl[1] != s.nachwirkung_wahl[2] and s.nachwirkung_wahl[0] != s.nachwirkung_wahl[2], "drei verschiedene")
		wahr(k > 0 or not s.nachwirkung_wahl.has("echo"), "nicht zweimal dieselbe")
	gleich(Nachwirkung.gewinner({1: "echo", 2: "goldstaub", 3: "echo"}, z), "echo", "Mehrheit")
	wahr(Nachwirkung.gewinner({1: "echo", 2: "goldstaub"}, z) in ["echo", "goldstaub"], "Gleichstand: das Los")
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(t.nachwirkung_wahl, s.nachwirkung_wahl, "die drei Tücher überstehen das Laden")
	s.nieswurz.assign(["warm_angezogen"])
	Nieser.neue_runde(b, s)
	wahr(s.nachwirkung_wahl.is_empty(), "ohne den Knoten hängt nichts auf der Leine")
	s.nieswurz.append("nachwirkung")
	s.nachwirkung.assign(["federleicht"])
	Nieser.neue_runde(b, s)
	wahr(s.nachwirkung.is_empty() and s.nachwirkung_wahl.size() == 3, "neue Runde: die alte Regel ist weg, drei neue hängen da")

func test_zweiter_anlauf() -> void:
	var s := _frisch()
	s.zeit_oben = 80.0
	gleich(s.schichtzeit(), 80.0, "Schicht 1 zählt eigene Zeit")
	s.bestzeit = {1: 95.0, 3: 612.4}
	s.schicht_nr = 3
	s.lage_beginnen(Spiel.bal, 3)
	s.tiefste = 3
	s.lage()["zeit"] = 12.0
	gleich(s.schichtzeit(), 12.0, "sonst die Zeit der Schicht")
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(t.bestzeit, s.bestzeit, "Bestzeiten überstehen das Laden")
	gleich(Stoppuhr.uhr(75.9), "1:15", "Uhr")

func _knopf(id: String) -> TafelKnopf:
	var k := TafelKnopf.new()
	k.einrichten(Spiel.bal.nach_id[id], Color.WHITE)
	add_child(k)
	k.auffrischen()
	return k

func test_knopftafel_regeln() -> void:
	var merk := Spiel.stand
	Spiel.stand = _frisch()
	var s := Spiel.stand
	s.tiefste = 3
	s.spielzeit = 1000.0; s.letzter_knopf = 1000.0
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) < 3: s.stufen[u["id"]] = 1
	s.geld = 1e9
	# Überstufen als eigene Zahl
	var grenze := Kaeufe.hoechststufe(Spiel.bal, s, "motor")
	s.stufen["motor"] = grenze
	var k := _knopf("motor")
	gleich([k.ueber, k.wird_ueberstufe()], [0, true], "an der Grenze: nächste Stufe ist eine Überstufe")
	s.stufen["motor"] = grenze + 2
	k.auffrischen()
	gleich([k.stufen, k.ueber], [grenze, 2], "zwei Überstufen")
	# Sonderangebot: alter Preis nur beim Rabatt und nur bei neuen Knöpfen
	s.stufen.erase("rasierer")
	var neu := _knopf("rasierer")
	gleich(neu.alt_preis_text, "", "kein Rabatt, kein alter Preis")
	s.letzter_knopf = 1000.0 - float(Spiel.bal.roh["angebot"]["wartezeit_s"]) - float(Spiel.bal.roh["angebot"]["halbierung_s"])
	neu.auffrischen(); k.auffrischen()
	gleich([neu.alt_preis_text, neu.preis_text], ["130 €", "65 €"], "halber Preis neben dem alten")
	gleich(k.alt_preis_text, "", "Stufenknöpfe sind nie im Angebot")
	s.letzter_knopf = 1000.0
	# Nieserknöpfe: vorher ein Rätsel mit Hinweis, nur für den nächsten Nieser
	var tropfen := _knopf("troepfchenlupe")
	gleich([tropfen.visible, tropfen.wartet_auf_nieser, tropfen.ist_kaufbar()], [true, true, false], "Nieserknopf kündigt sich an")
	gleich(_knopf("zweiter_anlauf").visible, false, "übernächster Nieser bleibt geheim")
	# Nach dem Nieser: Stufen fallen ab, Können bleibt
	Nieser.neue_runde(Spiel.bal, s)
	k.auffrischen(); neu.auffrischen(); tropfen.auffrischen()
	gleich([k.ist_abgefallen(), k.ist_rueckkauf(), k.hoechst], [true, true, grenze + 2], "Motor ist abgefallen, Rückkauf")
	gleich(_knopf("handsauger").ist_abgefallen(), false, "Handsauger sitzt noch")
	gleich(_knopf("handsauger").stufe, 1, "Können bleibt")
	gleich(tropfen.wartet_auf_nieser, false, "Nieserknopf ist da")
	s.stufen["motor"] = 1
	k.auffrischen()
	gleich([k.ist_abgefallen(), k.ist_rueckkauf()], [false, true], "erste Stufe zurück, Rest weiter billig")
	Spiel.stand = merk

## Grellrosa heißt: Dem Modell fehlt ein Stoff.
func test_stoffe() -> void:
	gleich(Stoffpruefung.programm(), [] as Array[String], "alle Stoffe im Programm bekannt")
	var fehlt := Stoffpruefung.modelle()
	for m: String in fehlt:
		if m not in Stoffpruefung.UMGEBUNG and not m.begins_with("gestein_"): # die kleidet look.gd selbst ein
			gleich(fehlt[m], [], "alle Stoffe bekannt in " + m)

# ---------- Glattrasur ----------

## Ein Bauch aus Feldern, die alle zählen: 100 mal 50 Felder
func _probe_haut() -> Glattrasur:
	var g := Glattrasur.new()
	for z in range(10, 60):
		for x in range(20, 120):
			g.felder[z * Glattrasur.BREIT + x] = Glattrasur.ZAEHLT | Glattrasur.GEHT
	g.zaehlen()
	return g

func _alle_felder(g: Glattrasur) -> PackedInt32Array:
	var l := PackedInt32Array()
	for i in g.felder.size():
		if g.felder[i] & Glattrasur.ZAEHLT:
			l.append(i)
	return l

func test_glattrasur_geld() -> void:
	_glattrasur_geld(true)
	_glattrasur_geld(false)
	# halb und halb: genau die Mitte, egal in welcher Reihenfolge
	var z := Glattrasur.zahlen(Spiel.bal)
	var g := _probe_haut()
	var alle := _alle_felder(g)
	g.schaeumen(alle.slice(0, 2500))
	g.glaetten(alle, float(z["trocken_wert_mal"]))
	var a := g.abrollen(z, 1.0)
	var halb := float(z["sekunden_wert"]) * (1.0 + float(z["trocken_wert_mal"])) * 0.5
	gleich(snappedf(float(a[0]) * float(a[1]) + g.abschliessen(z, 1.0) - float(z["sekunden_abschluss"]), 0.001), snappedf(halb, 0.001), "halb Schaum, halb trocken")

func _glattrasur_geld(schaum: bool) -> void:
	var z := Glattrasur.zahlen(Spiel.bal)
	var trocken := float(z["trocken_wert_mal"])
	var g := _probe_haut()
	gleich(g.gesamt, 5000, "Felder gezählt")
	var beste := 1234.5
	var soll := beste * (float(z["sekunden_wert"]) * (1.0 if schaum else trocken) + float(z["sekunden_abschluss"]))
	var summe := 0.0
	var alle := _alle_felder(g)
	var k := 0
	if schaum:
		g.schaeumen(alle)
	while not g.fertig(z):
		var stueck := alle.slice(k, k + 37)
		g.glaetten(stueck, trocken)
		gleich(g.glaetten(stueck, trocken), 0, "dieselbe Stelle zahlt nicht zweimal")
		k += 37
		var a := g.abrollen(z, beste)
		summe += float(a[0]) * float(a[1])
	wahr(g.anteil() >= 0.95 and g.anteil() < 0.97, "fertig ab 95 %")
	summe += g.abschliessen(z, beste)
	wahr(absf(summe / soll - 1.0) < 0.02, "Röllchen und Abschluss zusammen sind mit Schaum 420 s, trocken 300 s Einnahmen (%.1f s)" % (summe / beste))
	gleich(g.glatt, g.gesamt, "danach ist alles glatt")

func test_glattrasur_speichern() -> void:
	var g := _probe_haut()
	var alle := _alle_felder(g)
	g.schaeumen(alle.slice(100, 300))
	g.glaetten(alle.slice(0, 200), 0.5)
	var s := _frisch()
	s.glattrasur = g.als_daten()
	s.glattrasur["beste"] = 77.0
	var l := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	var h := _probe_haut()
	h.aus_daten(l.glattrasur)
	wahr(h.felder == g.felder, "alle Felder wie vorher")
	gleich(h.glatt, 200, "glatt nach dem Laden")
	gleich([h.offen, h.offen_wert], [200, 150.0], "angefangenes Röllchen bleibt, halb trocken")
	gleich(h.glaetten(alle.slice(0, 200), 0.5), 0, "nach dem Laden zahlt dieselbe Stelle nicht noch einmal")
	gleich(l.glattrasur["beste"], 77.0, "beste Einnahmen gemerkt")
	var alt := s.als_daten()
	alt.erase("glattrasur")
	gleich(Spielstand.aus_daten(alt).glattrasur, {}, "alte Stände: nichts ist glatt")

func test_glattrasur_nieser() -> void:
	var z := Glattrasur.zahlen(Spiel.bal)
	var g := _probe_haut()
	g.glaetten(_alle_felder(g), 1.0)
	var s := _frisch()
	s.geschafft = 3
	s.verdient = 1000.0
	s.glattrasur = g.als_daten()
	s.glattrasur["beste"] = 10.0
	s.glattrasur["abschluss"] = true
	s.glattrasur["liegt"] = [[0.0, 30.0, 500.0], [1.0, 30.0, 250.0]]
	s.spieler_daten("gastgeber")["tank"] = [[1.0, 50.0, "ffffff", Tank.ROELLCHEN], [1.0, 9.0, "ffffff", 0]]
	Nieser.neue_runde(Spiel.bal, s)
	gleich(s.verdient, 1800.0, "liegende Röllchen und die im Tank zählen noch, Fusseln nicht")
	gleich(s.glattrasur["beste"], 10.0, "beste Einnahmen bleiben")
	wahr(not s.glattrasur.has("abschluss"), "der Abschluss ist wieder zu holen")
	var h := _probe_haut()
	h.aus_daten(s.glattrasur)
	wahr(absf(h.anteil() - (1.0 - float(z["nachwuchs"]))) < 0.001, "auf 30 %% wächst etwas nach (%.3f)" % h.anteil())
	# Inseln: zusammenhängende Flecken zählen
	var offen := {}
	for i in _alle_felder(h):
		if not h.felder[i] & Glattrasur.GLATT:
			offen[i] = true
	var flecken := 0
	while not offen.is_empty():
		flecken += 1
		var stapel := [offen.keys()[0]]
		offen.erase(stapel[0])
		while not stapel.is_empty():
			var i: int = stapel.pop_back()
			for n: int in [i - 1, i + 1, i - Glattrasur.BREIT, i + Glattrasur.BREIT]:
				if offen.erase(n):
					stapel.append(n)
	wahr(flecken >= 1 and flecken <= 8, "höchstens 8 Inseln (%d)" % flecken)
	var beste := 10.0
	var summe := 0.0
	h.schaeumen(_alle_felder(h))
	h.glaetten(_alle_felder(h), 0.0)
	var a := h.abrollen(z, beste)
	summe += float(a[0]) * float(a[1])
	summe += h.abschliessen(z, beste)
	wahr(absf(summe / (beste * 420.0 * 0.3) - 1.0) < 0.02, "zweite Runde: 30 %% vom Ganzen (%.3f)" % (summe / 4200.0))
	# Wer den Hobel nie benutzt, merkt nichts
	var t := _frisch()
	t.glattrasur = {"beste": 5.0}
	Nieser.neue_runde(Spiel.bal, t)
	gleich(t.glattrasur, {"beste": 5.0}, "ohne glatte Haut ändert sich nichts")

func test_glattgeld() -> void:
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(9)
	for s in 200:
		Spiel._process(0.5)
		Spiel.treffer_melden(1.0, 4.0)
	var beste := Spiel.beste_einnahmen()
	wahr(absf(beste - 8.0) < 0.2, "beste Einnahmen je Sekunde gemessen (%.2f)" % beste)
	Spiel.wunsch_setzen({"preis": 3.0}, 100.0)
	for s in 100:
		Spiel._process(0.5)
		Spiel.treffer_melden(1.0, 4.0)
	gleich(Spiel.beste_einnahmen(), beste, "der Kitzelrausch zählt nicht")
	var vorher := [Spiel.stand.geld, Spiel.stand.geraeumt, Spiel.muehlenwerk.schwung, Spiel.euro_pro_minute()]
	Spiel.glattgeld_melden(5000.0)
	gleich(Spiel.stand.geld, vorher[0] + 5000.0, "genau dieser Betrag")
	gleich(Spiel.stand.geraeumt, vorher[1], "keine Fusseln für Schicht 1")
	gleich(Spiel.muehlenwerk.schwung, vorher[2], "kein Schwung")
	gleich(Spiel.euro_pro_minute(), vorher[3], "zählt nicht als Einnahme")
	Spiel.neues_spiel(9)
	for s in 600:
		Spiel._process(0.5)
		Spiel.treffer_melden(1.0, 4.0)
	var ruhig := Spiel.fund_einnahmen()
	wahr(absf(ruhig - Spiel.euro_pro_minute() / 60.0) < 0.2, "Funde richten sich nach dem Mittel der letzten Minute (%.2f)" % ruhig)
	for s in 60:
		Spiel._process(0.5)
		Spiel.treffer_melden(1.0, 400.0)
	var spitze := Spiel.euro_pro_minute() / 60.0
	wahr(Spiel.fund_einnahmen() < spitze * 0.5 and Spiel.fund_einnahmen() > ruhig, "eine kurze Spitze zählt nur gedämpft (%.0f statt %.0f)" % [Spiel.fund_einnahmen(), spitze])
	var deckel := float(Spiel.bal.roh["funde"]["hoechstens_mal"])
	var eins := Fundstuecke.wert(1.0)
	gleich(roundf(Fundstuecke.wert(500.0) / eins), deckel, "Zufall und Zuschläge haben einen Deckel")
	var t := Tank.new()
	for k in 200:
		t.fuellen({"menge": 1.0, "wert": 1.0, "farbe": Color.RED, "art": 0})
	t.fuellen({"menge": 5000.0, "wert": 99.0, "farbe": Color.WHITE, "art": Tank.ROELLCHEN})
	gleich(t.inhalt.size(), 201, "ein Röllchen bleibt ein Stück")
	gleich(t.pressbar(3, 100.0), 1, "Röllchen zählen nicht fürs Pressen")
	t.pressen(3, 100.0, 2.5)
	var wert := 0.0
	for e in t.inhalt:
		if e["art"] == Tank.ROELLCHEN:
			wert += e["wert"]
	gleich(wert, 99.0, "Pressen lässt Röllchen in Ruhe")
	Spiel.laeuft = false

## Das Milbenvolk: Wachstum, Plätze, Leistung und was nach einem Nieser bleibt
func test_milben() -> void:
	var b := Spiel.bal
	var w := {"milben_platz": 100.0, "milben_wachstum": 1.0, "tank": 1000.0, "saugkraft": 1e9, "milben_leistung": 4.0, "laufrad": 1.0}
	gleich(Milben.plaetze(b, w, 0), 100.0, "Pfeife bringt 100 Plätze")
	gleich(Milben.plaetze(b, w, 25), 200.0, "je Haus 4 % mehr")
	gleich(Milben.plaetze(b, w, 109), 340.0, "höchstens 60 Häuser zählen")
	var n := 0.0
	for i in 60:
		n = Milben.wachsen(b, w, n, 60, 1.0)
	wahr(n > 55.0 and n < 62.0, "aus 30 werden in einer Minute rund 60")
	for i in 600:
		n = Milben.wachsen(b, w, n, 60, 1.0)
	gleich(n, 340.0, "voll ist voll")
	gleich(Milben.wachsen(b, {}, 170.0, 60, 9.0), 170.0, "ohne Pfeife bleibt die Zahl stehen")
	gleich(Milben.rate(b, w, 100.0, 1), float(b.roh["milben"]["anteil"]) * pow(1000.0, 0.8) * pow(100.0, 0.1926) * 2.0, "Leistung nach Formel")
	gleich(Milben.rate(b, w, 0.0, 1), 0.0, "ohne Volk keine Leistung")
	gleich(Milben.laufrad(b, w, 170.0, 60), 1.3, "halb volles Haus, halber Zuschlag")
	gleich(Milben.laufrad(b, {"milben_platz": 100.0}, 100.0, 0), 1.0, "ohne Laufrad kein Zuschlag")
	gleich(Milben.nach_nieser(341.0), 170.5, "nach dem Nieser genau die Hälfte")
	var s := _frisch()
	s.milben = 123.0
	s.haus_licht.assign([4, 9])
	var t := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(t.milben, 123.0, "Milben gespeichert")
	gleich(Array(t.haus_licht), [4, 9], "Häuser gespeichert")
	Nieser.neue_runde(b, t)
	gleich(t.haus_licht.size(), 2, "Häuser bleiben nach dem Nieser")
	gleich(t.milben, 61.5, "Milben halbiert")

## Aussortieren in der Kulisse: Was aus dem Nabel zu sehen ist oder dorthin Schatten wirft, darf nie wegfallen.
func test_nichts_sichtbares_weg() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var falsch := 0
	var weg := 0
	var l := Look.SONNE_RICHTUNG.normalized()
	for i in 3000:
		var w := z.randf() * TAU
		var r := z.randf_range(22.0, 110.0)
		var p := Vector3(cos(w) * r, z.randf_range(-6.0, 2.5), sin(w) * r)
		var g := z.randf_range(1.0, 14.0)
		var c := z.randf() * TAU
		var cr := z.randf_range(0.0, 19.0)
		var k := Vector3(cos(c) * cr, z.randf_range(-50.0, -3.0), sin(c) * cr)
		var blick := (Kulisse.RAND.y - k.y) / (Kulisse.RAND.x + cr)
		if Kulisse.steilheit(p, g, true) >= blick:
			continue
		weg += 1
		for v in 20: # irgendein Punkt des Halms oder seines Schattens: Kommt der Blick dorthin über den Rand?
			var q := p + Vector3(z.randfn(), absf(z.randfn()), z.randfn()).normalized() * g + l * z.randf_range(0.0, 60.0) * (v % 2)
			var a := Vector2(k.x, k.z)
			var b := Vector2(q.x, q.z)
			var t := Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, Kulisse.RAND.x)
			if b.length() < Kulisse.RAND.x: # im Nabel selbst wäre er zu sehen, unter der Haut nicht
				falsch += int(q.y > -2.0)
			elif t >= 0.0:
				falsch += int(lerpf(k.y, q.y, t) > Kulisse.RAND.y)
	wahr(weg > 300, "aus der Tiefe fällt wirklich etwas weg (%d)" % weg)
	gleich(falsch, 0, "nichts Sichtbares aussortiert")


## Rockos Takt: Fenster, Kreisweg, und die Uhr folgt wirklich dem Ton
func test_takt() -> void:
	gleich(Taktuhr.bewerten(1.25, 96.0, 0.12, 0.05), 2, "genau auf dem Schlag")
	gleich(Taktuhr.bewerten(1.25 - 0.1, 96.0, 0.12, 0.05), 1, "kurz davor zählt")
	gleich(Taktuhr.bewerten(1.25 + 0.115, 96.0, 0.12, 0.05), 1, "kurz danach zählt")
	gleich(Taktuhr.bewerten(1.25 + 0.2, 96.0, 0.12, 0.05), 0, "zu spät ist daneben")
	gleich(Taktuhr.kreisweg(19.9, 0.1, 20.0), 0.2, "über die Naht der Schleife")
	gleich(Taktuhr.kreisweg(40.1, 19.9, 20.0), -0.2, "auch rückwärts und nach vielen Runden")
	var u := Klang.takt
	var gezaehlt: Array[int] = []
	var hoert := func(nr: int) -> void: gezaehlt.append(nr)
	var frueh: Array[int] = []
	var kommt := func(nr: int) -> void: frueh.append(nr)
	u.geschlagen.connect(hoert)
	u.gleich.connect(kommt)
	for schicht: int in Taktuhr.SPUREN:
		gezaehlt.clear()
		frueh.clear()
		u.starte(schicht)
		var bpm := float(Spiel.bal.roh["takt"]["bpm"][str(schicht)])
		gleich(roundf(u._lang * bpm / 60.0 * 1000.0) / 1000.0, u._lang * bpm / 60.0, "Schleife %d geht in ganzen Schlägen auf" % schicht)
		gleich(posmod(roundi(u._lang * bpm / 60.0), 4), 0, "und in ganzen Takten")
		await get_tree().create_timer(2.2).timeout
		gleich(gezaehlt, range(floori(u.schlag()) + 1), "Schicht %d: jeder Schlag kommt einmal" % schicht)
		wahr(frueh == range(frueh.size()) and frueh.size() - gezaehlt.size() in [0, 1], "Klänge zum Schlag kommen vorher, auch nur einmal")
		var weg: Array[float] = [] # mittlerer Wert aus sieben Bildern: ein einzelnes Bild kann auf einem vollen Rechner danebenliegen
		for i in 7:
			var ton := u._spieler.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
			weg.append(absf(Taktuhr.kreisweg(u._zeit, ton, u._lang)))
			await get_tree().process_frame
		weg.sort()
		wahr(weg[3] < 0.06, "Schicht %d: Uhr läuft mit dem Ton (%.3f s)" % [schicht, weg[3]])
		wahr(u.raster(2) > 0.0 and u.raster(2) <= u.schlag_s() * 0.51, "nächstes Achtel höchstens ein halber Schlag")
		wahr(u.bis(3) >= 0.0 and u.bis(3) <= 4.0 * u.schlag_s(), "bis zur Vier höchstens ein Takt")
	u.starte(16)
	var lied := Klang.wurm
	var gehoert: Array[int] = []
	var nimmt := func(stelle: int, zurueck: bool) -> void: gehoert.append(stelle + (10 if zurueck else 0))
	lied.ton.connect(nimmt)
	lied.singe()
	await get_tree().create_timer(4.6).timeout
	gleich(gehoert.slice(0, 8), range(8), "der Ohrwurm singt seine acht Töne der Reihe nach")
	gehoert.clear()
	lied.kurbeln(true)
	await get_tree().create_timer(5.6).timeout
	gleich(gehoert, [17, 16, 15, 14, 13, 12, 11, 10], "mit der Spieluhr laufen dieselben Töne rückwärts")
	lied.singe(false)
	lied.kurbeln(false)
	lied.ton.disconnect(nimmt)
	u.starte(19)
	gleich(u.treffer(), 0, "beim dritten Riesen gibt es keinen Takt-Zuschlag, auch genau auf dem Schlag")
	u.gewertet = true
	gleich(u.treffer(), 2, "mit dem Andenken schon")
	var laenge := func(n: String) -> float: return (load("res://assets/klaenge/%s.ogg" % n) as AudioStreamOggVorbis).get_length()
	gleich(laenge.call(Musik.ORCHESTER), laenge.call(Musik.SPUREN[0]), "das Orchester ist genauso lang wie die Musik der ersten Minute")
	gleich(Klang._tabelle["erster_fussel"]["dateien"][0], Klang._tabelle["plopp_klein"]["dateien"][0], "der letzte Fussel klingt wie der erste")
	u.starte(11, 47.5) # wer später dazukommt, steigt mitten im Lied ein
	gleich(floori(u.schlag()), 76, "Einstieg beim Gastgeber")
	u.stopp()
	gleich(u.treffer(), 0, "ohne Musik kein Zuschlag")
	gleich([0, 1, 2, 3, 7, 11].map(func(r: int) -> String: return Wurmlied.fassung(r, 2, false)), ["trompete", "trompete", "trompete", "summt", "stockt", "pfeift"], "jede vierte Runde ist anders")
	gleich([0, 1, 2].map(func(r: int) -> String: return Wurmlied.fassung(r, 2, true)), ["summt", "", "summt"], "ohne Neues zieht er sich zurück")
	gleich([12.0, 14.1, 15.0, 17.0, 21.5, 40.0, 46.0, 97.0].map(func(v: float) -> int: return Wurmlied.mitspielton(v * Wurmlied.VIERTEL_S)), [0, 1, 2, 3, 7, 7, 6, 7], "im Konzert passt jeder Druck zur Melodie")
	u.geschlagen.disconnect(hoert)
	u.gleich.disconnect(kommt)

## Schicht 8: Ballon, Kette, Hochdruck, Takt der Schlote und Zündschnur
func test_pupsschlote() -> void:
	var z := Pupsschlote.zahlen(Spiel.bal)
	# Der Ballon: Arbeit geht nie verloren, solange noch genug zu lösen ist, und wird nie mehr
	var orte := PackedVector3Array([Vector3(1, 0, 0), Vector3(3, 0, 0), Vector3(20, 0, 0)])
	var teile := Pupsschlote.verteilen(100.0, Vector3.ZERO, 5.0, orte, PackedFloat32Array([90, 90, 90]))
	wahr(absf(teile[0] + teile[1] - 100.0) < 0.1 and teile[2] == 0.0, "alles landet im Umkreis")
	wahr(teile[0] > teile[1], "die nächste Platte bekommt am meisten")
	teile = Pupsschlote.verteilen(100.0, Vector3.ZERO, 5.0, orte, PackedFloat32Array([20, 30, 90]))
	gleich(teile[0] + teile[1] + teile[2], 50.0, "mehr als da ist, kann nicht reißen")
	gleich(Pupsschlote.verteilen(10.0, Vector3.ZERO, 5.0, orte, PackedFloat32Array([0, 0, 90]))[2], 10.0, "liegt nichts nahe, trifft es die nächste")
	# Die Kette: höchstens so viel mehr, wie im Balancing steht, egal wie lang sie ist
	for n in range(1, int(z["kette"]["hoechstens"]) + 1):
		var a := Pupsschlote.anteile(n, float(z["kette"]["anteil_wolken"]))
		var summe := 0.0
		for k in n:
			summe += a[k]
			wahr(k < 2 or a[k] > a[k - 1], "jeder Knall der Kette stärker als der vorige")
		wahr(a.size() == n and absf(summe - 1.0) < 0.0001, "Anteile einer Kette aus %d ergeben ein Ganzes" % n)
	var weit := PackedVector3Array()
	for k in 20:
		weit.append(Vector3((k + 1) * 6.0, 0, 0))
	gleich(Pupsschlote.kette(Vector3.ZERO, weit, float(z["kette"]["sprung_m"]), int(z["kette"]["hoechstens"])).size() + 1, int(z["kette"]["hoechstens"]), "die Kette hat ein Ende")
	gleich(Pupsschlote.kette(Vector3.ZERO, PackedVector3Array([Vector3(6, 0, 0), Vector3(20, 0, 0)]), 7.0, 8).size(), 1, "zu weit weg zündet nicht")
	# Hochdruck
	gleich(Pupsschlote.hochdruck_mittel(z), 1.0 + (float(z["bohne"]["loesekraft_mal"]) - 1.0) * float(z["bohne"]["hochdruck_s"]) / float(z["bohne"]["alle_s"]), "Bohnen im Mittel")
	# Der Takt der Schlote
	for nr in int(z["schlote"]):
		var alle := float(z["puff"]["alle_s"][nr])
		var erst: float = Pupsschlote.ERSTER_PUFF[nr]
		gleich(Pupsschlote.puffs(z, nr, erst + alle * 2.5), 3, "Puffs gezählt")
		wahr(Pupsschlote.puff(z, nr, erst + alle + 1.0) > 0.9 and Pupsschlote.puff(z, nr, erst + alle - 0.5) == 0.0, "pufft im Takt")
		gleich(Pupsschlote.bis_puff(z, nr, erst + alle - 2.0), 2.0, "Zeit bis zum nächsten")
	# Die Zündschnur: außen herum zählt, innen vorbei nicht, auch mit zwei Enden
	var schlote: Array[Vector3] = [Vector3(8, 0, 0), Vector3(0, 0, 8), Vector3(-8, 0, 0)]
	var bogen := func(von: float, bis: float, r: float) -> PackedVector3Array:
		var aus := PackedVector3Array()
		for k in 41:
			var w := lerpf(von, bis, k / 40.0)
			aus.append(Vector3(cos(w) * r, 0, sin(w) * r))
		return aus
	gleich(Pupsschlote.umrundet([bogen.call(-0.5, PI + 0.5, 14.0)], schlote), 3, "alle drei umrundet")
	gleich(Pupsschlote.umrundet([bogen.call(PI + 0.5, -0.5, 14.0)], schlote), 3, "andersherum auch")
	gleich(Pupsschlote.umrundet([bogen.call(-0.5, PI + 0.5, 5.0)], schlote), 0, "innen vorbei zählt nicht")
	gleich(Pupsschlote.umrundet([bogen.call(-0.5, 0.5, 14.0), bogen.call(2.8, 3.6, 14.0)], schlote), 2, "zwei Enden, zwei Schlote")

## Jedes Modell, das der Code beim Namen lädt, liegt schon beim Aufwärmen bereit. Sonst hakt es beim ersten Auftauchen.
func test_modelle_bereit() -> void:
	var muster := RegEx.create_from_string("Modelle\\.laden\\(\"([a-z0-9_]+)\"")
	var fehlt: Array[String] = []
	for d in DirAccess.get_files_at("res://src/welt"):
		if d.ends_with(".gd"):
			for t in muster.search_all(FileAccess.get_file_as_string("res://src/welt/" + d)):
				var n := t.get_string(1)
				if Modelle.da(n) and n not in Aufwaermen.WERKZEUGE + Aufwaermen.UNTERWEGS + ["muehle"]:
					fehlt.append(n)
	gleich(fehlt, [] as Array[String], "alle Modelle beim Aufwärmen dabei")

func test_grafikstufen() -> void:
	for k: String in Grafik.EINZEL:
		var e: Dictionary = Grafik.EINZEL[k]
		gleich(e["stufen"].size(), Grafik.REIHE.size(), "Stufen von " + k)
		var davor := 0
		for p: int in e["stufen"]:
			wahr(p >= davor and p < e["wahl"].size(), "Platz von " + k + " steigt und passt")
			davor = p
	# Die Voreinstellung ist genau das Aussehen, das Marc abgenommen hat. Wer hier etwas ändert, ändert sein Bild.
	var vorher := Einstellungen.werte.duplicate(true)
	Einstellungen.werte = Einstellungen.STANDARD.duplicate(true)
	gleich(Grafik.stufe(), 2, "Voreinstellung Hoch")
	var soll := {"aufloesung": 1.0, "kanten": [Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_DISABLED], "schatten": [4096, 4], "haarschatten": 3, "schattenweite": 110.0, "haarwald": 1.0, "haar_nah": 24.0,
		"fell": {"deck": 1.0, "unter": 1.0, "nah": 17.0}, "formen": 1.0, "ssao": 3, "leuchten": true, "haut": 2, "lampenschatten": [4096, 2], "texturen": 4, "teilchen": 1.0, "flocken": 6}
	for k: String in soll:
		wahr(Grafik.wert(k) == soll[k], "Hoch bleibt, wie es war: " + k)
	Grafik.waehlen("haarwald", 1)
	gleich(Grafik.wert("haarwald"), 0.45, "einzeln verstellt")
	gleich(Grafik.beschreibung(), "Hoch, 1 selbst geändert", "Anzeige")
	Grafik.waehlen("haarwald", 4)
	wahr(Einstellungen.hole("grafik_eigen").is_empty(), "zurück auf die Vorgabe zählt nicht als geändert")
	Grafik.waehlen("schatten", 0)
	Grafik.stufe_waehlen(0)
	gleich(Grafik.wert("schatten")[0], 2048, "eine neue Stufe nimmt eigene Änderungen zurück")
	Einstellungen.werte = vorher
	Einstellungen._sichern_in = -1.0

func test_einstellungen_laden() -> void:
	var vorher := Einstellungen.werte
	Einstellungen.werte = Einstellungen.STANDARD.duplicate(true)
	var c := ConfigFile.new()
	c.set_value("spiel", "vollbild", false) # Datei aus dem Paket vom 30.12.2026
	c.set_value("spiel", "vsync", false)
	c.set_value("spiel", "laut_musik", 0.3)
	c.set_value("spiel", "maus", "kaputt")
	c.set_value("spiel", "grafik_eigen", {"haarwald": 1, "gibtsnicht": 3, "fell": "x"})
	Einstellungen.aus_datei(c)
	gleich(Einstellungen.hole("fensterart"), Einstellungen.FENSTER, "alte Datei: Fenster")
	gleich(Einstellungen.hole("bildsperre"), 0, "alte Datei: VSync")
	gleich(Einstellungen.hole("laut_musik"), 0.3, "alte Datei: Musik")
	gleich(Einstellungen.hole("laut_sauger"), 1.0, "neuer Regler hat seine Vorgabe")
	gleich(Einstellungen.hole("maus"), 1.0, "Unsinn wird nicht übernommen")
	gleich(Einstellungen.hole("grafik_eigen"), {"haarwald": 1}, "nur bekannte Grafikregler")
	Einstellungen.werte = vorher

func test_klanggruppen() -> void:
	var bekannt := Klanggruppen.LISTE.map(func(g: Array) -> String: return g[0])
	for g: Array in Klanggruppen.LISTE:
		wahr(Einstellungen.STANDARD.has("laut_" + g[0]), "Regler für " + g[0])
		var t: Dictionary = Klang._tabelle.get(g[3], {})
		wahr(not t.is_empty() and not t.get("schleife", false), "Hörprobe von " + g[0])
		gleich(Klanggruppen.von(g[3], t.get("bus", "Welt")), g[0], "Hörprobe gehört zu " + g[0])
	var rest := 0
	for n: String in Klang._tabelle:
		var g := Klanggruppen.von(n, Klang._tabelle[n].get("bus", "Welt"))
		wahr(g in bekannt, "Gruppe von " + n)
		rest += int(g == "rest")
	wahr(rest < Klang._tabelle.size() / 3, "die meisten Klänge haben einen eigenen Regler")
	gleich(Einstellungen.gruppe_db("schere", "Hand"), 0.0, "Voreinstellung ändert keine Lautstärke")

func _quelltexte(ordner: String, aus: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(ordner):
		_quelltexte(ordner + "/" + d, aus)
	for f in DirAccess.get_files_at(ordner):
		if f.ends_with(".gd"):
			aus.append(ordner + "/" + f)

## Ein falsch geschriebener Klang bleibt einfach stumm, das merkt sonst niemand.
func test_klangnamen() -> void:
	var texte := PackedStringArray()
	_quelltexte("res://src", texte)
	var ruf := RegEx.create_from_string("Klang\\.(?:spiele|spiele_flach|schleife|stelle)\\(([^,]*)")
	var wort := RegEx.create_from_string("(== |\\[)?\"([a-z][a-z_0-9]*(?:%d)?[a-z_0-9]*)\"")
	var gerufen := 0
	for f in texte:
		for zeile in FileAccess.get_file_as_string(f).split("\n"):
			if zeile.strip_edges().begins_with("#"):
				continue
			for m in ruf.search_all(zeile):
				for w in wort.search_all(m.get_string(1)):
					var n := w.get_string(2)
					if w.get_string(1) != "" or n.ends_with("_"):
						continue
					gerufen += 1
					if n.contains("%d"):
						var muster := RegEx.create_from_string("^" + n.replace("%d", "[0-9]+") + "$")
						if not Klang._tabelle.keys().any(func(k: String) -> bool: return muster.search(k) != null):
							gleich(n, "ein Name aus klaenge.json", "%s ruft einen Klang, den es nicht gibt" % f.get_file())
					elif not Klang.kennt(n) and not zeile.contains("\"%s\":" % n):
						gleich(n, "ein Name aus klaenge.json", "%s ruft einen Klang, den es nicht gibt" % f.get_file())
	wahr(gerufen > 500, "%d Stellen rufen einen Klang" % gerufen)

## Ein Dauergeräusch, das nur einmal gerufen wird, darf nicht für immer weiterlaufen.
func test_dauerklang_klingt_aus() -> void:
	Klang.spiele_flach("glas_klappert")
	var i := Klang._wer_flach.find("glas_klappert")
	var p: AudioStreamPlayer = Klang._flach[i]
	wahr((p.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED, "einmal gerufen läuft es ohne Schleife")
	wahr((Klang._laden("glas_klappert", Klang._tabelle["glas_klappert"]["dateien"][0]) as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "als Dauergeräusch läuft es weiter in der Schleife")
	p.stop()

func test_viele_gleiche_klaenge() -> void:
	for p in Klang._flach:
		p.stop()
	var laufen := func() -> int: return range(Klang._flach.size()).filter(func(i: int) -> bool: return Klang._flach[i].playing and Klang._wer_flach[i] == "kasse_gross").size()
	for k in 30:
		Klang.spiele_flach("kasse_gross")
	gleich(laufen.call(), Klang.IM_SELBEN_MOMENT, "auf einen Schlag klingen nur wenige gleiche")
	for k in 10:
		Klang._eben.erase("kasse_gross")
		Klang.spiele_flach("kasse_gross")
	gleich(Klang._weicht.size(), Klang.IM_SELBEN_MOMENT + 10 - Klang.GLEICHE, "die ältesten blenden aus")
	gleich(laufen.call(), Klang.IM_SELBEN_MOMENT + 10, "statt hart abzureißen")
	Klang._weichen(Klang.WEICHEN_S * 1.1)
	gleich(laufen.call(), Klang.GLEICHE, "danach sind sie weg")
	wahr(Klang._weicht.is_empty(), "und ihre Stimmen wieder frei")
	for p in Klang._flach:
		p.stop()

func test_klangregler_wirken() -> void:
	var vorher := Einstellungen.werte.duplicate(true)
	Einstellungen.werte = Einstellungen.STANDARD.duplicate(true)
	Klang.alle_schleifen_aus()
	Klang.spiele_flach("bruno_kichert")
	var i := Klang._wer_flach.find("bruno_kichert")
	var p: AudioStreamPlayer = Klang._flach[i]
	var voll := p.volume_db
	gleich(voll, float(Klang._tabelle["bruno_kichert"].get("db", 0.0)), "Voreinstellung spielt so laut wie in der Tabelle")
	Einstellungen.setzen("laut_bruno", 0.5)
	gleich(p.volume_db, voll + linear_to_db(0.5), "was gerade klingt, wird sofort leiser")
	Einstellungen.setzen("laut_sauger", 0.2)
	gleich(p.volume_db, voll + linear_to_db(0.5), "andere Regler lassen es in Ruhe")
	Einstellungen.setzen("laut_bruno", 0.0)
	wahr(p.volume_db < -70.0, "null ist stumm")
	Einstellungen.setzen("laut_bruno", 1.0)
	wahr(absf(p.volume_db - voll) < 0.001, "und wieder zurück")
	p.stop()
	var wirkungen := AudioServer.get_bus_effect_count(0)
	Einstellungen.setzen("ton_nacht", true)
	Einstellungen.setzen("ton_mono", true)
	gleich(AudioServer.get_bus_effect_count(0), wirkungen + 2, "Nachtmodus und Mono hängen am Ausgang")
	wahr(AudioServer.get_bus_effect(0, wirkungen + 1) is AudioEffectHardLimiter, "die Begrenzung bleibt zuletzt")
	Einstellungen.setzen("ton_nacht", false)
	Einstellungen.setzen("ton_mono", false)
	wahr(not AudioServer.is_bus_effect_enabled(0, 0) and not AudioServer.is_bus_effect_enabled(0, 1), "ausgeschaltet wirkt nichts")
	Einstellungen.werte = vorher
	Einstellungen.anwenden()
	Einstellungen._sichern_in = -1.0

func test_rockos_takt_auf_der_tonseite() -> void:
	var vorher := Spiel.stand
	for tief: int in [10, 11]: # vorher wäre es verraten
		Spiel.stand = Spielstand.new()
		Spiel.stand.tiefste = tief
		var s := Einstellungsseite.new()
		add_child(s)
		s.zeigen(2)
		var da := s.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Im Takt mittippen")
		gleich(da, tief >= 11, "Rockos Takt auf der Tonseite in Schicht %d" % tief)
		s.free()
	Spiel.stand = vorher
	wahr(absf(Einstellungsseite.neben_ms(4.1, 0.5) - 50.0) < 0.01, "Mittippen misst den Abstand zum Schlag")
	wahr(is_equal_approx(Einstellungsseite.mitte([50.0, 52.0, 48.0, 400.0] as Array[float]), 51.0), "ein Fehlklick zählt nicht")

# ---------- Schicht 9: Salzkristalle ----------

func _salzraum(steht := 1.0) -> Salzkristalle.Raum:
	var rest := PackedFloat32Array()
	var plan := Look.salzplan()
	for k in plan.size():
		rest.append(1.0 if fmod(k * 0.618, 1.0) < steht else 0.0)
	return Salzkristalle.raum(plan, rest)

func test_salz_strahlen() -> void:
	var r := _salzraum()
	var meist := 0
	var getroffen := 0
	var gezielt := 0
	var falsch := 0
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var ab := Time.get_ticks_usec()
	for i in 120:
		var w := z.randf() * TAU
		var o := Vector3(sin(w), 0, cos(w)) * z.randf_range(0.0, 15.0) + Vector3.UP * (Salzkristalle.BODEN + 1.7)
		var d := Vector3(z.randfn(), z.randf_range(-0.6, 0.9), z.randfn()).normalized()
		for teilt: int in [0, 2, 6]:
			var l := Salzkristalle.strahlen(r, Salzkristalle.faecher(o, d, 7) if i % 3 == 0 else [[o, d, -1]], 45.0, teilt)
			meist = maxi(meist, l.stuecke.size())
			gezielt += 1
			getroffen += int(not l.treffer.is_empty())
			var summe := 0.0
			var arbeit := Salzkristalle.verteilen(1000.0, l.treffer.keys(), 0.4 * (i % 2), PackedFloat32Array([0.2, 0.9]))
			for k: int in arbeit:
				summe += arbeit[k]
			falsch += int(absf(summe - 1000.0) > 0.01)
			var mit := Salzkristalle.mitschwingen(arbeit, PackedByteArray([1, 1, 1, 0, 0, 1, 1]), r, 0.7)
			summe = 0.0
			for k: int in mit:
				summe += mit[k]
				falsch += int(r.hoch[k] <= 0.0)
			falsch += int(absf(summe - 1000.0) > 0.01)
			for s: Array in l.stuecke:
				falsch += int(not (s[0] as Vector3).is_finite() or not (s[1] as Vector3).is_finite() or Vector2(s[1].x, s[1].z).length() > 19.5)
	print("        Strahlen: %.2f ms je Pointer, höchstens %d Teilstücke" % [(Time.get_ticks_usec() - ab) / 360000.0, meist])
	gleich(getroffen, gezielt, "kein Strahl geht verloren")
	gleich(falsch, 0, "die Kraft bleibt mit jeder Zahl Strahlen genau gleich")
	wahr(meist > 40 and meist <= Salzkristalle.JE_POINTER, "aus einem Strahl werden viele, höchstens 64 (%d)" % meist)
	var wenig := _salzraum(0.02)
	var l := Salzkristalle.strahlen(wenig, [[Vector3(0, Salzkristalle.BODEN + 1.7, 0), Vector3(0.1, 0.9, 0.2).normalized(), -1]], 45.0, 6)
	wahr(not l.treffer.is_empty(), "auch fast allein findet der Strahl einen Kristall")
	gleich(Salzkristalle.strahlen(_salzraum(0.0), [[Vector3.UP * -123.0, Vector3.RIGHT, -1]], 45.0, 6).treffer.size(), 0, "im leeren Raum trifft er nichts")

func test_salz_spiegel() -> void:
	var r := _salzraum(0.0)
	var y := Salzkristalle.BODEN + 2.0
	var s := Salzkristalle.Spiegel.new()
	s.id = 7
	s.mitte = Vector3(0, y, -6)
	s.normale = Vector3(1, 0, 1).normalized()
	r.spiegel = [s]
	var l := Salzkristalle.strahlen(r, [[Vector3(0, y, 0), Vector3.FORWARD, -1]], 45.0, 2)
	gleich(l.stuecke.size(), 2, "ein Spiegel, ein Knick")
	wahr((l.stuecke[1][1] - l.stuecke[1][0]).normalized().dot(Vector3.RIGHT) > 0.999, "um die Ecke gelenkt")
	var g := Salzkristalle.Spiegel.new()
	g.id = 8
	g.mitte = Vector3(0, y, 6)
	g.normale = Vector3.FORWARD
	s.normale = Vector3.BACK
	r.spiegel = [s, g]
	l = Salzkristalle.strahlen(r, [[Vector3(0, y, 0), Vector3.FORWARD, -1]], 45.0, 2)
	wahr(l.stuecke.size() <= Salzkristalle.SPIEGELN + 2, "Spiegel gegen Spiegel hört auf (%d)" % l.stuecke.size())
	var m := Salzkristalle.Spiegel.new()
	m.muehle = true
	m.mitte = Vector3(0, y, -3)
	r.spiegel = [m]
	wahr(Salzkristalle.strahlen(r, [[Vector3(0, y, 0), Vector3.FORWARD, -1]], 45.0, 2).muehle, "die Lichtmühle fängt den Strahl")

func test_salz_ton_und_tank() -> void:
	var b := Salzkristalle.Tonbuch.new()
	wahr(not b.klang(1.0, 4, 2) and not b.klang(2.0, 5, 2) and not b.klang(2.5, 5, 2), "zweimal derselbe zählt nicht doppelt")
	wahr(b.klang(4.0, 6, 2), "drei derselben Farbe in fünf Sekunden")
	gleich(b.klingt(5.0)[2], 1, "die Farbe schwingt mit")
	gleich(b.klingt(9.5)[2], 0, "und klingt wieder aus")
	wahr(not b.klang(20.0, 1, 3) and not b.klang(26.0, 2, 3) and not b.klang(32.0, 3, 3), "zu langsam ist kein Dreiklang")
	var z := Salzkristalle.zahlen(Spiel.bal)
	gleich([Salzkristalle.tank_mal(z, 0), snappedf(Salzkristalle.tank_mal(z, 10), 0.001), Salzkristalle.tank_mal(z, 500)], [1.0, 1.1, 1.4], "der Kristalltank wächst bis zum 1,4-Fachen")
	wahr(Salzkristalle.niesen_gefangen(z, 18.2) and Salzkristalle.niesen_gefangen(z, 26.8) and not Salzkristalle.niesen_gefangen(z, 22.0), "die Klappe fängt nur im richtigen Moment")
	wahr(Salzkristalle.im_streifen(Vector3(2, 0, -5), Vector3.ZERO, Vector3.FORWARD, 18.0, 6.0) and not Salzkristalle.im_streifen(Vector3(4, 0, -5), Vector3.ZERO, Vector3.FORWARD, 18.0, 6.0) and not Salzkristalle.im_streifen(Vector3(0, 0, 3), Vector3.ZERO, Vector3.FORWARD, 18.0, 6.0), "der Streifen liegt vor einem")

func test_rocko_zu() -> void:
	Riese.offen_bis = Riese.BRUNO
	var b := Spiel.bal
	var s := _frisch()
	s.nieser = 4
	s.schicht_nr = 10
	s.geschafft = 10
	s.verdient = 1e19
	s.andenken.assign(["bartlocke"])
	s.nieswurz.assign(["goldener_staub", "kitzelgedaechtnis", "zweite_tasche"])
	s.spieler_daten("ich")["tank"] = [[1.0, 2.0, "ff9900", 0], [1.0, 5.0, "ff9900", Tank.ROELLCHEN]]
	wahr(Array(Adminwerk.gebaute()) == range(1, 11), "sichtbar sind genau zehn Schichten")
	Nieser.neue_runde(b, s)
	wahr(s.nieser == 4 and s.bruno_fertig and s.schicht_nr == 1 and Riese.nummer(b, s) == Riese.BRUNO, "nach dem Finale beginnt Bruno von vorn")
	wahr(not Nieser.bereit(b, s) and Nieser.reiz(b, s) < 0.01, "und niesen geht erst wieder am Ende des Finales")
	wahr(Andenken.hat(s, "bartlocke") and s.spieler_daten("ich")["tank"].size() == 1 and s.goldschicht in range(1, 11) and float(s.kitzel["anzeige"]) == 100.0, "Andenken, Tank, Goldschicht und Kitzelgedächtnis wirken")
	var g := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	wahr(g.bruno_fertig and g.goldschicht == s.goldschicht, "und stehen im Spielstand")
	Riese.offen_bis = Riese.ROCKO
	Nieser.neue_runde(b, g)
	wahr(g.nieser == 5 and g.schicht_nr == 11 and Riese.nummer(b, g) == Riese.ROCKO, "ist Rocko später offen, geht derselbe Stand zu ihm")
	Riese.offen_bis = Riese.GROESSTER

func test_riesenwechsel() -> void:
	var b := Spiel.bal
	var s := _frisch()
	gleich(Riese.nummer(b, s), Riese.BRUNO, "Anfang bei Bruno")
	for n: Array in [[1, 1], [4, 1], [5, 2], [7, 2], [8, 3], [10, 3], [12, 3]]:
		s.nieser = n[0]
		gleich(Riese.nummer(b, s), n[1], "Riese nach Nieser %d" % n[0])
	gleich(Riese.erste_schicht(b, 1), 1, "Bruno beginnt in 1")
	gleich(Riese.erste_schicht(b, 2), 11, "Rocko beginnt in 11")
	gleich(Riese.erste_schicht(b, 3), 17, "der Größte beginnt in 17")
	wahr(Riese.geht_tiefer(b, 1) and not Riese.geht_tiefer(b, 10), "unter Bruno liegt nichts mehr")
	# Nach dem vierten Nieser geht es bei Bruno weiter, nach dem fünften bei Rocko
	s.nieser = 3
	s.geschafft = 9
	Nieser.neue_runde(b, s)
	gleich(s.schicht_nr, 1, "vierter Nieser: wieder Bruno")
	gleich(s.umschlag, 0.0, "bei Bruno kein Kuvert")
	wahr(s.haare_duenn.size() > 0, "bei Bruno wachsen Haare")

## Unter der letzten gebauten Schicht kommt der Hinweis. Er kostet nichts, und das nächste Paket macht genau dort weiter.
func test_hinweis_statt_boden() -> void:
	var b := Spiel.bal
	var vorher := Spiel.stand
	var platz := Spiel.platz
	var ende: int = Riese.GEBAUT_BIS[Riese.ROCKO]
	if ende >= 16: # Rocko ist ganz fertig
		return
	for nr: int in [ende, ende - 1]: # am Ende von heute, und dort, wo ein Paket eine Schicht früher geendet hätte
		var s := _frisch()
		s.nieser = 5
		s.schicht_nr = nr
		for k in range(11, nr + 1):
			s.lage_beginnen(b, k)
			s.lagen[k]["durchbruch"] = true
		s.tiefste = nr
		s.geschafft = nr
		s.geld = 123456789.0
		s.stufen = {"motor": 9, "schuhe": 4}
		s.perlmutt = 7
		wahr(Riese.schluss(b, s) == (nr == ende), "Schicht %d fertig: Hinweis nur, wo es wirklich nicht weitergeht" % nr)
		wahr(Speicher.sichern(s, 97), "abgelegt")
		for mal in 2: # auch wer mehrmals lädt, verliert nichts
			wahr(Spiel.spiel_laden(97), "geladen")
			var n := Spiel.stand
			gleich([n.geld, n.stufen, n.perlmutt, n.nieser, n.geschafft], [123456789.0, {"motor": 9, "schuhe": 4}, 7, 5, nr], "nach dem Hinweis ist alles noch da")
			gleich(n.schicht_nr, ende, "steht in der untersten gebauten Schicht")
			gleich(n.unten_offen(), nr == ende, "die neue Schicht beginnt von vorn, die alte bleibt geschafft")
			Speicher.sichern(n, 97)
	Speicher.loeschen(97)
	Spiel.laeuft = false
	Spiel.stand = vorher
	Spiel.platz = platz

func test_groesster_umzug() -> void:
	var b := Spiel.bal
	var vorher := Spiel.stand
	for mit: bool in [true, false]:
		Spiel.stand = _frisch()
		Ausgangsstand.groesster(mit)
		var s := Spiel.stand
		gleich(s.schicht_nr, 17, "die Runde beginnt in Schicht 17")
		wahr(Riese.bei_groesstem() and Riese.glatt() and Riese.gebaut(b, 17) and not Riese.gebaut(b, 20), "beim dritten Riesen, bis Schicht 19 gebaut")
		gleich(Nieser.reserve(b, s), float(b.nach_id["schwarzes_loch_im_beutel"]["preis"]) if Kaeufe.voraussetzung_ok(s, b.nach_id["schwarzes_loch_im_beutel"]) else 0.0, "Preis des Lochs bleibt liegen")
		gleich(s.umschlag, float(b.roh["nieswurz"]["umzugsgeld"]["3"]), "Umschlag von Rockos Mutter")
		var kopie := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
		gleich(kopie.umschlag, float(b.roh["nieswurz"]["umzugsgeld"]["3"]), "Umschlag überlebt das Speichern")
		Spiel._umschlag_anfragen()
		gleich(s.geld, float(b.roh["nieswurz"]["umzugsgeld"]["3"]), "genommen")
		kopie = Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
		gleich(kopie.umschlag, 0.0, "nach dem Laden kein zweiter")
		var n := 0
		for r: Array in Nieser.bezahlbar(b, s):
			s.geld -= float(r[1])
			s.stufen[r[0]] = Kaeufe.stufe(s, r[0]) + 1
			n += 1
		wahr(s.geld >= float(b.nach_id["schwarzes_loch_im_beutel"]["preis"]), "nach allen bekannten Stufen reicht es noch für das Loch")
		s.tiefste = 17
		wahr(Kaeufe.kaufen(b, s, "schwarzes_loch_im_beutel"), "das Loch lässt sich kaufen")
		gleich(Nieser.reserve(b, s), 0.0, "danach wird nichts mehr zurückgehalten")
		for r: Array in Nieser.bezahlbar(b, s):
			s.geld -= float(r[1])
			s.stufen[r[0]] = Kaeufe.stufe(s, r[0]) + 1
			n += 1
		while Kaeufe.kaufen(b, s, "saugerklasse"):
			pass
		while Kaeufe.kaufen(b, s, "tank"): # für die nächste Klasse reicht es nicht mehr
			pass
		var w := Kaeufe.werte(b, s, "gastgeber")
		var teile := float(w["tank"]) * Milben.laufrad(b, w, s.milben, s.haus_licht.size()) / b.flocke(17)
		print("Umzug 3 %s Nieswurz: %d Stufen, danach übrig %s, %.1f Teile im Tank" % ["mit" if mit else "ohne", n, Zahlen.geld(s.geld), teile])
		wahr(teile >= 8.0, "mindestens 8 Teile im Tank")
	Spiel.stand = vorher

func test_groesster_stand() -> void:
	var s := _frisch()
	gleich(s.daneben, 0.0, "ein neuer Stand zählt von Anfang an")
	s.daneben = 512.0
	s.fussel_gesamt = 8.6e21
	s.groesster = {"angekommen": true, "erinnerungen": [1, 4]}
	var k := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(k.daneben, 512.0, "danebengeschossen bleibt")
	gleich(k.fussel_gesamt, 8.6e21, "Mengen über 9,2 Trio. bleiben heil")
	wahr(k.groesster["angekommen"] and k.groesster["erinnerungen"].size() == 2, "Merkzettel bleibt")
	var alt := s.als_daten()
	alt.erase("daneben")
	alt.erase("groesster")
	gleich(Spielstand.aus_daten(JSON.parse_string(JSON.stringify(alt))).daneben, -1.0, "alte Stände kennen die Zahl nicht")
	wahr(Schlafzimmer.schild(-1.0).contains("ungefähr sehr viele"), "Schild bei alten Ständen")
	wahr(Schlafzimmer.schild(512.0).contains("512"), "Schild nennt die Zahl")

func test_schlafzimmer_regeln() -> void:
	var b := Spiel.bal
	gleich(Schlafzimmer.geloest(0.24), 0.0, "noch hält der Schrank")
	gleich(Schlafzimmer.geloest(1.0), 1.0, "ganz gefaltet, ganz heraus")
	var vor := 0.0
	var schritt := 0.0
	for k in range(1, 5):
		var g := Schlafzimmer.geloest(k / 4.0)
		wahr(g - vor > schritt, "Schub %d bringt mehr als der vorige" % k)
		schritt = g - vor
		vor = g
		wahr(Schlafzimmer.gefaltet(k / 4.0) >= k / 4.0 - 0.001, "gefaltet nach Schub %d" % k)
	gleich(Schlafzimmer.beutel_kraft(b, 100.0), 100.0 * float(b.roh["rechenmodell"]["loese_je_kraft"]), "Beutel und Hand leisten gleich viel")
	gleich(Schlafzimmer.beutel_kraft(b, 100.0, true), 1.4 * Schlafzimmer.beutel_kraft(b, 100.0), "Zuckerwatte leistet 1,4-mal so viel")
	gleich(Schlafzimmer.schnur(b, 17.5, 1), 18.0, "die Schnur endet bei 18 m")
	gleich(Schlafzimmer.schnur(b, 3.5, -1), 3.0, "und nicht vor den Füßen")
	for x: float in [0.0, 0.3, 0.6, 0.999]:
		wahr(Schlafzimmer.traum_ziehen(b, "wind", x) != "wind", "nie zweimal derselbe Traum")
	gleich(Schlafzimmer.neigung(b, 3.0, false), 15.0, "15 Grad")
	gleich(Schlafzimmer.neigung(b, 3.0, true), 2.0, "mit Weniger Wackeln 2 Grad")
	gleich(Schlafzimmer.neigung(b, 6.0, false), 0.0, "danach wieder gerade")

func test_hausplan() -> void:
	for n: int in [40, 109, 180]:
		var l := Hausplan.plan(n)
		var m := Hausplan.plan(n)
		gleich(l.size(), n, "%d Möbel finden Platz" % n)
		var gleiche := 0
		var stecken := 0
		var im_weg := 0
		for k in n:
			var s := l[k]
			gleiche += int(s.form == m[k].form and s.x == m[k].x and s.z == m[k].z and s.gier == m[k].gier and s.unter == m[k].unter)
			if s.unter >= 0:
				wahr(s.unter < k, "worauf es steht, kommt vorher")
				continue
			if n > 109 or k < Hausplan.ZIMMER.size(): # bei sehr vielen Mitspielern stehen Stühle dicht an dicht
				continue
			var ohne := l.duplicate()
			ohne.remove_at(k)
			for t: Hausplan.Stueck in ohne:
				var tief := t.unter < 0 and absf(t.x - s.x) < t.breit().x + s.breit().x and absf(t.z - s.z) < t.breit().y + s.breit().y
				if tief: print("        steckt: %d %s %.1f %.1f in %s %.1f %.1f" % [k, s.form, s.x, s.z, t.form, t.x, t.z])
				stecken += int(tief)
			if not Hausplan.frei([] as Array[Hausplan.Stueck], s, 0.0):
				print("        im Weg: %d %s %.1f %.1f" % [k, s.form, s.x, s.z])
				im_weg += 1
		gleich(gleiche, n, "bei allen Mitspielern dasselbe Haus")
		gleich(stecken, 0, "nichts steckt ineinander")
		gleich(im_weg, 0, "Türen, Eingang und Trichter bleiben frei")

func test_umzug() -> void:
	var b := Spiel.bal
	var vorher := Spiel.stand
	for mit: bool in [true, false]:
		Spiel.stand = _frisch()
		Ausgangsstand.rocko(mit)
		var s := Spiel.stand
		gleich(s.schicht_nr, 11, "Rockos Runde beginnt in Schicht 11")
		gleich(s.geschafft, 10, "geschafft bleibt")
		wahr(s.lagen.has(11) and s.lagen.size() == 1, "nur Schicht 11 liegt da")
		gleich(s.haare_duenn.size() + s.haare_dick.size() + s.nester.size(), 0, "glatter Bauch")
		wahr(s.durchbruch, "der Nabel ist offen")
		gleich(s.umschlag, 1e17, "Umzugsgeld im Kuvert")
		gleich(s.geld, 0.0, "sonst kein Geld")
		var hatschis := Nieser.ertrag(b, s)
		var kopie := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
		gleich(kopie.umschlag, 1e17, "Kuvert überlebt das Speichern")
		Spiel._umschlag_anfragen()
		gleich(s.geld, 1e17, "genommen")
		Spiel._umschlag_anfragen()
		gleich(s.geld, 1e17, "nur einmal")
		gleich(Nieser.ertrag(b, s), hatschis, "zählt nicht für Hatschis")
		kopie = Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
		gleich(kopie.umschlag, 0.0, "nach dem Laden kein zweites Kuvert")
		var n := 0
		for r: Array in Nieser.rueckkaeufe(b, s):
			if s.geld < float(r[1]):
				break
			s.geld -= float(r[1])
			s.stufen[r[0]] = Kaeufe.stufe(s, r[0]) + 1
			n += 1
		var rest := s.geld
		s.tiefste = 11 # wer unten ankommt, kauft vom Rest gleich weiter
		while Kaeufe.kaufen(b, s, "saugerklasse"):
			pass
		var w := Kaeufe.werte(b, s, "gastgeber")
		var teile := float(w["tank"]) * Milben.laufrad(b, w, s.milben, s.haus_licht.size()) / b.flocke(11)
		print("Umzug %s Nieswurz: %d Stufen, danach übrig %s, %.1f Teile im Tank" % ["mit" if mit else "ohne", n, Zahlen.geld(rest), teile])
		wahr(teile >= 5.0, "mindestens 5 Teile im Tank")
	Spiel.stand = vorher

# ---------- Schicht 12: Glitzermoor ----------

func _summe(d: Dictionary) -> float:
	var s := 0.0
	for k: int in d:
		s += d[k]
	return s

func test_moor_kraft_geht_nie_verloren() -> void:
	for n: int in [1, 5, 20]:
		var ks := PackedInt32Array(range(n))
		var t := Glitzermoor.licht_teilen(1000.0, ks, 99)
		gleich(_summe(t), 1000.0, "%d Klumpen teilen sich genau dieselbe Kraft" % n)
		gleich(t.size(), mini(n, 5), "höchstens fünf trocknen zugleich")
		wahr(t[0] >= t[t.size() - 1], "der nächste bekommt am meisten")
	gleich(Glitzermoor.licht_teilen(1000.0, PackedInt32Array(), 7), {7: 1000.0}, "kein Klumpen im Licht: der nächste bekommt alles")
	gleich(Glitzermoor.licht_teilen(1000.0, PackedInt32Array(), -1), {}, "gar kein Klumpen mehr da")
	gleich(Glitzermoor.kugel_kraft(Spiel.bal, 0.0, true), 1.0, "angestrahlt volle Kraft")
	gleich(Glitzermoor.kugel_kraft(Spiel.bal, 12.0, false), 0.5, "allein halbe Kraft")
	gleich(Glitzermoor.kugel_kraft(Spiel.bal, 0.0, false), 0.0, "steht sie, leuchtet sie nicht")
	gleich(Glitzermoor.reichweite(Spiel.bal, true), 32.0, "in der Wolke doppelt so weit")
	for k in 24:
		gleich(Glitzermoor.strahl(k, 24, 1.3).length(), 1.0, "Strahl %d hat eine Richtung" % k)

func test_moor_stampfer() -> void:
	gleich(Glitzermoor.stampfer_arbeit(Spiel.bal, 100.0), 40.0, "0,4 s der eigenen Kraft")
	gleich(Glitzermoor.stampfer_arbeit(Spiel.bal, 100.0, true), 80.0, "im Bassdrop doppelt")
	var schlag := 60.0 / float(Spiel.bal.roh["takt"]["bpm"]["12"])
	wahr(not Glitzermoor.stampfer_erlaubt(Spiel.bal, 10.0, 10.0 + schlag, schlag), "nicht auf jeden Schlag")
	wahr(Glitzermoor.stampfer_erlaubt(Spiel.bal, 10.0, 10.0 + schlag * 1.9, schlag), "auf jeden zweiten, auch leicht zu früh")
	wahr(Glitzermoor.bogen(Vector3.ZERO, 8, Vector3(3, 0, 0), 8), "zwei Tänzer nebeneinander")
	wahr(not Glitzermoor.bogen(Vector3.ZERO, 8, Vector3(3, 0, 0), 9), "nur im selben Schlag")
	wahr(not Glitzermoor.bogen(Vector3.ZERO, 8, Vector3(9, 0, 0), 8), "nicht quer durch die Schicht")
	gleich(Glitzermoor.stampfer_radius(Spiel.bal, true), 6.0, "mit Lichtbogen reicht er weiter")

func test_moor_klumpen_in_vier_schueben() -> void:
	gleich(Glitzermoor.geloest(0.24), 0.0, "noch hält alles")
	var vorher := 0.0
	var dicke := 0.0
	for s in range(1, 5):
		var g := Glitzermoor.geloest(s / 4.0)
		wahr(g - vorher > dicke, "Schale %d ist dicker als die vorige" % s)
		dicke = g - vorher
		vorher = g
	gleich(vorher, 1.0, "nach vier Schüben ist er weg")
	gleich(Glitzermoor.trocken(0.375), 0.5, "halb trocken")
	gleich(Glitzermoor.trocken(0.5), 0.0, "darunter wieder nass")

func test_moor_tanz_und_finger() -> void:
	for saat in 30:
		var f := Glitzermoor.tanzfolge(Spiel.bal, saat)
		gleich(f.size(), 8, "acht Schritte")
		for k in range(1, 8):
			wahr(f[k] != f[k - 1], "nie zweimal dieselbe Platte")
	gleich(Glitzermoor.tanzfolge(Spiel.bal, 5), Glitzermoor.tanzfolge(Spiel.bal, 5), "bei allen dieselbe Folge")
	var n := 0
	for s in range(-2, 40):
		n += int(Glitzermoor.schnipser(Spiel.bal, s) >= 0)
	gleich(n, 8, "achtmal geschnipst")
	gleich(Glitzermoor.schnipser(Spiel.bal, 1), 0, "auf der Zwei")
	gleich(Glitzermoor.schnipser(Spiel.bal, 2), -1, "auf der Drei nicht")
	wahr(not Glitzermoor.nebel_da(Spiel.bal, 100.0), "meistens kein Nebel")
	wahr(Glitzermoor.nebel_da(Spiel.bal, 225.0), "alle vier Minuten 30 s")

func test_moor_buehnenkugel() -> void:
	wahr(Glitzermoor.zug_gelingt(Spiel.bal, 8, 1, 0.0), "auf der Eins ein Zug")
	wahr(not Glitzermoor.zug_gelingt(Spiel.bal, 9, 4, 0.0), "auf der Zwei nicht")
	wahr(not Glitzermoor.zug_gelingt(Spiel.bal, 8, 0, 60.0), "ohne Zieher geht nichts")
	wahr(Glitzermoor.zug_gelingt(Spiel.bal, 8, 0, 121.0), "nach zwei Minuten ziehen die Roadies allein")

func test_trockenkarte() -> void:
	var t := Trockenkarte.new()
	gleich(t.anteil(), 0.0, "am Anfang alles nass")
	wahr(not t.traegt(3.0, -4.0), "nass trägt nicht")
	t.trocknen(3.0, -4.0, 2.0, 1.0)
	wahr(t.traegt(3.0, -4.0) and not t.traegt(6.0, -4.0), "nur der Fleck")
	var u := Trockenkarte.new()
	u.auspacken(t.packen())
	gleich(u.punkte, t.punkte, "gespeichert und wieder da")
	wahr(t.packen().length() < 2000, "passt klein in den Spielstand")
	u.auspacken("Unsinn")
	gleich(u.punkte.size(), 128 * 128, "ein kaputter Stand zerstört nichts")
	t.spur(-8.0, 0.0, 1.2, 12.0)
	wahr(t.traegt(-8.0, 0.0), "die Spur der Stiefel trägt")
	t.vergehen(12.1)
	wahr(not t.traegt(-8.0, 0.0), "und vergeht")
	t.alles()
	gleich(t.anteil(), 1.0, "alles Tanzfläche")

# ---------- Schicht 13: Piercingring ----------

func test_ring_koordinaten() -> void:
	for w: float in [0.0, 0.7, 2.9, -2.2]:
		for v: float in [0.0, 1.2, -1.9, 3.1]:
			var l := Piercing.lage(Spiel.bal, Piercing.punkt(Spiel.bal, w, v, 0.4))
			gleich(snappedf(wrapf(l[0] - w, -PI, PI), 0.001), 0.0, "Winkel um den Ring")
			gleich(snappedf(wrapf(l[1] - v, -PI, PI), 0.001), 0.0, "Winkel um das Rohr")
			gleich(snappedf(l[2], 0.001), 0.4, "Abstand vom Metall")
	gleich(Piercing.punkt(Spiel.bal, 0.0, 0.0).y, -36.0, "der Scheitel reicht bis unter das Moor")
	gleich(Piercing.mitte(Spiel.bal).y, Moor.BOGEN_MITTE, "Schicht 12 zeigt denselben Ring")

func test_ring_platten() -> void:
	var p := Piercing.platten()
	gleich(p.size(), int(Piercing.zahlen(Spiel.bal)["ring"]["platten"]), "104 Platten am Ring")
	gleich(p.size() + int(Piercing.zahlen(Spiel.bal)["ring"]["bodenplatten"]), int(Spiel.bal.schicht(13)["brocken"][2]["anzahl"]), "mit den Felsen genau die Zahl der Schicht")
	var g := Piercing.bodenhoehe(Spiel.bal)
	var unten := p.filter(func(q: Vector2) -> bool: return Piercing.vergraben(Spiel.bal, q, 0.0, g))
	gleich(unten.size(), 34, "ein Drittel ist vergraben")
	var dreh := deg_to_rad(float(Piercing.zahlen(Spiel.bal)["riesenrad"]["winkel_grad"]))
	for q: Vector2 in unten:
		wahr(not Piercing.vergraben(Spiel.bal, q, dreh, g), "nach dem Riesenrad liegt jede davon frei")
	gleich(Piercing.geloest(0.24), 0.0, "noch hält alles")
	gleich(Piercing.geloest(1.0), 1.0, "nach vier Schüben ist sie weg")

func test_ring_baeuche() -> void:
	var g := Piercing.bodenhoehe(Spiel.bal)
	var orte := PackedVector3Array()
	for q: Vector2 in Piercing.platten():
		if not Piercing.vergraben(Spiel.bal, q, 0.0, g):
			orte.append(Piercing.punkt(Spiel.bal, q.x, q.y))
	for saat in 40:
		var b := Piercing.baeuche(Spiel.bal, orte, saat)
		gleich(b.size(), 8, "acht Bäuche")
		var bogen := 0
		var enge := INF
		for k in 8:
			bogen += int(absf(orte[b[k]].y + 50.0) > 9.0)
			for q in k:
				enge = minf(enge, orte[b[k]].distance_to(orte[b[q]]))
		wahr(bogen >= 2, "zwei am Bogen")
		wahr(enge > Piercing.BAUCH_M * 1.2, "sie überlappen sich nicht (%.1f m)" % enge)
	gleich(Piercing.baeuche(Spiel.bal, orte, 7), Piercing.baeuche(Spiel.bal, orte, 7), "bei allen dieselben")
	gleich(Piercing.baeuche(Spiel.bal, orte.slice(0, 3), 1).size(), 3, "bleiben nur drei Platten, sind es drei")
	gleich(Piercing.baeuche(Spiel.bal, PackedVector3Array(), 1).size(), 0, "ohne Rost keine")
	gleich(Piercing.in_bauch(Vector3(1, 0, 0), PackedVector3Array([Vector3(9, 0, 0), Vector3.ZERO])), 1, "der nahe zählt")
	gleich(Piercing.in_bauch(Vector3(4, 0, 0), PackedVector3Array([Vector3(9, 0, 0), Vector3.ZERO])), -1, "daneben")

func test_ring_kraft_immer_gleich() -> void:
	gleich(Piercing.reicht(Spiel.bal, -1, true), 1, "daneben eine Platte")
	gleich(Piercing.reicht(Spiel.bal, 3, false), 5, "im Bauch fünf")
	gleich(Piercing.reicht(Spiel.bal, 3, true), 8, "im Akkord acht")
	for n: int in [1, 5, 8]:
		var offen := PackedFloat32Array()
		for k in n:
			offen.append(1.0 - 0.1 * k)
		var summe := 0.0
		for x in Haarspray.verteilen(offen, 0.8):
			summe += x
		gleich(summe, 0.8, "%d Platten bekommen zusammen genau dieselbe Arbeit" % n)
	var t := Piercing.regen_teilen(Spiel.bal, 1.4, true)
	gleich(t.x, 1.0, "Rostregen: eins dort, wo man ansetzt")
	gleich(t.y, 0.4, "vier Zehntel am übrigen Ring")
	gleich(Piercing.regen_teilen(Spiel.bal, 1.4, false), Vector2(1.4, 0.0), "ohne Rostregen alles auf einmal")
	gleich(Piercing.prisma_teil(Spiel.bal, 100.0) * 4.0, 140.0, "Klangprisma: 1,4-fach in vier Treffern")

func test_ring_gravur_und_glocke() -> void:
	var b := Piercing.buchstabenplatten(Spiel.bal)
	gleich(b.size(), 12, "zwölf Buchstaben")
	gleich(Piercing.buchstabe(Spiel.bal, 0) + Piercing.buchstabe(Spiel.bal, 1) + Piercing.buchstabe(Spiel.bal, 11), "FÜT", "FÜR IMMER LAUT")
	gleich(Piercing.spruch(Spiel.bal, [0, 3, 11]), "F··  I····  ···T", "der Rest liegt noch unter Rost")
	gleich(Piercing.gravur_mal(Spiel.bal, 0), 1.0, "ohne Buchstaben nichts")
	gleich(snappedf(Piercing.gravur_mal(Spiel.bal, 12), 0.01), 1.1, "alle zusammen zehn Prozent")
	var geld := 0.0
	var letzter := -99.0
	var schlaege := 0
	for s in 600: # zehn Minuten lang jede Sekunde dagegenschießen
		if Piercing.glocke_bereit(Spiel.bal, letzter, s):
			letzter = s
			schlaege += 1
		geld += float(Piercing.zahlen(Spiel.bal)["glocke"]["mal"]) if s - letzter < float(Piercing.zahlen(Spiel.bal)["glocke"]["dauer_s"]) else 1.0
	gleich(schlaege, 30, "höchstens dreimal je Minute")
	gleich(geld / 600.0, 1.4, "im Schnitt nie mehr als das 1,4-Fache")

func test_ring_laeuten() -> void:
	wahr(Piercing.stoss_sitzt(Spiel.bal, 0.45) and Piercing.stoss_sitzt(Spiel.bal, 3.55), "um den Umkehrpunkt herum großzügig")
	wahr(not Piercing.stoss_sitzt(Spiel.bal, 2.0), "auf der anderen Seite nicht")
	for k in 5:
		wahr(Piercing.pendel(0.0, k + 1) > Piercing.pendel(0.0, k), "jeder Stoß trägt weiter")
	wahr(not Piercing.hilfe(Spiel.bal, 89.0) and Piercing.hilfe(Spiel.bal, 90.0), "nach 90 s helfen Roadies")

func test_moor_ring_passt_zu_schicht_13() -> void:
	var r: Dictionary = Spiel.bal.roh["piercingring"]["ring"]
	gleich(Moor.BOGEN_MITTE, float(r["mitte_y_m"]), "der Scheitel gehört zum selben Ring")
	gleich(Moor.BOGEN_R, float(r["radius_m"]), "gleich groß")
	gleich(Moor.BOGEN_DICK, float(r["rohr_radius_m"]), "gleich dick")
	gleich(Moor.bogen_hoehe(0.0, 0.0), -36.0, "der Scheitel ragt zwei Meter aus dem Moor")
	gleich(Moor.bogen_hoehe(0.0, 3.0), -INF, "daneben ist kein Ring")

# ---------- Schicht 15: Milben-Festival ----------

func test_festival_licht_teilt_genau() -> void:
	for n: int in [1, 2, 5]:
		var t := Festival.licht_teilen(1000.0, PackedInt32Array(range(n)))
		gleich(_summe(t), 1000.0, "%d Nester im Licht: zusammen genau gleich viel Kraft" % n)
	gleich(Festival.licht_teilen(1000.0, PackedInt32Array()), {}, "kein Nest im Licht")
	gleich(Festival.kraft_mal(Spiel.bal, true), 1.4, "Mottenschwarm")
	gleich(Festival.geloest(0.2), 0.0, "noch raschelt es nur")
	var vorher := 0.0
	var dicke := 0.0
	for s in range(1, 5):
		var g := Festival.geloest(s / 4.0)
		wahr(g - vorher > dicke, "Schub %d ist größer als der vorige" % s)
		dicke = g - vorher
		vorher = g
	gleich(vorher, 1.0, "nach vier Schüben ist das Nest leer")
	wahr(Festival.raschelt(0.24) > Festival.raschelt(0.05), "vor dem Schub raschelt es lauter")

func test_festival_schwarm() -> void:
	var tr: Array[Vector3] = [Vector3(10, 0, 0)]
	var p := Vector3.ZERO
	for k in 200:
		p = Festival.folgen(Spiel.bal, p, Vector3(10, 2, 0), tr, 0.05)
	gleich(snappedf(Vector2(p.x - 10.0, p.z).length(), 0.01), 5.0, "vor der Mühle halten sie fünf Meter Abstand")
	gleich(Festival.folgen(Spiel.bal, Vector3.ZERO, Vector3(-20, 0, 0), tr, 1.0).x, -7.0, "sieben Meter in der Sekunde")
	gleich(Festival.haufen(7, 40), Festival.haufen(7, 40), "der Haufen liegt bei allen gleich")
	wahr(Festival.haufen(39, 40).length() < 3.5, "vierzig Stücke liegen auf einem Haufen")
	gleich(Festival.platz(230), 10, "höchstens 240 Motten")

func test_festival_staende_zahlen_genau_ein_drittel_mehr() -> void:
	for stueck: float in [1.0, 7.0, 100.0]:
		var l := Festival.Ladung.new()
		var geld := 0.0
		var rest := 100.0
		while rest > 0.0001:
			var m := minf(rest, stueck)
			geld += m * l.mal(Spiel.bal, m, 100.0)
			rest -= m
		gleich(snappedf(geld, 0.001), 130.0, "Ladung in Stücken zu %d bringt das 1,3-Fache" % stueck)
		gleich(l.mal(Spiel.bal, 5.0, 100.0), 1.0, "die Schlange ist satt")
		l.schritt(0.1, 0.9, true)
		wahr(l.verkauft > 0.0, "mitten in der Salve beginnt keine neue Runde")
		l.schritt(1.0, 0.7, false)
		gleich(l.verkauft, 0.0, "Tank wieder über halb voll: neue Schlange")
	var w := Festival.Ladung.new()
	w.mal(Spiel.bal, 40.0, 100.0)
	w.schritt(11.0, 0.1, false)
	wahr(w.verkauft > 0.0, "nach elf Sekunden noch dieselbe Runde")
	w.schritt(1.1, 0.1, false)
	gleich(w.verkauft, 0.0, "nach zwölf Sekunden eine neue")
	gleich(Festival.stand_schnitt(Spiel.bal), 1.3, "Helfer bekommen den Schnitt")

func test_festival_abend_welle_motte() -> void:
	gleich(Festival.abend(0.0), 0.0, "am Anfang spätes Gold")
	gleich(Festival.abend(1.0), 1.0, "am Durchbruch tiefe Nacht")
	wahr(Festival.welle(Spiel.bal, 0.0, 0.0) > 0.9, "unter dem Reiter sind die Hände oben")
	gleich(Festival.welle(Spiel.bal, 0.0, 4.5), 0.0, "die Welle ist acht Meter breit")
	gleich(Festival.welle(Spiel.bal, 6.0, 0.0), 0.0, "weit davor steht noch keiner auf")
	gleich(Spiel.bal.roh["fusion"]["namen"][Festival.GLUT_STUFE], "Glutkern", "die richtige Fusionsstufe")
	gleich(Festival.hitze(Spiel.bal, 0.0), 1.0, "frisch glüht er")
	gleich(Festival.hitze(Spiel.bal, 21.0), 0.0, "nach zwanzig Sekunden glimmt er nur noch")
	wahr(Festival.lichter(1, 1, 6.0) >= Festival.VIELE_LICHTER, "allein genügt ein Licht")
	wahr(Festival.lichter(1, 4, 60.0) < Festival.VIELE_LICHTER, "zu viert machen alle mit")
	var r := 0.0
	for k in 24:
		r = Festival.runde(r, k * TAU / 24.0, (k + 1) * TAU / 24.0)
	gleich(snappedf(r, 0.001), snappedf(TAU, 0.001), "einmal im Kreis")

## Haarspraywald: gleiche Kraft für ein, fünf und acht Haare, der Takt schenkt etwas und nimmt nie etwas weg
func test_haarspraywald() -> void:
	var b := Spiel.bal
	for n: int in [1, 5, 8]:
		var offen := PackedFloat32Array()
		offen.resize(n)
		offen.fill(1.0)
		var summe := 0.0
		for x in Haarspray.verteilen(offen, 0.8):
			summe += x
		wahr(absf(summe - 0.8) < 0.0001, "Kraft bleibt gleich bei %d Haaren" % n)
	var halb := Haarspray.verteilen(PackedFloat32Array([0.1, 1.0, 1.0]), 0.9)
	wahr(absf(halb[0] - 0.1) < 0.0001 and absf(halb[1] - 0.4) < 0.0001, "was ein fast fertiges Haar nicht braucht, bekommen die Nachbarn")
	var viel := Haarspray.verteilen(PackedFloat32Array([0.2, 0.3]), 9.0)
	wahr(absf(viel[0] + viel[1] - 0.5) < 0.0001, "nie mehr, als noch fehlt")
	gleich(Haarspray.plaetze().size(), Haarspray.HAARE, "Zahl der Haare")
	gleich(Haarspray.treffer_mal(b, 11, 0), 1.0, "daneben kostet nichts")
	# Umkämmen: Wer noch steht, kommt in eine Achterreihe, keiner doppelt
	var reihen := PackedInt32Array()
	for k in 40:
		reihen.append(k / 5)
	var neu := Haarspray.gruppieren(reihen, func(k: int) -> bool: return k % 4 != 0, 8)
	var je := {}
	for k in neu.size():
		wahr((neu[k] >= 0) == (k % 4 != 0), "nur stehende Haare bekommen eine Reihe")
		if neu[k] >= 0:
			je[neu[k]] = int(je.get(neu[k], 0)) + 1
	gleich(je, {0: 8, 1: 8, 2: 8, 3: 6}, "Achter, der Rest am Ende")
	# Nie treffen, immer treffen: Die ganze Schicht dauert höchstens 6 % anders
	var vorher := Spiel.stand
	Spiel.stand = _frisch()
	Ausgangsstand.rocko()
	Spiel.stand.tiefste = 11
	for id: String in ["scheitelschlag", "haarspray_fackel"]:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.stufen.merge({"motor": 15, "tank": 15, "klinge": 37, "saugerklasse": 65, "druckkessel": 24}, true)
	var r := Kaufmodell.raten(b, Spiel.stand)
	var runde := 0.0 # ab Stelle 3: saugen, lösen, schießen, laufen, pressen
	for q in range(3, r.size()):
		runde += r[q]
	var mal := Haarspray.treffer_mal(b, 11, 2)
	var immer := runde - r[4] * (1.0 - 1.0 / mal)
	print("Takt: nie %.1f s je Füllung, immer %.1f s, Unterschied %.1f %%" % [runde, immer, 100.0 * (runde - immer) / runde])
	wahr(mal > 1.0 and (runde - immer) / runde < 0.06, "im Takt höchstens 6 % schneller")
	Spiel.stand = vorher
	Spiel._werte_puffer.clear()

## Autogrammjäger, Friseur, Lockenwickler und das Mittippen
func test_rockos_kram() -> void:
	var vorher := Spiel.stand
	Spiel.stand = _frisch()
	var s := Spiel.stand
	for k in Haarspray.AUTOGRAMME.size():
		wahr(Fundstuecke.signiert("autogramm_%d" % k) and Fundstuecke.name_von("autogramm_%d" % k).ends_with("signiert"), "Name für Autogramm %d" % k)
	wahr(not Fundstuecke.signiert("buehnenpass"), "gewöhnlicher Fund ist nicht signiert")
	Spiel._frisur("Mila", 2)
	Spiel._frisur("Ole", Haarspray.GRAU)
	Spiel._frisur("Ole", 99)
	gleich(s.rocko["frisuren"], {"Mila": 2}, "graue Frisur erst ohne das graue Haar, Unsinn nie")
	s.rocko["grau_weg"] = true
	Spiel._frisur("Ole", Haarspray.GRAU)
	var kopie := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich([int(kopie.rocko["frisuren"]["Ole"]), int(kopie.rocko["frisuren"]["Mila"])], [Haarspray.GRAU, 2], "Frisuren überleben das Speichern")
	Spiel.stand = vorher
	# Der Lockenwickler hält den Schwung zehn Sekunden fest
	var m := Spiel.muehlenwerk
	var alt := [m.schwung, m.kreisel, m.seit_treffer]
	m.schwung = 0.8; m.seit_treffer = 50.0; m.kreisel = 10.0
	for k in 99:
		m.vergehen(Spiel.bal, {"schwung_haltezeit_s": 5.0, "schwung_verfall_je_s": 0.2}, 0.1)
	gleich(m.schwung, 0.8, "mit Kreisel verfällt kein Schwung")
	for k in 40:
		m.vergehen(Spiel.bal, {"schwung_haltezeit_s": 5.0, "schwung_verfall_je_s": 0.2}, 0.1)
	wahr(m.schwung < 0.8, "danach schon")
	m.schwung = alt[0]; m.kreisel = alt[1]; m.seit_treffer = alt[2]
	# Kabellose Kopfhörer: Wer 150 ms zu spät hört, klickt 150 ms zu spät
	var seite := load("res://src/oberflaeche/einstellungsseite.gd")
	wahr(absf(seite.neben_ms(8.24, 0.625) - 150.0) < 0.01, "150 ms hinter dem Schlag")
	wahr(absf(seite.neben_ms(7.92, 0.625) + 50.0) < 0.01, "50 ms davor")
	var werte: Array[float] = [150.0, 148.0, 152.0, -300.0, 149.0, 151.0, 150.0, 290.0]
	wahr(absf(seite.mitte(werte) - 150.0) < 1.0, "zwei Fehlklicks stören nicht")


func test_bassdrop_endet_mit_der_schicht() -> void:
	var t := Taktgefuehl.new()
	t.an = true
	t._drop = 2490
	t._tempo_bis = 2500.0
	var lief := Klang.takt.laeuft()
	t.beginnen(12)
	wahr(not t.droppt(), "in der neuen Schicht hängt kein alter Bassdrop")
	gleich(t._tempo_bis, -1.0, "und niemand läuft noch schneller")
	if not lief:
		Klang.takt.stopp()
	t.free()

## Schicht 19: Ein Blitz bündelt nur, wo die Kraft arbeitet. Regen und Wetter bringen genau, was die Datei verspricht.
func test_wolken_blitze() -> void:
	var b := Spiel.bal
	var orte := PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0), Vector3(9, 0, 0), Vector3(11.5, 0, 0), Vector3(0, 0, 8), Vector3(30, 0, 0)])
	var kette := Wolken.kette(b, orte, 0)
	gleich(kette, PackedInt32Array([0, 1, 2, 3]), "springt immer zur nächsten, höchstens vier")
	gleich(Wolken.kette(b, orte, 5), PackedInt32Array([5]), "allein auf weiter Flur")
	gleich(Wolken.kette(b, orte, -1).size(), 0, "daneben")
	var fehlt := {}
	for k in 12:
		fehlt[k] = 100.0
	for ladungen: int in [0, 1, 3]:
		for wolken: int in [1, 2, 4]:
			var stellen := []
			for q in ladungen:
				stellen.append(PackedInt32Array(range(q * 4, q * 4 + wolken)))
			var summe := 0.0
			var t := Wolken.verteilen(10.0, stellen, fehlt, PackedInt32Array([11]))
			for k: int in t:
				summe += t[k]
			gleich(summe, 10.0, "Kraft bleibt gleich: %d Ladungen, %d Wolken" % [ladungen, wolken])
	var t := Wolken.verteilen(30.0, [PackedInt32Array([0, 1]), PackedInt32Array([2])], {0: 2.0, 1: 100.0, 2: 5.0, 3: 100.0}, PackedInt32Array([3]))
	gleich(float(t[0]) + float(t[1]) + float(t[2]), 30.0, "was eine übrig lässt, bekommen die anderen")
	gleich(t[2], 5.0, "nie mehr, als noch fehlt")
	t = Wolken.verteilen(30.0, [PackedInt32Array([0])], {0: 2.0, 3: 100.0}, PackedInt32Array([3]))
	gleich(t[3], 28.0, "der Rest geht an die nächste Wolke")
	t = Wolken.verteilen(4.0, [PackedInt32Array([0]), PackedInt32Array([0, 1])], {0: 100.0, 1: 100.0}, PackedInt32Array())
	gleich(t[0], 3.0, "zwei Blitze in derselben Wolke zählen doppelt")
	gleich(Wolken.verteilen(4.0, [], {}, PackedInt32Array([3])).size(), 0, "nichts mehr da")
	gleich(Wolken.geloest(0.24), 0.0, "vor dem ersten Schub")
	gleich(Wolken.geloest(1.0), 1.0, "am Ende ist alles weiß")
	wahr(Wolken.passt(b, 2) and not Wolken.passt(b, 3), "drei passen ins Glas")

func test_wolken_regen_und_wetter() -> void:
	var b := Spiel.bal
	var summe := 0.0
	for k in 9000:
		summe += Wolken.regen_mal(b, k * 0.1)
	gleich(snappedf(summe / 9000.0, 0.001), 1.5, "Regenmühle bringt im Schnitt das Anderthalbfache")
	wahr(Wolken.regnet(b, 10.0) and not Wolken.regnet(b, 50.0), "45 s Regen, 45 s Pause")
	gleich(Wolken.regen_rest(b, 10.0), 35.0, "bis der Regen aufhört")
	gleich(Wolken.regen_rest(b, 80.0), 10.0, "bis er wieder anfängt")
	var je := []
	for w: String in Wolken.WETTER:
		var s := 0.0
		for k in 20 * 60 * 10: # 20 Minuten, zehn Flocken je Sekunde
			s += Wolken.wetter_mal(w, k)
		je.append(s)
		gleich(s, je[0], "alle Wetter sind gleich viel wert: " + w)
	gleich(Wolken.wetter_mal("", 0), 1.0, "ohne Wetter")
	gleich(Wolken.WETTER, (Wolken.zahlen(b)["wetter"]["wahl"] as Array), "Wetter wie in der Datei")

func test_wolken_fliegen_und_wickeln() -> void:
	var b := Spiel.bal
	gleich(Wolken.flugtempo(b, false, false), 18.0, "Flug")
	gleich(Wolken.flugtempo(b, true, false), 30.0, "schnell")
	gleich(Wolken.flugtempo(b, false, true), 8.0, "in engen Schichten langsam")
	var v := Vector3.ZERO
	for k in 60:
		v = Wolken.flugschritt(v, Vector3(0, 0, -18), 1.0 / 60.0)
	wahr(v.length() > 17.0 and v.length() < 18.01, "nach einer Sekunde fast volles Tempo")
	for k in 180:
		v = Wolken.flugschritt(v, Vector3.ZERO, 1.0 / 60.0)
	gleich(v, Vector3.ZERO, "Loslassen heißt schweben")
	var kr := Wolken.Kreis.new()
	for k in 96: # eine Runde in 1,6 s
		kr.schritt(Vector2.from_angle(k * TAU / 96.0) * 0.02, 1.0 / 60.0, 1.6)
	wahr(absf(kr.runden - 1.0) < 0.12, "ein Kreis ist eine Umdrehung (%.2f)" % kr.runden)
	var ger := Wolken.Kreis.new()
	for k in 200:
		ger.schritt(Vector2(0.02 if k / 20 % 2 else -0.02, 0.0), 1.0 / 60.0, 1.6)
	gleich(ger.runden, 0.0, "hin und her wischen wickelt nicht")
	gleich(Wolken.bausch(0.0), 0.0, "leerer Stab")
	gleich(Wolken.bausch(99.0), 1.0, "voller Bausch")

func test_wolken_schnuppen_und_amboss() -> void:
	var b := Spiel.bal
	gleich(Wolken.WUENSCHE.size(), Wolken.schnuppen_alle(b), "so viele Wünsche wie Sternschnuppen")
	var knopf := 0.0
	for e: Dictionary in b.nach_id["sternschnuppen"]["wirkung"]:
		if e["wert"] == "gold_bonus":
			knopf = e["je_stufe"]
	gleich(Wolken.gold_fehlt(b, 0), knopf, "ohne Schnuppe bringt der Knopf noch nichts")
	gleich(Wolken.gold_fehlt(b, 8), 0.0, "alle acht bringen den ganzen Knopf")
	var s := _frisch()
	var ohne := float(Kaeufe.werte(b, s, "x")["gold_bonus"])
	s.stufen["sternschnuppen"] = 1
	gleich(Kaeufe.werte(b, s, "x")["gold_bonus"], ohne, "Knopf gekauft, nichts gefangen")
	s.himmel["schnuppen"] = 3
	gleich(Kaeufe.werte(b, s, "x")["gold_bonus"], ohne + 0.15, "je Schnuppe fünf Punkte")
	var schon := []
	for k in 8:
		var l := Wolken.zettel(k, schon)
		gleich(l.size(), mini(3, 8 - k), "Zettel zur Wahl")
		wahr(l.all(func(w: String) -> bool: return w not in schon), "nichts doppelt")
		schon.append(l[0])
	gleich(Wolken.amboss_hilfe(b, 89.0), 0, "erst niemand")
	gleich(Wolken.amboss_hilfe(b, 135.0), 6, "dann helfen Milben")
	gleich(Wolken.amboss_hilfe(b, 180.0), Wolken.amboss_voll(b), "nach drei Minuten regnet es immer")
	s.himmel["wuensche"] = {"gastgeber": ["schweif"]}
	s.himmel["wetter"] = "goldregen"
	var neu := Spielstand.aus_daten(JSON.parse_string(JSON.stringify(s.als_daten())))
	gleich(neu.himmel["wuensche"]["gastgeber"], ["schweif"], "Wünsche bleiben beim Laden")
	gleich(str(neu.himmel["wetter"]), "goldregen", "das Wetter auch")
	var alt := s.als_daten()
	alt.erase("himmel")
	gleich(Spielstand.aus_daten(alt).himmel, {}, "ältere Stände laden ohne")
