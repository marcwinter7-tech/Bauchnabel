extends Node
## Alles aus Schicht 14 einmal im laufenden Spiel. godot --headless --path . --fixed-fps 30 res://tests/grabenprobe.tscn -- teil=waffen|musik|koffer|ereignisse|ende|runde|ankunft

const KAEUFE := ["basskanone", "taktmuehle", "rueckkopplung", "bassgetriebe", "plektrumwurf", "basssprung", "moshpit", "trommlermilben", "lichtshow", "zugabe"]

var welt: Welt
var g: Graben
var ich: Spieler
var st: Steuerung
var _szene: Node
var _fehler := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(96)
	Ausgangsstand.setzen(14)
	var teil := "waffen"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("teil="):
			teil = a.trim_prefix("teil=")
	for id: String in KAEUFE:
		Spiel.stand.stufen[id] = 1
	Spiel.stand.umbauten.append("donnerwolke")
	if teil in ["koffer", "runde"]:
		Spiel.stand.nieser = 7
		Spiel.stand.stufen["tourkoffer"] = 1
		Spiel.stand.stufen["backgroundchor"] = 1
	if teil == "runde":
		Spiel.stand.rocko["auf_elf"] = true
		Spiel.stand.geschafft = 14
		Spiel.stand.lage_beginnen(Spiel.bal, 14)
	Spiel._werte_puffer.clear()
	Klang.takt.folgt_ton = false
	_bauen()
	call_deferred("_los", teil)

func _bauen() -> void:
	_szene = (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = _szene.get_node("Welt")
	welt.autospieler = self
	add_child(_szene)

func wahr(b: bool, was: String) -> void:
	print("%s  %s" % ["ok    " if b else "FEHLER", was])
	if not b:
		_fehler += 1

func _los(teil: String) -> void:
	await zeit(2.0)
	g = welt.schichtwelt.graben
	ich = welt.ich
	st = ich.steuerung
	wahr(g != null and g.tuerme.liste.size() == 109, "Schicht 14 steht, %d Türme, %d lose Teile" % [g.tuerme.liste.size(), welt.fusselfeld.liegende().size()])
	await call("_teil_" + teil)
	print("Grabenprobe %s: %d Fehler" % [teil, _fehler])
	get_tree().quit(1 if _fehler else 0)

func zeit(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()

## wartet, bis etwas stimmt, höchstens s Sekunden. jedes = wird jedes Bild gerufen
func bis(s: float, stimmt: Callable, jedes := Callable()) -> bool:
	var t := 0.0
	while t < s:
		if stimmt.call():
			los_lassen()
			return true
		if jedes.is_valid():
			jedes.call()
		await get_tree().process_frame
		t += get_process_delta_time()
	los_lassen()
	return stimmt.call()

func los_lassen() -> void:
	st.laufen = Vector2.ZERO
	st.saugen = false; st.schiessen = false; st.benutzen = false; st.springen = false; st.werfen_neu = false

func taste(nr: int) -> void:
	st.werkzeug = nr
	await get_tree().process_frame
	st.werkzeug = 0
	await zeit(0.5)

func hin(x: float, z: float) -> void:
	ich.tempo = Vector3.ZERO
	ich.ort = Vector3(x, welt.standhoehe(x, z) + 0.1, z)

func turm(voll := true) -> int:
	var best := -1
	for k in g.tuerme.liste.size():
		var b := g.tuerme.liste[k]
		if g.tuerme.tuerme[k].wo == Boxentuerme.W.GRABEN and absf(b.x) < 4.0 and absf(b.z) < 11.0 and (not voll or b.arbeit == 0.0) and (best < 0 or b.arbeit > g.tuerme.liste[best].arbeit):
			best = k
	return best

## neben Turm k, wo nichts im Weg ist
func vor(k: int, weit: float) -> void:
	var b := g.tuerme.liste[k]
	for i in 32:
		var a := i * TAU / 16.0
		var p := Vector3(b.x + sin(a) * weit, 0, b.z + cos(a) * weit)
		if absf(p.x) > 5.2 or absf(p.z) > 14.0:
			continue
		p.y = welt.standhoehe(p.x, p.z)
		if not g.tuerme.im_weg(p, 0.5):
			hin(p.x, p.z)
			return
	hin(b.x, b.z + weit)

func summe() -> float:
	var s := 0.0
	for b in g.tuerme.liste:
		s += b.arbeit
	return s

func _teil_waffen() -> void:
	var d := welt.schichtwelt.druck
	var k := turm()
	vor(k, 3.5)
	await taste(2)
	wahr(ich.werkzeug == "basskanone", "Taste 2 nimmt die Basskanone: %s" % ich.werkzeug)
	var zielen := func() -> void: ich.blicke_zu(g.tuerme.ort(k))
	var meiste := [0]
	var frei := await bis(60.0, func() -> bool: return g.tuerme.tuerme[k].wo != Boxentuerme.W.GRABEN, func() -> void:
		if Vector2(ich.ort.x - g.tuerme.liste[k].x, ich.ort.z - g.tuerme.liste[k].z).length() > 4.5:
			vor(k, 3.0)
		zielen.call()
		st.saugen = true
		meiste[0] = maxi(meiste[0], d.geflogen))
	wahr(frei or summe() > 0.8, "Kanone: Arbeit an Turm %d %.2f, an allen %.2f, %d Schüsse, größte Welle %d Teile" % [k, g.tuerme.liste[k].arbeit, summe(), ich.kanone.schuesse, meiste[0]])
	wahr(meiste[0] >= 30 and meiste[0] <= 400, "eine Welle bewegt 30 bis 400 Teile: %d" % meiste[0])
	g.tuerme.arbeiten(k, g.tuerme.noetig() * 1.01, 0.0, Vector3.ZERO)
	await bis(25.0, func() -> bool: return g.tuerme.spielend() > 0)
	wahr(g.tuerme.spielend() > 0, "der Turm ist umgezogen und spielt mit")
	await zeit(2.0)
	wahr(g.bewegt > 0, "ein Schlag schiebt %d Teile zum Trichter" % g.bewegt)
	# Rückkopplung
	k = -1
	for q in g.tuerme.liste.size(): # mitten in der Schlucht, damit auf beiden Seiten Platz ist
		var m := g.tuerme.liste[q]
		if m.frei and absf(m.z) < 8.0 and (k < 0 or absf(m.x) < absf(g.tuerme.liste[k].x)):
			k = q
	var b := g.tuerme.liste[k]
	for seite: float in [-1.0, 1.0]:
		hin(b.x, b.z + seite * 4.2)
		ich.blicke_zu(g.tuerme.ort(k))
		await zeit(0.4)
		st.schiessen = true
		await zeit(0.15)
		st.schiessen = false
		await zeit(0.5)
	wahr(d.boxen.liste.size() == 2, "zwei Monitorboxen stehen: %d" % d.boxen.liste.size())
	var vorher := summe()
	hin(b.x + (3.0 if b.x < 0.0 else -3.0), b.z + 5.0)
	ich.blicke_zu(d.boxen.liste[-1].ort)
	st.saugen = true
	await zeit(1.2)
	st.saugen = false
	await zeit(0.2)
	var nach_schuss := summe()
	await zeit(6.0)
	if d.boxen.laeuft_noch <= 0.0:
		print("Paar %s, läuft noch %.1f, Pause %.1f, Boxen %s, Turm %s" % [d.boxen.paar.size(), d.boxen.laeuft_noch, d.boxen._pause, d.boxen.liste.map(func(q: Variant) -> Vector3: return q.ort.snappedf(0.1)), Vector2(b.x, b.z).snappedf(0.1)])
	wahr(summe() > nach_schuss, "Rückkopplung arbeitet weiter: %.3f, %.3f, %.3f" % [vorher, nach_schuss, summe()])
	# Plektrum: fliegt mit jedem Schuss mit
	vor(k, 3.0)
	ich.blicke_zu(g.tuerme.ort(k))
	st.saugen = true
	await zeit(0.6)
	st.saugen = false
	await zeit(0.2)
	wahr(d.plektren._fliegt.size() == 3, "drei Plektren fliegen mit: %d" % d.plektren._fliegt.size())
	await bis(8.0, func() -> bool: return d.plektren._fliegt.is_empty())
	wahr(d.plektren._fliegt.is_empty(), "und kommen zurück")
	# Donnerwolke
	ich.werkzeug_waehlen(1)
	await zeit(0.3)
	await taste(7)
	wahr(ich.werkzeug == "donnerwolke", "Taste 5 nimmt die Donnerwolke: %s" % ich.werkzeug)
	ich.blicke_zu(g.tuerme.ort(k))
	st.saugen = true
	await zeit(1.0)
	st.saugen = false
	await zeit(0.3)
	wahr(d._wolken.size() > 0, "eine Wolke grollt")
	# Taktmühle
	hin(0.0, 3.0)
	ich.werkzeug_waehlen(1)
	await zeit(0.5)
	st.saugen = true
	await zeit(6.0)
	st.saugen = false
	wahr(ich.tank.menge > 0.0, "der Sauger füllt sich im Takt: %s" % ich.tank.menge)
	var salven := [0, 0]
	ich.saugen.salve.connect(func(auf: bool) -> void: salven[int(auf)] += 1)
	var geld := Spiel.stand.verdient
	var tr := welt.fusselfeld.trichter[1]
	ich.blicke_zu(Vector3(tr.x, welt.standhoehe(tr.x, tr.z) + 1.0, tr.z))
	st.schiessen = true
	await zeit(5.0)
	st.schiessen = false
	await zeit(6.0)
	wahr(salven[0] + salven[1] >= 6 and absi(salven[0] - salven[1]) <= 2, "Salven: %d auf dem Schlag, %d daneben, Geld %s" % [salven[1], salven[0], Spiel.stand.verdient - geld])

func _teil_musik() -> void:
	# Basssprung: einen Turm freigeben und daraufspringen
	for n in 6:
		var f := turm()
		g.tuerme.arbeiten(f, g.tuerme.noetig() * 1.01, 0.0, Vector3.ZERO)
	await bis(30.0, func() -> bool: return g.tuerme.spielend() >= 6)
	wahr(g.tuerme.spielend() == 6, "sechs Türme spielen mit: %d" % g.tuerme.spielend())
	var k := -1
	for q in g.tuerme.liste.size():
		if g.tuerme.tuerme[q].wo == Boxentuerme.W.SPIELT and (k < 0 or g.tuerme.oben(q) < g.tuerme.oben(k)):
			k = q
	var b := g.tuerme.liste[k]
	ich.ort = Vector3(b.x, g.tuerme.oben(k) + 0.1, b.z)
	ich.tempo = Vector3.ZERO
	await zeit(1.0)
	wahr(g.tuerme.box_unter(ich.ort) == k, "man kann auf der Box stehen (%.2f über dem Boden)" % (ich.ort.y - welt.gelaende.hoehe(b.x, b.z)))
	await bis(3.0, func() -> bool: return Klang.takt.phase() > 0.97 or Klang.takt.phase() < 0.05)
	st.springen = true
	st.springen_halten = true
	await get_tree().process_frame
	st.springen = false
	var ab := ich.ort.y
	var hoch := [0.0]
	await bis(3.0, func() -> bool: return ich.tempo.y < 0.0, func() -> void: hoch[0] = maxf(hoch[0], ich.ort.y - ab))
	st.springen_halten = false
	wahr(hoch[0] > 3.0, "Basssprung: %.1f m hoch" % hoch[0])
	await zeit(2.0)
	# Moshpit
	hin(0.0, 0.0)
	await zeit(0.5)
	var uhr := [0.0]
	await bis(9.0, func() -> bool: return welt.mosh.kreise.size() > 0, func() -> void:
		uhr[0] += get_process_delta_time()
		var w: float = uhr[0] * 1.9
		ich.ort = Vector3(sin(w) * 2.6, welt.standhoehe(sin(w) * 2.6, cos(w) * 2.6), cos(w) * 2.6))
	wahr(welt.mosh.kreise.size() > 0, "im Kreis laufen löst den Moshpit aus")
	await zeit(7.0)
	wahr(welt.mosh.gezogen > 20, "er zieht %d Hüpfer zur Mitte" % welt.mosh.gezogen)
	# Lichtshow
	var show := welt.lichtshow
	Spiel.stand.lage()["fund_uhr"] = 0.0
	var o := Vector3(1.0, 0, 6.0)
	show.ankuendigen("trommelstock", o.x, o.z)
	await zeit(5.0)
	wahr(show.gekreuzt == 1, "zwei Kegel kreuzen sich, Ort %s" % o.snappedf(0.1))
	# Zugabe
	Spiel.stand.stufen["kitzelfeder"] = 1
	welt.kitzel.zugabe_uhr = 3.0
	st.kitzeln_neu = true
	await get_tree().process_frame
	await get_tree().process_frame
	st.kitzeln_neu = false
	wahr(welt.kitzel.zugabe_erbeten and welt.kitzel.zugabe_uhr == 0.0, "Zugabe gerufen")
	await zeit(3.0)
	wahr(welt.schichtwelt.band._leute.size() >= 2, "Trommlermilben sitzen am Trichter: %d" % welt.schichtwelt.band._leute.size())

func _teil_koffer() -> void:
	var t := welt.koffer
	wahr(t.koffer.size() == 2, "zwei Koffer stehen im Lager")
	hin(Tourkoffer.HEIM[0].x + 1.2, Tourkoffer.HEIM[0].y)
	await zeit(0.6)
	wahr(t.aufforderung(ich.ort) != "", "Aufforderung: %s" % t.aufforderung(ich.ort))
	st.benutzen = true
	st.benutzen_neu = true
	await get_tree().process_frame
	st.benutzen_neu = false
	await zeit(1.0)
	st.benutzen = false
	await zeit(0.2)
	wahr(t.traegt(ich.id) >= 0, "E halten nimmt ihn auf: %d" % t.traegt(ich.id))
	hin(-2.0, 3.0)
	await zeit(0.6)
	st.benutzen = true
	st.benutzen_neu = true
	await get_tree().process_frame
	st.benutzen_neu = false
	await zeit(0.1)
	st.benutzen = false
	await zeit(0.6)
	wahr(t.traegt(ich.id) < 0, "E stellt ihn im Graben ab")
	await zeit(0.5)
	st.benutzen_neu = true
	st.benutzen = true
	await get_tree().process_frame
	st.benutzen_neu = false
	await zeit(0.1)
	st.benutzen = false
	await zeit(2.0)
	wahr(t.gereist == 1 and not ich.im_nabel(), "durch den Koffer ins Lager: %s" % ich.ort.snappedf(0.1))
	# Chor
	var band := welt.schichtwelt.band
	hin(band._chor.position.x + 3.5, band._chor.position.z + 3.5)
	ich.werkzeug_waehlen(1)
	await zeit(0.5)
	st.saugen = true
	await zeit(6.0)
	st.saugen = false
	ich.blicke_zu(band._chor.position + Vector3(1.2, 0.2, 0.6))
	st.schiessen = true
	await zeit(3.0)
	st.schiessen = false
	await zeit(4.0)
	wahr(band.gefressen > 0, "der Backgroundchor frisst Danebengefallenes: %d" % band.gefressen)
	Spiel.stand.geschafft = maxi(Spiel.stand.geschafft, 14)
	welt.lager_wachsen()
	await zeit(1.0)
	var l: Lagerbuehne = welt.find_child("Lagerbuehne", true, false)
	wahr(l != null, "die kleine Bühne steht im Lager")
	if l:
		var davor := l.to_global(Vector3(0.5, 0, 3.6))
		hin(davor.x, davor.z)
		await zeit(14.0)
		wahr(l.gespielt > 0, "die Milbenband spielt: %d Töne" % l.gespielt)

func _teil_ereignisse() -> void:
	var e := g.ereignisse
	var E := Grabenereignisse.E
	hin(0.0, 4.0)
	await bis(30.0, func() -> bool: return e.angekommen and e.art == E.NICHTS)
	wahr(e.angekommen, "die Milbe in der Weste hat begrüßt")
	# Mikrofon
	_geraeumt(0.1)
	await bis(4.0, func() -> bool: return e.mikro == 1)
	wahr(e.mikro == 1, "bei 5 Prozent steht das Mikrofon da")
	hin(Grabenereignisse.MIKRO.x - 1.2, Grabenereignisse.MIKRO.z)
	await bis(5.0, func() -> bool: return e._spricht >= 0.0)
	await zeit(3.0)
	await bis(12.0, func() -> bool: return e.mikro == 2, func() -> void: st.springen = true)
	wahr(e.mikro == 2, "sie rasten aus")
	await bis(8.0, func() -> bool: return e.art == E.NICHTS)
	for n in 4:
		g.tuerme.arbeiten(turm(), g.tuerme.noetig() * 1.01, 0.0, Vector3.ZERO)
	await zeit(3.0)
	await taste(2) # die Kanone wirbelt kleinen Kram auf, der dann verklumpt
	st.saugen = true
	await zeit(5.0)
	st.saugen = false
	e.limo_in = 0.0
	var vorher := welt.fusselfeld.liegende().size()
	await bis(3.0, func() -> bool: return e.art == E.LIMO)
	await bis(25.0, func() -> bool: return e.art == E.NICHTS)
	wahr(e.gezaehlt.get(E.LIMO, 0) == 1 and e.art == E.NICHTS, "Limodusche: lose Teile %d, dann %d" % [vorher, welt.fusselfeld.liegende().size()])
	e.tuch_in = 0.0
	await bis(3.0, func() -> bool: return e.art == E.HANDTUCH)
	await zeit(3.0)
	var da := await bis(30.0, func() -> bool: return e.art == E.NICHTS, func() -> void:
		if e.art == E.HANDTUCH and e._weg < 0.0:
			hin(0.0, e._vorn * 5.0)
			st.benutzen = true)
	wahr(da and not ich.gebunden, "Handtuch weggezogen")
	# Strom
	_geraeumt(0.37)
	await bis(40.0, func() -> bool: return e.art == E.STROM)
	await zeit(2.0)
	wahr(e.art == E.STROM and g.still(), "Stromausfall, alles still")
	var steht := await bis(60.0, func() -> bool: return e.strom_war and e.art == E.NICHTS, func() -> void:
		var o := Grabenereignisse.STECKER + Vector3(-2.2, 0, -2.2)
		if e._griff(ich.ort) == Vector3.INF:
			hin(o.x, o.z)
		st.benutzen = true)
	wahr(e.uhr < 30.0, "selbst hineingeschoben in %.1f s" % e.uhr)
	wahr(steht and not g.still() and not ich.gebunden, "Stecker steckt, Musik läuft")
	# Finger
	hin(0.0, 6.0)
	vorher = int(summe() * 100.0)
	_geraeumt(0.65)
	await bis(40.0, func() -> bool: return e.art == E.FINGER)
	await bis(20.0, func() -> bool: return e.art == E.NICHTS)
	wahr(e.finger_war and int(summe() * 100.0) > vorher, "Fingersolo: Arbeit an Türmen %d, dann %d Hundertstel" % [vorher, int(summe() * 100.0)])

## Wer aus Schicht 13 herunterfällt, landet mit freiem Blick in die Schlucht.
func _teil_ankunft() -> void:
	for a: Vector3 in [Vector3(5.0, 2.4, 2.0), Vector3(-9.0, -1.0, -8.0), Vector3(0.0, 0.5, 14.0)]: # x, Blick, z
		ich.ort = Vector3(a.x, -58.0, a.z)
		ich.tempo = Vector3(0, -8, 0)
		ich.am_boden = false
		ich.tritt._alt = INF
		ich.gier = a.y
		g.ankommen()
		await bis(6.0, func() -> bool: return ich.am_boden)
		var weg := Vector2(ich.ort.x, ich.ort.z).distance_to(Boxengraben.LANDUNG)
		wahr(ich.am_boden and weg < 1.6 and absf(ich.gier) < 0.3, "Landung vorn mit Blick in die Schlucht: %.1f m daneben, Blick %.2f, Höhe %.1f" % [weg, ich.gier, ich.ort.y])
	var steht := g.tuerme.liste.filter(func(b: Brocken.Berg) -> bool: return Boxengraben.im_ersten_blick(b.x, b.z) and b.y > welt.standhoehe(b.x, b.z) + 0.6)
	wahr(steht.is_empty(), "kein Turm im ersten Blick: %d" % steht.size())
	for f in welt.schichtwelt.find_children("*", "Fahrzeug", true, false):
		if f.da:
			wahr(not Boxengraben.im_ersten_blick(f.ort.x, f.ort.z), "%s parkt nicht im Blick (%.1f, %.1f)" % [f.name, f.ort.x, f.ort.z])

func _geraeumt(anteil: float) -> void:
	Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"]) * anteil

func _teil_ende() -> void:
	var e := g.ereignisse
	e.angekommen = true; e.mikro = 2; e.strom_war = true; e.finger_war = true
	e.limo_in = 999.0; e.tuch_in = 999.0
	hin(3.0, 5.0)
	for q in 5: # überall liegt Kram, auch mitten im Graben
		welt.schichtwelt.druck.wegblasen(Vector3(0, ich.ort.y + 1.0, q * 3.0 - 7.0), Vector3(1 if q % 2 else -1, 0, 0), 1.0, true, 120)
	await zeit(1.5)
	_geraeumt(1.001)
	var a := g.aufelf
	await bis(10.0, func() -> bool: return a.phase == AufElf.P.DREHT)
	wahr(a.phase == AufElf.P.DREHT, "der Regler steht")
	await zeit(1.5)
	var drauf := 0
	for i in welt.fusselfeld.im_kegel(Vector3(AufElf.ORT.x, a._hoehe, AufElf.ORT.y), Vector3.FORWARD, 4.2, -2.0):
		drauf += 1 if welt.fusselfeld._z[i] == Fusselfeld.Z.LIEGT else 0
	wahr(drauf <= 12, "auf dem Regler liegt nichts herum: %d Teile" % drauf)
	var laufen := {}
	var halb := await bis(40.0, func() -> bool: return a._raste >= 5, func() -> void:
		if a._griff < 0:
			var o := a._griff_ort(0)
			hin(o.x * 1.25, o.z * 1.25 + 0.1)
		st.benutzen = true
		laufen[roundi(rad_to_deg(atan2(ich.ort.x, ich.ort.z)) / 20.0)] = true)
	wahr(halb and laufen.size() >= 4, "fünf Rasten gedreht, im Kreis mitgelaufen (%d Stellen)" % laufen.size())
	await zeit(1.0)
	wahr(not ich.gebunden, "losgelassen")
	a._wartet = 95.0 # die Milben helfen
	await bis(30.0, func() -> bool: return a.phase == AufElf.P.KLEMMT)
	wahr(a.phase == AufElf.P.KLEMMT, "Milben drehen bis zehn, er klemmt")
	await bis(8.0, func() -> bool: return a.phase == AufElf.P.STILL)
	wahr(g.still() and welt.takt.stumm, "Stille")
	await bis(8.0, func() -> bool: return a.phase == AufElf.P.DROP)
	var hoch := [ich.ort.y]
	var start := ich.ort.y
	var durch := func() -> bool: return Spiel.stand.unten_offen() or Spiel.stand.schicht_nr > 14
	await bis(12.0, durch, func() -> void:
		hoch[0] = maxf(hoch[0], ich.ort.y))
	wahr(durch.call(), "durch! Beim Schlag flog man %.1f m hoch" % (hoch[0] - start))
	wahr(Spiel.stand.rocko.get("auf_elf", false), "auf elf ist gemerkt")
	wahr(ich.ort.y < start - 6.0, "man fällt: %.1f nach %.1f" % [start, ich.ort.y])
	await zeit(6.0)
	wahr(not ich.im_nabel() or Riese.geht_tiefer(Spiel.bal, 14), "die Fans reichen einen nach oben: %s" % ich.ort.snappedf(0.1))
	wahr(Spiel.kann_niesen(), "danach darf Rocko niesen")
	# Der siebte Nieser im Takt
	Spiel.nieser_starten()
	await zeit(0.5)
	var n := welt.anfall
	wahr(n.im_takt and absf(n.TSCHI - n.HA[0] - 3.0 * 0.9375) < 0.001, "er niest im Takt")
	var nieser := Spiel.stand.nieser
	await zeit(17.0)
	wahr(Spiel.stand.nieser == nieser + 1, "Nieser %d ist vorbei" % Spiel.stand.nieser)

func _teil_runde() -> void:
	wahr(Nieser.ist_alt(Spiel.stand, 14) == g.tuerme.schon_laut, "alte Schicht: %s, die meisten Boxen spielen schon: %d" % [Nieser.ist_alt(Spiel.stand, 14), g.tuerme.spielend()])
	hin(0, 4)
	await zeit(3.0)
	wahr(g.ereignisse.angekommen and g.ereignisse.mikro == 2, "die einmaligen Ereignisse kommen nicht wieder")
