extends Node
## Schicht 13 in der Welt: läuft zehnmal um das Rohr und zehnmal um den Ring, vorwärts und seitwärts, stimmt an, fährt Riesenrad,
## lädt kopfüber und läutet. godot --headless --path . --fixed-fps 60 res://tests/ringprobe.tscn

var welt: Welt
var _fehler := 0
var _dt := 1.0 / 60.0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(13)
	for id: String in ["stimmgabel", "magnetschuhe"]:
		Spiel.stand.stufen[id] = 1
	Spiel._werte_puffer.clear()
	_welt_auf()
	_alles.call_deferred()

func _welt_auf() -> void:
	var s := (load("res://src/oberflaeche/spielszene.tscn") as PackedScene).instantiate()
	welt = s.get_node("Welt")
	welt.autospieler = self
	add_child(s)

func wahr(b: bool, was: String) -> void:
	print("%s  %s" % ["ok    " if b else "FEHLER", was])
	if not b:
		_fehler += 1

func bild(n := 1) -> void:
	for k in n:
		await get_tree().process_frame

func _steht(st: Steuerung) -> void:
	st.laufen = Vector2.ZERO
	st.dreh = Vector2.ZERO
	st.springen = false
	st.saugen = false
	st.rutschen = false
	st.benutzen = false

func _alles() -> void:
	await bild(90)
	var sw := welt.schichtwelt
	var p := sw.piercing
	var ich := welt.ich
	wahr(p != null and sw.thema.rost, "Schicht 13 ist offen")
	var da := p.rost.erreichbare().size()
	wahr(da == 70, "70 Platten erreichbar: %d" % da)
	wahr(p.rost.felsen().size() == 51, "51 Felsen am Boden: %d" % p.rost.felsen().size())
	if OS.get_cmdline_user_args().has("nur=runde") or OS.get_cmdline_user_args().has("nur=laeuten"): # Teile einzeln, laufen auch nebeneinander
		if OS.get_cmdline_user_args().has("nur=runde"):
			await _naechste_runde()
		else:
			await _laeuten()
			await _turm()
		_ende()
		return
	if OS.get_cmdline_user_args().has("kurz=1"):
		await _herantreten()
		await _prisma()
		await _rad()
		await _laden()
		_ende()
		return
	await _herantreten()
	# Der Boden verdeckt das untere Drittel, für die Runden muss er weg
	var boden := sw.masse.hoch.duplicate()
	var grund := sw.masse.boden.duplicate()
	for k in sw.masse.hoch.size():
		sw.masse.hoch[k] = -90.0
		sw.masse.boden[k] = -90.0
	await _runden(Vector2(0, 1), 0.0, "um das Rohr, vorwärts", true)
	await _runden(Vector2(1, 0), PI * 0.5, "um das Rohr, seitwärts", true)
	await _runden(Vector2(0, 1), PI * 0.5, "um den Ring, vorwärts", false)
	await _runden(Vector2(1, 0), 0.0, "um den Ring, seitwärts", false)
	for k in boden.size():
		sw.masse.hoch[k] = boden[k]
		sw.masse.boden[k] = grund[k]
	await _loesen()
	await _anstimmen()
	await _rad()
	await _laden()
	await _laeuten()
	await _turm()
	_ende()

## Der Glockenturm im Lager: läutet beim neuen Knopf, und dreimal fallen die Milben darauf herein.
## Das Klangprisma trifft vier Platten nacheinander, die erste teilt in einem Bauch mit zwei Nachbarn
func _prisma() -> void:
	var p := welt.schichtwelt.piercing
	Spiel.stand.umbauten.append("klangprisma")
	var stand := func() -> Array: return p.rost.liste.map(func(b: Brocken.Berg) -> float: return b.arbeit + b.rest * -1e-9)
	var vor: Array = stand.call()
	p.gabel_melden(p.rost.erreichbare()[20], Spiel.wert("loesekraft") * 0.5, true, 0.0, false)
	await bild(4)
	var nach: Array = stand.call()
	var getroffen := range(vor.size()).filter(func(k: int) -> bool: return vor[k] != nach[k]).size()
	wahr(getroffen >= 2 and getroffen <= 6, "das Klangprisma springt weiter: %d Platten" % getroffen)
	Spiel.stand.umbauten.erase("klangprisma")

## Nach dem Läuten liegt in späteren Runden nur dünner Flugrost auf dem Ring, ein einziger Glockenschlag nimmt ihn ab
func _naechste_runde() -> void:
	remove_child(welt.get_parent())
	welt.get_parent().queue_free()
	await bild(3)
	Spiel.neues_spiel(97)
	Ausgangsstand.setzen(13)
	Spiel.stand.stufen["stimmgabel"] = 1
	Spiel._werte_puffer.clear()
	Spiel.rocko_merken("ring_gelaeutet", true)
	_welt_auf()
	await bild(60)
	var p := welt.schichtwelt.piercing
	wahr(p.rost.schoen and p.rost.sauber() < 1.0, "spätere Runde: es liegt noch Flugrost darauf (%.2f blank)" % p.rost.sauber())
	var offen := p.rost.erreichbare().size()
	p.anschlagen(Piercing.punkt(Spiel.bal, 0.0, 0.0), 1.0)
	await bild(60 * 4)
	wahr(offen > 0 and p.rost.erreichbare().is_empty(), "ein Schlag, und alle %d erreichbaren Platten sind ab, was später auftaucht, auch: noch %s" % [offen, p.rost.erreichbare()])
	var frei := 0
	var lesbar := 0
	for q in p._schrift.size():
		frei += int(not p.rost.sitzt(p._schrift[q]))
		lesbar += p._gelesen >> q & 1
	wahr(frei >= 8 and lesbar == frei, "darunter ist die Gravur zu lesen: %d von %d freien Buchstaben" % [lesbar, frei])

func _turm() -> void:
	Spiel.stand.geschafft = maxi(Spiel.stand.geschafft, 13)
	welt.lager_wachsen()
	await bild(30)
	var t := welt.lager.zuwachs.turm
	wahr(t != null and t.nah(t._seil.global_position), "der Glockenturm steht im Lager")
	Spiel.gekauft.emit("stimmgabel", 1)
	wahr(t._offen == 1, "ein neuer Knopf läutet ihn einmal")
	var kamen := []
	for k in 4:
		await bild(60 * 9)
		t.benutzen()
		await bild(60 * 3)
		kamen.append(t._guckt >= 0.0)
	wahr(kamen == [true, true, true, false], "dreimal kommen Milben gucken, dann nicht mehr: %s" % [kamen])

func _ende() -> void:
	print("Ringprobe: %d Fehler" % _fehler)
	get_tree().quit(1 if _fehler else 0)

## Einfach auf den Ring zugehen: Die Schuhe schnappen zu, und die Kamera ist nach 0,35 s dort.
func _herantreten() -> void:
	var ich := welt.ich
	ich.ort = Vector3(7.0, 0, 7.0)
	ich.ort.y = welt.standhoehe(7.0, 7.0) + 0.2
	var st := ich.steuerung
	var ziel := Vector3(10.5, 0, 0)
	for k in 400:
		_steht(st)
		var hin := ziel - ich.ort
		ich.gier = atan2(-hin.x, -hin.z)
		ich.nick = 0.0
		st.laufen = Vector2(0, 1)
		await bild()
		if ich.ring.an:
			break
	wahr(ich.ring.an, "läuft auf den Ring zu und haftet (%s)" % ich.ort.snappedf(0.1))
	var vor := ich.kamera.global_basis.get_rotation_quaternion()
	var sprung := 0.0
	for k in 40:
		_steht(st)
		await bild()
		var jetzt := ich.kamera.global_basis.get_rotation_quaternion()
		sprung = maxf(sprung, vor.angle_to(jetzt))
		vor = jetzt
	wahr(sprung < 0.2, "Kamera dreht weich, höchstens %.1f Grad je Bild" % rad_to_deg(sprung))
	wahr(ich.kamera.global_basis.y.dot(ich.ring.lage.y) > 0.9, "danach steht das Bild aufrecht zum Metall")

func _runden(laufen: Vector2, gier: float, was: String, rohr: bool) -> void:
	var ich := welt.ich
	var st := ich.steuerung
	ich.tempo = Vector3.ZERO
	var v0 := 0.0 if rohr else PI * 0.5
	if ich.ring.an:
		ich.ring.an = false
	ich.ring.lage = Basis.IDENTITY
	ich.ring.haften(0.3, v0, false)
	# gier so, dass vorn genau um das Rohr (oder den Ring entlang) zeigt
	var l := Piercing.lage(Spiel.bal, ich.ort)
	var um := Vector3.BACK * cos(v0) - Piercing.aussen(l[0]) * sin(v0)
	var hin := um if rohr else Piercing.entlang(l[0])
	var lokal := ich.ring.lage.inverse() * hin
	ich.gier = atan2(-lokal.x, -lokal.z) + (gier if laufen.x != 0.0 else 0.0) * 0.0
	if laufen.x != 0.0:
		ich.gier += PI * 0.5
	ich.nick = 0.0
	var weg := 0.0
	var alt := Vector2(l[0], l[1])
	var ab := 0.0
	var zittern := 0.0
	var kopf := ich.ring.lage.y
	var blick := ich.kamera.global_basis.get_rotation_quaternion()
	var ort_alt := ich.ort
	var schritt := 0.0
	var bilder := 0
	var haelt := true
	while absf(weg) < TAU * 10.0 and bilder < 30000:
		_steht(st)
		st.laufen = laufen
		await bild()
		bilder += 1
		if not ich.ring.an:
			haelt = false
			break
		l = Piercing.lage(Spiel.bal, ich.ort)
		weg += angle_difference(alt.y, l[1]) if rohr else angle_difference(alt.x, l[0])
		alt = Vector2(l[0], l[1])
		ab = maxf(ab, absf(float(l[2]) - Rostplatten.DICKE * 0.5))
		zittern = maxf(zittern, kopf.angle_to(ich.ring.lage.y))
		kopf = ich.ring.lage.y
		var b := ich.kamera.global_basis.get_rotation_quaternion()
		blick = b
		if bilder > 30:
			schritt = maxf(schritt, ort_alt.distance_to(ich.ort))
		ort_alt = ich.ort
	wahr(haelt and absf(weg) >= TAU * 10.0, "zehnmal %s in %.0f s" % [was, bilder * _dt])
	wahr(ab < 0.16, "    immer auf dem Metall oder dem Rost, höchstens %.2f m daneben" % ab)
	wahr(zittern < 0.13, "    kein Ruck im Kopf, höchstens %.1f Grad je Bild" % rad_to_deg(zittern))
	wahr(absf(ich.ring.lage.determinant() - 1.0) < 0.001 and ich.ort.is_finite(), "    Lage bleibt sauber, größter Schritt %.2f m" % schritt)

func _loesen() -> void:
	var ich := welt.ich
	var st := ich.steuerung
	ich.ring.an = false
	ich.ring.lage = Basis.IDENTITY
	ich.ring.haften(0.2, PI, false) # innen am Scheitel, kopfüber
	await bild(5)
	wahr(ich.ring.lage.y.y < -0.9, "hängt kopfüber unter dem Scheitel")
	_steht(st)
	st.springen = true
	await bild()
	st.springen = false
	var oben := ich.ort.y
	for k in 300:
		_steht(st)
		await bild()
		if ich.am_boden and ich.ort.y < oben - 5.0:
			break
	wahr(not ich.ring.an and ich.am_boden and ich.ort.y < oben - 8.0, "Leertaste: fällt %.1f m und landet auf den Füßen" % (oben - ich.ort.y))
	wahr(ich.ring.lage == Basis.IDENTITY, "steht wieder normal")

func _anstimmen() -> void:
	var sw := welt.schichtwelt
	var p := sw.piercing
	var ich := welt.ich
	var st := ich.steuerung
	ich.werkzeug = "stimmgabel"
	await bild(120)
	wahr(p.baeuche.size() == 8, "acht Bäuche: %d" % p.baeuche.size())
	var k := p.baeuche[0]
	var q := p.rost.ring[k]
	ich.ring.haften(q.x + 0.12, q.y, false)
	var summe := func() -> float:
		var s := 0.0
		for i in p.rost.liste.size():
			s += p.rost.liste[i].arbeit
		return s
	var arbeit0: float = summe.call()
	var vorher := p.rost.liste.map(func(b: Brocken.Berg) -> float: return b.arbeit)
	var im_bauch := 0
	for i in 300:
		_steht(st)
		ich.blicke_zu(p.rost.ort(k))
		st.saugen = true
		await bild()
		im_bauch += int(ich.gabel.bauch >= 0)
		if i == 200:
			var n := 0
			for z in p.rost.liste.size():
				n += int(p.rost.liste[z].arbeit > vorher[z])
			wahr(n >= 5, "im Bauch angesetzt schwingen fünf Platten mit: %d" % n)
	var neu: float = summe.call() - arbeit0
	var soll := 5.0 * Spiel.wert("loesekraft") * float(Spiel.bal.roh["rechenmodell"]["loese_je_kraft"]) / p.rost.noetig(0)
	wahr(im_bauch > 150, "sitzt im Bauch (%d von 300 Bildern)" % im_bauch)
	wahr(neu > soll * 0.85 and neu < soll * 1.35, "Arbeit wie gerechnet: %.3f Platten statt %.3f" % [neu, soll])
	_steht(st)

func _rad() -> void:
	var p := welt.schichtwelt.piercing
	var ich := welt.ich
	ich.ring.haften(-0.9, PI * 0.5, false)
	_steht(ich.steuerung)
	await bild(3)
	var vor := ich.ring.fern
	var vergraben := 0
	for k in p.rost.ring.size():
		vergraben += int(p.rost.im_boden[k] == 1 and p.rost.sitzt(k))
	p.ereignisse._starten(Ringereignisse.E.RAD)
	var ruck := 0.0
	var alt := ich.ort
	for k in 60 * 15:
		_steht(ich.steuerung)
		await bild()
		ruck = maxf(ruck, alt.distance_to(ich.ort))
		alt = ich.ort
	wahr(absf(p.rost.dreh - TAU / 3.0) < 0.001, "der Ring hat sich um ein Drittel gedreht")
	wahr(absf(angle_difference(ich.ring.fern.x, vor.x + TAU / 3.0)) < 0.02 and ich.ring.an, "wer haftet, fährt mit")
	wahr(ruck < 0.25, "ohne Ruck, höchstens %.2f m je Bild" % ruck)
	var jetzt := 0
	for k in p.rost.ring.size():
		jetzt += int(p.rost.im_boden[k] == 0 and p.rost.sitzt(k) and p.rost.liste[k].arbeit == 0.0)
	wahr(vergraben == 34 and p.rost.erreichbare().size() >= 60, "das vergrabene Drittel ist oben: %d Platten erreichbar" % p.rost.erreichbare().size())

func _laden() -> void:
	var ich := welt.ich
	var p := welt.schichtwelt.piercing
	ich.ring.haften(p.rost.dreh + 2.0, 2.6, false)
	ich.gier = 1.1
	ich.nick = 0.3
	_steht(ich.steuerung)
	for k in 5:
		p.rost.arbeiten(p.rost.erreichbare()[0], p.rost.noetig(0), 0.0, Vector3.ZERO)
		await bild(2)
	await bild(30)
	var ort := ich.ort
	var oben := ich.ring.lage.y
	var rest := p.rost.liste.map(func(b: Brocken.Berg) -> float: return snappedf(b.rest, 0.1))
	Spiel._lage_holen()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Spiel.stand.lagen[13]["welt"]))
	remove_child(welt.get_parent())
	welt.get_parent().queue_free()
	await bild(3)
	Spiel.stand.lagen[13]["welt"] = d
	_welt_auf()
	await bild(60)
	ich = welt.ich
	p = welt.schichtwelt.piercing
	wahr(ich.ring.an and ich.ort.distance_to(ort) < 0.3, "nach dem Laden am selben Ort: %.2f m daneben" % ich.ort.distance_to(ort))
	wahr(ich.ring.lage.y.dot(oben) > 0.99, "und mit demselben Oben")
	wahr(absf(p.rost.dreh - TAU / 3.0) < 0.001, "das Riesenrad war schon")
	wahr(str(p.rost.liste.map(func(b: Brocken.Berg) -> float: return snappedf(b.rest, 0.1))) == str(rest), "jede Platte ist so weit wie vorher")

func _laeuten() -> void:
	var p := welt.schichtwelt.piercing
	var ich := welt.ich
	var st := ich.steuerung
	if ich.ring.an:
		ich.ring.loesen(Vector3.ZERO)
	ich.ort = Vector3(-4.0, 0, 1.0)
	ich.ort.y = welt.gelaende.hoehe(-4.0, 1.0) + 0.1
	var l := p.laeuten
	p.rost.dreh = TAU / 3.0 # so steht er nach dem Riesenrad
	p.rost.stellen()
	l._beginnt()
	var stoss := 0
	for k in 60 * 60:
		_steht(st)
		if l.phase == Laeuten.P.PENDELT:
			var t := l._bis_umkehr()
			st.benutzen = t > -1.2 and t < 0.0
		await bild()
		stoss = maxi(stoss, l.stoesse)
		if l.phase == Laeuten.P.FLUG:
			break
	wahr(stoss == 5, "fünf Stöße im richtigen Moment: %d" % stoss)
	var gelandet := false
	var gedreht := p.rost.dreh
	for k in 60 * 40:
		_steht(st)
		await bild()
		if l.phase == Laeuten.P.WEG:
			gelandet = true
			break
	wahr(p.rost.sauber() == 1.0, "der ganze Ring ist blank: %.2f" % p.rost.sauber())
	wahr(gelandet, "der Boden ist hinabgefahren")
	wahr(gedreht > 1.0 and absf(p.rost.dreh) < 0.001, "die Gravur steht wieder waagerecht (vorher %.2f, jetzt %.3f)" % [gedreht, p.rost.dreh])
	wahr(Spiel.stand.rocko.get("ring_gelaeutet", false), "der Ring bleibt für immer sauber")
	wahr(Piercingring.buchstaben_frei().size() == 12, "alle zwölf Buchstaben frei")
	wahr(ich.ort.is_finite() and ich.ort.y < -60.0, "man ist mitgefahren (%.1f m)" % ich.ort.y)
	await bild(60 * 6)
	wahr(ich.ort.y > -5.0, "Rocko hustet alle hinaus, solange Schicht 14 fehlt (%.1f m)" % ich.ort.y)
