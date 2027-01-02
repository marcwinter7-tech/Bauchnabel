extends Node
## Macht Bilder aus dem laufenden Spiel. Aufruf über werkzeuge/bild.sh.
## Argumente nach "--": szene=<name> aus=<ordner> bilder=<anzahl> abstand=<sekunden>

var welt: Welt
var _brille_ab := false
var _arg := {"szene": "start", "aus": "/tmp/bilder", "bilder": "1", "abstand": "0.12"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2:
			_arg[t[0]] = t[1]
	DirAccess.make_dir_recursive_absolute(_arg["aus"])
	var gr: PackedStringArray = str(_arg.get("gr", "1280x720")).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(gr[0]), int(gr[1]))
	if _arg.has("entwurf"): # schnelle Vorschau: ohne Kantenglättung und Feinheiten
		Einstellungen.werte["qualitaet"] = 0
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true, 0.5, 2, 50, 300)
	else:
		Einstellungen.werte["qualitaet"] = int(_arg.get("grafik", "2"))
		if _arg.has("eigen"): # einzelne Grafikregler: eigen=haarwald:1,schatten:0
			for w: String in str(_arg["eigen"]).split(","):
				Einstellungen.werte["grafik_eigen"][w.get_slice(":", 0)] = int(w.get_slice(":", 1))
		Grafik.anwenden(get_tree().root)
	var t0 := Time.get_ticks_msec()
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	if _arg.has("schicht"):
		Ausgangsstand.setzen(int(_arg["schicht"]), 0.0)
		if int(_arg["schicht"]) >= 17:
			Ausgangsstand.eingerichtet()
	if _arg.has("stand"): # ein echter Stand aus tests/durchspielen.tscn ... ablegen=80
		if not Spiel.spiel_laden(int(_arg["stand"])):
			print("Bild: Stand %s fehlt" % _arg["stand"])
			get_tree().quit(1)
			return
	if _arg.has("eilig"): # spart eine Minute, übersetzt wird dann beim ersten Bild
		Aufwaermen.fertig = true
	await Aufwaermen.alles(get_tree())
	print("Aufgewärmt: %d ms" % (Time.get_ticks_msec() - t0))
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	welt = sz.get_node("Welt")
	welt.autospieler = self
	set_meta("schaut", true)
	if _arg.has("fest"): # gleiche Würfel in jedem Lauf, damit sich zwei Stände Punkt für Punkt vergleichen lassen
		seed(1)
		for n: Node in [welt.fusselfeld, welt.beifussel, welt.nester]:
			for w: String in ["_wuerfel", "_zufall"]:
				if n.get(w) is RandomNumberGenerator:
					n.get(w).seed = 1
	add_child(sz)
	print("Aufbau: %d ms" % (Time.get_ticks_msec() - t0))
	# Zwischen den Bildern die 3D-Ansicht abschalten: spart hier Minuten (kein Grafikchip)
	get_viewport().disable_3d = true
	await get_tree().process_frame
	if _arg.has("geld"):
		Spiel.stand.geld = float(_arg["geld"])
	if _arg.has("ohne_hinweis"): # was man längst kann, muss nicht im Bild stehen
		for e: String in ["schaum", "frost", "wurf", "pumpe"]:
			sz.get("anzeige")._schon[e] = true
		if welt.schichtwelt and welt.schichtwelt.finger:
			welt.schichtwelt.finger.vorbei = true
	if _arg.has("folge"): # mehrere Szenen in einem Lauf: folge=see+anteil:0.4+zeiten:1.0|fahrt+was:boot
		var fest := _arg.duplicate()
		for teil: String in str(_arg["folge"]).split("|"):
			_arg = fest.duplicate()
			var worte := teil.split("+")
			for w in worte.slice(1):
				_arg[w.get_slice(":", 0)] = w.get_slice(":", 1)
			welt.ich.steuerung = Steuerung.new()
			for karte: String in ["basarkarte", "milbenkarte"]:
				if welt.get_parent().get(karte):
					welt.get_parent().get(karte).call("schliessen")
			if welt.seilbahn and welt.seilbahn.faehrt >= 0:
				welt.seilbahn.aussteigen()
			if welt.reitmilbe.reitet:
				welt.reitmilbe.absteigen(false)
			Einstellungen.werte["sichtfeld"] = float(_arg.get("fov", "80"))
			await call("szene_" + worte[0])
	else:
		await call("szene_" + _arg["szene"])
	get_tree().quit()

func warte(sek: float) -> void:
	var ende := Time.get_ticks_msec()
	var t := 0.0
	while t < sek:
		var a := Time.get_ticks_msec()
		await get_tree().process_frame
		if Time.get_ticks_msec() - a > 1500:
			print("Bild dauert: %d ms bei %.2f s" % [Time.get_ticks_msec() - a, t])
		t += minf(get_process_delta_time(), 0.05)
	ende = Time.get_ticks_msec() - ende

func knips(name := "") -> void:
	var t := Time.get_ticks_msec()
	if _arg.has("ohne_hinweis") and is_instance_valid(welt): # die Begrüßung zum Spielbeginn gehört nicht ins Bild
		var banner: Variant = welt.get_parent().get("anzeige").get("_banner")
		if is_instance_valid(banner):
			(banner as Control).hide()
	get_viewport().disable_3d = _arg.has("flach") # flach=1: nur die Oberfläche, die Welt dahinter bleibt grau
	for i in int(_arg.get("vorlauf", "2")):
		await RenderingServer.frame_post_draw
	var b := get_viewport().get_texture().get_image()
	var pfad := "%s/%s.png" % [_arg["aus"], _arg["szene"] if name == "" else name]
	get_viewport().disable_3d = true
	b.save_png(pfad)
	print("Bild: %s (%d ms, %.1f Mio. Dreiecke, %d Aufrufe)" % [pfad, Time.get_ticks_msec() - t,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	var ohne := Stoffpruefung.szene(get_child(0))
	if not ohne.is_empty():
		print("STOFF FEHLT: ", ohne.slice(0, 12))

func kaufen(ids: Array) -> void:
	for id: String in ids:
		Spiel.stand.stufen[id] = int(Spiel.stand.stufen.get(id, 0)) + 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()
	welt.ich.ansicht._gekauft("rucksacksauger")

func reihe(name: String) -> void:
	for i in int(_arg["bilder"]):
		await knips("%s_%02d" % [name, i])
		await warte(float(_arg["abstand"]))

func stelle(x: float, z: float, ziel: Vector3) -> void:
	if welt.ich.sitzt and welt.schichtwelt: # aus dem Fahrzeug steigen
		for f: Fahrzeug in [welt.schichtwelt.boot, welt.schichtwelt.mobil]:
			var leer: Array[int] = []
			leer.resize(f.plaetze()); leer.fill(0)
			f._plaetze(leer, 0)
	welt.ich.ort = Vector3(x, welt.gelaende.hoehe(x, z), z)
	welt.ich._hoehe_weich = welt.ich.ort.y
	welt.ich.blicke_zu(ziel)

## Brocken rund um eine Stelle klein machen, damit sie die Sicht nicht verstellen
func freiraeumen(m: Vector3, r: float, ausser := -1) -> void:
	for k in welt.schichtwelt.brocken.liste.size():
		var o := welt.schichtwelt.brocken.ort(k)
		if k != ausser and Vector2(o.x - m.x, o.z - m.z).length() < r:
			welt.schichtwelt.brocken.liste[k].rest = 0.001

## Schlammsee. teil=ankunft|see|schaum|bach|unten|ente|stoepsel anteil=0..1
func szene_see() -> void:
	var sw := welt.schichtwelt
	var see := sw.see
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * float(_arg.get("anteil", "0"))
	see.masse.spiegel = see._soll() + 0.02
	see._nass = see.masse.spiegel + float(_arg.get("nass", "1.2"))
	see.ente.gesehen = true
	kaufen(["schaumkanone"])
	var von: PackedStringArray = str(_arg.get("von", "4,14.5")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-6,-4.6")).split(",")
	var o := Vector3(float(von[0]), 0, float(von[1]))
	var z := Vector3(float(zu[0]), see.masse.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "0")), float(zu[1]))
	stelle(o.x, o.z, z)
	welt.ich.werkzeug_waehlen(2 if _arg.has("schaum") else 1)
	await warte(1.2)
	if _arg.has("insel"): # an die nächste Insel stellen und einschäumen
		var best := -1
		for k in sw.brocken.liste.size():
			if sw.brocken.liste[k].frei and (best < 0 or sw.brocken.ort(k).distance_to(z) < sw.brocken.ort(best).distance_to(z)):
				best = k
		var i := sw.brocken.ort(best)
		var weg := (Vector3(i.x, 0, i.z) * float(_arg["insel"])).normalized()
		stelle(i.x + weg.x * 5.5, i.z + weg.z * 5.5, i)
		welt.ich.blicke_zu(i)
	welt.ich.steuerung.saugen = _arg.has("schaum")
	if _arg.has("bach"): # gegenüber der Ente einen Bach vom Ufer in den See laufen lassen, schräg von der Seite gesehen
		var w := atan2(see.ente.position.x, see.ente.position.z) + PI + float(_arg.get("dreh", "0"))
		var r := Vector3(sin(w), 0, cos(w))
		var start := r * 14.0
		freiraeumen(r * 11.0, 5.0)
		var quer := Vector3(r.z, 0, -r.x)
		for n in 14:
			see.baeche.los(start, 60.0)
			await warte(0.3)
		var weg: PackedVector3Array = see.baeche.liste[0].punkte if see.baeche.liste.size() else PackedVector3Array([start])
		var ende := weg[-1]
		var auge := ende.lerp(weg[0], 0.35) + quer * 4.2
		stelle(auge.x, auge.z, weg[weg.size() / 2])
		freiraeumen(auge, 2.5)
		print("Bach von ", weg[0], " bis ", ende, " Auge ", auge)
		see.baeche.los(start, 60.0)
	if _arg.has("zug"):
		sw.stoepsel.arbeit = float(_arg["zug"])
		for k in 40:
			sw.stoepsel.zieht(welt.ich.id)
			await warte(0.03)
	if _arg.has("spritzer"): # Schlammspritzer so viele Meter vor dem Auge. ecken=8-4,16-7: dasselbe mit so vielen Seiten und Ringen
		var platsch := welt.ich.auge() + welt.ich.blick() * float(_arg["spritzer"]) + Vector3.DOWN * 0.5
		for e: String in str(_arg.get("ecken", "16-7")).split(","):
			for p: GPUParticles3D in welt.effekte._vorrat["schlammspritzer"]:
				(p.draw_pass_1 as SphereMesh).radial_segments = int(e.get_slice("-", 0))
				(p.draw_pass_1 as SphereMesh).rings = int(e.get_slice("-", 1))
				p.use_fixed_seed = true # in allen Bildern dieselben Tropfen
				p.seed = 7
			await warte(1.2)
			for n in 12: # so viele fliegen höchstens zugleich
				welt.effekte.zeigen("schlammspritzer", platsch)
			await warte(0.18)
			await knips("see_spritzer_" + e)
			get_viewport().disable_3d = false
			var t0 := Time.get_ticks_msec()
			for i in 2: await RenderingServer.frame_post_draw
			print("Bild Spritzer %s rechnet %d ms" % [e, (Time.get_ticks_msec() - t0) / 2])
			get_viewport().disable_3d = true
		return
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "0.5")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("see_%s_%05.1f" % [_arg.get("name", "a"), float(t)])

## was=putzt|liegt|redet|pumpe|rennt
func szene_helfer() -> void:
	kaufen(["schaumkanone", "tauchpumpe", "schrubbi", "schrubbine"])
	await warte(0.3)
	Spiel._werte_puffer.clear()
	var was := str(_arg.get("was", "putzt"))
	if welt.schichtwelt:
		var hin: PackedStringArray = str(_arg.get("von", "-7,11")).split(",")
		stelle(float(hin[0]), float(hin[1]), Vector3(-3, -39, 2))
	welt.ich.werkzeug_waehlen(1)
	await warte(0.6)
	var l := welt.schrubbi.liste
	for r in l:
		if was == "rennt":
			continue
		var p := welt.ich.ort + welt.ich.blick() * Vector3(1, 0, 1) * 3.0 + Vector3(-0.8 + 1.7 * r.nr, 0, 0)
		if _arg.has("frei"):
			freiraeumen(p, float(_arg["frei"]))
		r.ort = Vector3(p.x, welt.schrubbi._hoehe(p.x, p.z), p.z)
		r.ansicht = r.ort
		r.gier = welt.ich.gier + PI * 0.85 + r.nr * 0.4
		welt.schrubbi._wechsel(r, Schrubbi.Z.PUTZT)
	if was == "liegt":
		welt.schrubbi._wechsel(l[0], Schrubbi.Z.KIPPT)
		welt.schrubbi._sag(0, "kippt", 0)
	elif was == "redet":
		l[0].zettel.sagen(Schrubbi.SPRUECHE[1])
		l[1].zettel.sagen(Schrubbi.SPRUECHE_SIE[5])
	elif was == "rennt":
		welt.schrubbi._rennen_in = 0.0
	if was == "pumpe":
		welt.ich.steuerung.pumpe_neu = true
		await get_tree().process_frame
		welt.ich.steuerung.pumpe_neu = false
		welt.ich.steuerung.saugen = true
	else:
		welt.ich.blicke_zu(l[0].ort + Vector3(0.8, 0.5, 0))
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.5")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("h_%s_%05.1f" % [was, float(t)])

## was=feder|punkt|lacht|angel|drill  zeiten
func szene_kitzel() -> void:
	kaufen(["schaumkanone", "kitzelfeder", "kitzelrausch", "kicherpunkte", "fusselangel", "angel"])
	var was := str(_arg.get("was", "feder"))
	var ich := welt.ich
	await warte(0.6)
	if was == "angel" or was == "drill":
		stelle(-9.0, 9.0, Vector3(-4, welt.gelaende.hoehe(-4, 2), 2))
		ich.werkzeug_waehlen(6)
		await warte(0.9)
		ich.steuerung.saugen = true
		await warte(0.1)
		ich.steuerung.saugen = false
		if was == "drill":
			await warte(1.5)
			ich.angel._anschlagen()
			ich.angel._id = "entchen"
			ich.angel._fang = null
			ich.angel._schnur.visible = true
			ich.angel._drill_s = 4.0
			ich.angel._wechsel(Angel.Z.DRILL)
	elif was == "lacht":
		stelle(-9.0, 9.0, Vector3(6, welt.gelaende.hoehe(0, 0) + 1.5, -8))
		ich.werkzeug_waehlen(1)
		await warte(0.8)
		welt.kitzel._los(240.0, 5, false)
	else:
		var o: Vector3 = welt.kitzel._orte[0]
		stelle(o.x * 0.86, o.z * 0.86, o + (Vector3.ZERO if was == "punkt" else Vector3(1.6, 0.4, 0)))
		ich.werkzeug_waehlen(5)
		welt.kitzel.regel.anzeige = float(_arg.get("anzeige", "45"))
		await warte(0.9)
		ich.steuerung.saugen = true
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.0")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		if was == "drill":
			ich.steuerung.saugen = not ich.angel.rot
		await knips("k_%s_%05.1f" % [was, float(t)])

## Wetter und Blasen im See. was=regen|finger|blasen|kugeln|knurz  zeiten
func szene_wetter() -> void:
	kaufen(["schaumkanone", "seifenblasen", "schlammkugeln"])
	var was := str(_arg.get("was", "regen"))
	var sw := welt.schichtwelt
	var ich := welt.ich
	await warte(0.5)
	stelle(float(_arg.get("x", "-9")), float(_arg.get("z", "9")), Vector3(5, welt.gelaende.hoehe(0, 0) + float(_arg.get("hoch", "1.5")), 9))
	await warte(0.4)
	match was:
		"regen": sw.regen.starten()
		"finger":
			sw.finger.vorbei = false
			sw.finger.starten()
			sw.finger._t = 5.8
		"blasen":
			for k in 4:
				sw.see.blasen.los(ich.ort + ich.blick() * (5.0 + k * 2.0), 110.0)
		"kugeln":
			for k in 40:
				ich.tank.fuellen({"menge": 1730.0, "wert": 100.0, "farbe": Color.WHITE, "art": Tank.art_fuer(0, 4)})
			ich.steuerung.schiessen = true
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.0")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("w_%s_%05.1f" % [was, float(t)])

## was=boot|mobil  platz=innen|aussen
func szene_fahrt() -> void:
	kaufen(["schaumkanone", "tauchpumpe", "boot", "saugmobil", "kronkorken_boot"])
	var sw := welt.schichtwelt
	await warte(0.5)
	var f: Fahrzeug = sw.boot if _arg.get("was", "boot") == "boot" else sw.mobil
	if _arg.has("bei"):
		var p := str(_arg["bei"]).split(",")
		f.ort = Vector3(float(p[0]), 0, float(p[1]))
		f.ort.y = f._hoehe(f.ort)
		f.gier = float(_arg.get("gier", "0.6"))
	if _arg.get("platz", "innen") == "innen":
		var s: Array[int] = []
		s.resize(f.plaetze()); s.fill(0); s[0] = welt.ich.id
		f._plaetze(s, 0)
		await warte(0.2)
		welt.ich.gier = f.gier
		welt.ich.nick = float(_arg.get("nick", "-0.25"))
		welt.ich.steuerung.laufen = Vector2(float(_arg.get("lenk", "0")), 1)
		welt.ich.steuerung.saugen = _arg.has("saugt")
	else:
		var vor := Vector3(-sin(f.gier + 0.7), 0, -cos(f.gier + 0.7)) * float(_arg.get("weit", "6"))
		stelle(f.ort.x + vor.x, f.ort.z + vor.z, f.ort + Vector3.UP * 0.3)
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.0")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("f_%s_%s_%05.1f" % [_arg.get("was", "boot"), _arg.get("platz", "innen"), float(t)])

func szene_start() -> void:
	await warte(0.8)
	await knips()

## Die erste Zeit, wie ein neuer Spieler sie sieht: Der automatische Spieler spielt, geknipst wird zu festen Zeiten.
## werkzeuge/bild.sh szene=anfang zeiten=1,6,17.6,150 eilig=1 gr=1920x1080 [stand=62] (zeiten in Sekunden ab Beginn des Bildlaufs)
func szene_anfang() -> void:
	var auto := Autospieler.new()
	auto.welt = welt
	auto.wuensche = Wunschspieler.new(auto)
	auto.drehtempo = 4.0
	auto.pause_je_kauf = 2.5
	var t := 0.0
	for z: String in str(_arg["zeiten"]).split(","):
		while t < float(z):
			await get_tree().process_frame
			get_viewport().disable_3d = true
			t += get_process_delta_time()
			auto.schritt(get_process_delta_time())
		await knips("anfang_%06.1f" % float(z))

## Was ein neuer Spieler zu lesen bekommt: schicht=1 was=start,ziel,danach oder schicht=2 was=kauf [id=handpresse].
## schicht=2..10 anteil=1 was=ende: der Auftrag am Schluss der Schicht. was=niesen: unten im Nabel, wenn oben der Große Nieser wartet
func szene_lernen() -> void:
	var sz := get_child(0)
	for was: String in str(_arg.get("was", "start")).split(","):
		match was:
			"start": await warte(1.6)
			"ziel": # genug aufgeräumt, aber das Wurzelhaar liegt im Rücken
				Spiel.stand.durchbruch = false
				Spiel.stand.geraeumt = Spiel.stand.gesamt
				stelle(-19.0, 24.0, Vector3(-30, 2.0, 40))
				await warte(9.0)
			"kauf": # auf der Knopftafel gekauft, noch kurz umgesehen, dann zu
				var id := str(_arg.get("id", "handpresse"))
				Spiel.stand.stufen.erase(id)
				Spiel.stand.geld = 1e15 if _arg.has("id") else 40000.0
				if not _arg.has("id"):
					stelle(3.0, 9.0, Vector3(-4, -14.0, -6))
				await warte(0.5)
				var tafel: Tafel = sz.get("tafel")
				tafel.oeffnen()
				await warte(0.5)
				Spiel.kaufen(id)
				Engine.time_scale = 4.0
				for i in 110:
					get_viewport().disable_3d = true
					await get_tree().process_frame
				Engine.time_scale = 1.0
				tafel.schliessen()
				for i in 45:
					get_viewport().disable_3d = true
					await get_tree().process_frame
			"ende", "niesen":
				if was == "niesen":
					Spiel.stand.nieser = 0
				else:
					Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
				var tr := welt.schichtwelt.trichter.position
				stelle(tr.x + 3.0, tr.z + 1.0, Vector3.ZERO)
				welt.ich.blicke_zu(Vector3(tr.x * -0.4 + 6.0, welt.ich.ort.y + 1.5, tr.z * -0.4))
				for i in int(float(_arg.get("nach", "9")) * 60.0):
					get_viewport().disable_3d = true
					await get_tree().process_frame
			"danach": # gleich nach dem ersten Großen Nieser
				Spiel.stand.nieser = 1
				Spiel.stand.geraeumt = 0.0
				Spiel.stand.hatschi_frei = 10
				Spiel.stand.hatschi_gesamt = 10
				welt.nieswurz.visible = true
				stelle(Gelaende.START.x, Gelaende.START.y, Vector3(0, 1.5, 30))
				welt.nach_dem_nieser(10)
				welt.hatschis.los()
				await warte(7.5)
		await knips("%s_%s" % [_arg["szene"], was])

func szene_tafel() -> void:
	kaufen(["handsauger", "motor", "tank", "schwung"])
	Spiel.stand.geld = 140.0
	await warte(0.5)
	get_child(0).get("tafel").oeffnen()
	await warte(0.6)
	await knips()

func szene_haar() -> void:
	stelle(14.0, 35.0, Vector3(20, 1.0, 34))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	await knips()

func szene_oben() -> void:
	var k := Camera3D.new()
	k.position = Vector3(0, 34, 62)
	k.far = 900
	add_child(k)
	k.look_at(Vector3(0, 0, 22))
	k.make_current()
	await warte(0.4)
	await knips()

func szene_rasieren() -> void:
	kaufen(["handsauger", "rasierer"])
	stelle(9.0, 37.0, Vector3(14, 1.2, 40))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.5)
	welt.ich.steuerung.saugen = true
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(0.5)
	await reihe("rasieren")

## Sucht den größten Fusselhaufen und stellt sich davor.
func zum_haufen() -> void:
	var l := welt.fusselfeld.liegende()
	var beste := Vector3.ZERO
	var meiste := 0
	for a: Array in l:
		var n := 0
		for b: Array in l:
			if (a[1] as Vector3).distance_to(b[1]) < 1.8: n += 1
		if n > meiste and (a[1] as Vector3).distance_to(welt.muehle.ruhe) > 5.0:
			meiste = n
			beste = a[1]
	var weg := (Vector3(Gelaende.LAGER.x, 0, Gelaende.LAGER.y) - beste).normalized() * 3.6
	stelle(beste.x + weg.x, beste.z + weg.z, beste + Vector3.UP * 0.4)

func szene_saugen() -> void:
	kaufen(["handsauger", "motor", "motor", "motor", "motor", "tank", "tank", "tank", "tank", "duese_breit"])
	zum_haufen()
	welt.ich.werkzeug_waehlen(1)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(0.42)
	await reihe("saugen")

func szene_schiessen() -> void:
	kaufen(["handsauger", "schwung"])
	stelle(3.0, 35.0, welt.muehle.ruhe + Vector3.UP * 3)
	var wuerfel := RandomNumberGenerator.new()
	for i in 38:
		welt.ich.tank.fuellen({"menge": 1.0, "wert": 1.5, "farbe": Look.fussel_farbe(wuerfel), "art": 0})
	welt.ich.werkzeug_waehlen(1)
	await warte(0.5)
	welt.ich.steuerung.schiessen = true
	await warte(1.4)
	await reihe("schiessen")

func szene_baum() -> void:
	var h: Haarfeld.Haar = welt.haarfeld.dicke[3]
	var von := h.wurzel + (Vector3(4, 0, 32) - h.wurzel).normalized() * 7.0
	stelle(von.x, von.z, h.wurzel + Vector3.UP * 3)
	await warte(0.4)
	welt.haarfeld.faellen(h, welt.ich.ort)
	await reihe("baum")

func szene_plopp() -> void:
	Spiel.stand.geraeumt = Spiel.stand.gesamt
	stelle(4.5, 26.0, Vector3(0, -2, 5))
	await warte(0.5)
	welt.durchbruch()
	await reihe("plopp")

func szene_ende() -> void:
	Spiel.stand.spielzeit = 634.0
	Spiel.stand.fussel_gesamt = 3412
	Spiel.stand.verdient = 11840.0
	get_child(0).get("ende").oeffnen()
	await warte(2.2)
	await knips()

func szene_mahd() -> void:
	# Blick zurück auf eine gemähte Bahn
	kaufen(["handsauger", "rasierer", "klinge"])
	stelle(9.0, 37.0, Vector3(14, 1.2, 40))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.4)
	welt.ich.steuerung.saugen = true
	welt.ich.steuerung.laufen = Vector2(0, 1)
	await warte(1.8)
	welt.ich.steuerung.saugen = false
	welt.ich.steuerung.laufen = Vector2.ZERO
	welt.ich.blicke_zu(Vector3(9, 0.5, 37))
	await warte(0.8)
	await knips()

func szene_menue() -> void:
	get_child(0).free()
	Spiel.laeuft = false
	add_child(load("res://src/oberflaeche/start.tscn").instantiate())
	await warte(2.5)
	await knips()

func szene_lager() -> void:
	stelle(1.0, 37.5, Vector3(7.5, 1.0, 30))
	await warte(4.6) # bis die Einblendung weg ist
	await knips()

# ---------- Schichten ab Nummer 2, Aufruf mit schicht=2 ----------

## Blick vom Rand hinunter in die Schicht
func szene_tal() -> void:
	stelle(1.0, 21.5, Vector3(0, -8, 2))
	await warte(5.0)
	await knips()

func szene_talsaugen() -> void:
	kaufen(["rucksacksauger", "fusselharke"])
	stelle(5.0, 12.5, Vector3(9, -5.5, 6))
	welt.ich.werkzeug_waehlen(1)
	await warte(1.0)
	welt.ich.steuerung.saugen = true
	await warte(float(_arg.get("dauer", "2.2")))
	await reihe("talsaugen")

## Stehend mitten im Tal, Blick auf Wand und Hügel (wie bilder/11), dann dasselbe beim Saugen.
func szene_talblick() -> void:
	kaufen(["rucksacksauger"])
	var p := freier_platz()
	stelle(p.x, p.z, -p * 1.4 + Vector3(0, p.y * 2.4 + 1.6, 0))
	await warte(1.2)
	await knips("talblick")
	welt.ich.blicke_zu(p + Vector3(-p.z, 0, p.x).normalized() * 5.0)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(1.3)
	await knips("talblick_b")

# ---------- Schicht 3 ----------

## Blick vom Rand in den Bruch, von der Rampe aus, beim Hämmern
func szene_bruch() -> void:
	stelle(1.0, 15.0, Vector3(-3, -29, -4))
	welt.ich.werkzeug_waehlen(1)
	await warte(4.0)
	await knips("bruch_oben")
	stelle(-4.0, 6.0, Vector3(5, -26, -6))
	await warte(1.5)
	await knips("bruch_mitte")

func szene_hammer() -> void:
	kaufen(["presslufthammer", _arg.get("meissel", "spitzmeissel")])
	var b := welt.schichtwelt.brocken
	var k := -1
	for i in b.liste.size():
		if b.liste[i].frei and b.liste[i].sorte.art == _arg.get("art", "keks") and (k < 0 or b.liste[i].x * 0.3 + b.liste[i].z < b.liste[k].x * 0.3 + b.liste[k].z):
			k = i
	var o := b.ort(k)
	var von := o + (Vector3(0, 0, 0) - o * Vector3(1, 0, 1)).normalized() * 4.6
	stelle(von.x, von.z, o)
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(1.6)
	await knips("hammer_a")
	b.arbeiten(k, b.voll * 50.0 * b._haerte(b.liste[k]) * 0.55, 2000.0, welt.ich.ort)
	await warte(0.25)
	await knips("hammer_b")
	b.arbeiten(k, b.voll * 50.0 * b._haerte(b.liste[k]), 2000.0, welt.ich.ort)
	await warte(0.4)
	await knips("hammer_c")

## Presslufthammer im Dauerlauf, Bild für Bild: was=keks|kristall|zwieback|chips (art=)
func szene_hammerfolge() -> void:
	kaufen(["presslufthammer", "breitmeissel"])
	await warte(6.0) # bis die Begrüßung verschwunden ist
	var b := welt.schichtwelt.brocken
	var k := -1
	for i in b.liste.size():
		if b.liste[i].frei and b.liste[i].sorte.art == _arg.get("art", "keks") and (k < 0 or b.liste[i].x * 0.3 + b.liste[i].z < b.liste[k].x * 0.3 + b.liste[k].z):
			k = i
	var o := b.ort(k)
	var von := o + (Vector3(0, 0, 0) - o * Vector3(1, 0, 1)).normalized() * (b.groesse(b.liste[k]) + 2.2)
	stelle(von.x, von.z, o)
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(3.0)
	await reihe("hammerfolge_" + str(_arg.get("art", "keks")))

## Feuerring, Glückskeks mit Wahl, Schlitten
func szene_kram() -> void:
	kaufen(["presslufthammer", "feuerring", "glueckskeks", "chips_schlitten", "sprengbrause", "doppelsprung"])
	var sw := welt.schichtwelt
	await warte(0.5)
	var t := welt.fusselfeld.trichter[1]
	var hin := (Vector3(0, 0, 0) - t * Vector3(1, 0, 1)).normalized()
	stelle(t.x + hin.x * 8.0, t.z + hin.z * 8.0, t + Vector3.UP * 1.2)
	fuellen_keks(30)
	await warte(3.0)
	welt.ich.steuerung.schiessen = true
	await warte(0.9)
	await knips("ring")
	welt.ich.steuerung.schiessen = false
	var s := sw.schlitten
	stelle(s.ort.x * 0.55, s.ort.z * 0.55, s.ort + Vector3.UP * 0.4)
	await warte(0.4)
	await knips("schlitten")
	sw.glueck._legen(2.0, 2.0)
	stelle(4.2, 4.6, sw.glueck.ort + Vector3.UP * 0.5)
	await warte(0.8)
	await knips("glueck_a")
	sw.glueck._knacken_pruefen(1)
	await warte(1.4)
	await knips("glueck_b")

func szene_brause() -> void:
	kaufen(["presslufthammer", "sprengbrause"])
	stelle(1.0, 6.0, Vector3(-3, -24, -4))
	await warte(0.6)
	welt.schichtwelt.brause.eigene_werfen()
	await warte(1.5)
	await knips("brause_a")
	await warte(0.62)
	await knips("brause_b")
	welt.schichtwelt.kekse.starten(5, 40, 900000)
	await warte(3.0)
	welt.ich.blicke_zu(Vector3(welt.schichtwelt.kekse._ort.x, -20, welt.schichtwelt.kekse._ort.y))
	await knips("keksregen")

## Der Kartoffelchip-Boden, wenn genug geräumt ist, und wie er bricht
func szene_chip() -> void:
	kaufen(["presslufthammer"])
	stelle(2.0, 12.5, Vector3(0, -40, -4))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.5)
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	await warte(2.2)
	await knips("chip_rutscht")
	await warte(4.5)
	var r: Vector3 = welt.schichtwelt.chip.riss_ort(1)
	stelle(r.x * 0.35, r.z * 0.35, r * Vector3(1, 1, 1))
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(0.8)
	await knips("chip_frei")
	welt.ich.steuerung.saugen = false
	stelle(-4.0, 13.0, Vector3(2, -41, -4))
	await warte(0.6)
	await knips("chip_weit")
	for k in 5:
		welt.schichtwelt.chip.hauen(k, 9.0)
	await warte(2.6)
	await knips("chip_bricht")
	await warte(4.0)
	await knips("chip_see")

## Die Stelle auf der Masse, die am weitesten von allem Großen weg ist.
func freier_platz() -> Vector3:
	var bester := Vector3.ZERO
	var weit := 0.0
	for i in range(-15, 16):
		for j in range(-15, 16):
			var p := Vector3(i, 0, j)
			if p.length() > 14.0 or p.length() < 5.5:
				continue
			var d := 9.0
			for b in welt.schichtwelt.brocken.liste:
				if b.frei:
					d = minf(d, Vector2(b.x - p.x, b.z - p.z).length() - b.radius)
			if d > weit:
				weit = d
				bester = p
	bester.y = welt.gelaende.hoehe(bester.x, bester.z)
	return bester

func szene_harke() -> void:
	kaufen(["rucksacksauger", "fusselharke"])
	stelle(0.0, 12.0, Vector3(0, -5, 0))
	await warte(0.4)
	var b := welt.schichtwelt.brocken
	var k := -1
	for i in b.liste.size():
		if b.liste[i].frei and (k < 0 or b.ort(i).z > b.ort(k).z):
			k = i
	var o := b.ort(k)
	var von := o + (Vector3(0, 0, 0) - o).normalized() * 5.4
	stelle(von.x, von.z, o)
	welt.ich.werkzeug_waehlen(2)
	await warte(0.8)
	welt.ich.steuerung.saugen = true
	await warte(1.0)
	b.arbeiten(k, 460.0 * 5.0 * 0.8, 200.0, welt.ich.ort)
	await warte(0.5)
	await knips("harke_a")
	b.arbeiten(k, 460.0 * 5.0, 200.0, welt.ich.ort)
	await warte(0.35)
	await reihe("harke_b")

func szene_knoten() -> void:
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	stelle(3.0, 14.0, Vector3(0, -6, 0))
	await warte(1.0)
	await knips()

## Bewegungen Bild für Bild mit fester Kamera. was=ziehen|rollen|finger|pfropf|gitarre (Schicht 11)|schnipsen (Schicht 12), zeiten=0.5,1.0,... ab dem Beginn, sicht=x,y,z,zielx,ziely,zielz
## nah=1 lässt weg, was weit weg steht (Haare, Lager), das rechnet viel schneller
func szene_folge() -> void:
	var was: String = _arg.get("was", "rollen")
	if was == "pfropf":
		Spiel.stand.geraeumt = Spiel.stand.gesamt
	elif was in ["ziehen", "rollen"]:
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
	for n: CanvasLayer in get_child(0).find_children("*", "CanvasLayer", true, false):
		n.visible = false
	if _arg.has("nah"):
		for n: Node3D in [welt.haarfeld, welt.flaum, welt.lager, welt.muehle, welt.nester, welt.beifussel]:
			n.visible = false
	if welt.schichtwelt and welt.schichtwelt.finger and was != "finger":
		welt.schichtwelt.finger.vorbei = true
	if was in ["ziehen", "rollen"]: # wie am Ende der Schicht: halb leer geräumt, die Mitte frei
		var m := welt.schichtwelt.masse
		for q in m.hoch.size():
			m.hoch[q] = maxf(m.boden[q], minf(m.hoch[q], welt.gelaende.haut(0, 0) + 3.0))
			m.geaendert[q] = true
		freiraeumen(Vector3.ZERO, 30.0)
		welt.schichtwelt.decke.alle_wecken()
	var z: PackedFloat64Array = str(_arg.get("sicht", "2,-2,15,0,-7,0")).split_floats(",")
	var kn: Knoten = welt.schichtwelt.knoten if welt.schichtwelt else null
	if was in ["ziehen", "rollen"]: # Höhen zählen ab der Mitte des Knotens
		await warte(9.0)
		z[1] += kn._y
		z[4] += kn._y
		var a := kn.ende_ort(0) * 1.22
		stelle(a.x, a.z, kn._ball.position)
	else:
		if was in ["finger", "gitarre", "schnipsen", "fund"]: # Höhen zählen ab dem Boden in der Mitte
			var unten := welt.gelaende.hoehe(6.0, 0.0)
			z[1] += unten
			z[4] += unten
		stelle(z[0], z[2], Vector3(z[3], z[4], z[5]))
	await warte(1.0)
	if _arg.has("klammer"):
		Spiel.stand.klammer = true
	if not _arg.has("auge"): # sonst mit den Augen des Spielers
		var k := Camera3D.new()
		k.fov = float(_arg.get("fov", "70"))
		k.attributes = welt.ich.kamera.attributes
		k.environment = welt.ich.kamera.environment
		welt.add_child(k)
		k.look_at_from_position(Vector3(z[0], z[1], z[2]), Vector3(z[3], z[4], z[5]))
		k.make_current()
		welt.ich.ansicht.visible = false
	Klang.takt.folgt_ton = not was in ["gitarre", "schnipsen"] # hier rechnet das Bild langsamer, als der Ton läuft
	match was:
		"rollen": kn.rollen()
		"finger": welt.schichtwelt.finger.starten()
		"fund": # vor den eigenen Füßen, nach 0,4 s eingesteckt
			var vor := welt.ich.ort + (welt.ich.blick() * Vector3(1, 0, 1)).normalized() * 3.2
			welt.schichtwelt.funde.legen(Fundstuecke.ARTEN[welt.schichtwelt.thema.nr][0][0], vor.x, vor.z)
		"gitarre": welt.schichtwelt.haarspray._finger(welt.schichtwelt.haarspray._reihen_suchen(2))
		"schnipsen": welt.schichtwelt.moor.ereignisse._starten(Moorereignisse.E.SCHNIPSEN, welt.schichtwelt.moor.ereignisse._naechste_eins(6), PackedInt32Array())
	var t := 0.0
	for wann: String in str(_arg.get("zeiten", "1.0")).split(","):
		while t < float(wann):
			if was == "ziehen" and not kn.geloest[0]:
				kn.zieher[0] = [welt.ich.id, 0.3]
			elif was == "pfropf" and not welt.pfropf.offen:
				welt.pfropf.zieher[welt.ich.id] = 0.3
			await get_tree().process_frame
			if was == "fund" and t < 0.4 and t + get_process_delta_time() >= 0.4:
				welt.schichtwelt.funde.nehmen()
			t += get_process_delta_time()
		await knips("%s_%05.2f" % [was, float(wann)])

## Werkzeuge mit den eigenen Augen: nehmen, tippen, halten, loslassen, Bild für Bild. haelt=sauger,schere zeiten=0.2,0.35 (Ablauf: tests/griffablauf.gd)
func szene_griff() -> void:
	for n: CanvasLayer in get_child(0).find_children("*", "CanvasLayer", true, false):
		n.visible = false
	if welt.schichtwelt and welt.schichtwelt.finger:
		welt.schichtwelt.finger.vorbei = true
	if _arg.has("nah"):
		for n: Node3D in [welt.haarfeld, welt.flaum, welt.lager, welt.muehle, welt.nester, welt.beifussel]:
			n.visible = false
	Griffablauf.hin(welt, "hand")
	Griffablauf.nehmen(welt.ich, "hand")
	await warte(1.0)
	for name: String in str(_arg.get("haelt", "sauger")).split(","):
		Griffablauf.hin(welt, name)
		Griffablauf.nehmen(welt.ich, name)
		var t := 0.0
		for wann: String in str(_arg.get("zeiten", "0.2,0.3,0.45,0.8,1.3,1.45,2.5,2.6,2.8,3.2,3.6,4.1,4.25,4.5")).split(","):
			while t < float(wann):
				Griffablauf.schritt(welt.ich, t)
				await get_tree().process_frame
				t += get_process_delta_time()
			await knips("%s_%05.2f" % [name, t])
		while t < 5.0:
			Griffablauf.schritt(welt.ich, t)
			await get_tree().process_frame
			t += get_process_delta_time()

func szene_halm() -> void:
	stelle(0.0, 13.5, Vector3(5.2, -4, 9.6))
	await warte(1.0)
	await knips()

# ---------- Werkzeuge und Figur ----------

func szene_schere() -> void:
	kaufen(["handsauger"])
	stelle(-2.0, 33.0, Vector3(-3, 0, 27))
	welt.ich.werkzeug_waehlen(2)
	await warte(1.0)
	welt.ich.steuerung.saugen = true
	await warte(0.05)
	await reihe("schere")

## Mitspieler nebeneinander. haelt=sauger,rasierer,... was jeder in der Hand hat, tut=1 arbeitet, nick=-0.3 Blick, dreh=0.6 von der Seite
func szene_mitspieler() -> void:
	var von: PackedStringArray = str(_arg.get("von", "4,36")).split(",")
	var m := Vector3(float(von[0]), 0, float(von[1]))
	var dreh := float(_arg.get("dreh", "0.6"))
	var haelt := str(_arg.get("haelt", "sauger,sauger,sauger")).split(",")
	for k in haelt.size():
		if not welt.spieler.has(20 + k):
			welt._spieler_anlegen(20 + k, false)
		var s: Spieler = welt.spieler[20 + k]
		var o := m + Vector3((k - (haelt.size() - 1) * 0.5) * 1.45, 0, -float(_arg.get("weit", "3.6")))
		o.y = welt.gelaende.hoehe(o.x, o.z)
		s.ort = o
		s.werkzeug = haelt[k]
		s.figur.empfangen(o, PI + dreh, float(_arg.get("nick", "-0.25")), false)
	stelle(m.x, m.z, Vector3(m.x, welt.gelaende.hoehe(m.x, m.z) + float(_arg.get("auge", "1.15")), m.z - float(_arg.get("weit", "3.6"))))
	welt.ich.ansicht.visible = false
	await warte(1.4)
	for n: Node in get_tree().root.find_children("*", "", true, false):
		if n is Anzeige:
			(n as Anzeige).visible = false
	for k in haelt.size():
		(welt.spieler[20 + k] as Spieler).figur.arbeitet = _arg.has("tut")
	await warte(Tortenwurf.FLUG_S + float(_arg.get("t", "0.35")))
	await knips(str(_arg.get("name", "mitspieler")))

func szene_fund() -> void:
	stelle(-6.0, 12.0, Vector3(-6, -6, 6))
	var k := 0
	for a: Array in Fundstuecke.ARTEN[2]:
		var f := Fundstuecke.new()
		f.welt = welt
		welt.add_child(f)
		f.set_process(false)
		f.legen(a[0], 3.0 + 1.5 * k, 7.0)
		f._bild.position = Vector3(-9.0 + 1.5 * k, welt.gelaende.hoehe(-6.0, 8.0) + 2.2, 8.0)
		k += 1
	await warte(0.6)
	await knips()

func szene_liane() -> void:
	kaufen(["haarliane", "rucksacksauger"])
	stelle(2.0, 19.0, Vector3(0, 0, 0))
	await warte(1.5)
	await knips("liane_a")
	welt.lianen._greifen(0)
	welt.lianen.liste[0].tempo = Vector3(-6, 0, -9)
	await warte(0.5)
	await knips("liane_b")

func szene_billig() -> void:
	Spiel.stand.letzter_knopf = Spiel.stand.spielzeit - 400.0
	stelle(4.0, 38.5, Vector3(7, 1, 34))
	await warte(1.5)
	await knips()

func fuellen_keks(n: int) -> void:
	var z := RandomNumberGenerator.new()
	var f := Spiel.bal.flocke(3)
	for k in n:
		welt.ich.tank.fuellen({"menge": f, "wert": f, "farbe": Color.WHITE, "art": Tank.art_fuer(k % 4, 3)})

func szene_nase() -> void:
	stelle(-7.0, 33.0, Vector3(0, 20, -200))
	await warte(0.5)
	await knips("nase_a")
	welt.ich.kamera.fov = 25.0
	await knips("nase_b")

## Alle Felssorten nebeneinander: oben die nahe Fassung, unten die ferne
func szene_felsen() -> void:
	var b := welt.schichtwelt.brocken
	welt.ich.ansicht.visible = false
	stelle(0.0, 12.0, Vector3(0, -14, 0))
	await warte(0.5)
	var auge := welt.ich.kamera.global_position
	var z := RandomNumberGenerator.new()
	for k in b.thema.grosse.size():
		for fern in 2:
			var n := b._bild_bauen(k, z)
			b.add_child(n)
			n.get_child(1 - fern).visible = false
			(n.get_child(fern) as GeometryInstance3D).visibility_range_begin = 0.0
			(n.get_child(fern) as GeometryInstance3D).visibility_range_end = 0.0
			n.scale = Vector3.ONE * 1.5
			n.rotation = Vector3(0.5, 0.6, 0.0)
			n.position = auge + welt.ich.kamera.global_basis * Vector3((k - (b.thema.grosse.size() - 1) * 0.5) * 1.7, 1.1 - 2.2 * fern, -6.5)
		print("Sorte ", k, " ", b.thema.grosse[k].namen, " ", b.thema.grosse[k].art)
	await warte(0.6)
	await knips("felsen")

## Ein gespielter Stand (stand=80), der automatische Spieler macht kurz weiter: Bilder vom Saugen und Schießen
func szene_spiel() -> void:
	var auto := Autospieler.new()
	auto.welt = welt
	var gemacht := {}
	var bilder := 0
	while gemacht.size() < 2:
		await get_tree().process_frame
		auto.schritt(get_process_delta_time())
		bilder += 1
		if bilder % 300 == 0:
			print("Bildlauf %d: %s, Tank %.2f, unten %s" % [bilder, Autospieler.M.keys()[auto.modus], welt.ich.tank.anteil(Spiel.wert("tank")), welt.ich.im_nabel()])
		var ich := welt.ich
		var was := "schiessen" if ich.steuerung.schiessen else ("saugen" if ich.steuerung.saugen else "")
		if was == "" or gemacht.has(was) or ich.tank.anteil(Spiel.wert("tank")) < 0.35 or ich.im_nabel() != (Spiel.stand.schicht_nr > 1):
			continue
		gemacht[was] = true
		if was == "saugen": # der Blick eines Menschen: nach vorn über den Bruch statt auf die Füße
			ich.blicke_zu(_freie_sicht())
		await warte(0.7)
		await knips("spiel_" + was)

## Die Richtung, in der am wenigsten vor der Nase liegt, leicht nach unten geschaut
func _freie_sicht() -> Vector3:
	var auge := welt.ich.auge()
	var beste := Vector3.ZERO
	var note := INF
	for k in 16:
		var w := TAU * k / 16.0
		var r := Vector3(sin(w), -0.28, cos(w)).normalized()
		var n := float(welt.fusselfeld.im_kegel(auge, r, 3.5, 0.75, 0.0).size()) + (20.0 if welt.schichtwelt.brocken.im_blick(auge, r, 4.5) >= 0 else 0.0)
		for m in range(1, 9): # nicht gegen Wand oder Hang schauen
			var p := auge + r * m
			if p.y < welt.gelaende.hoehe(p.x, p.z) or Vector2(p.x, p.z).length() > 15.5:
				n += 9.0 - m
		if n < note:
			note = n
			beste = auge + r * 10.0
	return beste

## Brunos Gesicht in allen Haltungen, ohne Haare davor
func szene_gesicht() -> void:
	welt.ich.ansicht.visible = false
	welt.visible = true
	var k := Camera3D.new()
	k.position = Vector3(0, 60, 0)
	k.fov = 46.0
	k.far = 900.0
	add_child(k)
	k.look_at(k.position + BrunosGesicht.richtung())
	k.make_current()
	var g := BrunosGesicht.new()
	welt.add_child(g)
	for p: String in str(_arg.get("posen", "ruhe,kitzel,ha,haaa,tschi")).split(","):
		g.pose(p, 200.0)
		await warte(1.2)
		await knips("gesicht_" + p)

func _niesreif() -> void:
	Spiel.stand.geschafft = maxi(3, Spiel.stand.schicht_nr)
	Spiel.stand.tiefste = Spiel.stand.geschafft
	Spiel.stand.verdient = 26.0e6
	Spiel.stand.stufen["pfefferkanone"] = 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()

## Die Pfefferkanone im Lager: von der Seite, vom Start aus, durchs Fernrohr
func szene_kanone() -> void:
	_niesreif()
	stelle(-4.0, 36.0, Vector3(-5, 4, 20))
	await warte(1.6)
	await knips("kanone_start")
	if _arg.has("kurz"): return
	stelle(-5.6, 33.2, Vector3(-9.6, 2.6, 24))
	await warte(0.5)
	await knips("kanone_nah")
	stelle(-9.4, 30.6, Vector3(-9, 1, 22))
	welt.kanone.benutzen()
	await warte(2.2)
	welt.kanone.benutzen()
	welt.kanone.gier = 0.004
	welt.kanone.nick = BrunosGesicht.NASE_HOEHE
	await warte(0.9)
	await knips("kanone_fernrohr")

## Der ganze Nieser als Bilderfolge. zeiten=2.0,8.5,... sind Sekunden ab dem Treffer, frei=1: ohne Festhalten
func szene_nieser() -> void:
	_niesreif()
	stelle(-3.4, 31.0, Vector3(-3.4, 14, -30))
	welt.ich.werkzeug_waehlen(1)
	await warte(0.8)
	Spiel.nieser_starten()
	for z: String in str(_arg.get("zeiten", "1.5,3.9,6.6,11.0,12.9,13.05,13.35,14.2,15.4")).split(","):
		while welt.anfall.t < float(z):
			welt.ich.steuerung.benutzen = not _arg.has("frei") and welt.anfall.t > 5.2
			if float(z) - welt.anfall.t < 0.035: # Teilchen laufen nur mit, wenn gezeichnet wird: wenige Bilder, dafür schneller
				get_viewport().disable_3d = false
				for p: GPUParticles3D in welt.anfall.wetter.find_children("*", "GPUParticles3D", true, false):
					p.speed_scale = 40.0
			await get_tree().process_frame
		await knips("nieser_%05.2f" % float(z))

## Nach dem Nieser: das Weiß reißt auf, Staub rieselt, Hatschis kommen
func szene_danach() -> void:
	_niesreif()
	await warte(0.3)
	Spiel.nieser_starten()
	var alt := welt
	Nieserblende.holen(get_tree()).halten()
	Spiel.nieser_vollenden()
	while not is_instance_valid(Nieserblende.da) or Nieserblende.da._neu_seit < 3:
		await get_tree().process_frame
	get_viewport().disable_3d = true
	welt = get_child(0).get_node("Welt")
	assert(welt != alt)
	welt.autospieler = self
	for z: String in str(_arg.get("zeiten", "4.4,7.5,12.0,17.0")).split(","):
		while welt.hatschis._uhr < float(z):
			await get_tree().process_frame
			get_viewport().disable_3d = true
			if float(z) > 13.0 and welt.hatschis.anzahl > 0:
				welt.ich.steuerung.laufen = Vector2(0.12, 0.5) if welt.hatschis.schon < 3 else Vector2.ZERO
		await knips("danach_%04.1f" % float(z))

## Rotzrakete: gespannt und im Flug; Tröpfchenlupe am Rüssel
func szene_rakete() -> void:
	_niesreif()
	Spiel.stand.nieser = 1
	Spiel.stand.stufen["rotzrakete"] = 1
	Spiel.stand.stufen["troepfchenlupe"] = 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()
	stelle(8.0, 34.0, Vector3(-10, 1.0, 26))
	welt.ich.werkzeug_waehlen(1)
	welt.ich.ansicht._gekauft("troepfchenlupe")
	await warte(1.0)
	var st := welt.ich.steuerung
	await knips("rakete_lupe")
	var lu: MeshInstance3D = welt.ich.ansicht._lupe
	print("LUPE ", lu.is_visible_in_tree(), " ", welt.ich.kamera.to_local(lu.global_position), " ", lu.global_basis.get_scale())
	st.seil = true
	await warte(0.75)
	await knips("rakete_spannt")
	var von := welt.ich.ort
	st.seil = false
	await warte(0.12)
	await knips("rakete_los")
	await warte(0.5)
	await knips("rakete_flug")
	await warte(2.6)
	print("RAKETE Anker %s, gelandet %s, Weg %.1f m" % [welt.rakete._anker, welt.ich.ort, von.distance_to(welt.ich.ort)])

## Der Nieswurz im Lager und seine Tafel
func szene_nieswurz() -> void:
	Spiel.stand.nieser = 1
	Spiel.stand.geschafft = 3
	Spiel.stand.hatschi_gesamt = 10
	Spiel.stand.hatschi_frei = 6
	Spiel.stand.nieswurz.assign(["warm_angezogen"])
	welt.nieswurz.visible = true
	welt.nieswurz._stufe = 2
	welt.nieswurz._zeigen()
	stelle(-0.4, 36.4, Vector3(1.5, 0.9, 34.4))
	await warte(1.2)
	await knips("nieswurz_lager")
	welt.nieswurz._stufe = 6
	welt.nieswurz._zeigen()
	await warte(0.4)
	await knips("nieswurz_gross")
	var t: Nieswurztafel = get_child(0).get("wurz")
	t.oeffnen()
	t._aktiv = "taschentuch"
	t._zettel_fuellen()
	await warte(0.4)
	t._zettel_fuellen()
	await warte(0.1)
	await knips("nieswurz_tafel")

## Der erste Blick auf die Knopftafel nach einem echten Nieser, mit neu gebauter Welt
func szene_tafel_danach() -> void:
	for id: String in Ausgangsstand.MIT_1:
		Spiel.stand.stufen[id] = int(Spiel.bal.nach_id[id]["stufen"])
	Spiel.stand.stufen.merge(Ausgangsstand.MIT_2, true)
	Spiel.stand.stufen.merge({"presslufthammer": 1, "sprengbrause": 1, "hamsterbacken": 1, "feuerring": 1, "zuckeradern": 1}, true)
	_niesreif()
	await warte(0.3)
	Spiel.nieser_starten()
	get_viewport().disable_3d = true
	Spiel.nieser_vollenden()
	for i in 40:
		await get_tree().process_frame
		get_viewport().disable_3d = true
	welt = get_child(0).get_node("Welt")
	welt.autospieler = self
	var tafel: Tafel = get_child(0).get("tafel")
	tafel.oeffnen()
	for i in 3:
		for k in 40:
			await get_tree().process_frame
			get_viewport().disable_3d = true
		get_viewport().get_texture().get_image().save_png("%s/tafel_danach_%d.png" % [_arg["aus"], i])
		print("Bild ", i)

## Das gewachsene Lager. was=garage|hundehuette|badeteich|alle, waechst=1 zeigt das Aufploppen
func szene_lagerneu() -> void:
	Spiel.stand.stufen["saugmobil"] = 1
	Spiel.stand.geschafft = int(_arg.get("geschafft", "4"))
	if _arg.has("museum"):
		for g in ["uhr", "ritter", "kreisel"]:
			Spiel.stand.funde["grossfund_" + g] = 1
		for nr: int in Fundstuecke.ARTEN:
			for a: Array in Fundstuecke.ARTEN[nr]:
				if Museum.fach(a[0]) % 4 != 1:
					Spiel.stand.funde[a[0]] = 1
		Spiel.stand.auktionen = [["medaille", 4.2e9, 31.0, 1.5], ["zinnsoldat", 1.7e9, 80.0, 1.0], ["kirmeskarte", 9.0e9, 12.0, 0.5]]
	welt.lager_wachsen()
	await warte(1.6)
	for w: String in (str(_arg.get("was", "garage,hundehuette,badeteich"))).split(","):
		var o: Vector2 = Lagerausbau.TEILE[w][0]
		var hin := (Vector2(Gelaende.START.x, Gelaende.START.y) - o).normalized() * (float(Lagerausbau.TEILE[w][1]) + 2.5)
		if _arg.has("von"):
			hin = Vector2(float(str(_arg["von"]).get_slice(",", 0)), float(str(_arg["von"]).get_slice(",", 1))) - o
		stelle(o.x + hin.x, o.y + hin.y, Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 1.2, o.y))
		await warte(0.4)
		if _arg.has("wer"): # Fehlersuche: alles Sichtbare in der Bildmitte
			_wer_ist_da(float(_arg["wer"]))
		await knips("lager_" + w)
		if w == "sternwarte": # und einmal hindurch
			welt.lager.zuwachs.sternwarte.benutzen()
			await warte(2.5)
			await knips("lager_fernrohr")

func _wer_ist_da(weit: float) -> void:
	var auge := welt.ich.auge()
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var o := n.global_transform * n.get_aabb().get_center()
		var d := o - auge
		if n.is_visible_in_tree() and d.length() < weit and d.normalized().dot(welt.ich.blick()) > 0.9:
			print("DA %.1f m  dreh %.2f  groß %.2f  %s" % [d.length(), d.normalized().dot(welt.ich.kamera.global_basis.x), n.get_aabb().size.length() * n.global_basis.get_scale().x, n.get_path()])

## Kaugummihöhle. was=blick|frost|splitter|puste|kugel|lawine|rutsche|nacht|blase|spieler  von=x,z zu=x,z hoch=  zeiten=
func szene_hoehle() -> void:
	var was := str(_arg.get("was", "blick"))
	var sw := welt.schichtwelt
	var kl := sw.brocken as Klumpen
	var ich := welt.ich
	if _arg.has("anteil"):
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * float(_arg["anteil"])
	kaufen(["frostsprueher", "kaugummi_trampolin", "splitterkette", "rueckspuelung", "superpresse", "umbaubank", "schleimrutsche"])
	if was == "lawine":
		Spiel.stand.umbauten.assign(["eislawine"])
	var von: PackedStringArray = str(_arg.get("von", "-9,9")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "2,-3")).split(",")
	var o := Vector3(float(von[0]), 0, float(von[1]))
	var z := Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "2")), float(zu[1]))
	stelle(o.x, o.z, z)
	ich.werkzeug_waehlen({"frost": 2, "splitter": 2, "lawine": 7}.get(was, 1))
	await warte(1.0)
	var k := -1
	for i in kl.liste.size(): # der nächste freie Klumpen vor der Nase
		var d := kl.ort(i) - ich.auge()
		if kl.liste[i].frei and d.length() > 4.5 and d.normalized().dot(ich.blick()) > 0.6 and (k < 0 or d.length() < kl.ort(k).distance_to(ich.auge())):
			k = i
	if was in ["frost", "splitter", "puste"] and k >= 0:
		var i := kl.ort(k)
		var weg := (ich.ort - i) * Vector3(1, 0, 1)
		stelle(i.x + weg.normalized().x * 5.5, i.z + weg.normalized().z * 5.5, i)
	match was:
		"frost", "lawine": ich.steuerung.saugen = true
		"splitter":
			kl.stand_setzen(k, 1.0, 0.0)
			await warte(0.6)
			ich.steuerung.schiessen = true
		"puste": ich.steuerung.blasen = true
		"kugel": sw.kugel.legen(str(_arg.get("art", "flummi")), ich.ort + ich.blick() * Vector3(1, 0, 1) * 4.0, -1)
		"rutsche": sw.rutschen.legen(ich.ort + ich.blick() * Vector3(1, 0, 1) * 1.6 + Vector3.UP * 0.6, z)
		"nacht":
			welt.nacht._los()
			welt.nacht._t = 10.0
		"blase":
			Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * 1.01
			await warte(1.0)
			sw.blase.stand_setzen(float(_arg.get("stand", "0.5")))
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.0")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		if was in ["frost", "puste"] and k >= 0:
			ich.blicke_zu(kl.ort(k))
		await knips("c_%s_%05.1f" % [_arg.get("name", was), float(t)])

## Lager mit Umbaubank, Dach, Trampolin, Lampions. was=bank|baut|tafel|trampolin|lampions
func szene_bank() -> void:
	kaufen(["schaumkanone", "frostsprueher", "umbaubank"])
	Spiel.stand.geschafft = 5
	Spiel.stand.tiefste = 5
	Spiel.stand.perlmutt = 5
	welt.lager.zuwachs.wachsen()
	welt.bank.aufstellen()
	await warte(1.6)
	for was: String in str(_arg.get("was", "bank,baut,trampolin,tafel")).split(","):
		var o := Umbaubank.ORT
		var weit := 4.6
		if Lagerausbau.TEILE.has(was):
			o = Lagerausbau.TEILE[was][0]
			weit = float(Lagerausbau.TEILE[was][1]) + 2.5
		var hin := (Gelaende.START - o).normalized() * weit
		stelle(o.x + hin.x, o.y + hin.y, Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 1.2, o.y))
		if was == "tafel":
			get_child(0).get("umbau").oeffnen()
		if was == "zahl": # die große Geldzahl hinter dem Schichtnamen
			var m := welt.muehle.global_position
			var zu := (Vector3(Gelaende.START.x, 0, Gelaende.START.y) - m * Vector3(1, 0, 1)).normalized() * 6.0
			stelle(m.x + zu.x, m.z + zu.z, m + Vector3.UP * 3.4)
			await warte(0.3)
			Spiel.gutgeschrieben.emit(1.37e16, 5.0, 0.5)
		await warte(0.4)
		if was == "baut":
			welt.bank._umgebaut("eislawine")
			await warte(1.2)
			await knips("bank_baut_a")
			await warte(2.2)
		await knips("bank_" + was)

## Milbenstadt. frei=Zahl befreiter Häuser  was=blick|haus|kruste  haus=Nummer  von=x,z zu=x,z hoch=  zeiten=
func szene_stadt() -> void:
	var was := str(_arg.get("was", "blick"))
	var sw := welt.schichtwelt
	var kr := sw.brocken as Kruste
	var ich := welt.ich
	stadt_freilegen(int(_arg.get("frei", "0")))
	if _arg.has("trichter"): # trichter=x,z: anderen Platz ausprobieren
		var platz: PackedStringArray = str(_arg["trichter"]).split(",")
		sw.trichter.setzen(0, float(platz[0]), float(platz[1]))
	var von: PackedStringArray = str(_arg.get("von", "1,6.4")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-1,-8")).split(",")
	stelle(float(von[0]), float(von[1]), Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "3")), float(zu[1])))
	ich.werkzeug_waehlen(int(_arg.get("werkzeug", "1")))
	var k := -1
	if was in ["haus", "kruste"]: # vor dieses Haus, von schräg vorn
		var nr := int(_arg.get("haus", "3"))
		k = kr._von_haus[nr]
		var t: Transform3D = sw.stadt.plan[nr][0]
		var o := t * Vector3(1.6, 0, 5.2)
		stelle(o.x, o.z, t * Vector3(0, 1.7, 0))
	await warte(1.0)
	if k >= 0:
		kr.arbeiten(k, kr.voll * Spiel.bal.flocke(7) * kr.haerte * float(_arg.get("arbeit", "0.6")), 1.0, ich.ort)
		if was == "haus":
			await warte(1.2)
			kr.arbeiten(k, kr.voll * Spiel.bal.flocke(7) * kr.haerte, 1.0, ich.ort)
	match was:
		"leben": # Laufrad, Chor, Kinder. sicht=chor|kinder|laufrad|nacht|basar|karte|feilschen|mineure|muehle|ankunft|reiten|bahn|arche|archefall|viertel|post|milbenkarte
			kaufen(["milbenpfeife", "rucksacksauger", "laufrad_motor", "milbenmuehle", "milbenkinder", "kitzelrausch", "kitzelchor", "nachtschicht", "basar", "zunft_der_haendler", "umbaubank", "sprengbrause"])
			Spiel.stand.milben = 120.0
			await warte(1.0)
			var sicht := str(_arg.get("sicht", "chor"))
			if sicht == "chor":
				var c := welt.volk.chor
				var ziel := c.global_position + c._sitz(1, 0.5)
				var ab := ziel * Vector3(1, 0, 1) * (1.0 - float(_arg.get("weit", "25")) / 17.0)
				var platz := str(_arg.get("von", "%f,%f" % [ab.x, ab.z])).split_floats(",")
				stelle(platz[0], platz[1], ziel)
			elif sicht == "kinder":
				for i in welt.volk.kinder._kinder:
					var vor := ich.ort + ich.blick() * Vector3(1, 0, 1) * randf_range(1.6, 4.5) + Vector3(randf_range(-1.6, 1.6), 0.6, randf_range(-1.2, 1.2))
					i.ort = vor
			elif sicht == "nacht":
				welt.nacht._los()
			elif sicht in ["basar", "basarlager", "karte", "feilschen"]:
				Spiel.stand.funde = {"wuerfel": 12, "hemdknopf": 3}
				Spiel.stand.basar = {"nr": 0, "rest": 431.0, "huete": ["party"], "hut": "party", "farben": ["PappeRot"], "farbe": "PappeRot", "angebot": {"art": str(_arg.get("ware", "fund")), "id": str(_arg.get("id", "geige"))}}
				var t: Transform3D = welt.volk.basar._orte()[0 if sicht == "basarlager" else 1]
				var o := t * Vector3(0.9, 0, float(_arg.get("weit", "3.2")))
				stelle(o.x, o.z, t * Vector3(0, 1.2, 0))
				if sicht == "karte":
					(welt.get_parent().get("basarkarte") as Basarkarte).oeffnen()
				elif sicht == "feilschen":
					Spiel.fund_auszahlen(5.2e12, "geige")
			elif sicht == "mineure":
				Spiel.stand.umbauten.append("milben_mineure")
				await warte(0.3)
				ich.werkzeug_waehlen(7)
				await warte(1.0)
				ich.mineure.ziel = ich.mineure.zeigt_auf()
				welt.volk.mineure_los(ich.auge() + ich.blick(), ich.mineure.ziel)
			elif sicht == "ankunft":
				welt.volk.ankunft.beginnen()
			elif sicht == "reiten": # hinter der eigenen Reitmilbe, mit auf=1 im Sattel
				kaufen(["reitmilbe"])
				await warte(0.2)
				welt.reitmilbe.rufen()
				if _arg.has("auf"):
					await warte(2.6)
					welt.reitmilbe.aufsteigen()
					ich.steuerung.laufen = Vector2(0, -1)
				else:
					ich.blicke_zu(welt.reitmilbe.meine().ort + Vector3.UP)
			elif sicht in ["bahn", "bahnoben", "bahnfahrt"]:
				kaufen(["milbenbahn"])
				await warte(0.3)
				welt.seilbahn._baut = 1.0
				var m: Vector3 = welt.seilbahn._masten()[1 if sicht == "bahnoben" else 0]
				var hin := -Vector3(m.x, 0, m.z).normalized() * float(_arg.get("weit", "5"))
				stelle(m.x + hin.x, m.z + hin.z, m + Vector3.UP * float(_arg.get("hoch", "2.5")))
				if sicht == "bahnfahrt":
					welt.seilbahn._einsteigen(0)
			elif sicht in ["arche", "archeinnen", "archefall"]:
				kaufen(["milbenarche"])
				await warte(0.5)
				var o := Milbenarche.ORT
				var weit := float(_arg.get("weit", "5"))
				stelle(o.x - weit * 0.5, o.y + weit * 0.87, Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 1.2, o.y))
				if sicht == "archefall":
					welt.volk.arche.landen()
			elif sicht == "viertel":
				Spiel.stand.geschafft = 7
				welt.lager.zuwachs.wachsen()
				var o: Vector2 = Lagerausbau.TEILE["milbenviertel"][0]
				var hin := (Gelaende.START - o).normalized() * float(_arg.get("weit", "8"))
				stelle(o.x + hin.x, o.y + hin.y, Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 1.2, o.y))
			elif sicht == "post":
				kaufen(["flugpost"])
				welt.volk.post.verstreuen()
				await warte(0.3)
				var f: Array = Spiel.stand.post[0]
				stelle(f[1] + 2.4, f[2] + 2.4, Vector3(f[1], welt.gelaende.hoehe(f[1], f[2]) + 0.5, f[2]))
			elif sicht == "sog": # eine Milbe hängt an der Düse
				ich.werkzeug_waehlen(1)
				var m: Milbenvolk.Milbe = welt.volk.liste[5]
				m.ort = welt.volk._auf(ich.ort + ich.blick() * Vector3(1, 0, 1) * 2.0)
				ich.blicke_zu(m.ort + Vector3.UP * 0.2)
				ich.steuerung.saugen = true
			elif sicht in ["kette", "markt"]:
				kaufen(["zunft_der_traeger", "zunft_der_graeber"])
				await warte(14.0)
				var z := welt.volk.zuenfte
				var o := z._stand(1).origin if sicht == "markt" or z.punkte.is_empty() else z.punkte[z.punkte.size() / 2]
				var ab := (o * Vector3(1, 0, 1)).normalized() * -float(_arg.get("weit", "4"))
				if sicht == "kette" and z.punkte.size() > 1:
					var l := z.punkte[1] - z.punkte[0]
					ab = Vector3(-l.z, 0, l.x).normalized() * float(_arg.get("weit", "4"))
				stelle(o.x + ab.x, o.z + ab.z, Vector3(o.x, welt.gelaende.hoehe(o.x, o.z) + 0.6, o.z))
			elif sicht == "milbenkarte":
				(welt.get_parent().get("milbenkarte") as Milbenkarte).oeffnen(welt.reitmilbe.daten(ich.id))
			elif sicht == "muehle":
				var o := Milbenmuehle.ORT
				stelle(o.x + 2.6, o.y + 2.8, Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 0.9, o.y))
		"seufzer", "glocke", "finger":
			sw.ereignisse._starten(["seufzer", "glocke", "finger"].find(was) + 1, sw.ereignisse._haus_fuer_finger())
			if was == "finger":
				var f: Transform3D = sw.stadt.plan[sw.ereignisse._haus][0]
				var o := f * Vector3(1.0, 0, 7.5)
				stelle(o.x, o.z, f * Vector3(0, 3.0, 0))
				if _arg.has("kam"): # freie Kamera, x,y,z vom Haus aus
					var q: PackedFloat64Array = str(_arg["kam"]).split_floats(",")
					var frei := Camera3D.new()
					frei.attributes = ich.kamera.attributes
					frei.environment = ich.kamera.environment
					frei.fov = 80.0
					welt.add_child(frei)
					frei.look_at_from_position(f * Vector3(q[0], q[1], q[2]), f * Vector3(0, 6.5, 0))
					frei.make_current()
					ich.ansicht.visible = false
		"wunsch": # arten=foto-umzug-oma, geht zum ersten hin
			kaufen(["milbenpfeife", "auftraege", "rueckspuelung", "schleimrutsche"])
			sw.brett.fertig = 100
			sw.brett.neu_in = 9999.0
			for z: Dictionary in sw.brett.zettel.duplicate():
				sw.brett._weg(int(z["nr"]), false)
			for a in str(_arg.get("arten", "foto")).split("-"):
				sw.brett.aufhaengen(a)
			var o: Vector3 = sw.brett.zettel[0]["ort"] if not _arg.has("brett") else Brett.ORT
			var ab := (Vector3(-o.x, 0, -o.z).normalized() if not _arg.has("brett") else Vector3(-0.63, 0, 0.78)) * float(_arg.get("weit", "3.4"))
			stelle(o.x + ab.x, o.z + ab.z, o + Vector3.UP * float(_arg.get("hoch", "1")))
			if _arg.has("fertig"):
				await warte(1.0)
				sw.brett._weg(int(sw.brett.zettel[0]["nr"]), true)
		"fest":
			Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
		"balkon", "tragen", "drehen", "auf": # gleich in diesen Abschnitt springen
			sw.fest._beginnen()
			for g in Strassenfest.GRUPPEN:
				sw.fest._gruppe(g, ich.id)
			sw.fest.uhr = 9.0
			if was != "balkon":
				sw.fest._phase(Strassenfest.P.SCHLUESSEL if was == "tragen" else Strassenfest.P.DREHEN)
			if was == "drehen":
				sw.fest.von_selbst = true
			elif was == "auf":
				sw.fest._phase(Strassenfest.P.AUF)
	var t0 := 0.0
	for s: String in str(_arg.get("zeiten", "0.3")).split(","):
		await warte(float(s) - t0)
		t0 = float(s)
		if _arg.get("sicht") == "bahnfahrt": # über die Dächer schauen
			ich.blicke_zu(Vector3(0, -88, 0))
			await warte(0.2)
		await knips("%s_%05.1f" % [_arg.get("name", "stadt_" + was), t0])

func stadt_freilegen(n: int) -> void:
	var sw := welt.schichtwelt
	var kr := sw.brocken as Kruste
	for i in n:
		var k := (i * 37 + 5) % kr.liste.size()
		kr.liste[k].rest = 0.0
		kr.liste[k].arbeit = 1.0
		kr.liste[k].frei = false
		Spiel.haus_befreit(kr.haus[k])
		sw.masse.nehmen(kr.liste[k].x * 0.82, kr.liste[k].z * 0.82, 400.0, 2.6)
	sw.stadt.einrichten(kr)
	sw.stadt.unruhig = true

## Fundgrube: was = blick, magnet, schwarm, sauger, wurf, trichter
func szene_grube() -> void:
	var was := str(_arg.get("was", "blick"))
	var sw := welt.schichtwelt
	var ich := welt.ich
	if _arg.has("anteil"):
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * float(_arg["anteil"])
	kaufen(["magnet"])
	var von: PackedStringArray = str(_arg.get("von", "-4,13")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "3,-6")).split(",")
	stelle(float(von[0]), float(von[1]), Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "2")), float(zu[1])))
	ich.werkzeug_waehlen(1 if was in ["blick", "sauger"] else 2)
	await warte(1.0)
	if was in ["magnet", "schwarm", "sauger", "wurf", "trichter"]: # vor den nächsten freien Haufen
		ich.werkzeug_waehlen(2)
		var k := -1
		for i in sw.brocken.liste.size():
			var b := sw.brocken.liste[i]
			if b.frei and b.wo != Geruempel.WAND and (k < 0 or sw.brocken.ort(i).distance_to(ich.ort) < sw.brocken.ort(k).distance_to(ich.ort)):
				k = i
		var o := sw.brocken.ort(k)
		var weg := ((ich.ort - o) * Vector3(1, 0, 1)).normalized()
		stelle(o.x + weg.x * 6.0, o.z + weg.z * 6.0, o)
		await warte(0.5)
		ich.blicke_zu(o)
		ich.steuerung.saugen = true
		if was != "magnet":
			await warte(float(_arg.get("zieht", "5")))
			ich.steuerung.saugen = false
			if was == "sauger":
				ich.werkzeug_waehlen(1)
				ich.steuerung.saugen = false
			elif was in ["wurf", "trichter"]:
				if was == "trichter":
					var t: Vector3 = welt.fusselfeld.trichter[1]
					stelle(t.x * 0.2, t.z * 0.2, t)
					await warte(1.0)
				ich.steuerung.schiessen = true
	if was in ["regen", "feder", "brille", "haken"]:
		kaufen(["muenzkanone", "schwungspeicher", "roentgenbrille", "angelhaken", "walfischmaul", "rucksacksauger"])
		ich.werkzeug_waehlen(1)
		await warte(0.8)
		if was == "brille":
			ich.steuerung.brille_neu = true
			await get_tree().process_frame
			ich.steuerung.brille_neu = false
			_brille_ab = true
		elif was == "haken":
			ich.steuerung.haken = true
		else:
			var t := sw.trichter.liste[0]
			var weg := Vector2(t.x, t.z) * 0.3
			stelle(weg.x, weg.y, Vector3(t.x, t.y - 1.0, t.z))
			await warte(0.3)
			if was == "regen":
				sw.werk.regnen()
			else:
				Spiel.stand.feder = 1e9
				Spiel.stand.feder_zeit = float(_arg.get("voll", "40"))
	if was in ["uhr", "ritter", "kreisel", "schatz"]: # zug=0.3 zieht so weit heraus, frei=1 befreit ihn
		kaufen(["schatzkarte", "schrubbi", "schrubbine"])
		sw.gross.legen(was, 0.0, -5.0)
		sw.gross.zug = float(_arg.get("zug", "0"))
		var seil := int(_arg.get("seil", "0"))
		await warte(0.3)
		var e := sw.gross._enden[seil]
		var ab := (e - sw.gross.ort) * Vector3(1, 0, 1)
		var ich_ort := sw.gross.ort + ab * float(_arg.get("weit", "1.35"))
		stelle(ich_ort.x, ich_ort.z, sw.gross.ort + Vector3.UP * float(_arg.get("hoch", "2.5")))
		await warte(0.4)
		if _arg.has("zieht"):
			ich.steuerung.benutzen_neu = true
			ich.steuerung.benutzen = true
			await get_tree().process_frame
			ich.steuerung.benutzen_neu = false
		if _arg.has("frei"):
			sw.gross.befreien()
	if was in ["maus", "tasche", "trommel", "fundkarte", "greifstrahl", "magnetsturm", "splitterschlag", "nase"]:
		kaufen(["magnet", "schrubbi"])
		if was == "maus":
			sw.gross._wegnehmen()
			freiraeumen(Vector3(-9, 0, -5), 7.0)
			stelle(-9.0, -2.5, Vector3(-9, welt.gelaende.hoehe(-9, -7) + 0.5, -7))
			sw.maus._springt(-10.5, -6.5, PI * 0.5)
		elif was == "tasche":
			sw.tasche._starten(int(_arg.get("saat", "5")), welt.fusselfeld.kennungen_holen(54))
			var o := sw.tasche._orte[0]
			o.y = welt.gelaende.hoehe(o.x, o.z)
			sw.gross._wegnehmen()
			var seite := o.normalized().rotated(Vector3.UP, 1.15) * 9.5 # am Hang entlang, nicht über die Düne in der Mitte
			seite.y = 0.0
			freiraeumen((o + seite) * 0.5, 7.5)
			stelle(seite.x, seite.z, o + Vector3.UP * 3.0)
		elif was == "trommel":
			kaufen(["bauchtrommel"])
			sw.trommel._aufstellen()
			await warte(0.5)
			var o := sw.trommel._ort
			freiraeumen(o, 5.0)
			var tr := sw.trichter.liste[0]
			var ab := Vector2(o.x - tr.x, o.z - tr.z).normalized() * 2.5
			stelle(o.x + ab.x, o.z + ab.y, o + Vector3.UP * 0.7)
			o.y = sw.trommel._ort.y
			sw.trommel.wartet = 0.0
			if not _arg.has("ruht"):
				sw.trommel.beginnen()
		elif was == "fundkarte":
			kaufen(["versteigerung"])
			Spiel.fund_auszahlen(4.2e9, "medaille")
			Spiel.versteigern()
			Spiel.fund_auszahlen(1.7e9, "zinnsoldat")
			Spiel.versteigern()
			Spiel.stand.auktionen[0][2] = 31.0
			Spiel.fund_auszahlen(2.6e9, "matroschka")
		elif was == "nase":
			kaufen(["schrubbis_spuernase"])
			var r := welt.schrubbi.liste[0]
			var o := ich.ort + ich.blick() * Vector3(3.4, 0, 3.4)
			r.ort = Vector3(o.x, welt.gelaende.hoehe(o.x, o.z), o.z)
			r.ansicht = r.ort
			r.gier = ich.gier + PI * 0.8
			r.traegt = _arg.has("kiste")
			welt.schrubbi._wechsel(r, Schrubbi.Z.ZEIGT if r.traegt else Schrubbi.Z.SCHNUEFFELT)
		elif was == "splitterschlag":
			Spiel.stand.umbauten.assign(["splitterschlag"])
			kaufen(["umbaubank", "presslufthammer", "frostsprueher"])
			ich.werkzeug_waehlen(7)
			await warte(0.9)
			ich.steuerung.saugen = true
		else:
			kaufen([was])
			Spiel.waehlen("magnet", was)
			ich.werkzeug_waehlen(2)
			await warte(0.9)
			ich.steuerung.saugen = true
	if was == "karte":
		sw.gross._wegnehmen()
		kaufen(["schatzkarte"])
		sw.karte.besitz = [1, 1, 1] as Array[int]
		var p := Vector2(ich.ort.x, ich.ort.z) + Vector2(ich.blick().x, ich.blick().z).normalized() * 5.0
		sw.karte.kreuz_setzen(p.x, p.y)
		sw.karte._gefallen = 0
		sw.karte.teil_legen(1, p.x + 1.8, p.y)
	if was == "murmel": # steht=5 setzt sie auf fünf Meter vor der Mitte, steht=0 lässt sie einrasten
		Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * 1.01
		await warte(0.6)
		var m := sw.murmel
		if _arg.has("steht"):
			for k in 200: # Schritt für Schritt, damit die Furche entsteht
				m.weg = maxf(float(_arg["steht"]), m.weg - 0.1)
				m._drehen(0.1)
				m._pfluegen()
		await warte(0.4)
		var aus := m.richtung * (m.weg + float(_arg.get("hinter", "9"))) + Vector2(-m.richtung.y, m.richtung.x) * float(_arg.get("neben", "4"))
		aus = aus.limit_length(15.0)
		stelle(aus.x, aus.y, m.mitte() * Vector3(0.6, 1, 0.6) + Vector3(0, float(_arg.get("hoch", "2")) - 2.0, 0))
		if _arg.has("schiebt"):
			ich.steuerung.benutzen = true
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.0")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("g_%s_%05.1f" % [_arg.get("name", was), float(t)])
	if _brille_ab: # sonst bleibt sie bei den nächsten Bildern auf der Nase
		_brille_ab = false
		ich.steuerung.brille_neu = true
		await get_tree().process_frame
		ich.steuerung.brille_neu = false

## Glattrasur oben auf dem Bauch. teil=halten|hobel|trocken|schaum|bahn|roellchen|welle [schaum=1] nick=-0.2 vorher=1.0 von=-16,33 gier=2.2
func szene_rasur() -> void:
	Spiel.wunsch_setzen({"glattrasur": 1.0}, 1e9)
	kaufen(["schaumkanone"])
	Spiel.stand.glattrasur["beste"] = 1e6
	var ich := welt.ich
	var st := ich.steuerung
	var haut := welt.glatthaut
	var teil := str(_arg.get("teil", "hobel"))
	welt.haare_gesaugt = 1 # sonst steht der Anfängerhinweis im Bild
	var von: PackedStringArray = str(_arg.get("von", "-22,28")).split(",")
	stelle(float(von[0]), float(von[1]), Vector3.ZERO)
	ich.gier = float(_arg.get("gier", "-2.4"))
	ich.nick = float(_arg.get("nick", "-0.22"))
	var vorn := Vector2(-sin(ich.gier), -cos(ich.gier))
	var quer := Vector2(-vorn.y, vorn.x)
	var ort := Vector2(ich.ort.x, ich.ort.z)
	if not _arg.has("haare"): # freie Sicht: die Haare hier sind schon ab, das Fell steht noch
		welt.haarfeld.raeumen(Vector3(ort.x + vorn.x * 7.0, 0, ort.y + vorn.y * 7.0), 12.0)
	if teil in ["hobel", "bahn", "roellchen", "schaum", "suche"]:
		haut.einschaeumen(ort + vorn * 2.0, ort + vorn * 8.0, 3.5)
		haut.einschaeumen(ort + vorn * 8.0, ort + vorn * 15.0, 3.5)
	if teil in ["bahn", "roellchen", "suche"]: # schon zwei Bahnen gezogen
		for s: float in [-3.0, 0.0]:
			for k in 24:
				var a := ort + vorn * (k * 0.5 - 1.0) + quer * s
				haut.hobeln(a - quer * 1.5, a + quer * 1.5, a + vorn * 0.5 - quer * 1.5, a + vorn * 0.5 + quer * 1.5)
	ich.werkzeug_waehlen({"schaum": 9, "roellchen": 1, "suche": 1}.get(teil, 10))
	await warte(1.0)
	st.saugen = teil in ["hobel", "trocken", "schaum"]
	st.laufen = Vector2(0, 1.0 if teil in ["hobel", "trocken"] else 0.0)
	if teil == "welle":
		if _arg.has("schaum"): # Reste von Schaum, durch die der Lichtstreifen läuft; malt jedes Bild, sonst stehen die Teilchen still
			for k in 30:
				var a := ort + vorn * (k / 6 * 3.0) + quer * (k % 6 * 3.0 - 7.5)
				welt.flaum.maehen(Vector3(a.x, 0, a.y), 2.6)
			for k in 5:
				var a: Vector2 = ort + vorn * (3.4 + k * 2.4) + quer * [-3.0, 2.5, -0.5, -4.5, 3.5][k]
				haut.einschaeumen(a, a + quer * 2.5, 1.6)
			await warte(0.3)
			haut._ganz_glatt(1e8)
			(welt.get_parent().get("anzeige") as CanvasLayer).visible = false # sonst verdeckt der Schriftzug die Welle
			var uhr := 0.5
			await warte(uhr)
			get_viewport().disable_3d = false
			for halt: String in str(_arg.get("zeiten", "0.6,0.8,1.0,1.2,1.4,1.6,1.8,2.0,2.4")).split(","):
				while uhr < float(halt):
					await RenderingServer.frame_post_draw
					uhr += get_process_delta_time()
				get_viewport().get_texture().get_image().save_png("%s/welle_%s.png" % [_arg["aus"], halt])
				print("Bild: welle_%s" % halt)
			return
		haut._ganz_glatt(1e8)
	await warte(float(_arg.get("vorher", "1.0")))
	if teil == "schaum": # Teilchen laufen nur auf gezeichneten Bildern, also den Strahl vorspulen
		await get_tree().process_frame
		for strahl: Schaumstrahl in haut._strahlen.values() + ([welt.schichtwelt.see.strahl] if welt.schichtwelt and welt.schichtwelt.see else []):
			strahl.preprocess = 0.7
			strahl.restart()
	if teil == "suche": # woher kommt ein Fehler im Bild? Ein Teil nach dem anderen weglassen
		await knips("rasur_suche_alles")
		Look.glatt_maske_setzen(null); await knips("rasur_suche_ohne_maske")
		haut.visible = false; await knips("rasur_suche_ohne_haut")
		ich.ansicht.visible = false; await knips("rasur_suche_ohne_hand")
		ich.ansicht.visible = true; haut.visible = true
		Look.glatt_maske_setzen(haut._textur)
		return
	await reihe("rasur_" + teil)

## Feste Standorte zum Vergleichen vor und nach einem Umbau, dazu die Zahl der Dreiecke in Bild und Schatten. orte=0,2 wählt aus.
const VERGLEICH := {1: [["start", -1.0, 37.5, Vector3(0, 0.5, 25)], ["wald", 14.0, 35.0, Vector3(24, 1.5, 33)], ["rand", 1.0, 23.0, Vector3(-14, 2, -20)]], 2: [["vom_rand", 1.0, 21.5, Vector3(0, -8, 2)], ["unten", 5.0, 12.5, Vector3(-6, -8, -6)], ["hoch", 5.0, 10.0, Vector3(-9, 6, -22)]],
	3: [["bruch", 5.0, 12.5, Vector3(-6, -26, -6)], ["bruch_hoch", 5.0, 10.0, Vector3(-9, 6, -22)]], 4: [["see", 4.0, 14.5, Vector3(-6, -39, -5)]],
	7: [["stadt", 1.0, 6.4, Vector3(-1, -95, -8)]], 8: [["schlote", -4.5, 2.5, Vector3(-1.5, -110, -12)]], 11: [["haarspray", -7.0, 11.0, Vector3(0, -18, 0)]], 12: [["moor", -7.0, 11.0, Vector3(0, -34, 0)]], 13: [["ring", -7.0, 11.0, Vector3(0, -46, 0)]]}

func szene_vergleich() -> void:
	var vp := get_viewport().get_viewport_rid()
	var liste: Array = VERGLEICH[int(_arg.get("schicht", "1"))]
	for k in liste.size():
		if _arg.has("orte") and not str(k) in str(_arg["orte"]).split(","):
			continue
		var o: Array = liste[k]
		stelle(o[1], o[2], o[3])
		await warte(5.0 if k == 0 else 0.6)
		await knips(o[0])
		var z := []
		for art in [Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_TYPE_SHADOW]:
			z.append(RenderingServer.viewport_get_render_info(vp, art, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6)
			z.append(RenderingServer.viewport_get_render_info(vp, art, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME))
		print("Bild %-10s zeigt %.2f Mio. Dreiecke in %d Aufrufen, Schatten %.2f Mio. in %d" % ([o[0]] + z))

## Rechenzeit je Bild ohne Grafikkarte: fast nur Dreiecke, darum ein ehrliches Maß dafür (Godots Zähler übersieht Netze mit eigenen Sparstufen)
func szene_zeit() -> void:
	var liste: Array = VERGLEICH[int(_arg.get("schicht", "1"))]
	for o: Array in liste:
		if _arg.has("nur") and o[0] != _arg["nur"]: continue
		stelle(o[1], o[2], o[3])
		await warte(5.0)
		get_viewport().disable_3d = false
		for i in 2: await RenderingServer.frame_post_draw
		var t := Time.get_ticks_msec()
		for i in 3: await RenderingServer.frame_post_draw
		print("Bild %s rechnet %d ms" % [o[0], (Time.get_ticks_msec() - t) / 3])
		get_viewport().disable_3d = true

## Zeigt derselbe Augenblick mit und ohne Aussortieren (Kulisse) Punkt für Punkt dasselbe Bild? Angehaltene Zeit, Weg vom Rand hinab,
## mit stärkstem Wind, Atmen und Knurren. wege=0,1,2 wählt aus, bilder=1 legt die Bilder ab.
const ABSTIEG: Array = [[24.5, 1.8, 0.4], [21.0, 1.0, 0.4], [20.0, -2.4, 0.4], [18.5, -4.0, 2.0], [17.5, -6.0, 3.5], [15.0, -9.0, 5.0], [14.0, -13.0, 1.2], [12.0, -18.0, 2.8], [11.0, -24.0, 4.4], [9.0, -31.0, 0.4], [10.0, -38.0, 2.0], [9.0, -52.0, 3.6], [7.0, -68.0, 5.2], [11.0, -92.0, 0.9]]
## Oben auf dem Bauch einmal rundum: Winkel, Abstand, Blickrichtung
const RUNDUM: Array = [[1.6, 37.5, 0.0], [1.6, 37.5, 1.6], [1.6, 37.5, 3.1], [1.6, 37.5, 4.7], [4.0, 30.0, 0.8], [5.5, 42.0, 2.4]]
func szene_verdeckt() -> void:
	var oben := int(_arg.get("schicht", "1")) == 1
	await warte(1.0)
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_child(0).process_mode = Node.PROCESS_MODE_PAUSABLE # sonst erbt die Welt das Weiterlaufen
	for c: CanvasLayer in get_child(0).find_children("*", "CanvasLayer", true, false):
		c.visible = c.name == "Schliff"
	var k := Camera3D.new()
	k.fov = welt.ich.kamera.fov; k.near = welt.ich.kamera.near; k.far = welt.ich.kamera.far
	add_child(k)
	k.current = true
	RenderingServer.global_shader_parameter_set("wind_staerke", float(_arg.get("wind", "1.5")))
	for i in (RUNDUM if oben else ABSTIEG).size():
		if _arg.has("wege") and not str(i) in str(_arg["wege"]).split(","): continue
		var o: Array = (RUNDUM if oben else ABSTIEG)[i]
		if oben:
			var ort := Vector3(cos(o[0]) * o[1], 0, sin(o[0]) * o[1])
			ort.y = welt.gelaende.hoehe(ort.x, ort.z) + 1.7
			k.look_at_from_position(ort, ort + Vector3(cos(o[2]), -0.05, sin(o[2])))
		else:
			var ort := Vector3(cos(o[2]) * o[0], o[1], sin(o[2]) * o[0])
			k.look_at_from_position(ort, Vector3(-cos(o[2] + 0.3) * 30.0, 6.0, -sin(o[2] + 0.3) * 30.0))
		RenderingServer.global_shader_parameter_set("wind_zeit", 7.3 * i)
		RenderingServer.global_shader_parameter_set("boden_welle", Vector4(0.3, 1.7 * i, 0.5, 2.3 * i))
		var b: Array[Image] = []
		var ms: Array[int] = []
		var halme: Array[int] = []
		get_viewport().disable_3d = false
		for art in 3: # alles, aussortiert, noch einmal alles (zeigt, ob das Bild von selbst flimmert)
			welt.kulisse.alles_zeigen = art != 1
			for q in 120: welt.kulisse._tief_sortieren() # geht reihum
			welt.kulisse.aussortieren()
			await RenderingServer.frame_post_draw
			var t := Time.get_ticks_msec()
			await RenderingServer.frame_post_draw
			ms.append(Time.get_ticks_msec() - t)
			b.append(get_viewport().get_texture().get_image())
			var n := 0
			for m in welt.kulisse._wald: n += m.multimesh.visible_instance_count if m.visible and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
			halme.append(n)
		get_viewport().disable_3d = true
		var aus := [0, 0, 0, 0]
		for y in b[0].get_height():
			for x in b[0].get_width():
				var c := b[0].get_pixel(x, y)
				var d := b[1].get_pixel(x, y)
				var h := maxi(maxi(absi(c.r8 - d.r8), absi(c.g8 - d.g8)), absi(c.b8 - d.b8))
				aus[0] += int(h > 0); aus[1] = maxi(aus[1], h)
				var e := b[2].get_pixel(x, y)
				aus[2] += int(c != e)
				aus[3] = maxi(aus[3], maxi(maxi(absi(c.r8 - e.r8), absi(c.g8 - e.g8)), absi(c.b8 - e.b8)))
		print("Bild Weg %d bei %.1v: %d Punkte anders, höchstens %d von 255 (Gegenprobe %d, höchstens %d), Schattenhalme %d statt %d, %d statt %d ms" % [i, k.global_position, aus[0], aus[1], aus[2], aus[3], halme[1], halme[0], ms[1], ms[0]])
		if _arg.has("bilder"):
			b[0].save_png("%s/weg%d_vorher.png" % [_arg["aus"], i]); b[1].save_png("%s/weg%d_nachher.png" % [_arg["aus"], i]); b[2].save_png("%s/weg%d_gegenprobe.png" % [_arg["aus"], i])

## Was kostet wie viel? Blendet bei angehaltener Zeit einen Teil nach dem anderen aus und misst das Bild (ohne Grafikkarte, vor allem
## Dreiecke). in=Schlote misst die Stücke eines Teils. Verglichen wird immer mit dem vollen Bild direkt davor und danach, sonst täuscht jede andere Last auf dem Rechner.
func szene_anteile() -> void:
	for o: Array in VERGLEICH[int(_arg.get("schicht", "1"))]:
		if _arg.has("nur") and o[0] != _arg["nur"]: continue
		get_tree().paused = false
		stelle(o[1], o[2], o[3])
		await warte(3.0)
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_child(0).process_mode = Node.PROCESS_MODE_PAUSABLE
		get_viewport().disable_3d = false
		for i in 2: await _bildzeit()
		var u := welt.get_viewport().world_3d.environment
		var sonne := welt.kulisse.sonne()
		var msaa := get_viewport().msaa_3d
		var teile := {"Sonnenschatten": func(an: bool) -> void: sonne.shadow_enabled = an, "Kantenglättung": func(an: bool) -> void: get_viewport().msaa_3d = msaa if an else Viewport.MSAA_DISABLED,
			"SSAO": func(an: bool) -> void: u.ssao_enabled = an, "Leuchten": func(an: bool) -> void: u.glow_enabled = an}
		var lampen := welt.find_children("*", "OmniLight3D", true, false).filter(func(l: OmniLight3D) -> bool: return l.shadow_enabled and l.is_visible_in_tree())
		teile["Schatten der %d Lampen" % lampen.size()] = func(an: bool) -> void: for l: OmniLight3D in lampen: l.shadow_enabled = an
		var wo: Array[Node] = welt.get_children() + (welt.schichtwelt.get_children() if welt.schichtwelt else [] as Array[Node])
		if _arg.has("in"): # nur die Stücke eines Teils, zum Beispiel in=Schlote
			teile = {"Schatten der %d Lampen" % lampen.size(): teile["Schatten der %d Lampen" % lampen.size()]}
			wo = welt.schichtwelt.get_children().filter(func(n: Node) -> bool: return n.get_script() and n.get_script().get_global_name() == _arg["in"])[0].get_children()
		for n: Node in wo:
			if n is Node3D and n.visible and n != welt.schichtwelt and not (n.find_children("*", "GeometryInstance3D", true, false).is_empty() and not n is GeometryInstance3D):
				teile[str(n.name) + " " + str(n.get_script().get_global_name() if n.get_script() else "")] = func(an: bool) -> void: n.visible = an
		var voll := await _bildzeit()
		print("Bild Anteil %s alles %d ms, %d Teile" % [o[0], voll, teile.size()])
		for was: String in teile:
			teile[was].call(false)
			await RenderingServer.frame_post_draw
			var ohne := await _bildzeit()
			teile[was].call(true)
			await RenderingServer.frame_post_draw
			var danach := await _bildzeit()
			var spart := 100.0 * (1.0 - ohne * 2.0 / (voll + danach))
			if absf(spart) > 2.5: print("Bild Anteil %s %s %d %% (%d statt %d und %d ms)" % [o[0], was, roundi(spart), ohne, voll, danach])
			voll = danach
		get_viewport().disable_3d = true

func _bildzeit() -> int:
	var t := Time.get_ticks_msec()
	for i in 2: await RenderingServer.frame_post_draw
	return (Time.get_ticks_msec() - t) / 2

## Was kostet das Gas im Bild? Angehaltene Zeit, einmal mit allem und je einmal ohne einen Teil.
func _gaskosten(was: String) -> void:
	var s := welt.schichtwelt.schlote
	var teile := {}
	for n: Node in s.find_children("*", "", true, false) + welt.schichtwelt.orgel.find_children("*", "", true, false):
		if n is GeometryInstance3D and (n as GeometryInstance3D).material_override is ShaderMaterial and n.visible:
			var name := str(((n as GeometryInstance3D).material_override as ShaderMaterial).shader.resource_path.get_file().get_basename())
			if name == str(_arg.get("teil", name)) and name != "boden": # boden sind die Schlote selbst
				teile[name] = teile.get(name, []) + [n]
	get_tree().paused = true
	get_viewport().disable_3d = false
	var im_bild := 0
	for q in s.wolken:
		im_bild += int(not get_viewport().get_camera_3d().is_position_behind(q.ort))
	print("Bild Gaskosten %s: %d Wolken, davon %d vor der Kamera" % [was, s.wolken.size(), im_bild])
	await _bildzeit()
	var alles := await _bildzeit()
	for name: String in teile: # Vergleich direkt davor und danach, sonst täuscht jede andere Last auf dem Rechner
		var spart: Array[float] = []
		var voll := 0.0
		for runde in 3:
			for n: Node3D in teile[name]:
				n.visible = false
			await _bildzeit()
			var ohne := await _bildzeit()
			for n: Node3D in teile[name]:
				n.visible = true
			await _bildzeit()
			var danach := await _bildzeit()
			voll = (alles + danach) / 2.0
			spart.append(100.0 * (voll - ohne) / voll)
			alles = danach
		spart.sort()
		print("Bild Gaskosten %s ohne %s: %d %% weniger (von %d bis %d), volles Bild %d ms" % [was, name, roundi(spart[1]), roundi(spart[0]), roundi(spart[2]), roundi(voll)])
	get_tree().paused = false

## Milbenstadt: Steht in den Netzlisten genau das, was ein völliges Neuzeichnen hineinschriebe? Mit wackelnden Häusern und laufenden Milben.
func szene_stadtprobe() -> void:
	var st: Stadt = welt.schichtwelt.stadt
	var kr := welt.schichtwelt.brocken as Kruste
	stadt_freilegen(int(_arg.get("frei", "40")))
	Spiel.stand.milben = 300.0
	stelle(1.0, 6.4, Vector3(0, -97, -8))
	await warte(1.0)
	var falsch := 0
	var geprueft := 0
	for runde in 30:
		for i in 4:
			var k := (runde * 7 + i * 13) % kr.liste.size()
			if kr.liste[k].rest > 0.0:
				kr.arbeiten(k, kr.voll * Spiel.bal.flocke(7) * kr.haerte * 0.3, 1.0, welt.ich.ort)
		if runde % 10 == 5:
			stelle(-9.0 + runde * 0.6, 3.0, Vector3(0, -97, 0))
		await warte(0.13)
		st._zeichnen(st._gezeichnet)
		var ist := _netzliste([st._haus_mm, st._kruste_mm])
		st._form.resize(0) # zwingt zum völligen Neuzeichnen
		st._zeichnen(st._gezeichnet)
		welt.schichtwelt.bild.nachziehen(welt.schichtwelt.masse.geaendert)
		st._karte_uhr = 9.0; st._karte_schreiben() # nur, was sich geändert hat, danach zum Vergleich alles
		var karte := st._karte_bytes.duplicate()
		st.gekehrt({}); st._karte_uhr = 9.0; st._karte_schreiben()
		var offen := {}
		for q in karte.size():
			if karte[q] != st._karte_bytes[q]: offen[q] = true
		if ist != _netzliste([st._haus_mm, st._kruste_mm]): falsch += 1
		geprueft += 1
		var v := welt.volk
		v._zeichnen()
		var m1 := _netzliste([{"a": v._mm[0], "b": v._mm[1], "c": v._mm[2], "d": v._mm[3], "e": v._mm[4]}])
		var gang := {}
		for m in v.liste:
			m.fach = -1
			gang[m] = m.gang
			m.gang = m.gangart.r if m.bild == null and m.gangart.a > 0.0 else m.gang
		var erwartet := 0
		for m in v.liste:
			if m.bild == null and m.nah < 1.0 and m.tat != Milbenvolk.T.INNEN: erwartet += 1
		if m1.size() != erwartet: print("Probe Milben: %d statt %d" % [m1.size(), erwartet]); falsch += 1
		for m in v.liste: # jede sichtbare Milbe muss genau so in der Liste stehen
			if m.bild == null and m.nah < 1.0 and m.tat != Milbenvolk.T.INNEN:
				var t := v._lage(m)
				var da := false
				for z: Array in m1:
					if (z[1] as Transform3D).is_equal_approx(t): da = true; break
				if not da: falsch += 1
		for m in v.liste: m.gang = gang[m]
		if offen.size() > 0: falsch += 1; print("Probe Karte: %d Punkte falsch" % offen.size())
	print("Stadtprobe: %d Runden, %d falsch, %d Milben, %d Häuser frei" % [geprueft, falsch, welt.volk.liste.size(), st.befreite()])

func _netzliste(wo: Array) -> Array:
	var l := []
	for q: Dictionary in wo:
		for s: String in q:
			var m: MultiMesh = q[s]
			for i in m.visible_instance_count:
				l.append([s, m.get_instance_transform(i), m.get_instance_custom_data(i)])
	return l

## Pupsschlote. was=blick|wolken|ballon|treibt|knall|kette|rums|froesche|surfen|laeufer|reiten|bohne|korken|schnur|akkord|oben|fall|finger|milben|konzert|nacht|umbau|diamant|lager
## frei=1 räumt die Hälfte der Platten weg, t= Sekunden nach dem Auslösen, von= und zu= Standort und Blickziel
func szene_schlote() -> void:
	var was := str(_arg.get("was", "blick"))
	var sw := welt.schichtwelt
	var s := sw.schlote
	var ich := welt.ich
	var t := float(_arg.get("t", "0.25"))
	for id: String in ["gasballon", "zuender", "kettenreaktion", "der_grosse_rums", "knallfroesche", "gasmasken"]:
		if id != "gasmasken" or was != "klammern":
			Spiel.stand.stufen[id] = 1
	if was in ["laeufer", "reiten"]:
		Spiel.stand.stufen["laufsauger"] = 1
		Spiel.stand.stufen["nachbrenner"] = 1
	if was == "bohne":
		Spiel.stand.stufen["bohnenkanone"] = 1
	Spiel._werte_puffer.clear()
	Spiel.werte_geaendert.emit()
	for k in sw.brocken.liste.size():
		if float(_arg.get("frei", "0")) > fmod(k * 0.618, 1.0):
			sw.brocken.liste[k].rest = 0.0
			sw.brocken.liste[k].frei = false
	var von: PackedStringArray = str(_arg.get("von", "-4.5,2.5")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-1.5,-12")).split(",")
	var ziel := Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "2")), float(zu[1]))
	sw.alle_absteigen() # vom Bild davor
	ich.steuerung.saugen = false
	ich.steuerung.laufen = Vector2.ZERO
	stelle(float(von[0]), float(von[1]), ziel)
	ich.werkzeug_waehlen(int(_arg.get("werkzeug", "1")))
	if was in ["ballon", "treibt"]:
		ich.werkzeug_waehlen(2)
	await warte(float(_arg.get("zeit", "26" if was in ["wolken", "kette"] else "3")))
	var mitte := ich.ort + ich.blick() * Vector3(1, 0, 1).normalized() * float(_arg.get("weit", "7"))
	mitte.y = welt.gelaende.hoehe(mitte.x, mitte.z)
	match was:
		"ballon":
			var m := s.muendung[int(_arg.get("schlot", "0"))]
			var ab := Vector3(m.x, 0, m.z) * 0.5
			stelle(ab.x, ab.z, m)
			ich.steuerung.saugen = true
			await warte(float(_arg.get("fuellen", "9")))
			ich.blicke_zu(m + Vector3(float(_arg.get("seite", "3")), 0, 0))
			await warte(0.2)
		"treibt":
			sw.gas._los(7001, mitte + Vector3.UP * 1.6, 1.0, 1.0)
			await warte(1.0)
		"knall", "rums", "froesche":
			if t < 0.0: # erst abwarten, bis die Milben gelandet sind
				await warte(12.0)
				t = -t
			for id: String in ["der_grosse_rums", "knallfroesche"]:
				Spiel.stand.stufen[id] = int(was != "knall")
			Spiel._werte_puffer.clear()
			Spiel.waehlen("gas", {"rums": "der_grosse_rums", "froesche": "knallfroesche"}.get(was, ""))
			sw.gas._los(7002, mitte + Vector3.UP, Spiel.wert("loesekraft") * 12.0, 1.0)
			sw.gas._ab(7002, mitte)
			await warte(1.5)
			sw.gas._zuenden("ballon", 7002)
			t += Gas.PULSE_S if was == "rums" else 0.0
			get_viewport().disable_3d = false # Teilchen laufen nur in gezeichneten Bildern
			await warte(t)
		"kette":
			for k in 3:
				var o := mitte + Vector3(-5.0 + 5.0 * k, 0, 0)
				o.y = welt.gelaende.hoehe(o.x, o.z)
				sw.gas._los(7010 + k, o + Vector3.UP, 1.0, 1.0)
				sw.gas._ab(7010 + k, o)
			await warte(1.0)
			sw.gas._zuenden("ballon", 7010)
			await warte(t)
		"surfen":
			var k := int(_arg.get("schlot", "0"))
			Spiel.stand.stufen["schlotsurfen"] = 1
			Spiel._werte_puffer.clear()
			ich.steuerung.springen_halten = true
			while Pupsschlote.bis_puff(s.zahlen(), k, s.uhr) > 0.6 or Pupsschlote.bis_puff(s.zahlen(), k, s.uhr) <= 0.0:
				await warte(0.1)
			ich.ort = s.muendung[k] + Vector3.UP * 0.3
			ich.blicke_zu(Vector3(0, s.muendung[k].y - 1.0, 0))
			await warte(float(_arg.get("t", "1.3")))
			ich.blicke_zu(s.muendung[(k + 2) % s.muendung.size()] + Vector3.DOWN * 2.0) # hinunter auf die anderen Schlote
			await warte(0.15)
		"laeufer":
			await warte(2.0)
			sw.laeufer.ort = mitte
			sw.laeufer.gier = float(_arg.get("gier", "2.6"))
			await warte(4.0)
		"reiten":
			await warte(2.0)
			ich.ort = sw.laeufer.ort + Vector3(1, 0, 0)
			var plaetze: Array[int] = [ich.id, 0, 0, 0]
			sw.laeufer._plaetze(plaetze, 0)
			ich.steuerung.saugen = true
			ich.steuerung.laufen.y = 1.0
			var hin := (-sw.laeufer.ort).rotated(Vector3.UP, float(_arg.get("quer", "0.5"))) * Vector3(1, 0, 1)
			for k in 16: # er dreht sich dorthin, wohin der Fahrer schaut
				ich.blicke_zu(ich.auge() + hin.normalized() * 30.0 + Vector3.DOWN * float(_arg.get("tief", "7")))
				await warte(0.1)
			print("Reiten: Blick %.2f, Laufsauger %.2f, Platz %d" % [ich.gier, sw.laeufer.gier, sw.laeufer.mein_platz()])
		"bohne":
			await warte(1.0)
			var b := sw.bohnen
			var ab := b._platz * 0.62
			var bestes := -INF
			for w in 24: # ein Fleck, von dem kein Halm und keine Trommel davorsteht
				var p := b._platz + Vector3(sin(w * TAU / 24.0), 0, cos(w * TAU / 24.0)) * 6.5
				var luft := 9.0 - 40.0 * welt.hindernisse_weg(p, 1.0).distance_to(p) - maxf(0.0, Vector2(p.x, p.z).length() - 16.0) * 9.0
				for x: Vector3 in sw.trichter.liste.map(func(q: Variant) -> Vector3: return Vector3(q.x, 0, q.z)) + [sw.trommel._ort]:
					luft = minf(luft, Geometry2D.get_closest_point_to_segment(Vector2(x.x, x.z), Vector2(p.x, p.z), Vector2(b._platz.x, b._platz.z)).distance_to(Vector2(x.x, x.z)))
				if luft > bestes:
					bestes = luft
					ab = p
			stelle(ab.x, ab.z, b._platz + Vector3.UP * 1.6)
			await warte(0.5)
			b._schuss()
			await warte(t)
		"korken", "schnur", "akkord", "oben", "fall":
			sw.orgel._beginnen(was != "korken")
			await warte(float(_arg.get("ab", "3.0")))
			if was != "korken":
				for k in 5:
					sw.orgel._steckt(k, k, true)
				await warte(0.3)
			if was in ["schnur", "akkord", "oben", "fall"]:
				if sw.orgel.phase < Orgel.P.SCHNUR:
					sw.orgel._phase(Orgel.P.SCHNUR)
				var a := atan2(sw.orgel.trichter().z, sw.orgel.trichter().x)
				for k in 160:
					a += TAU / 156.0
					if not sw.orgel.fertig():
						sw.orgel._punkt(0, cos(a) * Pupsschlote.AUSSEN_M, sin(a) * Pupsschlote.AUSSEN_M)
				await warte(0.2)
				if was == "schnur":
					sw.orgel._phase(Orgel.P.BRENNT)
					await warte(t)
				else:
					sw.orgel._phase(Orgel.P.STILLE)
					await warte(Orgel.STILLE_S + 0.1 + float(_arg.get("t", {"akkord": "1.4", "oben": "7", "fall": "10.6"}[was])))
		"finger":
			sw.finger.starten()
			await warte(float(_arg.get("t", "4")))
		"milben", "klammern":
			await warte(5.0)
			_wer_ist_da(12.0)
		"konzert":
			s._konzert_an()
			await warte(t)
		"nacht":
			welt.nacht._los()
			await warte(8.0)
		"umbau":
			Spiel.stand.umbauten.append("blubberbombe")
			ich.werkzeug_waehlen(7)
			ich.steuerung.saugen = true
			await warte(float(_arg.get("t", "2.5")))
		"diamant":
			sw.gas._diamant_faellt(mitte)
			await warte(2.5)
		"lager":
			stelle(float(von[0]), float(von[1]), Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "3")), float(zu[1])))
			await warte(2.0)
	if _arg.has("messen"):
		await _gaskosten(was)
	print("Schlote %s: ort %s, Wolken %d, Ballons %d, Werkzeug %s, Orgel %d bei %.1f" % [was, ich.ort.snappedf(0.1), s.wolken.size(), sw.gas.ballons.size(), ich.werkzeug, sw.orgel.phase, sw.orgel.uhr])
	await knips(str(_arg.get("name", "schlote_" + was)))

## Schicht 9: was=blick|... von=x,z zu=x,z hoch= zeit= frei=0..1 (Anteil gefallener Kristalle)
func szene_salz() -> void:
	var was := str(_arg.get("was", "blick"))
	var sw := welt.schichtwelt
	var kr := sw.brocken as Kristalle
	for k in kr.liste.size():
		if float(_arg.get("frei", "0")) > fmod(k * 0.618, 1.0):
			kr.liste[k].rest = 0.0
			kr.liste[k].arbeit = 1.0
			kr.liste[k].frei = false
	kr._raum_alt = true
	kr.strahlraum()
	for b in kr.liste:
		kr._stellen(b)
	var von: PackedStringArray = str(_arg.get("von", "1,6")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-1,-9")).split(",")
	var ziel := Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])) + float(_arg.get("hoch", "3.5")), float(zu[1]))
	stelle(float(von[0]), float(von[1]), ziel)
	welt.ich.werkzeug_waehlen(int(_arg.get("werkzeug", "1")))
	for o: String in str(_arg.get("ohne", "")).split(","):
		match o:
			"strahl": sw.raum.lichter()["strahl"].visible = false
			"kegel": sw.raum.lichter()["kegel"].visible = false
			"sonne": welt.kulisse.sonne().visible = false
	for id: String in str(_arg.get("kauf", "laserpointer,taschenspiegel")).split(","):
		Spiel.stand.stufen[id] = 1
	Spiel.werte_neu()
	var ich := welt.ich
	var st := ich.steuerung
	if _arg.has("wahl"):
		Spiel.waehlen("laser", str(_arg["wahl"]))
	if _arg.has("nacht"):
		welt.nacht._los()
	match was:
		"laser", "spiegel":
			ich.werkzeug_waehlen(2)
			st.saugen = true
		"sense":
			Spiel.stand.umbauten.append("lichtsense")
			ich.werkzeug_waehlen(7)
			st.saugen = true
		"peitsche":
			ich.werkzeug_waehlen(12)
	await warte(float(_arg.get("zeit", "2")))
	if not _arg.has("banner"):
		for n: Node in get_tree().root.find_children("*", "", true, false):
			if n is Anzeige and is_instance_valid(n._banner):
				n._banner.queue_free()
	match was:
		"faellt": # ein Kristall verliert sein oberstes Viertel
			var k := kr.im_blick(ich.auge(), ich.blick(), 30.0)
			kr.belichten(k, kr.noetig() * float(_arg.get("bis", "0.26")), ich.ort)
			await warte(float(_arg.get("danach", "0.9")))
		"spiegel": # ein Ständer leuchtet, der Spiegel lenkt ihn um
			st.saugen = false
			sw.licht.abstellen(Vector3(ich.ort.x + 2.0, ich.ort.y, ich.ort.z - 1.0), (ziel - ich.ort).normalized())
			await warte(0.5)
			ich.werkzeug_waehlen(11)
			var o := sw.licht.spiegel.stelle(ich.auge(), ich.blick(), 14.0)
			if not o.is_empty():
				sw.licht.spiegel.setzen(o)
			await warte(1.2)
		"sense":
			for i in 100: # trifft sie nichts, geht es trotzdem weiter
				if ich.sense.gemaeht > 0:
					break
				await warte(0.05)
			await warte(float(_arg.get("danach", "0.15")))
		"peitsche":
			st.saugen = true
			await warte(float(_arg.get("danach", "0.68")))
		"segel":
			ich.ort.y += float(_arg.get("flug", "9"))
			ich.am_boden = false
			ich._luftzeit = 1.0
			ich.kleben._blase_voll = 0.0
			st.springen_halten = true
			st.werkzeug = 1
			await warte(float(_arg.get("danach", "1.2")))
		"finger":
			sw.finger.vorbei = false
			sw.finger.starten()
			if not _arg.has("von"): # von der Seite, wo am wenigsten davorsteht
				var fk: int = sw.finger._saeulen[0]
				var fo: Vector3 = sw.finger._neben(fk)
				var bester := 999
				for q in 48:
					var p := fo + Vector3(sin(q * 0.785), 0, cos(q * 0.785)) * (8.0 + 1.6 * (q / 8))
					p.y = welt.gelaende.hoehe(p.x, p.z)
					var davor := int(8.0 * absf((p - fo).normalized().dot((sw.brocken.raum.mitte[fk] - fo).normalized())))
					for s in 9:
						var w := p.lerp(fo, s / 10.0)
						davor += 0 if sw.hindernis_weg(w, 0.7).distance_to(w) < 0.05 else (99 if s == 0 else 3)
					if davor < bester and Vector2(p.x, p.z).length() < 17.0:
						bester = davor
						stelle(p.x, p.z, fo + Vector3.UP * float(_arg.get("hoch", "3")))
			await warte(float(_arg.get("danach", "7.7")))
		"sonne":
			sw.kathedrale._los(Kathedrale.E.SONNE, int(_arg.get("saat", "3")))
			await warte(float(_arg.get("danach", "16")))
		"traenen":
			sw.kathedrale.weinen()
			await warte(float(_arg.get("danach", "6")))
		"bogen":
			sw.kathedrale.regenbogen_legen(Vector3(ziel.x, welt.gelaende.hoehe(ziel.x, ziel.z), ziel.z))
			await warte(1.5)
		"milben":
			sw.licht.abstellen(ich.ort + Vector3(1.5, 0, 0), (ziel - ich.ort).normalized())
			await warte(float(_arg.get("danach", "9")))
		"schnitt": # bis zu dieser Phase vorspulen: 1 Spiegel, 2 Weiß, 3 Schnitt, 4 sinkt, 5 dunkel, 6 Augen
			Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
			sw.schnitt._los(sw.schnitt._plaetze())
			sw.schnitt.von_selbst = int(_arg.get("phase", "1")) > 1
			while int(sw.schnitt.phase) < int(_arg.get("phase", "1")):
				await warte(0.1)
			await warte(float(_arg.get("danach", "2")))
	await knips(str(_arg.get("name", "salz_" + was)))

## Schicht 11 bei Rocko: was=wald|kamm|fackel|tolle|lager|... (mehrere mit Komma)
## Sucht ab Haar k eines, vor dem man im Abstand weit frei steht und es unverdeckt sieht.
func _vor_haar(k: int, weit: float, hoch: float) -> void:
	var w := welt.schichtwelt.brocken as Stachelwald
	for versuch in w.liste.size():
		var q := (k + versuch) % w.liste.size()
		for r in 12:
			var a := TAU * r / 12.0
			var p := Vector3(w.liste[q].x + cos(a) * weit, -21.0, w.liste[q].z + sin(a) * weit)
			if Vector2(p.x, p.z).length() > 14.5 or welt.hindernisse_weg(p, 1.6) != p or p.distance_to(Vector3(1.6, -21, 11.4)) < 5.0 or Geometry2D.get_closest_point_to_segment(Vector2.ZERO, Vector2(p.x, p.z), Vector2(w.liste[q].x, w.liste[q].z)).length() < 5.0:
				continue
			if w.steht(q) and w.im_blick(p + Vector3.UP * 1.6, w.ort(q) - p - Vector3.UP * 1.6, weit + 1.0) == q:
				stelle(p.x, p.z, w.ort(q) + Vector3.UP * (hoch - 1.7))
				return

func szene_rocko() -> void:
	if Spiel.stand.umschlag > 0.0 and not str(_arg.get("was", "")).contains("brief"):
		Spiel.umschlag_oeffnen()
	kaufen(["scheitelschlag", "haarspray_fackel"])
	if _arg.has("kasse"): # alles zurückgekauft, wie im echten Spiel nach dem Umschlag
		Spiel.alles_zurueckkaufen()
		await warte(6.0) # bis die Einblendungen weg sind
	await warte(1.0)
	for f: Node3D in [welt.schichtwelt.boot, welt.schichtwelt.mobil, welt.schichtwelt.schlitten]:
		f.set_process(false) # stehen sonst vor der Kamera
		f.set("da", false)
		f.visible = false
	var unten := -21.0
	for was: String in str(_arg.get("was", "wald,kamm,fackel")).split(","):
		var ich := welt.ich
		var w := welt.schichtwelt.brocken as Stachelwald
		match was:
			"wald":
				_vor_haar(0, 7.5, 5.0)
				await warte(float(_arg.get("takt", "1.6")))
			"kamm":
				_vor_haar(12, 3.4, 1.7)
				ich.werkzeug_waehlen(2)
				await warte(1.0)
				ich.steuerung.saugen = true
				await warte(1.9)
			"schlag":
				ich.steuerung.saugen = false
				await warte(0.13)
			"reihe":
				ich.steuerung.saugen = false
				var k := w.im_blick(ich.auge(), ich.blick(), 9.0)
				for q in w.reihe_von(maxi(k, 0)):
					w.anbrechen(PackedInt32Array([q]), 0.5)
				await warte(0.75)
			"fackel":
				_vor_haar(40, 7.0, 3.4)
				ich.werkzeug_waehlen(1)
				await warte(0.4)
				ich.werkzeug_waehlen(2)
				await warte(0.5)
				ich.werkzeug_waehlen(2)
				await warte(0.7)
				ich.steuerung.saugen = true
				await warte(1.2)
			"tolle":
				ich.steuerung.saugen = false
				welt.schichtwelt.haarspray.finger_vorbei = true
				for k in w.liste.size(): # am Ende steht dort fast nichts mehr
					if k % 6 != 0 and w.steht(k):
						w.liste[k].frei = false
						w._zeigt[k] = 0.0
				stelle(9.5, 6.0, Vector3(0, unten + 6.5, 0))
				await warte(0.5)
				Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
				welt.schichtwelt.haarspray.tolle.beginnen()
				await warte(2.5)
			"faellt":
				welt.schichtwelt.haarspray.tolle._riss(4)
				await warte(2.5 + 2.9)
			"bricht":
				await warte(1.9)
			"fahrt":
				await warte(float(_arg.get("fahrt", "5.5")))
			"rand":
				stelle(0.5, 21.0, Vector3(-2.0, -9.0, 0))
				await warte(1.0)
			"lager":
				stelle(1.0, 38.0, Vector3(4.0, 1.0, 0))
				await warte(1.0)
			"bauch":
				stelle(-3.0, 36.0, Vector3(0.0, 12.0, -60.0))
				await warte(1.0)
			"friseur":
				welt.lager.zuwachs._stellen("friseursalon")
				Spiel.frisur_setzen(int(_arg.get("frisur", "2")))
				stelle(4.4, 30.6, Vector3(9.4, 3.2, 23.8))
				await warte(1.2)
			"friseurstuhl":
				var platz: Vector3 = welt.lager.zuwachs.friseur._helm.global_position
				var tuer := (Vector3(-4, 0, 36) - Vector3(-14, 0, 49)).normalized() * 2.9
				stelle(-14.0 + tuer.x, 49.0 + tuer.z, platz)
				await warte(1.0)
			"leine":
				Spiel.stand.nachwirkung_wahl.clear()
				Spiel.stand.nachwirkung.assign([Spiel.bal.roh["nachwirkungen"][0]["id"]])
				stelle(-5.2, 33.2, Vector3(-7.2, welt.gelaende.hoehe(-7.2, 36.4) + 1.6, 36.4))
				await warte(1.0)
			"stylisten":
				kaufen(["stylisten_milben"])
				welt.schichtwelt.haarspray.stylisten.kommen()
				await warte(1.0)
				var m: Stylisten.Milbe = welt.schichtwelt.haarspray.stylisten._liste[0]
				var h := Vector2(w.liste[m.haar].x, w.liste[m.haar].z)
				var weg := (m.ort - h).normalized()
				stelle(m.ort.x + weg.x * 1.6 + weg.y, m.ort.y + weg.y * 1.6 - weg.x, m.bild.global_position + Vector3.UP * 0.3)
				await warte(0.6)
			"finger":
				stelle(4.0, 9.0, Vector3(0.0, -12.0, -6.0))
				welt.schichtwelt.haarspray._finger(welt.schichtwelt.haarspray._reihen_suchen(2))
				await warte(3.6)
			"hand":
				stelle(7.5, 8.0, Vector3(0.0, 6.0, -14.0))
				welt.schichtwelt.haarspray._nachspruehen()
				await warte(4.2)
			"ringplatz", "brief", "bett", "kiste": # was nach Brunos Hochzeit im Lager steht
				if was == "kiste":
					Spiel.stand.stufen["umzugskiste"] = 1
					Spiel.gekauft.emit("umzugskiste", 1)
				var wo: Array = {"ringplatz": [9.6, 43.6, 16.0, 48.0, 1.8], "brief": [5.2, 41.5, 4.6, 51.0, 1.9], "bett": [6.4, 38.0, 9.2, 36.7, 0.8], "kiste": [-3.4, 37.6, -6.2, 40.0, 0.6]}[was]
				stelle(wo[0], wo[1], Vector3(wo[2], welt.gelaende.hoehe(wo[2], wo[3]) + float(wo[4]), wo[3]))
				await warte(1.6)
			"torte":
				stelle(-3.0, 32.0, Vector3(-2.0, welt.gelaende.hoehe(-2.0, 26.0) + 1.2, 26.0))
				await warte(0.5)
				welt.torte._werfen(Vector3(-2.0, welt.gelaende.hoehe(-2.0, 26.0), 26.0))
				await warte(Tortenwurf.FLUG_S + float(_arg.get("t", "0.35")))
			"box":
				kaufen(["verstaerker", "lockenwickler"])
				Spiel.muehlenwerk.schwung = 1.0
				welt.kreisel._getroffen(1, {"art": Tank.art_fuer(1, 11, 1), "menge": 1.0, "wert": 1.0}, Vector3.ZERO, 0)
				welt.box._hinstellen()
				stelle(2.2, 34.4, Vector3(2.4, welt.gelaende.hoehe(3.1, 29.6) + 1.2, 29.6))
				await warte(1.0)
			"foen":
				kaufen(["foenwind", "stachelschlucker"])
				_vor_haar(70, 8.0, 2.0)
				ich.werkzeug_waehlen(1)
				welt.foen._an()
				await warte(2.4)
			"autogramm":
				kaufen(["autogrammjaeger"])
				var vor := ich.ort + ich.blick() * Vector3(1, 0, 1) * 3.4
				welt.schichtwelt.fund_legen("autogramm_%s" % _arg.get("nr", "8"), vor.x, vor.z)
				ich.blicke_zu(vor + Vector3.UP * 0.9)
				await warte(0.6)
			"signiert":
				welt.schichtwelt.fund_nehmen()
				await warte(0.8)
			"dive":
				kaufen(["stagedive"])
				_vor_haar(100, 8.0, 3.0)
				ich.ort.y += 9.0
				ich.am_boden = false
				await warte(1.7)
				ich.nick = -0.5
				await warte(0.3)
			"haut":
				stelle(-3.0, 23.0, Vector3(-3.0, 11.0, -60.0))
				await warte(1.0)
			"brief":
				stelle(-2.1, 35.3, Vector3(-1.2, welt.gelaende.hoehe(-1.3, 33.4) + 0.9, 33.3))
				await warte(1.0)
			"dunkel", "reisst", "danach":
				stelle(-3.0, 36.0, Vector3(0.0, 14.0, -40.0))
				if not welt.get_parent().has_node("Rockoankunft"):
					welt.get_parent()._ankommen(Rockoankunft.new())
				welt.get_parent().get_node("Rockoankunft").t = {"dunkel": 11.6, "reisst": 20.2, "danach": 28.3}[was]
				await warte(1.4)
		await knips("rocko_" + was)

## Beim dritten Riesen, oben. was=haut,himmel,lampe,klingel,milbe,schweben,wind,schnee,blasen
func szene_groesster() -> void:
	var ich := welt.ich
	for was: String in str(_arg.get("was", "himmel,lampe")).split(","):
		await warte(0.8)
		match was:
			"haut":
				stelle(-3.0, 24.0, Vector3(-3.0, 11.0, -60.0))
			"himmel":
				stelle(-3.0, 40.0, Vector3(0.0, 30.0, -60.0))
			"lampe":
				stelle(6.0, 34.0, Vector3(9.5, 11.0, 48.0))
			"klingel", "milbe":
				var q := Nachttisch.KLINGEL
				stelle(q.x + 1.6, q.y + 3.6, Vector3(q.x, welt.gelaende.hoehe(q.x, q.y) + 0.6, q.y))
				if was == "milbe":
					var a: Node = welt.get_parent().get_node_or_null("Riesenankunft")
					if a == null:
						welt.get_parent()._ankommen(Riesenankunft.new())
						a = welt.get_parent().get_node("Riesenankunft")
					a.t = 40.0
					a._wisch = 0.99
					await warte(6.6)
			_:
				welt.traeume.beginnen(was)
				stelle(-3.0, 34.0, Vector3(0.0, 14.0, -40.0))
				await warte(float(_arg.get("nach", "6")))
				if was == "schweben":
					ich.nick = -0.25
		await warte(1.0)
		await knips("groesster_" + was)

## Wolkenwolle. was=ankunft|turm|blitz|flug|unten|windhose|bausch|schafe|bogen|muehle|wetter|amboss|regen|spiegel|schwarz|schnuppe|leer (mehrere mit Komma), anteil=0..1
func szene_wolken() -> void:
	var ich := welt.ich
	var w := welt.schichtwelt.wolken
	kaufen(["wolkenzieher", "blitzableiter", "windhose", "fliegen", "schaefchenmilben", "eiswolke", "sternschnuppen", "regenmuehle", "wettermacher"])
	Spiel.stand.himmel["geflogen"] = true
	Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"] * float(_arg.get("anteil", "0"))
	var hoch := func(p: Vector3, z: Vector3) -> void: # schwebend irgendwohin
		ich.ort = p
		ich.tempo = Vector3.ZERO
		ich._hoehe_weich = p.y
		ich.flug.an = true
		ich.blicke_zu(z)
	var turm := 0
	for k in w.berge.liste.size():
		if w.berge.liste[k].frei and w.berge.ort(k).length() < w.berge.ort(turm).length() + (0.0 if w.berge.liste[turm].frei else 1e6):
			turm = k
	var t := w.berge.ort(turm)
	for was: String in str(_arg.get("was", "ankunft")).split(","):
		await warte(0.5)
		ich.steuerung = Steuerung.new()
		ich.flug.an = false
		ich.werkzeug_waehlen(1)
		match was:
			"ankunft":
				hoch.call(Vector3(0, -38, 6), Vector3(4, -80, -14))
			"insel":
				for v in 400: # ein freier Fleck am Rand, nicht mitten in einer Wolke
					var a := v * 2.4
					ich.ort = Vector3(sin(a) * 14.0, 0, cos(a) * 14.0)
					ich.ort.y = welt.gelaende.hoehe(ich.ort.x, ich.ort.z)
					if not w.berge.im_weg(ich.ort + Vector3.UP, 2.0): break
				ich.blicke_zu(Vector3(-ich.ort.x, ich.ort.y + 4.0, -ich.ort.z))
			"turm", "blitz":
				var weg := Vector3(-t.x, 0, -t.z).normalized()
				hoch.call(t + weg * 9.0 + Vector3.DOWN * 1.0, t)
				ich.werkzeug_waehlen(2)
				await warte(0.8)
				if was == "blitz":
					ich.steuerung.schiessen = true
					await warte(2.6)
					ich.steuerung.schiessen = false
					await warte(0.2)
					ich.steuerung.saugen = true
					await warte(0.4)
			"flug":
				hoch.call(Vector3(-30, -66, 24), Vector3(10, -84, -14))
			"unten":
				hoch.call(Vector3(26, -100, 20), Vector3(0, -86, 0))
			"windhose":
				hoch.call(Vector3(3, -80, 6), Vector3(-3, -88, -4))
				ich.steuerung.springen_halten = true
				for i in 90:
					ich.steuerung.dreh = Vector2(cos(i * 0.13), sin(i * 0.13)) * 0.05
					ich.flug.an = true
					await get_tree().process_frame
				ich.steuerung.dreh = Vector2.ZERO
			"bausch":
				ich.ort = Vector3(2, welt.standhoehe(2, 8), 8)
				ich.nick = -0.3
				ich.steuerung.saugen = true
				for i in 240:
					ich.steuerung.dreh = Vector2(cos(i * 0.13), sin(i * 0.13)) * 0.02
					await get_tree().process_frame
				ich.steuerung.dreh = Vector2.ZERO
			"schafe":
				var schaf := w.ereignisse._schafe[0][0] as Node3D
				var o := schaf.position
				hoch.call(o * Vector3(1.12, 1, 1.12) + Vector3(0, 1.2, 0), o)
				await warte(0.2)
				ich.blicke_zu(schaf.position)
			"muehle":
				ich.ort = Vector3(6, welt.gelaende.hoehe(6, 34), 34)
				ich.blicke_zu(Vector3(1.5, welt.gelaende.hoehe(0, 27) + 2.5, 27))
				Spiel.stand.spielzeit = 0.0
				while not Wolken.regnet(Spiel.bal, Spiel.stand.spielzeit): Spiel.stand.spielzeit += 1.0
				await warte(1.0)
			"wetter":
				ich.ort = Vector3(-3.0, welt.gelaende.hoehe(-3.0, 31.4), 31.4)
				ich.blicke_zu(Vector3(-3.4, welt.gelaende.hoehe(-3.4, 28.6) + 1.4, 28.6))
			"anleger":
				Spiel.stand.geschafft = 19
				welt.lager_wachsen()
				await warte(2.5)
				ich.ort = Vector3(-13.0, welt.gelaende.hoehe(-13.0, 26.0), 26.0)
				ich.blicke_zu(Vector3(-20.0, welt.gelaende.hoehe(-20, 21.5) + 0.8, 21.5))
			"schnuppe":
				hoch.call(Vector3(0, -72, 10), Vector3(0, -68, -10))
				welt.schnuppen.schicken(true)
				await warte(1.4)
				ich.blicke_zu(welt.schnuppen.ort)
				await warte(0.2)
			"amboss", "regen", "spiegel":
				Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
				hoch.call(Vector3(0, -76, 14), Amboss.MITTE)
				var soll: int = {"amboss": Amboss.P.SAMMELN, "regen": Amboss.P.REGEN, "spiegel": Amboss.P.SPIEGEL}[was]
				for i in 6000:
					await get_tree().process_frame
					if w.amboss.phase == Amboss.P.SAMMELN and soll > Amboss.P.SAMMELN and i % 10 == 0:
						w.amboss.blitz_bringen(ich.ort)
					if w.amboss.phase >= soll: break
				await warte(8.0 if was != "spiegel" else 3.0)
			"geflogen", "bogen", "schwarz":
				await warte(0.1)
		for z: String in str(_arg.get("zeiten", "0.6")).split(","):
			await warte(float(z))
			await knips("wolken_%s%s" % [was, "" if not _arg.has("zeiten") else "_" + z])

## Glitzermoor. was=ankunft|kugel|tanz|bombe|laser|regen|fund|roadies|finale|gleiten|nebel, trocken=0..1, von=x,z zu=x,z hoch=<m> zeiten=...
## Schicht 17: was=raum,falten,schluck,wecker,karte,blume,telefon,schild,kissen,umzug,erinnerung,leer,schalter,dunkel,zu,rasen  von=x,z zu=x,z hoch=
func szene_zimmer() -> void:
	var ich := welt.ich
	var sw := welt.schichtwelt
	var zi := sw.zimmer
	var von: PackedStringArray = str(_arg.get("von", "1.5,7.2")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-2,-6")).split(",")
	for was: String in str(_arg.get("was", "raum")).split(","):
		welt.traeume.bis = 999.0
		stelle(float(von[0]), float(von[1]), Vector3(float(zu[0]), welt.gelaende.hoehe(0, 0) + float(_arg.get("hoch", "3")), float(zu[1])))
		match was:
			"falten", "watte":
				if was == "watte":
					ich.werkzeug = "zuckerwattenmaschine"
					ich.ansicht.wechseln(ich.werkzeug)
				else:
					ich.werkzeug_waehlen(2)
				var mb := sw.brocken as Moebel
				var k := int(_arg.get("k", "8"))
				ich.blicke_zu(mb.ort(k) + Vector3.UP * 0.8)
				ich.beutel.laenge = ich.auge().distance_to(mb.ort(k)) - 2.0
				ich.steuerung.saugen = true
				await warte(float(_arg.get("nach", "4")))
				await knips("zimmer_" + was)
				ich.steuerung.saugen = false
				continue
			"wecker":
				kaufen(["wecker"])
				zi.ereignisse._starten(Zimmerereignisse.E.WECKER, Vector3.ZERO)
			"karte":
				zi.ereignisse._starten(Zimmerereignisse.E.POSTKARTE, Vector3.ZERO)
				await warte(float(_arg.get("nach", "14")))
			"telefon":
				zi.ereignisse._starten(Zimmerereignisse.E.TELEFON, Vector3.ZERO)
				zi.ereignisse._abheben()
			"blume":
				Spiel.stand.groesster["blume"] = true
				await warte(3.0)
			"schild":
				for k in 7:
					sw.brocken.liste[k].rest = 0.0
				sw.masse.mulde(9.0, 0.0)
				sw.decke.leeren()
			"kissen", "umzug", "erinnerung":
				kaufen(["kissenschlacht", "milbenumzug", "erinnerungsstuecke"])
				await warte(3.0)
			"umdrehen":
				zi.ereignisse._starten(Zimmerereignisse.E.UMDREHEN, Vector3.RIGHT)
				await warte(2.4)
			"leer", "schalter", "dunkel", "zu", "rasen", "segelt":
				if zi.auszug.phase == Auszug.P.WARTET:
					Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
					zi.auszug._beginnt()
				await warte(3.4)
				if was != "leer":
					zi.auszug.uhr = 99.0
					await warte(0.3)
				if was in ["dunkel", "zu", "rasen", "segelt"]:
					zi.auszug._klick()
					await warte(1.0)
				if was in ["zu", "rasen", "segelt"]:
					zi.auszug.uhr = 99.0
					await warte(float(_arg.get("nach", "2")))
				if was in ["rasen", "segelt"]:
					zi.auszug.uhr = 99.0
					await warte(1.0)
				if was == "segelt":
					zi.auszug.uhr = Auszug.STEHT_S
					await warte(5.0)
		await warte(0.8)
		await knips("zimmer_" + str(_arg.get("name", was)))

## Eine stehende Milbenmenge vor dem Spieler, immer gleich, zum Vergleichen: ab wann werden sie einfach? [von=0,9] [zu=0,-9] [ab=1.6] [bis=14] [n=110] [zeiten=2.5] [mess=12]
func szene_milben() -> void:
	var von: PackedStringArray = str(_arg.get("von", "0,9")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "0,-9")).split(",")
	var hier := Vector3(float(von[0]), 0, float(von[1]))
	var hin := (Vector3(float(zu[0]), 0, float(zu[1])) - hier).normalized()
	Spiel.stand.milben = maxf(Spiel.stand.milben, 300.0)
	stelle(hier.x, hier.z, hier + hin * 10.0 + Vector3.UP * (welt.gelaende.hoehe(0, 0) + 0.2))
	for r in 7:
		freiraeumen(hier + hin * r * 2.0, 3.0)
	await warte(0.4)
	var l := welt.volk.liste
	for k in l.size():
		var m := l[k]
		var weit := lerpf(float(_arg.get("ab", "1.6")), float(_arg.get("bis", "14")), sqrt(float(k % 110) / 110.0))
		var o := hier + hin.rotated(Vector3.UP, (fmod(k * 0.618034, 1.0) - 0.5) * 1.5) * weit
		m.ort = welt.volk._auf(o) if k < int(_arg.get("n", "110")) else Vector3(0, -500, 0)
		m.trupp = null
		m.gier = atan2(hier.x - o.x, hier.z - o.z)
		m.hoch = 0.0
		m.steigt = 0.0
		m.wand = 0.0
		welt.volk._wechsel(m, Milbenvolk.T.JUBELT if k % 9 == 4 else Milbenvolk.T.BRINGT if k % 9 == 7 else Milbenvolk.T.SCHAUT, 999.0)
		m.laeuft = k % 5 == 2 or k % 9 == 7
		m.warten = 999.0
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "2.5")).split(","):
		await warte(float(t) - vorher)
		vorher = float(t)
		await knips("milben_%s_%d_%05.1f" % [_arg.get("name", "a"), Spiel.stand.schicht_nr, float(t)])
	if _arg.has("mess"): # Millisekunden je Bild, das mittlere von vielen
		var l2: Array[float] = []
		for k in int(_arg["mess"]):
			var ab := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			l2.append((Time.get_ticks_usec() - ab) / 1000.0)
		l2.sort()
		print("Bild Milben %.0f ms, schnellstes %.0f ms" % [l2[l2.size() / 2], l2[0]])

func szene_moor() -> void:
	var sw := welt.schichtwelt
	var m := sw.moor
	var was := str(_arg.get("was", "ankunft"))
	kaufen(["glitzerfilter"] if was == "ankunft" else ["glitzerfilter", "discokugel", "spiegelstiefel", "roadies", "glitzerbombe", "glitzerpresse", "schatzglanz", "schunkelkitzel"])
	m.ereignisse.hand = Moorereignisse.H.BEFREIT
	var nass := 1.0 - float(_arg.get("trocken", "0"))
	if nass < 1.0:
		for k in 1600:
			var r := 18.0 * sqrt(randf()) * (1.0 - nass)
			var a := randf() * TAU
			m.karte.trocknen(sin(a) * r, cos(a) * r, 1.6, 0.6)
	var von: PackedStringArray = str(_arg.get("von", "7,12")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "-2,-3")).split(",")
	stelle(float(von[0]), float(von[1]), Vector3(float(zu[0]), welt.gelaende.hoehe(0, 0) + float(_arg.get("hoch", "2.5")), float(zu[1])))
	freiraeumen(Vector3(float(von[0]), 0, float(von[1])), float(_arg.get("frei", "3")))
	welt.ich.werkzeug_waehlen(1)
	await warte(0.6)
	var ort := Vector3(float(zu[0]), welt.gelaende.hoehe(0, 0) + 7.0, float(zu[1]))
	if was in ["kugel", "tanz", "bombe", "regen", "gleiten"]:
		welt.ich.werkzeug_waehlen(2)
		m.kugeln.haengen(welt.ich.id, ort, m.kugeln.platz(ort), true)
	match was:
		"laser":
			Spiel.stand.umbauten.append("discolaser")
			welt.ich.werkzeug = "discolaser"
			welt.ich.ansicht.wechseln("discolaser")
		"bombe":
			m.kugeln.bombe(ort + Vector3.DOWN * 3.0, Vector3.ZERO)
		"regen":
			m.ereignisse._starten(Moorereignisse.E.REGEN, 0, PackedInt32Array())
		"fund":
			sw.funde.legen("rollschuh", float(zu[0]), float(zu[1]))
		"roadies":
			sw.trichter.setzen(0, float(zu[0]) - 4.0, float(zu[1]))
			sw.roadies._tragen(0, Vector2(float(zu[0]) - 4.0, float(zu[1])), Vector2(float(zu[0]) + 4.0, float(zu[1])))
		"nebel":
			kaufen(["buehnennebel"])
			Spiel.stand.nieser = 6
			Spiel.stand.spielzeit = 240.0 * 110 - 29.0
		"finale":
			Spiel.stand.lage()["geraeumt"] = Spiel.stand.lage()["noetig"]
			await warte(1.0)
			if m.ball.phase == Buehnenkugel.P.WARTET:
				m.ball._beginnt()
			for z in int(_arg.get("zuege", "0")):
				m.ball._zug(z + 1)
				await warte(0.8)
			if _arg.has("trocknet"):
				m.ball._trocknet()
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.5")).split(","):
		while vorher < float(t):
			await warte(0.05)
			vorher += 0.05
			if was in ["kugel", "tanz", "bombe", "regen"]:
				m.kugeln.anleuchten(welt.ich.id, 1.0)
		if _arg.has("zaehl"):
			print("Bild Lichtpunkte ", m.kugeln._nr, " hell ", m.kugeln.liste[welt.ich.id].hell if m.kugeln.liste.has(welt.ich.id) else -1.0, " ", m.kugeln._flecken.slice(0, 3).map(func(d: Decal) -> Array: return [d.visible, d.global_transform, d.modulate, d.emission_energy]))
		await knips("moor_%s_%s_%05.1f" % [was, _arg.get("name", "a"), float(t)])

## Piercingring. was=ankunft|bauch|kopfueber|rad|sturm|schloss|blank|laeuten|flug|schlag|stern|glocke, sauber=0..1, am=w,v (Grad, haftet dort), zu=w,v (Grad, schaut dorthin)
## oder von=x,z zu3=x,y,z. zeiten=...
func szene_ring() -> void:
	var gewollt := _arg.duplicate() # was hier von selbst dazukommt, gilt nicht für das nächste Bild einer Folge
	var sw := welt.schichtwelt
	var p := sw.piercing
	var ich := welt.ich
	var was := str(_arg.get("was", "ankunft"))
	kaufen(["stimmgabel"] if was == "ankunft" else ["stimmgabel", "magnetschuhe", "rostregen", str(_arg.get("ton", "tiefer_ton")), "kletterseilschaft", "rostfresser", "gravur", "glockenschlag", "ohrlaeppchen_echo"])
	if was != "schloss":
		p.ereignisse.schloss = Ringereignisse.S.POLIERT
		p.ereignisse._schloss_bauen()
	var weg := float(_arg.get("sauber", "0"))
	var z := RandomNumberGenerator.new()
	z.seed = 5
	for k in p.rost.ring.size():
		if z.randf() < weg:
			p.rost.liste[k].rest = 0.0
			p.rost.liste[k].arbeit = 1.0
	p.rost.stellen()
	if was == "bauch" and not _arg.has("am"): # am Ring neben einem Bauch
		for b in p.baeuche:
			if b < p.rost.ring.size() and p.rost.ring[b].x < 1.2 and p.rost.ring[b].x > -0.6:
				_arg["am"] = "%f,%f" % [rad_to_deg(p.rost.ring[b].x + 0.45), rad_to_deg(p.rost.ring[b].y)]
				_arg["zu"] = "%f,%f" % [rad_to_deg(p.rost.ring[b].x), rad_to_deg(p.rost.ring[b].y)]
	elif was == "kopfueber" and not _arg.has("am"):
		_arg["am"] = "20,180"
		_arg["zu"] = "-25,150"
	elif was in ["blank", "stern"] and not _arg.has("von"): # die Gravur liest man von vorn
		p.ereignisse.rad_war = true
		_arg["von"] = "-6.5,12.5"
		_arg["zu3"] = "0,-43,0"
	elif was == "schloss" and not _arg.has("am"):
		p.ereignisse._schloss_da()
		_arg["am"] = "%f,50" % rad_to_deg(Ringereignisse.SCHLOSS_W + 0.12)
		_arg["zu3"] = "%f,%f,%f" % [p.ereignisse._schloss_ort().x, p.ereignisse._schloss_ort().y - 0.5, p.ereignisse._schloss_ort().z]
	var von: PackedStringArray = str(_arg.get("von", "-7,11")).split(",")
	ich.ort = Vector3(float(von[0]), 0, float(von[1]))
	if ich.ring.an:
		ich.ring.loesen(Vector3.ZERO)
	ich.ort.y = welt.standhoehe(ich.ort.x, ich.ort.z)
	freiraeumen(ich.ort, 2.5)
	if _arg.has("am"):
		var a: PackedStringArray = str(_arg["am"]).split(",")
		ich.ring.haften(deg_to_rad(float(a[0])), deg_to_rad(float(a[1])), false)
	ich.werkzeug_waehlen(int(_arg.get("hand", "2")))
	if _arg.has("zu"):
		var a: PackedStringArray = str(_arg["zu"]).split(",")
		ich.blicke_zu(Piercing.punkt(Spiel.bal, deg_to_rad(float(a[0])), deg_to_rad(float(a[1]))))
	else:
		var a: PackedStringArray = str(_arg.get("zu3", "0,-46,0")).split(",")
		ich.blicke_zu(Vector3(float(a[0]), float(a[1]), float(a[2])))
	if was == "kette": # die Milben am Seil, von der Seite
		var kt := welt.schichtwelt.trichter.liste[0]
		await warte(0.5)
		ich.blicke_zu(p._kette[4].position)
		print("Bild Kette ", p._kette[4].position, " Trichter ", kt.x, " ", kt.z)
	await warte(1.0)
	match was:
		"rad": p.ereignisse._starten(Ringereignisse.E.RAD)
		"sturm": p.ereignisse._starten(Ringereignisse.E.STURM)
		"laeuten", "flug", "schlag", "stern":
			p.ereignisse.rad_war = true
			p.laeuten._beginnt()
			p.laeuten._weiter(Laeuten.P.PENDELT)
			p.laeuten.stoesse = 3 if was == "laeuten" else 4
			if was != "laeuten":
				p.laeuten._geschubst(5, 0)
			if was in ["schlag", "stern"]:
				p.laeuten.uhr = Laeuten.FLUG_S
			if was == "stern":
				await warte(0.3)
				p.laeuten.uhr = Laeuten.KLINGT_S - 2.0
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.5")).split(","):
		while vorher < float(t):
			await warte(0.05)
			vorher += 0.05
			if was == "bauch":
				ich.steuerung.saugen = true
		await knips("ring_%s_%s_%05.1f" % [was, _arg.get("name", "a"), float(t)])
	_arg = gewollt


## Milben-Festival. was=ankunft|nester|lampe|schwarm|raub|regen|kind|finger|ballade|rakete|surfen|stand|glut|garderobe|motte|tanz|mond|summen|oeffnen, abend=0..1, leer=0..1 (so viele Nester sind weg), von=x,z zu=x,z hoch=<m> zeiten=...
func szene_festival() -> void:
	var sw := welt.schichtwelt
	var f := sw.festplatz
	var was := str(_arg.get("was", "ankunft"))
	kaufen(["fanclub"] if was == "ankunft" else ["fanclub", "backgroundchor", "mottenlampe", "essensstaende", "glutkern", "feuerwerk", "crowdsurfen", "zahme_motten"])
	var lage: Dictionary = Spiel.stand.lage()
	lage["geraeumt"] = float(lage["noetig"]) * float(_arg.get("abend", "0"))
	var weg := float(_arg.get("leer", "0"))
	for k in sw.brocken.liste.size():
		if fposmod(k * 0.618, 1.0) < weg:
			sw.brocken.liste[k].rest = 0.001
	var von: PackedStringArray = str(_arg.get("von", "5,14")).split(",")
	var zu: PackedStringArray = str(_arg.get("zu", "0,-10")).split(",")
	var ziel := Vector3(float(zu[0]), welt.gelaende.hoehe(0, 0) + float(_arg.get("hoch", "3")), float(zu[1]))
	stelle(float(von[0]), float(von[1]), ziel)
	freiraeumen(Vector3(float(von[0]), 0, float(von[1])), float(_arg.get("frei", "2.5")))
	welt.ich.werkzeug_waehlen(1)
	await warte(0.6)
	var ort := Vector3(float(zu[0]), welt.gelaende.hoehe(float(zu[0]), float(zu[1])), float(zu[1]))
	var ich := welt.ich
	var lampe := was in ["lampe", "schwarm", "tanz"]
	if lampe or was == "motte":
		ich.werkzeug_waehlen(2)
	match was:
		"raub":
			for q in 70:
				var stueck := ort + Vector3(randf() * 4.0 - 2.0, 0.5 + randf(), randf() * 4.0 - 2.0)
				welt.fusselfeld.anlegen(stueck, Vector3.ZERO, Spiel.bal.flocke(15), 1.0, Color.TRANSPARENT, 0, welt.fusselfeld.kennungen_holen(1))
			await warte(1.5)
			var b: Array = f.ereignisse._beute_suchen()
			f.ereignisse._starten(Festivalereignisse.E.RAUB, b[0], b[1], b[2])
		"regen": f.ereignisse._starten(Festivalereignisse.E.REGEN, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)
		"kind": f.ereignisse._starten(Festivalereignisse.E.KIND, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)
		"finger": f.ereignisse._starten(Festivalereignisse.E.FINGER, f.ereignisse._nester_suchen(), Vector3.ZERO, Vector3.ZERO)
		"ballade": f.ereignisse._starten(Festivalereignisse.E.BALLADE, PackedInt64Array(), Vector3.ZERO, Vector3.ZERO)
		"rakete": sw.rakete._los(int(_arg.get("bild", "0")))
		"glut": f.zug.glut_melden(true)
		"garderobe": f._garderobe_auf(true)
		"motte", "tanz", "mond", "summen", "oeffnen":
			f.motte._beginnt()
			if was != "motte": f.motte._weiter({"tanz": GrosseMotte.P.SITZT, "mond": GrosseMotte.P.MOND, "summen": GrosseMotte.P.SUMMEN, "oeffnen": GrosseMotte.P.OFFEN}[was])
			if was == "tanz": f.motte._kommt()
	var vorher := 0.0
	for t: String in str(_arg.get("zeiten", "1.5")).split(","):
		while vorher < float(t):
			await warte(0.05)
			vorher += 0.05
			ich.steuerung.saugen = lampe or was == "motte" and vorher > 19.0
			if was == "schwarm" and vorher > 0.5 and not ich.mottenlampe.ziele.is_empty():
				var nr: int = ich.mottenlampe.ziele[0]
				sw.brocken.arbeiten(nr, sw.brocken.voll * Spiel.bal.flocke(15) * sw.brocken.haerte * 0.03, 1.0, ort)
			if was == "surfen":
				ich.steuerung.laufen = Vector2(0, 1)
				ich.steuerung.rutschen = vorher > 0.2
		await knips("festival_%s_%s_%05.1f" % [was, _arg.get("name", "a"), float(t)])

## gemaeht=x,z,radius: dort liegt das Fell, die großen Haare sind bis auf ihre Stümpfe weg
func _bahn_maehen() -> void:
	if str(_arg.get("gemaeht", "")) == "":
		return
	var m := str(_arg["gemaeht"]).split_floats(",")
	for h in welt.haarfeld.haare:
		if Vector2(h.wurzel.x - m[0], h.wurzel.z - m[1]).length() < m[2]:
			welt.haarfeld._stoppel_setzen(h)
	welt.haarfeld.raeumen(Vector3(m[0], 0, m[1]), m[2])
	for k in 500:
		var o := Vector2.from_angle(k * 2.4) * sqrt(k / 500.0) * m[2]
		welt.flaum.maehen(Vector3(m[0] + o.x, 0, m[1] + o.y), 0.9)

## Alles Sichtbare, das diesen Shader trägt
func _mit_stoff(stoff: String) -> Array:
	return get_tree().root.find_children("*", "GeometryInstance3D", true, false).filter(func(n: GeometryInstance3D) -> bool:
		var m := n.material_override as ShaderMaterial
		return m and m.shader and n.visible and m.shader.resource_path.get_file().get_basename() == stoff)

## Bestandsaufnahme aus Spielersicht. blicke=name:x:z:zu_x:über_dem_Boden:zu_z,… frei=Halbmesser um den Spieler ohne Brocken
## anteil=0..1 so viel ist schon weggeräumt, anzeige=0 blendet die Oberfläche aus
func szene_blick() -> void:
	_bahn_maehen()
	await warte(1.5)
	var weg := float(_arg.get("anteil", "0"))
	if welt.schichtwelt and weg > 0.0:
		for k in welt.schichtwelt.brocken.liste.size():
			if fmod(k * 0.618034, 1.0) < weg:
				welt.schichtwelt.brocken.liste[k].rest = 0.001
	for b: String in str(_arg.get("blicke", "a:0:9:0:1.5:-9")).split(","):
		var t := b.split(":")
		var hier := Vector3(float(t[1]), 0, float(t[2]))
		if welt.schichtwelt:
			freiraeumen(hier, float(_arg.get("frei", "2.2")))
		var zu := Vector3(float(t[3]), 0, float(t[5]))
		zu.y = welt.gelaende.hoehe(zu.x, zu.z) + float(t[4])
		stelle(hier.x, hier.z, zu)
		if t.size() > 6: # frei schwebende Kamera, so hoch über dem Boden
			welt.ich.ort.y += float(t[6])
		await warte(float(_arg.get("warten", "0.6")))
		if str(_arg.get("anzeige", "1")) == "0":
			for n in get_child(0).get_children():
				if n is CanvasLayer:
					n.visible = false
		if _arg.has("zeit"): # Rechenzeit von genau diesem Blick, der kleinste von fünf Werten (messungen=5). Mit ohne=… dasselbe noch einmal ohne diesen Stoff
			get_viewport().disable_3d = false
			for stoff: String in [""] + Array(str(_arg.get("ohne", "")).split(",", false)):
				var weg_damit := _mit_stoff(stoff) if stoff != "" else []
				for n: GeometryInstance3D in weg_damit: n.visible = false
				for i in 2: await RenderingServer.frame_post_draw
				var kurz := 1 << 30
				for i in int(_arg.get("messungen", "5")):
					var ab := Time.get_ticks_msec()
					await RenderingServer.frame_post_draw
					kurz = mini(kurz, Time.get_ticks_msec() - ab)
				print("Bild %s%s rechnet %d ms" % [t[0], " ohne " + stoff if stoff != "" else "", kurz])
				for n: GeometryInstance3D in weg_damit: n.visible = true
			# gegen=milbenhaus: im selben Lauf abwechselnd mit alt_milbenhaus.gdshader daneben (vorher selbst hinlegen), nur so ist der Unterschied verlässlich
			for stoff: String in str(_arg.get("gegen", "")).split(",", false):
				var stoffe := Look._mat.values().filter(func(m: Variant) -> bool: return m is ShaderMaterial and m.shader.resource_path.get_file() == stoff + ".gdshader")
				for n: GeometryInstance3D in _mit_stoff(stoff):
					if not n.material_override in stoffe: stoffe.append(n.material_override)
				var neue := stoffe.map(func(m: ShaderMaterial) -> Shader: return m.shader)
				for runde in 4:
					for k in stoffe.size():
						stoffe[k].shader = neue[k] if runde % 2 == 0 else load(neue[k].resource_path.get_base_dir() + "/alt_" + stoff + ".gdshader")
					for i in 2: await RenderingServer.frame_post_draw
					var ab := Time.get_ticks_msec()
					for i in int(_arg.get("messungen", "5")): await RenderingServer.frame_post_draw
					print("Bild %s %s %s rechnet %d ms (%d Stoffe, Runde %d)" % [t[0], stoff, "neu" if runde % 2 == 0 else "alt", (Time.get_ticks_msec() - ab) / int(_arg.get("messungen", "5")), stoffe.size(), runde])
				for k in stoffe.size(): stoffe[k].shader = neue[k]
			get_viewport().disable_3d = true
			continue
		await knips("%s_%s" % [_arg.get("name", "s%d" % Spiel.stand.schicht_nr), t[0]])
		# ohne=lichtstrahl,dampf: dasselbe Bild je einmal ohne diesen Stoff, um den Verursacher eines Fehlers zu finden
		for stoff: String in str(_arg.get("ohne", "")).split(",", false):
			var weggelassen := _mit_stoff(stoff)
			for n: GeometryInstance3D in weggelassen:
				n.visible = false
				print("Bild ohne ", stoff, ": ", n.get_path(), " ", n.global_transform)
			await knips("%s_%s_ohne_%s" % [_arg.get("name", "s%d" % Spiel.stand.schicht_nr), t[0], stoff])
			for n: GeometryInstance3D in weggelassen:
				n.visible = true

## Oben auf dem Bauch: freier Standort mit von=x,z hin=x,z; gemaeht=x,z,r schneidet vorher wie von Hand einen Kreis
## kanone=1 lässt die Pfefferkanone auftauchen, wachsen=N das Lager wie nach Schicht N (Haare standen schon), hoch=0.6 eigene Kamera so hoch über der Haut, ziel=0.1, anzeige=0
func szene_bauch() -> void:
	var zahlen := func(was: String, sonst: String) -> PackedFloat64Array: return str(_arg.get(was, sonst)).split_floats(",")
	var von: PackedFloat64Array = zahlen.call("von", "-2,37")
	var hin: PackedFloat64Array = zahlen.call("hin", "-9,28")
	welt.haare_gesaugt = 1
	_bahn_maehen()
	if _arg.has("kanone"):
		kaufen(["pfefferkanone"])
		welt.kanone._erscheinen()
	if _arg.has("wachsen"):
		Spiel.stand.geschafft = int(_arg["wachsen"])
		welt.lager_wachsen()
	stelle(von[0], von[1], Vector3(hin[0], welt.gelaende.hoehe(hin[0], hin[1]) + float(_arg.get("ziel", "0.6")), hin[1]))
	if str(_arg.get("anzeige", "1")) == "0":
		for n in get_child(0).get_children():
			if n is CanvasLayer:
				n.visible = false
		welt.ich.ansicht.visible = false
	await warte(0.8)
	if _arg.has("hoch"):
		var kam := Camera3D.new()
		add_child(kam)
		kam.fov = welt.ich.kamera.fov
		kam.near = 0.02
		kam.environment = welt.ich.kamera.environment
		kam.attributes = welt.ich.kamera.attributes
		kam.look_at_from_position(Vector3(von[0], welt.gelaende.hoehe(von[0], von[1]) + float(_arg["hoch"]), von[1]), Vector3(hin[0], welt.gelaende.hoehe(hin[0], hin[1]) + float(_arg.get("ziel", "0.6")), hin[1]))
		kam.make_current()
	await knips("bauch_" + str(_arg.get("name", "1")))

## Einstellungsfenster. wo=pause|menue, seiten=0,1,2,3, rollen=Punkte nach unten, zeigen=Nummer der Zeile unter der Maus
func szene_einstellungen() -> void:
	var seite: Einstellungsseite
	if _arg.get("wo", "pause") == "menue":
		get_child(0).free()
		Spiel.laeuft = false
		var start: Node = load("res://src/oberflaeche/start.tscn").instantiate()
		add_child(start)
		await warte(1.0)
		seite = start.find_children("*", "Einstellungsseite", true, false)[0] if start.find_children("*", "Einstellungsseite", true, false) else null
		for b: Button in start.find_children("*", "Button", true, false):
			if b.text == "Einstellungen": b.pressed.emit()
	else:
		stelle(-2.0, 37.0, Vector3(-9, 1.0, 28))
		await warte(4.6)
		process_mode = Node.PROCESS_MODE_ALWAYS
		var pause: Pausenmenue = get_child(0).get("pause")
		pause.oeffnen()
		for b: Button in pause.find_children("*", "Button", true, false):
			if b.text == "Einstellungen": b.pressed.emit()
		seite = pause._einstellungen
	for s: String in str(_arg.get("seiten", "0,1,2,3")).split(","):
		for r: String in str(_arg.get("rollen", "0")).split(","):
			seite.zeigen(int(s))
			for i in 3: await get_tree().process_frame
			seite._rollen.scroll_vertical = int(r)
			for i in 3: await get_tree().process_frame
			await knips("einstellungen_%s_%s_%s" % [_arg.get("wo", "pause"), s, r])

## Alle Menüs und Anzeigen einer Schicht. was=anzeige,hinweis,pause,offen,start,wurz,umbau,basar,milben,wunsch,tafel. Mit flach=1 in Sekunden.
func szene_menues() -> void:
	var sz := get_child(0)
	var an: Anzeige = sz.get("anzeige")
	var nr := Spiel.stand.schicht_nr
	process_mode = Node.PROCESS_MODE_ALWAYS
	if nr > 1:
		welt.ich.ort = welt.schichtwelt.trichter.position + Vector3(3, 1, 0)
	await warte(4.6)
	if nr == 7 and welt.schichtwelt.brett: # Wünsche der Milben links im Bild
		Spiel.stand.stufen["auftraege"] = 1
		Spiel._werte_puffer.clear()
		await warte(2.0)
	for was: String in str(_arg.get("was", "anzeige,hinweis,pause,offen,wurz,umbau,basar,milben,wunsch,start")).split(","):
		var zu: Array[CanvasLayer] = []
		match was:
			"anzeige", "hinweis":
				if nr >= 7:
					Spiel.stand.milben = 48000.0
				if nr >= 6:
					Spiel.stand.angebote = [["zahnspange", 888.88e9, 20.0]]
					Spiel.stand.auktionen = [["medaille", 4.2e9, 31.0, 1.5], ["zinnsoldat", 1.7e9, 80.0, 1.0]]
				Spiel.stand.bestzeit[nr] = 3599.0
				await warte(0.8)
				if was == "hinweis":
					an.hinweis("Linke Maustaste halten: Die Pumpe saugt, egal wohin du schaust. V holt sie zurück.")
					await warte(0.2)
			"pause", "offen":
				var pause: Pausenmenue = sz.get("pause")
				pause.oeffnen()
				zu = [pause]
				if was == "offen":
					for b: Button in pause.find_children("*", "Button", true, false):
						if b.text == "Mit Freunden spielen": b.pressed.emit()
					Netz.freigabe.oeffnen() # mit werkzeuge/router.py daneben zeigt es auch die Internetadresse
					while Netz.freigabe.lage == Freigabe.SUCHT: await get_tree().process_frame
			"wurz", "umbau":
				Spiel.stand.nieser = maxi(Spiel.stand.nieser, 1)
				Spiel.stand.hatschi_frei = 6
				Spiel.stand.perlmutt = 5
				sz.get(was).call("oeffnen")
				zu = [sz.get(was)]
			"basar":
				(sz.get("basarkarte") as Basarkarte).oeffnen()
				zu = [sz.get("basarkarte")]
			"milben":
				(sz.get("milbenkarte") as Milbenkarte).oeffnen(welt.reitmilbe.daten(welt.ich.id))
				zu = [sz.get("milbenkarte")]
			"wunsch":
				if welt.schichtwelt and welt.schichtwelt.glueck:
					welt.schichtwelt.glueck.spruch = "Eine Reise von tausend Haaren beginnt mit einer Schere."
					welt.schichtwelt.glueck.wahl.assign(Glueckskeks.WUENSCHE.keys().slice(0, 3))
					welt.schichtwelt.glueck.wahl_uhr = Glueckskeks.WAHL_S
			"tafel":
				(sz.get("tafel") as Tafel).oeffnen()
				zu = [sz.get("tafel")]
			"start":
				sz.free()
				Spiel.laeuft = false
				add_child(load("res://src/oberflaeche/start.tscn").instantiate())
				await warte(2.5)
		await warte(0.8)
		await knips("%02d_%s" % [nr, was])
		for c in zu:
			c.call("schliessen")
		get_viewport().disable_3d = true # die Tafeln schalten die Welt beim Zuklappen wieder ein
		if was == "offen":
			Netz.trennen()
		get_tree().paused = false

## Derselbe angehaltene Augenblick in jeder Grafikstufe, dazu die Rechenzeit. stufen=4,0,1,2,3 regler=1 misst stattdessen jeden Regler einzeln
func szene_stufen() -> void:
	for t: Array in VERGLEICH[int(_arg.get("schicht", "1"))]:
		if _arg.has("nur") and not t[0] in str(_arg["nur"]).split(","): continue
		get_tree().paused = false
		stelle(t[1], t[2], t[3])
		await warte(5.0)
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_child(0).process_mode = Node.PROCESS_MODE_PAUSABLE
		get_tree().paused = true
		(get_child(0).get("anzeige") as CanvasLayer).visible = false
		if _arg.has("regler"):
			Grafik.stufe_waehlen(2)
			get_viewport().disable_3d = false
			var voll := await _stufenzeit()
			print("Bild %s Hoch %d ms" % [t[0], voll])
			for k: String in Grafik.EINZEL:
				if str(_arg["regler"]) != "1" and not k in str(_arg["regler"]).split(","): continue
				Grafik.waehlen(k, 0)
				var ms := await _stufenzeit()
				print("Bild %s %s ganz unten: %d ms, spart %d %%" % [t[0], k, ms, roundi(100.0 * (voll - ms) / voll)])
				if _arg.has("bilder"): get_viewport().get_texture().get_image().save_png("%s/regler_%s_%s.png" % [_arg["aus"], t[0], k])
				Grafik.waehlen(k, Grafik.vorgabe(k))
		else:
			for st: String in str(_arg.get("stufen", "4,0,1,2,3")).split(","):
				Grafik.stufe_waehlen(int(st))
				get_viewport().disable_3d = false
				var ms := await _stufenzeit()
				print("Bild %s %s rechnet %d ms" % [t[0], Grafik.NAMEN[int(st)], ms])
				await knips("stufe_%s_%s" % [t[0], Grafik.NAMEN[int(st)].to_lower()])
		get_viewport().disable_3d = true

func _stufenzeit() -> int:
	for i in 2: await RenderingServer.frame_post_draw
	return await _bildzeit()

## Admin-Modus: aus, an, von hoch oben, in Schicht 3, ganzer Skilltree, alle 21 Schichten mit Fragezeichen. ab=6 nur Schicht 3 und Skilltree, ab=8 nur das Fragezeichen, ab=rand den Bauchrand von oben.
func szene_admin() -> void:
	var sz := get_child(0)
	Ausgangsstand.setzen(1, 1234.0)
	stelle(2.0, 40.0, Vector3(7.5, 1.0, 30))
	await warte(4.6)
	var ganz := not _arg.has("ab")
	sz.get("pause").oeffnen()
	await warte(0.3)
	if ganz: await knips("admin_1_pause")
	sz.get("pause").zum_admin.emit()
	await warte(0.3)
	if ganz: await knips("admin_2_aus")
	Spiel.speichern_erlaubt = true # sonst verweigert der Admin-Modus, weil er nichts sichern könnte
	Admin.einschalten()
	await warte(0.3)
	if ganz: await knips("admin_3_an")
	var menue: Adminmenue = sz.get("admin")
	menue.schliessen()
	Admin.flug_setzen(true)
	if _arg.get("ab") == "rand": # läuft der Haarwald von oben gesehen weich aus?
		for o: Array in [[Vector3(4, 42, 78), Vector3(0, 0, 14)], [Vector3(-60, 48, -50), Vector3(0, 0, 60)], [Vector3(50, 25, 40), Vector3(140, -30, 60)]]:
			welt.ich.ort = o[0]
			welt.ich.blicke_zu(o[1])
			await warte(0.4)
			await knips("rand_%d" % roundi(o[0].y + o[0].x))
		return
	welt.ich.ort = Vector3(4, 42, 78)
	welt.ich.blicke_zu(Vector3(0, 0, 14))
	await warte(0.4)
	if ganz: await knips("admin_4_flug")
	Admin.anzeige_setzen(true)
	Admin.haende_setzen(true)
	await warte(0.3)
	if ganz: await knips("admin_5_ohne_anzeige")
	Admin.anzeige_setzen(false)
	Admin.haende_setzen(false)
	if ganz: return
	if int(_arg["ab"]) >= 8:
		await _admin_ueberraschung(menue)
		return
	for umbau: Callable in [Admin.skilltree_voll, Admin.zur_schicht.bind(3)]:
		umbau.call()
		while Admin.baut: # die neue Welt schaltet die 3D-Ansicht wieder ein
			get_viewport().disable_3d = true
			await get_tree().process_frame
	welt = Admin.welt()
	sz = Admin.szene
	menue = sz.get("admin")
	await warte(5.0)
	menue.oeffnen()
	await warte(0.3)
	await knips("admin_6_schicht3")
	menue.schliessen()
	sz.get("tafel").oeffnen()
	await warte(0.8)
	await knips("admin_7_skilltree")

func _admin_ueberraschung(menue: Adminmenue) -> void:
	var alle: Array[int] = []
	for nr in range(1, 22): alle.append(nr)
	menue.oeffnen()
	menue.schichten_zeigen(alle)
	(menue._schichten.get_child(-1) as Button).pressed.emit()
	await warte(0.3)
	await knips("admin_8_ueberraschung")

## Nabelwand rundum. Ohne Zusatz ein Bild je Richtung: grad=200,20 von=Abstand,Höhe hin=Höhe. Mit loch=1 steht draußen alles in
## Grün: Jeder grüne Punkt ist ein Loch, durch das man ins Freie sieht (fünf Richtungen, vom Rand bis zum Boden).
func szene_wand() -> void:
	var k := Camera3D.new()
	welt.add_child(k)
	k.current = true
	k.fov = float(_arg.get("weit", "80"))
	var name := str(_arg.get("name", "s%d" % Spiel.stand.schicht_nr))
	stelle(1.0, 6.0, Vector3(0, -30, 0))
	await warte(3.0)
	for n in get_child(0).get_children():
		if n is CanvasLayer:
			n.visible = false
	if not _arg.has("loch"):
		var von := str(_arg.get("von", "6,-6")).split_floats(",")
		for g in str(_arg.get("grad", "200")).split_floats(","):
			var hin := Vector3(sin(deg_to_rad(g)), 0, cos(deg_to_rad(g)))
			k.look_at_from_position(-hin * von[0] + Vector3.UP * von[1], hin * 19.0 + Vector3.UP * float(_arg.get("hin", "-2")))
			await knips("wand_%s_%03d" % [name, g])
		return
	var kugel := MeshInstance3D.new()
	var netz := SphereMesh.new()
	var unten := welt.gelaende.hoehe(0.0, 15.0)
	netz.radius = 60.0
	netz.height = 160.0 - 2.0 * unten # reicht auch unter den tiefsten Boden
	netz.flip_faces = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color(0, 1, 0)
	kugel.mesh = netz
	kugel.material_override = m
	welt.add_child(kugel)
	k.fov = 50.0
	var loecher := 0
	for i in 5:
		var hin := Vector3(sin(TAU * i / 5), 0, cos(TAU * i / 5))
		var y := -11.0
		while y > unten - 4.0:
			k.look_at_from_position(-hin * 2.0 + Vector3.UP * y, hin * 19.0 + Vector3.UP * y)
			get_viewport().disable_3d = false
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var b := get_viewport().get_texture().get_image()
			get_viewport().disable_3d = true
			var zahl := 0
			for p in range(b.get_width() * 6, b.get_width() * b.get_height()): # ganz oben schaut man schon über den Rand
				var c := b.get_pixel(p % b.get_width(), p / b.get_width())
				zahl += int(c.g > 0.6 and maxf(c.r, c.b) < c.g * 0.35)
			if zahl > 0:
				loecher += 1
				b.save_png("%s/loch_%s_%03d_%02d.png" % [_arg["aus"], name, i * 72, -y])
				print("Bild Loch: %d Grad, Höhe %.1f: %d grüne Punkte" % [i * 72, y, zahl])
			y -= 13.0
	print("Bild Lochsuche %s: %d Ansichten mit Löchern, Boden bei %.1f" % [name, loecher, unten])


## Nach dem Durchbruch von schicht=N: Blick vom neuen Boden an der Wand hinauf. Was von oben übrig ist, muss herunterfallen.
func szene_fall() -> void:
	var f := welt.fusselfeld
	var nr := Spiel.stand.schicht_nr
	for k in 150:
		var w := k * 2.4
		var p := Vector3(sin(w) * (15.0 + 4.0 * fmod(k * 0.618, 1.0)), 0, cos(w) * (15.0 + 4.0 * fmod(k * 0.618, 1.0)))
		p.y = welt.gelaende.hoehe(p.x, p.z) + 1.0
		f.anlegen(p, Vector3.ZERO, Spiel.bal.flocke(nr), 1.0, Color.TRANSPARENT, Tank.art_fuer(0, nr))
	await warte(3.0)
	Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
	welt.durchbruch()
	for t: String in str(_arg.get("t", "2,14")).split(","):
		await warte(float(t))
		Engine.time_scale = 1.0
		var o := Vector2(3.0, 7.0)
		stelle(o.x, o.y, Vector3(-6.0, welt.gelaende.hoehe(o.x, o.y) + 9.0, -14.0))
		await knips("fall_%s_%s" % [nr, t])

## Jedes Werkzeug einmal in die Hand: namen=schere,harke,... [vor=0.8]
func szene_werkzeugschau() -> void:
	var ich := welt.ich
	var o: PackedFloat64Array = str(_arg.get("ort", "0,0,6,-2")).split_floats(",") # Ort x,z und Blickziel x,z
	stelle(o[0], o[1], Vector3(o[2], welt.gelaende.hoehe(o[0], o[1]) + float(_arg.get("blick", "1.2")), o[3]))
	await warte(0.4)
	ich.ansicht.visible = true
	for n in str(_arg["namen"]).split(","):
		ich.werkzeug = n
		ich.ansicht._zeigen(n)
		await warte(float(_arg.get("vor", "0.9")))
		await knips("%s%s" % [_arg.get("vorsatz", ""), n])

## Alle Fundstücke einer Schicht nebeneinander vor der Kamera: von=2 bis=10
func szene_fundschau() -> void:
	var ich := welt.ich
	var o: PackedFloat64Array = str(_arg.get("ort", "0,0,6,-2")).split_floats(",")
	stelle(o[0], o[1], Vector3(o[2], welt.gelaende.hoehe(o[0], o[1]) + 1.2, o[3]))
	ich.ansicht.visible = false # nur für die Fundstücke
	await warte(0.4)
	for nr in range(int(_arg.get("von", "2")), int(_arg.get("bis", "10")) + 1):
		var da: Array[Node] = []
		for k in (Fundstuecke.ARTEN[nr] as Array).size():
			var f := Fundstuecke.new()
			f.welt = welt
			welt.add_child(f)
			f.set_process(false)
			f.legen(Fundstuecke.ARTEN[nr][k][0], 3.0, 7.0)
			var kb := get_viewport().get_camera_3d().global_transform
			f._bild.global_position = kb * Vector3(-1.75 + 1.75 * (k % 3), 0.75 - 1.35 * (k / 3), -4.2)
			f._bild.global_basis = Basis(Vector3.UP, kb.basis.get_euler().y + float(_arg.get("dreh", "0.35"))).scaled(f._bild.global_basis.get_scale())
			for l in f.find_children("*", "Light3D", true, false):
				(l as Light3D).visible = false
			da.append(f)
		await warte(0.15)
		await knips("funde_%d" % nr)
		for f in da:
			f.queue_free()


## Blick von oben in den Trichter der Fusselmühle
func szene_muehlentrichter() -> void:
	var m: Vector3 = welt.muehle.ruhe + Vector3.UP * Muehle.HOEHE
	stelle(3.0, 35.0, m)
	welt.ich.ansicht.visible = false
	var kam := Camera3D.new()
	welt.add_child(kam)
	kam.fov = 50.0
	kam.global_position = m + Vector3(float(_arg.get("kx", "4.5")), float(_arg.get("ky", "4.5")), float(_arg.get("kz", "6.5")))
	kam.look_at(m + Vector3.UP * float(_arg.get("zy", "-0.8")))
	kam.current = true
	await warte(0.6)
	await knips("muehlentrichter")
