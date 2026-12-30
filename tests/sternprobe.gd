extends Node
## Schicht 20 im Schnelldurchgang, ohne Bild: Staub saugen und schießen, Lasso, beide Wahlen, Mondsprung, alle Käufe, Ereignisse,
## Speichern, Parade, zehnter Nieser.
## godot --headless --path . --fixed-fps 60 res://tests/sternprobe.tscn -- [nur=grund,lasso]

const ALLES := ["schwerkraftlasso", "ereignishorizont", "mondsprung", "gezeiten", "supernova", "milchstrassenbahn", "milbenraumfahrt", "sonnenofen", "kometengold"]
var welt: Welt
var _szene: Node
var _fehler := 0
var _nur := PackedStringArray()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("nur="):
			_nur = a.get_slice("=", 1).split(",")
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Klang.takt.folgt_ton = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(20)
	_bauen()
	await warte(1.0)
	for t: String in ["grund", "lasso", "umlauf", "schleuder", "mond", "kaeufe", "ereignisse", "treiben", "lager", "laden", "parade", "nieser"]:
		if _nur.is_empty() or t in _nur:
			print("== ", t)
			await call("_" + t)
	print("STERNPROBE fertig, %d Fehler" % _fehler)
	get_tree().quit(1 if _fehler else 0)

func _bauen() -> void:
	_szene = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func warte(s: float) -> void:
	for i in ceili(s * 60.0):
		await get_tree().process_frame

func wahr(b: bool, was: String) -> void:
	print("  ok     " if b else "  FEHLER ", was)
	if not b: _fehler += 1

func kaufen(ids: Array) -> void:
	for id: String in ids:
		Spiel.stand.stufen[id] = 1
	Spiel.werte_neu_alle()

func waehlen(id: String) -> void:
	kaufen(["schwerkraftlasso", "umlaufbahn", "planetenschleuder"])
	Spiel.waehlen("lasso", id)

func raum() -> Sternenraum:
	return welt.schichtwelt.sterne

func hin(p: Vector3) -> void:
	welt.ich.mond.auf = -1
	welt.ich.mond.satz = -1
	welt.ich.oben = Basis.IDENTITY
	welt.ich.sitzt = false
	welt.ich.ort = p
	welt.ich.tempo = Vector3.ZERO
	welt.ich._hoehe_weich = p.y

func _still() -> void:
	var s := welt.ich.steuerung
	s.saugen = false; s.schiessen = false; s.springen = false; s.laufen = Vector2.ZERO; s.benutzen_neu = false; s.blasen = false; s.rutschen = false

func _e() -> void:
	welt.ich.steuerung.benutzen_neu = true
	await get_tree().process_frame
	welt.ich.steuerung.benutzen_neu = false
	await get_tree().process_frame

func _vor(k: int, weit := 12.0) -> void:
	var p := raum().planeten
	var o := p.ort(k)
	var best := Vector3.ZERO
	var frei := -INF
	for q in 40:
		var h := 1.0 - 2.0 * (q + 0.5) / 40.0
		var r := Vector3(sqrt(1.0 - h * h) * cos(q * 2.4), h, sqrt(1.0 - h * h) * sin(q * 2.4))
		var a := o + r * (p.groesse(p.liste[k]) + weit)
		var n := p.abstand(p.naechster(a), a) - (100.0 if a.distance_to(Gelaende.ALL_MITTE) > 55.0 else 0.0)
		if n > frei:
			frei = n
			best = a
	hin(best - Vector3.UP * Spieler.AUGE)
	welt.ich.blicke_zu(o)

func _fangen(k: int) -> void:
	var ich := welt.ich
	ich.werkzeug_waehlen(2) if ich.werkzeug != "schwerkraftlasso" else null
	await warte(0.3)
	ich.blicke_zu(raum().planeten.ort(k))
	ich.steuerung.saugen = true
	await warte(0.8)
	ich.steuerung.saugen = false
	await warte(0.8)

func _summe() -> float:
	var p := raum().planeten
	var n := 0.0
	for b in p.liste:
		n += b.rest
	for q in raum().staub.runden.size():
		n += float(raum().staub.runden[q] - raum().staub.zaehler[q]) * (1.0 if q < 2400 else float(Spiel.bal.schicht(20)["brocken"][1]["flocken"]))
	return n

func _grund() -> void:
	wahr(raum() != null, "der Kugelraum steht")
	var st := Spiel.stand
	print("  Schicht %d, Planeten %d, Vorrat %.0f Flocken, noetig %.0f" % [st.schicht_nr, raum().planeten.uebrig(), _summe(), float(Spiel.bal.schicht(20)["masse"]) / Spiel.bal.flocke(20)])
	hin(Vector3(0, 6, 8))
	await warte(4.0)
	wahr(welt.gelaende.im_all(welt.ich.ort) and raum().drin, "durch die Pfütze ins All: %s" % welt.ich.ort)
	var war := welt.ich.ort
	for q in 4:
		pass #, welt.ich.tempo, " Flug ", welt.ich.flug.an, " Abstand Planet ", raum().planeten.abstand(raum().planeten.naechster(welt.ich.ort), welt.ich.ort))
		await warte(0.5)
	wahr(welt.ich.ort.distance_to(war) < 4.0, "man treibt, statt zu fallen")
	wahr(Spiel.stand.tiefste >= 20, "die Schicht ist betreten")
	var ich := welt.ich
	ich.werkzeug_waehlen(1)
	var lose := welt.fusselfeld.im_kegel(ich.ort, Vector3.UP, 60.0, -1.0)
	print("  Teile im Umkreis ", lose.size())
	for q in 12:
		var i: int = welt.fusselfeld.im_kegel(ich.ort, Vector3.UP, 30.0, -1.0)[0]
		var o := welt.fusselfeld.ort_von(i)
		hin(o + (Gelaende.ALL_MITTE - o).normalized() * 3.0 - Vector3.UP * 1.7)
		ich.blicke_zu(o)
		ich.steuerung.saugen = true
		await warte(1.0)
	_still()
	var n := ich.tank.inhalt.size()
	wahr(n >= 5, "der Sauger holt Staub: %d Teile von %s" % [n, Zahlen.kurz(Spiel.wert("tank") / Spiel.bal.flocke(20))])
	var tr := welt.fusselfeld.trichter[1]
	hin(tr + Vector3(6, 8, 14))
	await warte(0.3)
	var geld := st.geld
	ich.blicke_zu(tr)
	ich.steuerung.schiessen = true
	await warte(4.0)
	_still()
	await warte(2.0)
	wahr(st.geld > geld, "Treffer von der Seite zählen: %s, Tank noch %d" % [Zahlen.geld(st.geld - geld), ich.tank.inhalt.size()])
	hin(Vector3(2.5, 0, 3.0) + Vector3.UP * (welt.schichtwelt.masse.hoehe(2.5, 3.0) + 2.0))
	ich.steuerung.laufen = Vector2(0, 0.3)
	ich.nick = -1.4
	await warte(2.0)
	_still()
	wahr(ich.am_boden, "auf dem Rasen kann man stehen: %s" % ich.ort)

func _lasso() -> void:
	kaufen(["schwerkraftlasso"])
	await warte(0.3)
	var p := raum().planeten
	var k := p.naechster(Gelaende.ALL_MITTE + Vector3(20, 10, 0))
	_vor(k)
	await _fangen(k)
	wahr(k in p.gehalten_von(welt.ich.id), "der Planet %s hängt am Seil" % Sternstaub.NAMEN[p.planet(k).sorte_nr])
	var a0 := p.liste[k].arbeit
	var o0 := p.ort(k)
	welt.ich.blicke_zu(Gelaende.ALL_MITTE + Vector3(0, 30, 0))
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(4.0)
	_still()
	print("  gezogen %.1f m, Tempo %.1f, Seil %.1f" % [p.ort(k).distance_to(o0), p.planet(k).tempo.length(), p.ort(k).distance_to(welt.ich.ort)])
	wahr(p.ort(k).distance_to(o0) > 5.0, "er folgt")
	wahr(p.liste[k].arbeit > a0, "und wird rissig: %.4f auf %.4f in 4 s (Zeit für einen %.0f s)" % [a0, p.liste[k].arbeit, 4.8 / maxf(1e-6, p.liste[k].arbeit - a0)])
	print("  gerechnet %.0f s allein, Kraft %s, %d berührt" % [p.fehlt(k) / (1.0 - p.liste[k].arbeit) / welt.ich.lasso.kraft(), welt.ich.lasso.kraft(), p.beruehrte(k).size()])
	var vor := welt.fusselfeld.lose
	p.arbeiten(k, p.fehlt(k), 1.0, welt.ich.ort)
	await warte(3.0)
	wahr(p.liste[k].rest <= 0.0 and welt.fusselfeld.lose > vor, "er zerfällt in %d Teile" % (welt.fusselfeld.lose - vor))
	wahr(p.gehalten_von(welt.ich.id).is_empty(), "das Seil ist wieder frei")

func _umlauf() -> void:
	waehlen("umlaufbahn")
	await warte(0.3)
	wahr(welt.ich.lasso.wahl() == "umlaufbahn", "Umlaufbahn gewählt")
	var p := raum().planeten
	_vor(p.naechster(Gelaende.ALL_MITTE + Vector3(-22, 0, 10)))
	for q in 3:
		var hat := p.gehalten_von(welt.ich.id)
		if hat.size() >= 3: break
		var k := -1
		var nah := INF
		for j in p.liste.size():
			if p.liste[j].frei and j not in hat and p.abstand(j, welt.ich.ort) < nah:
				nah = p.abstand(j, welt.ich.ort)
				k = j
		if nah > 20.0:
			_vor(k)
		await _fangen(k)
	await warte(4.0)
	var hat := p.gehalten_von(welt.ich.id)
	wahr(hat.size() == 3, "drei Planeten kreisen: %d" % hat.size())
	for k in hat:
		print("  Planet %d Abstand %.1f Tempo %.1f arbeit %.3f" % [k, p.ort(k).distance_to(welt.ich.ort), p.planet(k).tempo.length(), p.liste[k].arbeit])
	for k in hat:
		raum().loslassen(k, Vector3.ZERO)
	await warte(0.3)

func _schleuder() -> void:
	waehlen("planetenschleuder")
	await warte(0.3)
	var p := raum().planeten
	var k := p.naechster(Gelaende.ALL_MITTE + Vector3(0, 24, 12))
	_vor(k)
	await _fangen(k)
	wahr(k in p.gehalten_von(welt.ich.id), "gefangen")
	var treffer := [0]
	p.gestossen.connect(func(_a: int, _b: int, _o: Vector3, _w: float, wer: int) -> void: treffer[0] += int(wer != 0))
	for q in 4:
		if p.gehalten_von(welt.ich.id).is_empty():
			k = p.naechster(welt.ich.ort)
			_vor(k)
			await _fangen(k)
		var z := -1
		var nah := INF
		for j in p.liste.size():
			if j != k and p.liste[j].frei and p.ort(j).distance_to(welt.ich.ort) < nah and p.ort(j).distance_to(welt.ich.ort) > 14.0:
				nah = p.ort(j).distance_to(welt.ich.ort)
				z = j
		welt.ich.steuerung.saugen = true
		await warte(1.9)
		welt.ich.blicke_zu(p.ort(z))
		await get_tree().process_frame
		welt.ich.steuerung.saugen = false
		await warte(4.0)
	wahr(treffer[0] > 0, "die Schleuder trifft: %d von 4" % treffer[0])

func _mond() -> void:
	kaufen(["mondsprung"])
	await warte(0.3)
	var p := raum().planeten
	var ich := welt.ich
	var gut := 0
	var alle := 0
	for k in range(0, p.liste.size(), 9):
		if not p.liste[k].frei: continue
		alle += 1
		_vor(k, 3.0)
		await warte(1.5)
		if ich.mond.auf != k:
			alle -= int(ich.mond.auf >= 0) # der Nachbar war näher
			print("  nicht gelandet auf %d: auf %d satz %d abstand %.1f" % [k, ich.mond.auf, ich.mond.satz, p.abstand(k, ich.ort)])
			continue
		await warte(1.0)
		ich.mond.umrundet = 0.0
		ich.steuerung.laufen = Vector2(0, 1)
		ich.steuerung.rutschen = true
		var ab := false
		for i in 60 * 12:
			await get_tree().process_frame
			if ich.mond.umrundet > TAU: break
			ab = ab or ich.mond.auf != k
		_still()
		if ich.mond.umrundet > TAU and not ab and absf(p.abstand(k, ich.ort)) < 0.3:
			gut += 1
		else:
			print("  Runde um %d: %.1f rad, ab %s, Abstand %.2f" % [k, ich.mond.umrundet, ab, p.abstand(k, ich.ort)])
	wahr(gut == alle, "einmal rundherum: %d von %d Planeten" % [gut, alle])
	var war := ich.mond.auf
	for q in 60: # umschauen, bis ein anderer im Blick ist
		ich.gier += 0.25
		ich.nick = 0.3
		await get_tree().process_frame
		var k := p.im_blick(ich.auge(), ich.blick(), Mondgang.SATZ_WEIT)
		if k >= 0 and k != war: break
	ich.steuerung.springen = true
	await get_tree().process_frame
	ich.steuerung.springen = false
	await warte(4.0)
	wahr(ich.mond.auf >= 0 and ich.mond.auf != war, "ein Satz zum nächsten: %d nach %d" % [war, ich.mond.auf])
	ich.steuerung.springen = true
	await get_tree().process_frame
	ich.steuerung.springen = false
	await warte(0.15)
	ich.steuerung.springen = true
	await get_tree().process_frame
	ich.steuerung.springen = false
	await warte(1.0)
	wahr(not ich.mond.aktiv() and ich.oben == Basis.IDENTITY, "zweimal Leertaste: man fliegt wieder")

func _kaeufe() -> void:
	kaufen(ALLES)
	hin(Gelaende.ALL_MITTE + Vector3(0, 12, 14))
	await warte(3.0)
	raum().gezeiten()
	await warte(3.0)
	wahr(raum().flut_laeuft() and raum().staub.flut > 0.1, "die Flut kommt: %.2f" % raum().staub.flut)
	await warte(12.0)
	var ich := welt.ich
	var tr := welt.fusselfeld.trichter[1]
	hin(tr + Vector3(0, 1, 4))
	ich.tank.inhalt.clear()
	ich.tank.menge = 0.0
	wahr(raum().nova.fehlt(ich) != "", "ohne Stern: " + raum().nova.fehlt(ich))
	ich.tank.fuellen({"menge": Spiel.bal.flocke(20) * 5.0, "wert": 1e30, "farbe": Color.WHITE, "art": Tank.art_fuer(0, 20, 5)})
	print("  ", raum().aufforderung(ich))
	await _e()
	await warte(3.0)
	wahr(Sternstaub.supernova_rest(Spiel.bal, Spiel.stand) > 50.0 and ich.tank.inhalt.is_empty(), "Supernova: noch %.0f s, mal %.1f" % [Sternstaub.supernova_rest(Spiel.bal, Spiel.stand), Sternstaub.supernova_mal(Spiel.bal, Spiel.stand)])
	hin(tr + Vector3(0, 14, 16))
	await warte(45.0)
	var b := raum().bahn
	wahr(b._wagen.size() == 3 and b._halte.size() >= 3, "die Bahn fährt an %d Planeten vorbei" % b._halte.size())
	wahr(b._raketen.size() == 2, "Raketen fliegen")
	wahr(b._bilder_da > 0, "Sterne am Himmel: %d von %d" % [b._bilder_da, b.sterne_alle()])
	wahr(raum().horizont.da(), "der Ereignishorizont ist da")

func _ereignisse() -> void:
	kaufen(ALLES)
	var e := raum().ereignisse
	var ich := welt.ich
	hin(Gelaende.ALL_MITTE + Vector3(0, 12, 14))
	e._mond_kommt(e.freier_ort(5.0))
	await warte(4.0)
	hin(e._mond.position + Vector3(0, 3.5, 3))
	await warte(0.2)
	print("  ", raum().aufforderung(ich))
	await _e()
	wahr(bool(Spiel.stand.sterne.get("mondfahne", false)), "der Klappstuhl kommt mit")
	hin(Gelaende.ALL_MITTE + Vector3(0, 12, 14))
	Spiel.stern_merken("brief", "unterwegs")
	e._brief_kommt(ich.auge() + Vector3(-30, 5, -15), ich.auge() + Vector3(3, 0, -12))
	await warte(18.0)
	print("  ", raum().aufforderung(ich))
	await _e()
	await warte(14.0)
	wahr(str(Spiel.stand.sterne["brief"]) == "post", "der Brief ist bei der Post")
	e._finster_wird()
	await warte(20.0)
	wahr(raum().verdeckt > 0.95 and raum().faden > 0.8 and raum().planeten.haelt_an, "Finsternis: verdeckt %.2f, Fäden %.2f" % [raum().verdeckt, raum().faden])
	await warte(28.0)
	print("  verdeckt ", raum().verdeckt, " hält ", raum().planeten.haelt_an, " läuft ", e.laeuft())
	wahr(raum().verdeckt == 0.0 and not raum().planeten.haelt_an, "und wieder vorbei")
	e.komet_los()
	for i in 60 * 20:
		await get_tree().process_frame
		if e.t > 6.0 and not e.reitet:
			hin(e._komet.position + Vector3(0, 0, 3))
			await _e()
		if e.reitet: break
	wahr(e.reitet, "man reitet auf dem Kometen")
	var gold := e._gold
	await warte(9.0)
	wahr(e._gold > gold, "der Schweif verliert Gold: %d" % e._gold)
	await warte(9.0)
	wahr(not ich.sitzt and not e.laeuft(), "am Ende ist man wieder frei")

func _treiben() -> void:
	var feld := welt.fusselfeld
	var p := raum().planeten
	for q in 12:
		var k := p.naechster(Gelaende.ALL_MITTE + Vector3(sin(q) * 50.0, cos(q * 2.0) * 40.0, cos(q) * 50.0))
		p.arbeiten(k, p.fehlt(k), 1.0, welt.ich.ort)
		await warte(0.4)
	await warte(15.0)
	var menge := func() -> float:
		var s := _summe() * Spiel.bal.flocke(20) # was noch fest ist, dazu alles Lose
		for i in Fusselfeld.MAX:
			if feld._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] and welt.gelaende.im_all(feld._ort[i]): s += feld._menge[i]
		return s
	var war: float = menge.call()
	var lage := func() -> void:
		var d := {}
		for i in Fusselfeld.MAX:
			if feld._z[i] > 0:
				var k := "%s %s" % [Fusselfeld.Z.keys()[feld._z[i]], welt.gelaende.im_all(feld._ort[i])]
				d[k] = float(d.get(k, 0.0)) + snappedf(feld._menge[i] / Spiel.bal.flocke(20), 0.1)
		print("  fest %.0f, %s, geräumt %s" % [_summe(), d, Zahlen.kurz(Spiel.stand.lage()["geraeumt"] / Spiel.bal.flocke(20))])
	lage.call()
	for q in (10 if "lange" in _nur else 1):
		await warte(60.0)
		lage.call()
	lage.call()
	var weit := 0.0
	for i in Fusselfeld.MAX:
		if feld._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT] and welt.gelaende.im_all(feld._ort[i]):
			weit = maxf(weit, feld._ort[i].distance_to(Gelaende.ALL_MITTE))
	wahr(weit <= 60.0, "nichts treibt aus dem Raum: am weitesten %.1f m" % weit)
	wahr(absf(menge.call() / war - 1.0) < 1e-6, "nichts geht verloren: %.6f, lose %d" % [menge.call() / war, feld.lose])

func _lager() -> void:
	Spiel.stand.sterne["mondfahne"] = true
	var war := Spiel.stand.geschafft
	Spiel.stand.geschafft = 20
	await warte(2.0)
	var l := welt.sternlager
	wahr(l.rampe != null and l._mobile != null and l._stuhl != null, "Startrampe, Mobile und Klappstuhl stehen")
	hin(l._ort(Sternlager.MOBILE) + Vector3.UP * 0.1)
	await warte(0.3)
	print("  ", l.aufforderung())
	await _e()
	wahr(l._spielt > 0.0, "das Mobile spielt")
	hin(l._ort(Sternlager.RAMPE) + Vector3(0, 0.2, 2.5))
	await warte(0.3)
	print("  ", l.aufforderung())
	await _e()
	await warte(13.0)
	wahr(welt.gelaende.im_all(welt.ich.ort) and not welt.ich.sitzt, "die Rakete bringt einen ins All: %s" % welt.ich.ort)
	hin(welt.fusselfeld.trichter[1] + Vector3(0, 0, 2.5))
	await warte(0.2)
	welt.schichtwelt.trichter.einsteigen(welt.ich, 0)
	await warte(5.0)
	wahr(not welt.gelaende.im_all(welt.ich.ort) and not raum().drin, "der Trichter bringt einen hinauf: %s" % welt.ich.ort)
	Spiel.stand.geschafft = war

func _laden() -> void:
	hin(Gelaende.ALL_MITTE + Vector3(0, 12, 14))
	await warte(0.5)
	var p := raum().planeten
	p.arbeiten(5, p.fehlt(5) * 0.6, 1.0, welt.ich.ort)
	await warte(2.0)
	var vor := [_summe(), p.uebrig(), p.ort(7), p.liste[5].rest, p.liste[5].arbeit]
	Spiel.speichern_erlaubt = true
	Spiel.sichern()
	Spiel.speichern_erlaubt = false
	remove_child(_szene)
	_szene.free()
	wahr(Spiel.spiel_laden(97), "lädt")
	_bauen()
	await warte(1.5)
	p = raum().planeten
	var nach := [_summe(), p.uebrig(), p.ort(7), p.liste[5].rest, p.liste[5].arbeit]
	print("  vorher ", vor, "\n  nachher ", nach)
	wahr(absf(vor[0] - nach[0]) < 2.0 and vor[1] == nach[1] and (vor[2] as Vector3).distance_to(nach[2]) < 0.3 and absf(vor[4] - nach[4]) < 0.001, "Laden stellt alles wieder her")
	hin(Vector3(0, 6, 8))
	await warte(3.0)

func _parade() -> void:
	if not welt.gelaende.im_all(welt.ich.ort):
		hin(Vector3(0, 6, 8))
		await warte(4.0)
	kaufen(["schwerkraftlasso"])
	hin(Gelaende.ALL_MITTE + Vector3(0, 14, 20))
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	await warte(1.0)
	var q := raum().parade
	wahr(q.phase == Parade.P.SAMMELN, "sieben Planeten warten")
	wahr(raum().planeten.uebrig() > 0, "die übrigen treiben nach außen")
	welt.ich.werkzeug_waehlen(2)
	for k in 7:
		var o := Parade.platz(k)
		hin(q._orte[k] + (Gelaende.ALL_MITTE - q._orte[k]).normalized() * 12.0)
		welt.ich.steuerung.saugen = true
		for i in 60 * 25:
			if q._orte[k].distance_to(welt.ich.ort) > 20.0: # man fliegt mit
				hin(q._orte[k] + (welt.ich.ort - q._orte[k]).normalized() * 14.0)
			welt.ich.blicke_zu(q._orte[k])
			await get_tree().process_frame
			if q.sitzt[k]: break
		_still()
		print("  %d sitzt: %d, wartet %.0f s, Rest %.1f m" % [k, q.sitzt[k], q.wartet, q._orte[k].distance_to(o)])
	wahr(q.sitzende() == 7 or q.phase >= Parade.P.STILL, "alle sieben stehen in der Reihe")
	await warte(5.0)
	hin(Parade.platz(0) - Parade.achse() * 8.0)
	await warte(0.3)
	print("  ", raum().aufforderung(welt.ich))
	await _e()
	wahr(q.phase == Parade.P.ROLLT, "ein Schubs")
	for i in 60 * 40:
		await get_tree().process_frame
		if q.phase == Parade.P.FERTIG: break
	await warte(2.0)
	wahr(q.phase == Parade.P.FERTIG and Spiel.stand.unten_offen(), "der Durchbruch ist offen, geschafft %d" % Spiel.stand.geschafft)
	wahr(not welt.ich.gefuehrt.is_valid(), "die Kamera ist wieder frei")

func _nieser() -> void:
	Spiel.stand.nieser = 9
	hin(Vector3(0, 0, 27) + Vector3.UP * (welt.gelaende.hoehe(0, 27) + 0.2))
	await warte(0.5)
	Spiel._niest = true
	Spiel.nieser_beginnt.emit()
	await warte(8.0)
	wahr(raum().drin and raum().nova.niest(), "man sieht das All von oben")
	await warte(20.0)
	wahr(bool(Spiel.stand.sterne.get("falsch", false)) and Spiel.stand.nieser == 10, "der zehnte Nieser: Schicht %d, Hatschis %d" % [Spiel.stand.schicht_nr, Spiel.stand.hatschi_gesamt])
