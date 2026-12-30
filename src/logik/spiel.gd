extends Node
## Der laufende Spielstand und alle Regeln, die ihn verändern (Autoload "Spiel").
## Der Gastgeber entscheidet, alle anderen fragen an. Allein gespielt ist man selbst der Gastgeber.

signal geld_geaendert(neu: float, unterschied: float)
signal gutgeschrieben(betrag: float, menge: float, schwung: float)
signal gekauft(id: String, stufe: int)
signal werte_geaendert
signal fortschritt_geaendert(anteil: float)
signal ereignis(id: String)
signal bereit_fuer_durchbruch
signal durchbruch_geschafft(belohnung: float, schicht: int)   # Nummer der Schicht, die offen ist
signal knopf_gefunden
signal fund_gemacht(id: String, betrag: float)
signal kaufbar_geworden(id: String)
signal stand_ersetzt
signal nachrieseln(anzahl: int)
signal auktionen_geaendert
signal zugeschlagen(id: String, betrag: float, mal: float)     # der Hammer im Fundbüro ist gefallen
signal feder_los(betrag: float)                               # die Uhrfeder des Schwungspeichers springt
signal nieser_beginnt                                         # der Schuss sitzt, Bruno holt Luft
signal runde_neu(hatschis: int)                               # neuer Stand nach dem Nieser, die Welt muss neu gebaut werden
signal nieswurz_gewachsen(id: String)

const SPEICHERN_ALLE_S := 30.0
const LETZTE_SCHICHT := 10          # so weit ist Brunos Nabel gebaut. Für die Riesen danach siehe riese.gd

var bal: Balancing
var stand := Spielstand.new()
var muehlenwerk := Muehlenwerk.new()
var platz := 0
var profil := "gastgeber"
var laeuft := false
var speichern_erlaubt := true
var lose_zaehlen: Callable          # die Welt sagt, wie viele Fusseln gerade lose herumliegen
var tank_abfragen: Callable         # Inhalt des eigenen Tanks fürs Speichern
var flaum_abfragen: Callable        # gemähte Stellen fürs Speichern
var lage_abfragen: Callable         # Masse und Brocken der tiefsten Schicht fürs Speichern
var glatt_abfragen: Callable        # glatte Haut, Schaum und liegende Röllchen fürs Speichern

var _werte_puffer: Dictionary = {}
var _wuensche: Array = []          # [Werte und Faktoren, Restzeit]
var _seit_speichern := 0.0
var _einnahmen: Array = []         # [Zeit, Betrag] der letzten 60 s. Nie als Vector2: Der rechnet nur bis 10 hoch 38
var _sekunden: Array = []  # dasselbe je Sekunde zusammengezählt, für die letzten Minuten
var _ruhige: Array = []    # dasselbe ohne Kitzelrausch und Geldwunsch, misst die besten Einnahmen für die Glattrasur
var _gemessen_ab := 0.0
var _war_kaufbar: Dictionary = {}
var _bereit_gemeldet := false
var _sendepuffer: Dictionary = {}   # Schicht -> [Menge, Wert]
var _sende_uhr := 0.0

func _ready() -> void:
	bal = Balancing.laden()
	process_mode = Node.PROCESS_MODE_PAUSABLE

func bin_gastgeber() -> bool:
	return multiplayer.multiplayer_peer == null or multiplayer.is_server()

# ---------- Starten und Speichern ----------

func neues_spiel(platz_nr: int) -> void:
	platz = platz_nr
	stand = Spielstand.new()
	stand.schicht_beginnen(bal, 1)
	_zuruecksetzen()

func spiel_laden(platz_nr: int) -> bool:
	var s := Speicher.laden(platz_nr)
	if s == null:
		return false
	platz = platz_nr
	stand = s
	if stand.schicht_nr > 1 and Riese.geht_tiefer(bal, stand.schicht_nr) and stand.unten_offen(): # früher war hier Schluss, jetzt geht es weiter hinunter
		stand.schicht_nr += 1
		stand.lage_beginnen(bal, stand.schicht_nr)
	_zuruecksetzen()
	return true

func _zuruecksetzen() -> void:
	muehlenwerk = Muehlenwerk.new()
	_werte_puffer.clear()
	_wuensche.clear()
	_einnahmen.clear()
	_sekunden.clear()
	_ruhige.clear()
	_selbst.clear()
	_schleife = Dauerschleife.new()
	_gemessen_ab = stand.spielzeit
	_war_kaufbar.clear()
	_seit_speichern = 0.0
	_bereit_gemeldet = stand.unten_offen()
	_niest = false
	laeuft = true
	stand_ersetzt.emit()
	werte_geaendert.emit()

func sichern() -> void:
	if not laeuft or not bin_gastgeber() or not speichern_erlaubt or Admin.baut: # beim Umbau gehört die Welt noch zum alten Stand
		return
	if lose_zaehlen.is_valid():
		stand.lose = lose_zaehlen.call()
	if tank_abfragen.is_valid():
		stand.spieler_daten(profil)["tank"] = tank_abfragen.call()
	if flaum_abfragen.is_valid():
		stand.flaum = flaum_abfragen.call()
	_lage_holen()
	_glatt_holen()
	Speicher.sichern(stand, platz)
	_seit_speichern = 0.0

func _lage_holen() -> void:
	if lage_abfragen.is_valid() and stand.schicht_nr >= 2:
		stand.lage()["welt"] = lage_abfragen.call()

func _glatt_holen() -> void:
	if glatt_abfragen.is_valid():
		stand.glattrasur.merge(glatt_abfragen.call(), true)

func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		nieser_still_vollenden()
		sichern()

# ---------- Werte ----------

func werte(wessen := "") -> Dictionary:
	var p := profil if wessen == "" else wessen
	if not _werte_puffer.has(p):
		_werte_puffer[p] = Kaeufe.werte(bal, stand, p)
		for w: Array in _wuensche:
			for name: String in w[0]:
				_werte_puffer[p][name] = float(_werte_puffer[p].get(name, 1.0)) * float(w[0][name])
		_laufrad = Milben.laufrad(bal, _werte_puffer[p], stand.milben, stand.haus_licht.size())
		for name: String in ["saugkraft", "tank", "schussrate"]:
			_werte_puffer[p][name] *= _laufrad
		if float(_werte_puffer[p].get("kristalltank", 0.0)) > 0.0:
			_werte_puffer[p]["tank"] *= Salzkristalle.tank_mal(Salzkristalle.zahlen(bal), int(stand.salz.get("kristalle", 0)))
		_werte_puffer[p]["preis"] *= Schallplatte.geld_mal(bal, stand, _werte_puffer[p])
	return _werte_puffer[p]

## Etwas außerhalb der Käufe hat sich geändert: alles neu ausrechnen
func werte_neu() -> void:
	_werte_puffer.clear()
	werte_geaendert.emit()

var _laufrad := 1.0

## Das Volk wächst von selbst. Alle rechnen gleich, der Gastgeber gleicht ab und zu ab (milben_setzen).
func _volk_wachsen(dt: float) -> void:
	var w := werte("gastgeber")
	if stand.milben <= 0.0 and float(w.get("milben", 0.0)) <= 0.0:
		return
	stand.milben = Milben.wachsen(bal, w, stand.milben, stand.haus_licht.size(), dt)
	if absf(Milben.laufrad(bal, w, stand.milben, stand.haus_licht.size()) - _laufrad) > 0.01:
		_werte_puffer.clear()
		werte_geaendert.emit()

## Bei allen gerufen, wenn die letzte Kruste fällt. Jedes Haus zählt nur einmal, dafür für immer.
func haus_befreit(nr: int) -> void:
	if not nr in stand.haus_licht:
		stand.haus_licht.append(nr)

func wert(name: String) -> float:
	return float(werte().get(name, 0.0))

## Glückskeks: ein paar Werte für kurze Zeit vervielfachen, bei allen gleich
func wunsch_setzen(was: Dictionary, dauer: float, text := "Der Wunsch wirkt noch") -> void:
	_wuensche.append([was, dauer, text])
	_werte_puffer.clear()
	werte_geaendert.emit()

## Lachgas: Der laufende Wunsch mit diesem Anfang hält noch einmal so lange.
func wunsch_verlaengern(anfang: String, dauer: float) -> void:
	for w: Array in _wuensche:
		if (w[2] as String).begins_with(anfang):
			w[1] = maxf(w[1], dauer)

## Der laufende Wunsch, der am längsten hält, in Sekunden
func wunsch_rest() -> float:
	var r := 0.0
	for w in _wuensche:
		r = maxf(r, w[1])
	return r

func wunsch_text() -> String:
	return _wuensche[-1][2] if not _wuensche.is_empty() else ""

func _wuensche_altern(dt: float) -> void:
	for w: Array in _wuensche.duplicate():
		w[1] -= dt
		if w[1] <= 0.0:
			_wuensche.erase(w)
			_werte_puffer.clear()
			werte_geaendert.emit()

func frei(name: String) -> bool:
	return wert(name) > 0.0

func euro_pro_minute() -> float:
	var summe := 0.0
	for e in _einnahmen:
		summe += e[1]
	return summe * 60.0 / clampf(stand.spielzeit, 10.0, 60.0)

## Euro je Sekunde, nach denen sich ein Fund richtet: das Mittel der letzten Minute, aber eine kurze Spitze
## (Kitzelrausch, Schwungfeder) zählt nur bis zum Anderthalbfachen des längeren Mittels.
func fund_einnahmen() -> float:
	var f: Dictionary = bal.roh["funde"]
	var fenster := clampf(minf(stand.schichtzeit(), stand.spielzeit - _gemessen_ab), 60.0, float(f["spitze_fenster_s"]))
	var summe := 0.0
	for e in _sekunden:
		if e[0] >= stand.spielzeit - fenster:
			summe += e[1]
	return minf(euro_pro_minute() / 60.0, summe / fenster * float(f["spitze_mal"]))

func _einnahme_merken(betrag: float) -> void:
	_einnahmen.append([stand.spielzeit, betrag])
	if not _sekunden.is_empty() and stand.spielzeit - _sekunden[-1][0] < 1.0:
		_sekunden[-1][1] += betrag
	else:
		_sekunden.append([stand.spielzeit, betrag])
		while _sekunden[0][0] < stand.spielzeit - float(bal.roh["funde"]["spitze_fenster_s"]):
			_sekunden.pop_front()
	if not _wuensche.any(func(w: Array) -> bool: return w[0].has("preis")):
		_ruhige.append(_einnahmen[-1])

## Das beste Mittel über 60 s, das es je gab, auch in früheren Runden. Der Gastgeber misst.
func _beste_messen() -> void:
	while not _ruhige.is_empty() and _ruhige[0][0] < stand.spielzeit - 60.0:
		_ruhige.pop_front()
	if _ruhige.is_empty() or stand.spielzeit - _gemessen_ab < 60.0:
		return
	var summe := 0.0
	for e in _ruhige:
		summe += e[1]
	if summe / 60.0 > float(stand.glattrasur.get("beste", 0.0)):
		stand.glattrasur["beste"] = summe / 60.0

## Euro je Sekunde, nach denen sich die Glattrasur richtet. Alte Stände haben noch nichts gemessen: dann das Mittel dieser Schicht.
func beste_einnahmen() -> float:
	var b := float(stand.glattrasur.get("beste", 0.0))
	if b > 0.0:
		return b
	var schicht := float(stand.lage()["verdient"]) / maxf(60.0, float(stand.lage()["zeit"])) if stand.schicht_nr >= 2 else (stand.verdient - stand.runde_ab) / maxf(60.0, stand.zeit_oben)
	return maxf(euro_pro_minute() / 60.0, schicht)

# ---------- Zeit ----------

func _process(dt: float) -> void:
	if not laeuft:
		return
	stand.spielzeit += dt
	if stand.feder > 0.0:
		stand.feder_zeit += dt
	_auktionen_altern(dt)
	_basar_altern(dt)
	_volk_wachsen(dt)
	_wuensche_altern(dt)
	_platte_altern(dt)
	muehlenwerk.vergehen(bal, werte("gastgeber"), dt)
	if stand.schicht_nr >= 2:
		stand.lage()["zeit"] += dt
	else:
		stand.zeit_oben += dt
	while not _einnahmen.is_empty() and _einnahmen[0][0] < stand.spielzeit - 60.0:
		_einnahmen.pop_front()
	_treffer_senden(dt)
	if not bin_gastgeber():
		return
	_beste_messen()
	_nachwirkungen_altern(dt)
	if stand.feder > 0.0 and stand.feder_zeit >= float(Fundgrube.zahlen(bal)["schwungspeicher"]["voll_s"]):
		feder_loslassen()
	_ereignisse_pruefen(dt)
	_seit_speichern += dt
	if _seit_speichern >= SPEICHERN_ALLE_S:
		sichern()

func _ereignisse_pruefen(dt: float) -> void:
	if stand.zeit_seit_sauger >= 0.0:
		stand.zeit_seit_sauger += dt
		if not stand.durchbruch:
			for e: Dictionary in bal.start()["ereignisse"]:
				if not stand.ereignisse.has(e["id"]) and stand.zeit_seit_sauger >= float(e["s"]):
					_ereignis.rpc(e["id"])
	if stand.durchbruch:
		return
	var n: Dictionary = bal.start()["nachrieseln"]
	stand.seit_nachrieseln += dt
	if stand.seit_nachrieseln >= float(n["alle_s"]):
		stand.seit_nachrieseln = 0.0
		if lose_zaehlen.is_valid() and int(lose_zaehlen.call()) < int(n["nur_wenn_weniger_als"]):
			_nachrieseln.rpc(int(n["fussel"]))

@rpc("authority", "call_local", "reliable")
func _ereignis(id: String) -> void:
	stand.ereignisse[id] = true
	ereignis.emit(id)

@rpc("authority", "call_local", "reliable")
func _nachrieseln(anzahl: int) -> void:
	nachrieseln.emit(anzahl)

# ---------- Mühle ----------

## Ein Fussel dieses Spielers ist in der Mühle gelandet. schicht = woher er stammt
## seit = so viele Sekunden war es in der Luft: Für den Regen über der Mühle zählt der Augenblick des Schusses.
func treffer_melden(menge: float, wert_roh: float, schicht := 1, seit := 0.0) -> void:
	if frei("regenmuehle"):
		wert_roh *= Wolken.regen_mal(bal, stand.spielzeit - seit)
	if bin_gastgeber():
		_treffer_buchen(menge, wert_roh, schicht)
	else:
		var p: Array = _sendepuffer.get(schicht, [0.0, 0.0])
		_sendepuffer[schicht] = [p[0] + menge, p[1] + wert_roh]

func _treffer_senden(dt: float) -> void:
	_sende_uhr += dt
	if not _sendepuffer.is_empty() and _sende_uhr > 0.1:
		for schicht: int in _sendepuffer:
			_treffer_anfragen.rpc_id(1, _sendepuffer[schicht][0], _sendepuffer[schicht][1], schicht)
		_sendepuffer.clear()
		_sende_uhr = 0.0

@rpc("any_peer", "call_remote", "reliable")
func _treffer_anfragen(menge: float, wert_roh: float, schicht: int) -> void:
	if bin_gastgeber() and menge > 0.0 and wert_roh >= 0.0 and is_finite(menge) and is_finite(wert_roh) and schicht >= 1 and schicht <= stand.schicht_nr:
		_treffer_buchen(menge, wert_roh, schicht)

func _treffer_buchen(menge: float, wert_roh: float, schicht: int) -> void:
	var betrag := muehlenwerk.treffer(bal, werte("gastgeber"), menge, wert_roh, stand.schicht_nr)
	if schicht == stand.schicht_nr:
		# ohne den Regen über der Mühle, sonst zählte er bei den Helfern zweimal
		_selbst.append([stand.spielzeit, menge, wert_roh / (Wolken.regen_mal(bal, stand.spielzeit) if frei("regenmuehle") else 1.0)])
	if Nachwirkung.hat(stand, "echo"):
		_echo_dazu(betrag)
	if frei("dauerschleife"):
		_schleife.dazu(bal, stand.spielzeit, betrag)
	# Die mürbe Schicht zählt nur fürs Räumen mehr, nie fürs Geld
	var zaehlt := menge * (Kaeufe.muerbe(bal, stand) if schicht == stand.schicht_nr else 1.0)
	_gutschrift.rpc(betrag, menge, zaehlt, schicht, muehlenwerk.schwung, stand.geld + betrag, stand.feder + Fundgrube.feder_plus(bal, werte("gastgeber"), betrag, muehlenwerk.schwung))

@rpc("authority", "call_local", "reliable")
func _gutschrift(betrag: float, menge: float, zaehlt: float, schicht: int, schwung: float, geld_neu: float, feder: float) -> void:
	stand.geld = geld_neu
	stand.feder = feder
	stand.verdient += betrag
	if stand.schicht_nr >= 2:
		stand.lage()["verdient"] += betrag
	stand.geraeumt_buchen(schicht, zaehlt)
	stand.fussel_gesamt += roundf(menge)
	muehlenwerk.schwung = schwung
	muehlenwerk.seit_treffer = 0.0
	_einnahme_merken(betrag)
	gutgeschrieben.emit(betrag, menge, schwung)
	geld_geaendert.emit(stand.geld, betrag)
	fortschritt_geaendert.emit(stand.anteil(bal))
	_kaufbar_pruefen()
	_bereit_pruefen()

## Geld der Glattrasur: genau dieser Betrag, ohne Schwung, ohne Fusseln für die Schicht.
func glattgeld_melden(betrag: float) -> void:
	if bin_gastgeber():
		_glattgeld_anfragen(betrag)
	else:
		_glattgeld_anfragen.rpc_id(1, betrag)

@rpc("any_peer", "call_remote", "reliable")
func _glattgeld_anfragen(betrag: float) -> void:
	if bin_gastgeber() and betrag > 0.0 and is_finite(betrag):
		_glattgeld.rpc(betrag)

@rpc("authority", "call_local", "reliable")
func _glattgeld(betrag: float) -> void:
	stand.glattrasur["geld"] = float(stand.glattrasur.get("geld", 0.0)) + betrag
	_bonus(betrag, "")
	gutgeschrieben.emit(betrag, 0.0, muehlenwerk.schwung)

var _selbst: Array = []               # [Zeit, Fusseln, Wert] der eigenen Treffer der letzten Minute, alle Spieler zusammen

## Was die Spieler selbst schaffen: Fusseln und roher Wert je Sekunde, Mittel der letzten Minute. Nur beim Gastgeber.
func eigene_leistung() -> Array[float]:
	while not _selbst.is_empty() and _selbst[0][0] < stand.spielzeit - 60.0:
		_selbst.pop_front()
	var s: Array[float] = [0.0, 0.0]
	for e: Array in _selbst:
		s[0] += e[1] / 60.0
		s[1] += e[2] / 60.0
	return s

## Ein Helfer gibt ab: zählt wie ein Treffer, aber ohne Mühlenschwung. Nur der Gastgeber ruft das.
func helfer_buchen(menge: float, wert_roh: float, schicht: int) -> void:
	if bin_gastgeber() and menge > 0.0:
		var betrag := wert_roh * float(werte("gastgeber")["preis"]) * (Wolken.regen_mal(bal, stand.spielzeit) if frei("regenmuehle") else 1.0)
		if frei("dauerschleife"):
			_schleife.dazu(bal, stand.spielzeit, betrag)
		_gutschrift.rpc(betrag, menge, menge * (Kaeufe.muerbe(bal, stand) if schicht == stand.schicht_nr else 1.0), schicht, muehlenwerk.schwung, stand.geld + betrag, stand.feder)

## Schwungspeicher: Alles, was in der Feder steckt, kommt auf einmal.
func feder_loslassen() -> void:
	if bin_gastgeber():
		_feder_anfragen()
	else:
		_feder_anfragen.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _feder_anfragen() -> void:
	if bin_gastgeber() and stand.feder > 0.0:
		_feder_los.rpc(roundf(stand.feder))

@rpc("authority", "call_local", "reliable")
func _feder_los(betrag: float) -> void:
	stand.feder = 0.0
	stand.feder_zeit = 0.0
	if stand.schicht_nr >= 2:
		stand.lage()["verdient"] += betrag
	_bonus(betrag, "")
	_einnahme_merken(betrag)
	feder_los.emit(betrag)

## Geld, das nicht aus der Mühle kommt (Fundstücke). Der Gastgeber rechnet den Betrag aus.
func bonus_geben(betrag: float, fund := "") -> void:
	if bin_gastgeber() and betrag > 0.0:
		_bonus.rpc(roundf(betrag), fund)

## Ein Wunsch vom Schwarzen Brett ist erfüllt: ein Perlmuttknopf und ein paar Sekunden Einkommen
func auftrag_belohnen() -> void:
	if bin_gastgeber():
		var z := Auftraege.zahlen(bal)
		_knoepfe_dazu.rpc(int(z["knoepfe"]))
		bonus_geben(euro_pro_minute() * float(z["einkommen_s"]) / 60.0)

@rpc("authority", "call_local", "reliable")
func _knoepfe_dazu(n: int) -> void:
	stand.perlmutt += n
	werte_geaendert.emit()

## Ein Fundstück ist geborgen. Mit der Versteigerung hat man kurz Zeit, es stattdessen unter den Hammer zu bringen.
func fund_auszahlen(betrag: float, id: String) -> void:
	if not bin_gastgeber() or betrag <= 0.0:
		return
	if float(werte("gastgeber").get("versteigerung", 0.0)) <= 0.0 and float(werte("gastgeber").get("zunft_haendler", 0.0)) <= 0.0 or stand.auktionen.size() + stand.angebote.size() >= Versteigerung.PLAETZE:
		bonus_geben(betrag, id)
		return
	stand.angebote.append([id, roundf(betrag), Versteigerung.BEDENKEN_S])
	_auktionen_melden()

## H: das älteste Angebot versteigern lassen
func versteigern() -> void:
	if not stand.angebote.is_empty() and frei("versteigerung"):
		_versteigern_anfragen.rpc_id(1)

## K: einschlagen. Wo der Zeiger stand, weiß nur, wer hinschaut, darum meldet jeder Rechner selbst, ob es saß.
func einschlagen() -> bool:
	var a: Array = stand.angebote[0]
	var sitzt := Feilschen.trifft(bal, str(a[0]), float(a[1]), Versteigerung.BEDENKEN_S - float(a[2]))
	_einschlag_anfragen.rpc_id(1, str(a[0]), float(a[1]), sitzt)
	return sitzt

@rpc("any_peer", "call_local", "reliable")
func _einschlag_anfragen(id: String, betrag: float, sitzt: bool) -> void:
	if not bin_gastgeber() or stand.angebote.is_empty() or float(werte("gastgeber").get("zunft_haendler", 0.0)) <= 0.0:
		return
	var a: Array = stand.angebote[0]
	if str(a[0]) != id or absf(float(a[1]) - betrag) > 1.0: # inzwischen war jemand anderes schneller
		return
	stand.angebote.pop_front()
	_auktionen_melden()
	bonus_geben(float(a[1]) * Feilschen.mal(bal, sitzt), id)
	_eingeschlagen.rpc(id, roundf(float(a[1]) * Feilschen.mal(bal, sitzt)), sitzt)

signal eingeschlagen(id: String, betrag: float, sitzt: bool)

@rpc("authority", "call_local", "reliable")
func _eingeschlagen(id: String, betrag: float, sitzt: bool) -> void:
	eingeschlagen.emit(id, betrag, sitzt)

# ---------- Basar ----------

signal basar_geaendert(gekauft: Dictionary)

## was = "knopf" (doppelte Funde gegen einen Knopf), "angebot", "hut" oder "farbe" (anziehen, was man schon hat)
func basar(was: String, id := "") -> void:
	_basar_anfragen.rpc_id(1, was, id)

@rpc("any_peer", "call_local", "reliable")
func _basar_anfragen(was: String, id: String) -> void:
	if not bin_gastgeber() or float(werte("gastgeber").get("basar", 0.0)) <= 0.0:
		return
	var neu := {}
	match was:
		"knopf":
			if Basar.tauschen(bal, stand):
				neu = {"art": "knopf", "id": ""}
		"angebot":
			neu = Basar.kaufen(bal, stand)
		_:
			if Basar.waehlen(stand, was, id):
				neu = {"art": "um", "id": id}
	if not neu.is_empty():
		_basar_setzen.rpc(stand.basar, stand.funde, stand.perlmutt, neu)
		sichern()

@rpc("authority", "call_local", "reliable")
func _basar_setzen(b: Dictionary, funde: Dictionary, perlmutt: int, neu: Dictionary) -> void:
	stand.basar = b.duplicate(true)
	stand.funde = funde.duplicate()
	stand.perlmutt = perlmutt
	_werte_puffer.clear() # ein neuer Fund im Album zählt
	werte_geaendert.emit()
	basar_geaendert.emit(neu)

func _basar_altern(dt: float) -> void:
	if not stand.basar.is_empty():
		stand.basar["rest"] = maxf(0.0, float(stand.basar.get("rest", 0.0)) - dt)
	if bin_gastgeber() and float(stand.basar.get("rest", 0.0)) <= 0.0 and float(werte("gastgeber").get("basar", 0.0)) > 0.0:
		Basar.wechseln(bal, stand, randf())
		_basar_setzen.rpc(stand.basar, stand.funde, stand.perlmutt, {})

@rpc("any_peer", "call_local", "reliable")
func _versteigern_anfragen() -> void:
	if bin_gastgeber() and not stand.angebote.is_empty():
		var a: Array = stand.angebote.pop_front()
		stand.auktionen.append([a[0], a[1], Versteigerung.warten_s(bal), Versteigerung.ausgang(bal, randf())])
		_auktionen_melden()
		sichern()

func _auktionen_melden() -> void:
	_auktionen_setzen.rpc(stand.angebote, stand.auktionen)

@rpc("authority", "call_local", "reliable")
func _auktionen_setzen(angebote: Array, auktionen: Array) -> void:
	stand.angebote = angebote.duplicate(true)
	stand.auktionen = auktionen.duplicate(true)
	auktionen_geaendert.emit()

func _auktionen_altern(dt: float) -> void:
	for a: Array in stand.angebote:
		a[2] = maxf(0.0, float(a[2]) - dt)
	for a: Array in stand.auktionen:
		a[2] = maxf(0.0, float(a[2]) - dt)
	if not bin_gastgeber():
		return
	if not stand.angebote.is_empty() and float(stand.angebote[0][2]) <= 0.0:
		var a: Array = stand.angebote.pop_front()
		_auktionen_melden()
		bonus_geben(float(a[1]), str(a[0]))
	if not stand.auktionen.is_empty() and float(stand.auktionen[0][2]) <= 0.0:
		var a: Array = stand.auktionen.pop_front()
		_auktionen_melden()
		_zuschlag.rpc(str(a[0]), roundf(float(a[1]) * float(a[3])), float(a[3]))

@rpc("authority", "call_local", "reliable")
func _zuschlag(id: String, betrag: float, mal: float) -> void:
	_bonus(betrag, id, true)
	zugeschlagen.emit(id, betrag, mal)

@rpc("authority", "call_local", "reliable")
func _bonus(betrag: float, fund: String, leise := false) -> void:
	stand.geld += betrag
	stand.verdient += betrag
	if fund != "":
		if not Fundstuecke.signiert(fund) and fund != "graues_haar": # die zählen in Rockos Geschichte, nicht im Album
			stand.funde[fund] = int(stand.funde.get(fund, 0)) + 1
		_werte_puffer.clear() # das Fundalbum zählt jede neue Art
		if not leise:
			fund_gemacht.emit(fund, betrag)
	geld_geaendert.emit(stand.geld, betrag)
	_kaufbar_pruefen()

func _bereit_pruefen() -> void:
	if not _bereit_gemeldet and stand.anteil(bal) >= 1.0:
		_bereit_gemeldet = true
		bereit_fuer_durchbruch.emit()

## Etwas Bleibendes bei Rocko (Spielstand.rocko). Nur der Gastgeber ruft das auf, bei allen kommt es an.
func rocko_merken(was: String, wert: Variant) -> void:
	_rocko_merken.rpc(was, wert)

@rpc("authority", "call_local", "reliable")
func _rocko_merken(was: String, wert: Variant) -> void:
	stand.rocko[was] = wert
	if was == "gravur": # jeder freie Buchstabe bringt Geld
		_werte_puffer.clear()
		werte_geaendert.emit()

## Schicht 19 (Spielstand.himmel): Was dort einmal geschafft ist, bleibt für immer. Nur der Gastgeber ruft das.
func himmel_merken(was: String, wert: Variant) -> void:
	_himmel_merken.rpc(was, wert)

@rpc("authority", "call_local", "reliable")
func _himmel_merken(was: String, wert: Variant) -> void:
	stand.himmel[was] = wert

## Nach einer gefangenen Sternschnuppe ist Gold bei allen öfter.
func werte_neu_alle() -> void:
	_werte_neu_alle.rpc()

@rpc("authority", "call_local", "reliable")
func _werte_neu_alle() -> void:
	werte_neu()

## Wünsche der Spieler: "wetter" (welches), "geflogen", "wunsch" (Zettel einer Sternschnuppe für die eigene Figur)
func himmel_wunsch(was: String, wert: Variant) -> void:
	if bin_gastgeber():
		_himmel_wunsch(was, wert, profil)
	else:
		_himmel_wunsch_anfragen.rpc_id(1, was, wert)

@rpc("any_peer", "call_remote", "reliable")
func _himmel_wunsch_anfragen(was: String, wert: Variant) -> void:
	if bin_gastgeber():
		_himmel_wunsch(was, wert, profil_von(multiplayer.get_remote_sender_id()))

func _himmel_wunsch(was: String, wert: Variant, wer: String) -> void:
	match was:
		"wetter":
			if wert is String and wert in Wolken.WETTER:
				himmel_merken(was, wert)
		"geflogen":
			himmel_merken(was, true)
		"wunsch":
			var alle: Dictionary = (stand.himmel.get("wuensche", {}) as Dictionary).duplicate(true)
			var l: Array = alle.get(wer, [])
			if wert is String and Wolken.WUENSCHE.has(wert) and wert not in l:
				alle[wer] = l + [wert]
				himmel_merken("wuensche", alle)

## Blitze im eigenen Glas, nur zum Speichern
func himmel_glas(wer: String, glas: Array) -> void:
	if bin_gastgeber():
		_glas_merken(wer, glas)
	else:
		_glas_anfragen.rpc_id(1, glas)

@rpc("any_peer", "call_remote", "reliable")
func _glas_anfragen(glas: Array) -> void:
	if bin_gastgeber() and glas.size() <= int(Wolken.zahlen(bal)["blitz"]["ladungen"]):
		_glas_merken(profil_von(multiplayer.get_remote_sender_id()), glas)

func _glas_merken(wer: String, glas: Array) -> void:
	var alle: Dictionary = stand.himmel.get("glas", {})
	alle[wer] = glas.map(func(w: Variant) -> int: return int(w))
	stand.himmel["glas"] = alle

## Dasselbe beim dritten Riesen (Spielstand.groesster)
func groesster_merken(was: String, wert: Variant) -> void:
	_groesster_merken.rpc(was, wert)

@rpc("authority", "call_local", "reliable")
func _groesster_merken(was: String, wert: Variant) -> void:
	stand.groesster[was] = wert

## In den ersten drei Schichten ist ein Schuss neben der Mühle gelandet. Viel später liegt das alles unter Brunos Bett.
func daneben_zaehlen(menge: float) -> void:
	if bin_gastgeber() and laeuft and stand.schicht_nr <= 3 and stand.daneben >= 0.0:
		stand.daneben += roundf(menge)

## Friseursalon: Frisur auf dem eigenen Helm, -1 = keine
func frisur_setzen(nr: int) -> void:
	_frisur.rpc(profil, nr)

@rpc("any_peer", "call_local", "reliable")
func _frisur(wer: String, nr: int) -> void:
	if nr >= -1 and nr < Haarspray.FRISUREN.size() and (nr != Haarspray.GRAU or stand.rocko.get("grau_weg", false)):
		var alle: Dictionary = stand.rocko.get("frisuren", {})
		alle[wer] = nr
		stand.rocko["frisuren"] = alle

func ist_bereit() -> bool:
	return stand.anteil(bal) >= 1.0 and not stand.unten_offen()

func _kaufbar_pruefen() -> void:
	for u in bal.upgrades:
		var id: String = u["id"]
		var ja := Kaeufe.status(bal, stand, id) == Kaeufe.Status.KAUFBAR
		if ja and not _war_kaufbar.get(id, false):
			kaufbar_geworden.emit(id)
		_war_kaufbar[id] = ja

# ---------- Kaufen ----------

func kaufen(id: String) -> void:
	if bin_gastgeber():
		_kauf_anfragen(id)
	else:
		_kauf_anfragen.rpc_id(1, id)

@rpc("any_peer", "call_remote", "reliable")
func _kauf_anfragen(id: String) -> void:
	if bin_gastgeber() and Kaeufe.kaufen(bal, stand, id):
		_kauf_gebucht.rpc(id, Kaeufe.stufe(stand, id), stand.geld)
		sichern()

@rpc("authority", "call_local", "reliable")
func _kauf_gebucht(id: String, stufe: int, geld_neu: float) -> void:
	var vorher := stand.geld
	stand.geld = geld_neu
	stand.stufen[id] = stufe
	if Kaeufe.ist_einmalig(bal.nach_id[id]):
		stand.letzter_knopf = stand.spielzeit
	if id == "handsauger" and stand.zeit_seit_sauger < 0.0:
		stand.zeit_seit_sauger = 0.0
	_werte_puffer.clear()
	_kaufbar_pruefen()
	gekauft.emit(id, stufe)
	werte_geaendert.emit()
	geld_geaendert.emit(stand.geld, stand.geld - vorher)

## Umtausch innerhalb einer Wahlgruppe, kostenlos und nur für den eigenen Spieler.
func waehlen(gruppe: String, id: String) -> void:
	_wahl.rpc(profil, gruppe, id)

@rpc("any_peer", "call_local", "reliable")
func _wahl(wer: String, gruppe: String, id: String) -> void:
	if not bal.nach_id.has(id) or not Kaeufe.gruppe_gekauft(bal, stand, gruppe):
		return
	stand.spieler_daten(wer)["wahl"][gruppe] = id
	_werte_puffer.clear()
	werte_geaendert.emit()

# ---------- Reitmilbe ----------

func profil_von(id: int) -> String:
	return "gastgeber" if id == 1 else "gast%d" % id

## Name und Hut der eigenen Reitmilbe
func milbe_einrichten(name: String, hut: String) -> void:
	_milbe.rpc(profil, name.strip_edges().left(16), hut)

@rpc("any_peer", "call_local", "reliable")
func _milbe(wer: String, name: String, hut: String) -> void:
	if name != "" and name.length() <= 16 and hut in Reitmilbe.HUETE:
		stand.spieler_daten(wer)["milbe"] = {"name": name, "hut": hut}

# ---------- Nachwirkung ----------

signal nachwirkung_gewaehlt(id: String)
const STIMMEN_WARTEN_S := 45.0         # so lange warten alle auf den Letzten, der noch nicht gewählt hat

var stimmen: Dictionary = {}           # Spieler -> Kennung
var _stimmen_uhr := 0.0

func nachwirkung_stimmen(id: String) -> void:
	_stimme.rpc(id)

@rpc("any_peer", "call_local", "reliable")
func _stimme(id: String) -> void:
	if not stand.nachwirkung_wahl.has(id):
		return
	var wer := multiplayer.get_remote_sender_id()
	stimmen[wer if wer != 0 else Netz.eigene_id()] = id
	_stimmen_uhr = STIMMEN_WARTEN_S
	werte_geaendert.emit()
	if bin_gastgeber() and stimmen.size() >= Netz.mitspieler.size():
		_auszaehlen()

func _auszaehlen() -> void:
	var z := RandomNumberGenerator.new()
	z.randomize()
	_nachwirkung.rpc(Nachwirkung.gewinner(stimmen, z))
	sichern()

@rpc("authority", "call_local", "reliable")
func _nachwirkung(id: String) -> void:
	stimmen.clear()
	stand.nachwirkung = [id] as Array[String]
	stand.nachwirkung_wahl.clear()
	_werte_puffer.clear()
	werte_geaendert.emit()
	nachwirkung_gewaehlt.emit(id)

## Wird der Knoten gerade erst gekauft und die Runde ist noch frisch, hängen die Tücher sofort da.
@rpc("authority", "call_local", "reliable")
func _nachwirkung_gezogen(wahl: Array) -> void:
	stand.nachwirkung_wahl.assign(wahl)

signal echo_zahlt(betrag: float)
var _echos: Array = []                 # [Spielzeit, Betrag] beim Gastgeber

func _echo_dazu(betrag: float) -> void:
	var t := snappedf(stand.spielzeit + Nachwirkung.ECHO_S, 0.25)
	if not _echos.is_empty() and _echos[-1][0] == t:
		_echos[-1][1] += betrag * Nachwirkung.ECHO_ANTEIL
	else:
		_echos.append([t, betrag * Nachwirkung.ECHO_ANTEIL])

func _nachwirkungen_altern(dt: float) -> void:
	if not stimmen.is_empty():
		_stimmen_uhr -= dt
		if _stimmen_uhr <= 0.0:
			_auszaehlen()
	while not _echos.is_empty() and _echos[0][0] <= stand.spielzeit:
		_echo.rpc(roundf(_echos.pop_front()[1]))
	var nochmal := _schleife.faellig(stand.spielzeit)
	if nochmal > 0.0:
		_noch_einmal.rpc(roundf(nochmal))

@rpc("authority", "call_local", "reliable")
func _echo(betrag: float) -> void:
	_bonus(betrag, "")
	_einnahme_merken(betrag)
	echo_zahlt.emit(betrag)

# ---------- Dauerschleife und Goldene Schallplatte ----------

signal schleife_zahlt(betrag: float)
signal platte_gewendet(von_milbe: bool)
var _schleife := Dauerschleife.new()   # nur beim Gastgeber

@rpc("authority", "call_local", "reliable")
func _noch_einmal(betrag: float) -> void:
	_bonus(betrag, "", true)
	_einnahme_merken(betrag)
	if stand.schicht_nr >= 2:
		stand.lage()["verdient"] += betrag
	schleife_zahlt.emit(betrag)

func _platte_altern(dt: float) -> void:
	if not frei("schallplatte"):
		return
	if not stand.rocko.has(Schallplatte.SCHLUESSEL): # frisch gekauft: Sie liegt schon auf
		Schallplatte.umdrehen(bal, stand)
		werte_neu()
	var lief := Schallplatte.laeuft(stand)
	var faellig := Schallplatte.altern(stand, dt)
	if lief != Schallplatte.laeuft(stand):
		werte_neu()
	if faellig and bin_gastgeber():
		_platte_gewendet.rpc(true)

func platte_wenden() -> void:
	_platte_anfragen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _platte_anfragen() -> void:
	if bin_gastgeber() and frei("schallplatte") and not Schallplatte.laeuft(stand):
		_platte_gewendet.rpc(false)

@rpc("authority", "call_local", "reliable")
func _platte_gewendet(von_milbe: bool) -> void:
	Schallplatte.umdrehen(bal, stand)
	werte_neu()
	platte_gewendet.emit(von_milbe)

# ---------- Umbaubank ----------

signal schneller_geschafft(nr: int, zeit: float, vorher: float)
signal umgebaut(id: String)

func umbauen(id: String) -> void:
	_umbau_anfragen.rpc_id(1, id)

@rpc("any_peer", "call_local", "reliable")
func _umbau_anfragen(id: String) -> void:
	if bin_gastgeber() and Umbau.bauen(bal, stand, id):
		_umbau_gebucht.rpc(id, stand.perlmutt)
		sichern()

@rpc("authority", "call_local", "reliable")
func _umbau_gebucht(id: String, perlmutt: int) -> void:
	stand.perlmutt = perlmutt
	if not stand.umbauten.has(id):
		stand.umbauten.append(id)
	umgebaut.emit(id)
	werte_geaendert.emit()

## Jeder Spieler sucht sich selbst aus, welchen Umbau er trägt.
func umbau_waehlen(id: String) -> void:
	_umbau_wahl.rpc(profil, id)

@rpc("any_peer", "call_local", "reliable")
func _umbau_wahl(wer: String, id: String) -> void:
	if stand.umbauten.has(id):
		stand.spieler_daten(wer)["umbau"] = id
		werte_geaendert.emit()

# ---------- Fundstücke und Durchbruch ----------

func knopf_aufheben() -> void:
	if not stand.knopf_rot:
		_knopf.rpc()

@rpc("any_peer", "call_local", "reliable")
func _knopf() -> void:
	if stand.knopf_rot:
		return
	stand.knopf_rot = true
	_werte_puffer.clear()
	werte_geaendert.emit()
	knopf_gefunden.emit()

## Die tiefste Schicht bricht durch: Belohnung, und die nächste Schicht ist erreicht.
func durchbruch_ausloesen() -> void:
	if not bin_gastgeber() or stand.unten_offen():
		return
	var p: Dictionary = bal.start()["haarpfropf"]
	var verdient: float = stand.verdient - stand.runde_ab if stand.schicht_nr == 1 else float(stand.lage()["verdient"])
	var lohn := maxf(float(p["belohnung_min"]), verdient * float(p["belohnung_geld_anteil"]))
	# Nach der Schicht, auf die der Nieser folgt, reicht es immer für die Pfefferkanone
	if stand.schicht_nr >= Nieser.noetige_schicht(bal, stand) and Kaeufe.stufe(stand, "pfefferkanone") == 0:
		lohn = maxf(lohn, Kaeufe.preis(bal, stand, "pfefferkanone") - stand.geld)
	_durchbruch.rpc(stand.schicht_nr, roundf(lohn), stand.schichtzeit())
	sichern()

@rpc("authority", "call_local", "reliable")
func _durchbruch(nr: int, belohnung: float, zeit: float) -> void:
	var vorher := float(stand.bestzeit.get(nr, 0.0))
	var schneller := frei("zweiter_anlauf") and Nieser.ist_alt(stand, nr) and vorher > 0.0 and zeit < vorher
	stand.bestzeit[nr] = minf(zeit, vorher) if vorher > 0.0 else zeit
	if nr == 1:
		stand.durchbruch = true
	else:
		stand.lagen[nr]["durchbruch"] = true
		if nr > stand.geschafft:
			stand.perlmutt += int(bal.roh["knoepfe_waehrung"]["je_schicht_erstmals"]) * (2 if Nachwirkung.hat(stand, "knopfregen") else 1)
	stand.geschafft = maxi(stand.geschafft, nr)
	stand.geld += belohnung
	stand.verdient += belohnung
	if Riese.geht_tiefer(bal, nr):
		stand.schicht_nr = nr + 1
		stand.lage_beginnen(bal, nr + 1)
		_bereit_gemeldet = false
	_werte_puffer.clear()
	geld_geaendert.emit(stand.geld, belohnung)
	werte_geaendert.emit()
	durchbruch_geschafft.emit(belohnung, nr)
	if schneller:
		schneller_geschafft.emit(nr, zeit, vorher)

## Erst wer unten angekommen ist, bekommt die Knöpfe der neuen Schicht zu kaufen. Der Gastgeber merkt es für alle.
func schicht_betreten(nr: int) -> void:
	if bin_gastgeber() and nr > stand.tiefste and nr == stand.schicht_nr:
		_betreten.rpc(nr)

@rpc("authority", "call_local", "reliable")
func _betreten(nr: int) -> void:
	stand.tiefste = maxi(stand.tiefste, nr)
	_werte_puffer.clear()
	werte_geaendert.emit()

# ---------- Umzug zum nächsten Riesen ----------

signal umschlag_offen(betrag: float)

## E am Kuvert auf dem Lagertisch: Das Umzugsgeld gehört der Runde und zählt nicht für Hatschis.
func umschlag_oeffnen() -> void:
	_umschlag_anfragen.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _umschlag_anfragen() -> void:
	if bin_gastgeber() and stand.umschlag > 0.0:
		_umschlag.rpc(stand.umschlag)
		sichern()

@rpc("authority", "call_local", "reliable")
func _umschlag(betrag: float) -> void:
	stand.umschlag = 0.0
	stand.geld += betrag
	geld_geaendert.emit(stand.geld, betrag)
	_kaufbar_pruefen()
	umschlag_offen.emit(betrag)

# ---------- Der Große Nieser ----------

var frische_hatschis := 0           # schweben nach dem Neubau der Welt noch herunter
var _niest := false

func kann_niesen() -> bool:
	return frei("nieser") and Nieser.bereit(bal, stand) and not _niest and not umzug_naht()

## Der letzte Nieser eines Riesen gehört zu seinem Finale, dafür braucht es keinen Pfeffer.
func umzug_naht() -> bool:
	return Riese.ist_letzte(bal, stand.schicht_nr) and stand.unten_offen()

## Der Pfeffer hat getroffen. Ab hier gilt der Nieser als geschehen, auch wenn jemand geht.
func nieser_starten() -> void:
	if bin_gastgeber() and kann_niesen():
		sichern()
		if speichern_erlaubt:
			Speicher.kopie_vor_nieser(platz, stand.nieser)
		_nieser_beginnt.rpc()

@rpc("authority", "call_local", "reliable")
func _nieser_beginnt() -> void:
	_niest = true
	nieser_beginnt.emit()

## Mitten im weißen Bild: alter Stand weg, neue Runde da.
func nieser_vollenden() -> void:
	if bin_gastgeber() and _niest:
		_vor_neuer_runde()
		var plus := Nieser.neue_runde(bal, stand)
		_runde_neu.rpc(stand.als_daten(), plus)
		stand_sofort_sichern()

## Jemand verlässt das Spiel mitten im Nieser: Er zählt trotzdem.
func nieser_still_vollenden() -> void:
	if bin_gastgeber() and _niest:
		_niest = false
		_vor_neuer_runde()
		Nieser.neue_runde(bal, stand)
		stand_sofort_sichern()
		laeuft = false

## Röllchen im Tank oder auf der Haut zählen noch für die alte Runde.
func _vor_neuer_runde() -> void:
	_glatt_holen()
	if tank_abfragen.is_valid():
		stand.spieler_daten(profil)["tank"] = tank_abfragen.call()

## Das Ende eines Riesen: der letzte Nieser. Er kommt ohne Pfeffer, und wer den davor ausgelassen hat, bekommt beide auf einmal.
func umzug_vollenden() -> void:
	if not bin_gastgeber():
		return
	sichern()
	if speichern_erlaubt:
		Speicher.kopie_vor_umzug(platz)
	stand.nieser = maxi(stand.nieser, (bal.roh["nieswurz"]["niesreiz_voll_nach_schicht"] as Array).find(float(stand.schicht_nr)))
	_niest = true
	nieser_vollenden()

func andenken_mitnehmen(id: String) -> void:
	if bin_gastgeber():
		_andenken.rpc(id)

@rpc("authority", "call_local", "reliable")
func _andenken(id: String) -> void:
	Andenken.mitnehmen(stand, id)
	_werte_puffer.clear()
	werte_geaendert.emit()

@rpc("authority", "call_local", "reliable")
func vergoldet(wessen: String, werkzeug: String) -> void:
	Andenken.vergolden(bal, stand, wessen, werkzeug)
	_werte_puffer.clear()
	werte_geaendert.emit()

func stand_sofort_sichern() -> void:
	if speichern_erlaubt:
		Speicher.sichern(stand, platz)

@rpc("authority", "call_local", "reliable")
func _runde_neu(daten: Dictionary, hatschis: int) -> void:
	_niest = false
	stand = Spielstand.aus_daten(daten)
	frische_hatschis = hatschis
	_zuruecksetzen()
	runde_neu.emit(hatschis)

func nieswurz_kaufen(id: String) -> void:
	if bin_gastgeber():
		_nieswurz_anfragen(id)
	else:
		_nieswurz_anfragen.rpc_id(1, id)

@rpc("any_peer", "call_remote", "reliable")
func _nieswurz_anfragen(id: String) -> void:
	if not bin_gastgeber() or not Nieser.kaufen(bal, stand, id):
		return
	# Gratis-Stufen gelten gleich, nicht erst beim nächsten Nieser
	if stand.nieser > 0:
		Nieser.stufen_schenken(bal, stand, Nieser.startstufen(bal, stand))
	_nieswurz_gebucht.rpc(id, stand.hatschi_frei, stand.nieswurz, stand.stufen)
	if id == "nachwirkung" and stand.schicht_nr == 1 and stand.nieser > 0 and stand.nachwirkung.is_empty():
		var z := RandomNumberGenerator.new()
		z.randomize()
		Nachwirkung.ziehen(stand, z)
		_nachwirkung_gezogen.rpc(stand.nachwirkung_wahl)
	sichern()

@rpc("authority", "call_local", "reliable")
func _nieswurz_gebucht(id: String, frei_noch: int, alle: Array, stufen: Dictionary) -> void:
	stand.hatschi_frei = frei_noch
	stand.nieswurz.assign(alle)
	stand.stufen = stufen.duplicate()
	_werte_puffer.clear()
	nieswurz_gewachsen.emit(id)
	werte_geaendert.emit()

## "Alles zurückkaufen": so viele frühere Stufen, wie das Geld hergibt, die günstigsten zuerst.
func alles_zurueckkaufen() -> void:
	if bin_gastgeber():
		_rueckkauf_anfragen()
	else:
		_rueckkauf_anfragen.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _rueckkauf_anfragen() -> void:
	if not bin_gastgeber():
		return
	var n := 0
	for r: Array in Nieser.bezahlbar(bal, stand):
		stand.geld -= float(r[1])
		stand.stufen[r[0]] = Kaeufe.stufe(stand, r[0]) + 1
		n += 1
	if n > 0:
		_rueckkauf_gebucht.rpc(stand.stufen, stand.geld, n)
		sichern()

signal zurueckgekauft(anzahl: int)

@rpc("authority", "call_local", "reliable")
func _rueckkauf_gebucht(stufen: Dictionary, geld_neu: float, anzahl: int) -> void:
	var vorher := stand.geld
	stand.stufen = stufen.duplicate()
	stand.geld = geld_neu
	_werte_puffer.clear()
	_kaufbar_pruefen()
	werte_geaendert.emit()
	geld_geaendert.emit(stand.geld, stand.geld - vorher)
	zurueckgekauft.emit(anzahl)

# ---------- Beitritt eines Mitspielers ----------

func stand_erbitten() -> void:
	_stand_anfragen.rpc_id(1)

@rpc("any_peer", "call_remote", "reliable")
func _stand_anfragen() -> void:
	if bin_gastgeber() and laeuft:
		if flaum_abfragen.is_valid():
			stand.flaum = flaum_abfragen.call()
		_lage_holen()
		_glatt_holen()
		stand_senden(multiplayer.get_remote_sender_id())

## Der Gastgeber schickt einem neuen Mitspieler den ganzen Stand.
func stand_senden(an: int) -> void:
	_stand_empfangen.rpc_id(an, stand.als_daten(), muehlenwerk.schwung)

@rpc("authority", "call_remote", "reliable")
func _stand_empfangen(daten: Dictionary, schwung: float) -> void:
	stand = Spielstand.aus_daten(daten)
	platz = Speicher.GAST_PLATZ # geht der Gastgeber, spielt man hier allein weiter. Der eigene Stand bleibt, wie er war
	_zuruecksetzen()
	muehlenwerk.schwung = schwung

func spielerzahl_setzen(n: int) -> void:
	if bin_gastgeber():
		_spielerzahl.rpc(clampi(n, 1, int(bal.roh["koop"]["max_spieler"])))

@rpc("authority", "call_local", "reliable")
func _spielerzahl(n: int) -> void:
	stand.spielerzahl_preis = n
	werte_geaendert.emit()

# ---------- Admin-Modus (siehe admin.gd). Alles nur auf der Kopie, nie auf dem echten Stand ----------

var kopie_von := 0                    # Platz des echten Stands

## Sichert den laufenden Stand und spielt auf einer Kopie weiter. Nur wenn der echte Stand wirklich auf der Platte liegt.
func auf_kopie_wechseln(ziel: int) -> bool:
	sichern()
	var da := Speicher.laden(platz)
	if da == null or absf(da.spielzeit - stand.spielzeit) > 0.01 or platz == ziel:
		return false
	Speicher.loeschen(ziel)
	kopie_von = platz
	platz = ziel
	sichern()
	return true

func stand_kopieren() -> Spielstand:
	return Spielstand.aus_daten(stand.als_daten())

## Ein anderer Stand für alle, die Welt wird dafür neu gebaut wie nach einem Nieser. zu_mehreren = Zahl der Spieler, 0 = allein
func stand_austauschen(neu: Spielstand, neuer_platz: int, zu_mehreren := 0) -> void:
	platz = neuer_platz
	if zu_mehreren > 0:
		neu.spielerzahl_preis = zu_mehreren
	_runde_neu.rpc(neu.als_daten(), 0)

func admin_geld(betrag: float) -> void:
	if Admin.darf():
		_bonus.rpc(roundf(betrag), "")

func admin_marken(knoepfe: int, hatschis: int) -> void:
	if Admin.darf():
		_marken.rpc(knoepfe, hatschis)

@rpc("authority", "call_local", "reliable")
func _marken(knoepfe: int, hatschis: int) -> void:
	stand.perlmutt += knoepfe
	stand.hatschi_frei += hatschis
	stand.hatschi_gesamt += hatschis
	_werte_puffer.clear()
	werte_geaendert.emit()

## Die tiefste Schicht gilt als geräumt, das Finale darf beginnen.
func admin_fertig() -> void:
	if Admin.darf():
		_fertig.rpc()

@rpc("authority", "call_local", "reliable")
func _fertig() -> void:
	if stand.schicht_nr <= 1:
		stand.geraeumt = maxf(stand.geraeumt, stand.gesamt)
	else:
		stand.lage()["geraeumt"] = maxf(float(stand.lage()["geraeumt"]), float(stand.lage()["noetig"]))
	fortschritt_geaendert.emit(stand.anteil(bal))
	_bereit_pruefen()

## Bruno niest, auch wenn es eigentlich noch nicht so weit wäre.
func admin_niesen() -> bool:
	if not Admin.darf() or _niest:
		return false
	sichern()
	_nieser_beginnt.rpc()
	return true
