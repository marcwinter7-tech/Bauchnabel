class_name Schichtwelt
extends Node3D
## Alles, was ab Schicht 2 im offenen Nabel passiert: Masse, Decke, Brocken, Trichter, Knoten, Funde, Ereignisse.
## Welche Schicht das ist, bestimmen Thema (Aussehen) und balancing.json (Mengen). Der Gastgeber entscheidet.

const MASSE_ABGLEICH_S := 20.0
const FINGER_AB := 0.45
const FINGER_NOCHMAL := 0.75           # Nachwirkung "Kribbeln": dann kratzt er ein zweites Mal
const RESERVE := 1.15
const FELS_RAUM := 0.5            # Anteil der Schicht, der erst mit den Felsen verschwindet

var welt: Welt
var thema: Thema
var masse: Masse
var bild := MasseBild.new()
var decke := Decke.new()
var brocken := Brocken.new()
var trichter := Fangtrichter.new()
var funde := Fundstuecke.new()
var brause := Sprengbrause.new()
var knoten: Knoten                # Ende von Schicht 2
var finger: Finger                # Ereignis von Schicht 2
var chip: Chipboden               # Ende von Schicht 3
var kekse: Keksregen              # Ereignis von Schicht 3
var see: Schlammsee               # Schicht 4
var regen: Schweissregen          # Ereignis von Schicht 4
var stoepsel: Stoepsel            # Ende von Schicht 4
var hoehle: Hoehle                # Schicht 5
var blase: Riesenblase            # Ende von Schicht 5
var murmel: Riesenmurmel          # Ende von Schicht 6
var raum := Nabelraum.new()
var armee: Milbenarmee               # ab Schicht 10: stürmt, wenn jemand die Fahne schwenkt
var glocken: Hochzeitsglocken        # ab Schicht 10 über dem ersten Trichter
var stuerme: Stuerme                  # ab Schicht 10: Wirbel aus dem Glas
var nest: Urfusselnest                    # Schicht 10
var ringe := Feuerring.new()
var glueck := Glueckskeks.new()
var schlitten := Schlitten.new()
var pumpen := Tauchpumpe.new()
var boot := Boot.new()
var mobil := Saugmobil.new()
var kugel := Ueberraschung.new()
var bahnen := Eisbahn.new()
var rutschen := Schleimrutsche.new()
var roadies := Roadies.new()
var nebel := Buehnennebel.new()
var stadt: Stadt                  # Schicht 7
var ereignisse: Stadtereignisse
var fest: Strassenfest            # Ende von Schicht 7
var haarspray: Haarspraywald     # Schicht 11
var moor: Moor                    # Schicht 12
var piercing: Piercingring        # Schicht 13
var graben: Graben                # Schicht 14
var band: Trichterband             # Trommlermilben und Backgroundchor, ab Schicht 14 überall
var druck: Druckwelle             # Basskanone und Umbau Donnerwolke, ab Schicht 14 überall
var wolken: Wolkenwolle            # Schicht 19
var zimmer: Zimmer                # Schicht 17
var beutelwerk: Beutelwerk        # ab Schicht 17: alle Teebeutel, die draußen hängen
var festplatz: Festplatz          # Schicht 15
var rakete := Feuerwerk.new()
var stand := Essensstand.new()
var brett: Brett                  # Wünsche der Milben
var schlote: Schlote              # Schicht 8: Schlote, Wind und Gaswolken
var gas: Gas                      # Ballons, Funken, Knalle
var laeufer: Laufsauger
var bohnen: Bohnenkanone
var blasen: Gasblasen             # Umbau Blubberbombe, in jeder Schicht
var orgel: Orgel                  # Ende von Schicht 8
var licht: Lichtwerk                  # Schicht 9: Laserpointer, Strahlen, Spiegel
var kathedrale: Kathedrale            # Licht, Klang und Ereignisse ringsum
var schnitt: Regenbogenschnitt        # Ende von Schicht 9
var muehlen := Salzmuehlen.new()      # Lichtmühle, Spieluhr und Niesklappe am Trichter, in jeder Schicht
var schwarm: Schwarm              # Schicht 6
var gross: Grossfund              # Uhr, Ritter, Kreisel und der Schatz der Karte
var karte: Schatzkarte
var trommel := Bauchtrommel.new()
var maus: Aufziehmaus             # Ereignisse von Schicht 6
var tasche: Hosentasche
var birne: Abrissbirne            # Greifstrahl
var werk := Muenzwerk.new()       # Prägestempel und Uhrfeder am Trichter, Geldregen

var _abgleich := 0.0
var _magen := 240.0
var _schweiss := 300.0            # bis zum nächsten Schweißregen
var _muerbe := 1.0

func aufbauen(w: Welt, nr: int) -> void:
	welt = w
	thema = Thema.fuer(nr)
	var g := w.gelaende
	var d: Dictionary = Spiel.stand.lagen[nr]["welt"]
	var l := Spiel.bal.schicht(nr)
	var lage: Dictionary = Spiel.stand.lagen[nr]
	var koop := Spiel.bal.koop_menge(int(lage["spieler"]))
	var menge := koop * float(lage.get("menge", 1.0)) # nach einem Nieser liegt in alten Schichten nur ein Rest
	var festes := koop * float(lage.get("fest", 1.0))
	# Lose liegt nur so viel, dass man für den Durchbruch auch große Brocken lösen muss (Anteil "fest_anteil")
	var lose := float(l["masse"]) / Spiel.bal.flocke(nr) * (1.0 - float(l["fest_anteil"])) * RESERVE
	Masse.rand = thema.rand
	if thema.kaugummi:
		brocken = Klumpen.new()
	elif thema.fundgrube:
		brocken = Geruempel.new()
	elif thema.lack:
		brocken = Stachelwald.new()
	elif thema.moor:
		brocken = Moorklumpen.new()
	elif thema.rost:
		brocken = Rostplatten.new()
	elif thema.boxen:
		brocken = Boxentuerme.new()
	elif thema.himmel:
		brocken = Gewitterberge.new()
	elif thema.zimmer:
		brocken = Moebel.new()
	elif thema.festival:
		brocken = Mottennester.new()
	elif thema.milben:
		brocken = Kruste.new()
		stadt = Stadt.new()
		Stadt.staub_stoff()
	elif thema.urnest:
		brocken = Fell.new()
	elif thema.schlote:
		brocken = Platten.new()
	elif thema.salz:
		brocken = Kristalle.new()
	masse = SeeMasse.new() if thema.schlamm else StadtMasse.new() if thema.milben else Masse.new()
	if thema.schlamm:
		(masse as SeeMasse).grund_anlegen(thema.oberflaeche, lose * menge)
	elif nr == 3:
		chip = Chipboden.new()
		var grund := Chipboden.grund_bauen()
		masse.anlegen(func(x: float, z: float) -> float: return grund[masse._punkt(x, z)], thema.oberflaeche, lose * menge)
	elif thema.milben:
		(masse as StadtMasse).stadt_anlegen(lose * menge, stadt.plan)
	elif thema.schlote:
		masse.anlegen(Thema.schlothaut, thema.oberflaeche, lose * menge)
	elif thema.salz:
		masse.anlegen(Look.salz_hoehe, thema.oberflaeche, lose * menge)
	elif thema.boxen: # die Stufe liegt knapp hinter der Kante, sonst steht vor der Bühnenwand ein Hang
		masse.anlegen(func(x: float, z: float) -> float: return Boxengraben.grund(x * 0.97, z), thema.oberflaeche, lose * menge)
	elif nr >= 5:
		masse.anlegen(thema.grund, thema.oberflaeche, lose * menge)
	else:
		masse.anlegen(g.haut, thema.oberflaeche, lose * menge)
	if nr in [3, 6]: # Die Hälfte des Raums gehört den Felsen: Er sinkt ein, wo einer herausbricht
		var fels := masse.raum() * FELS_RAUM
		masse.flocke_m3 *= 1.0 - FELS_RAUM
		brocken.m3_je_flocke = fels / (float(l["brocken"][2]["anzahl"]) * float(l["brocken"][2]["flocken"]) * 0.75 * festes)
	if d.has("masse"):
		masse.auspacken(d["masse"])
	masse.beruhigen(60)
	g.masse = masse
	bild.aufbauen(masse, thema)
	raum.name = "Raum"
	add_child(raum)
	raum.aufbauen(w, thema)
	if thema.schlamm:
		see = Schlammsee.new()
		add_child(see)
		see.aufbauen(w, masse, d.get("see", {}))
	if stadt:
		(brocken as Kruste).stadt = stadt
		add_child(stadt)
		stadt.aufbauen(w, masse, raum.lichter())
		bild.mithoerer = stadt.gekehrt
	if thema.schlote:
		schlote = Schlote.new()
		add_child(schlote)
		schlote.aufbauen(w, d.get("schlote", {}))
		bild.mithoerer = (brocken as Platten).ausgeduennt
	add_child(bild)
	add_child(decke)
	add_child(brocken)
	add_child(trichter)
	brocken.aufbauen(w, masse, thema, roundi(float(l["brocken"][2]["anzahl"]) * festes), d.get("brocken", []), d.get("adern", []))
	if stadt:
		stadt.einrichten(brocken as Kruste)
		stadt.tuer_offen.connect(w.volk.aus_der_tuer)
	decke.aufbauen(w, masse, thema)
	decke.fuellen()
	trichter.aufbauen(w, d.get("trichter", [[thema.trichter.x, thema.trichter.y]]))
	funde.welt = w
	brause.welt = w
	add_child(funde)
	add_child(brause)
	for n: Node in [ringe, glueck, schlitten, pumpen, boot, mobil, kugel, bahnen, rutschen, werk, trommel, muehlen, roadies, nebel, rakete, stand]:
		n.set("welt", w)
		n.name = (n.get_script() as Script).get_global_name()
		add_child(n)
	blasen = Gasblasen.new()
	blasen.welt = w
	blasen.name = "Gasblasen"
	add_child(blasen)
	if nr in [2, 4, 5, 6, 8, 9]:
		finger = Finger.new()
		finger.welt = w
		finger.vorbei = d.get("finger", false)
		finger.zweimal = d.get("finger_zweimal", false)
		add_child(finger)
	if nr == 2:
		knoten = Knoten.new()
		knoten.welt = w
		add_child(knoten)
		knoten.aufbauen(d.get("faeden", []))
	elif nr == 3:
		add_child(chip)
		chip.aufbauen(w, masse, d.get("chip", {}))
		kekse = Keksregen.new()
		kekse.welt = w
		add_child(kekse)
	elif nr == 4:
		stoepsel = Stoepsel.new()
		add_child(stoepsel)
		stoepsel.aufbauen(w, see, float(d.get("stoepsel", 0.0)))
		regen = Schweissregen.new()
		regen.welt = w
		add_child(regen)
		_schweiss = float(d.get("schweiss", 300.0))
	elif nr == 6:
		schwarm = Schwarm.new()
		schwarm.name = "Schwarm"
		schwarm.welt = w
		add_child(schwarm)
		(brocken as Geruempel).geoeffnet.connect(_haufen_offen)
		murmel = Riesenmurmel.new()
		add_child(murmel)
		murmel.aufbauen(w, float(d.get("murmel", 0.0)))
		gross = Grossfund.new()
		add_child(gross)
		gross.aufbauen(w, d.get("gross", {}))
		karte = Schatzkarte.new()
		add_child(karte)
		karte.aufbauen(w, d.get("karte", {}))
		maus = Aufziehmaus.new()
		tasche = Hosentasche.new()
		birne = Abrissbirne.new()
		for n: Node in [maus, tasche, birne]:
			n.set("welt", w)
			n.name = (n.get_script() as Script).get_global_name()
			add_child(n)
		maus.uhr = float(d.get("maus", maus.uhr))
		tasche.vorbei = d.get("tasche", false)
	elif nr == 5:
		hoehle = Hoehle.new()
		add_child(hoehle)
		hoehle.aufbauen(w, brocken as Klumpen, raum.lichter())
		blase = Riesenblase.new()
		add_child(blase)
		blase.aufbauen(w, float(d.get("blase", 0.0)))
	if thema.lack:
		haarspray = Haarspraywald.new()
		add_child(haarspray)
		haarspray.aufbauen(w, d.get("haarspray", {}))
	if thema.moor:
		moor = Moor.new()
		add_child(moor)
		moor.aufbauen(w, d.get("moor", {}))
	if thema.rost:
		piercing = Piercingring.new()
		add_child(piercing)
		piercing.aufbauen(w, d.get("piercing", {}))
	if thema.boxen:
		graben = Graben.new()
		add_child(graben)
		graben.aufbauen(w, d.get("graben", {}))
	if maxi(nr, Spiel.stand.tiefste) >= Graben.NR:
		band = Trichterband.new()
		band.name = "Trichterband"
		band.welt = w
		add_child(band)
		druck = Druckwelle.new()
		druck.name = "Druckwelle"
		druck.welt = w
		add_child(druck)
		druck.boxen.auspacken(d.get("monitorboxen", []))
	if thema.himmel:
		wolken = Wolkenwolle.new()
		add_child(wolken)
		wolken.aufbauen(w, d.get("wolken", {}))
	if nr >= 17:
		beutelwerk = Beutelwerk.new()
		add_child(beutelwerk)
		beutelwerk.aufbauen(w)
	if thema.zimmer:
		zimmer = Zimmer.new()
		add_child(zimmer)
		zimmer.aufbauen(w, d.get("zimmer", {}))
	if thema.festival:
		festplatz = Festplatz.new()
		add_child(festplatz)
		schwarm = festplatz.zug
		festplatz.aufbauen(w, d.get("festplatz", {}))
	if stadt:
		fest = Strassenfest.new()
		add_child(fest)
		ereignisse = Stadtereignisse.new()
		add_child(ereignisse)
		ereignisse.aufbauen(w, stadt, d.get("ereignisse", {}))
		fest.aufbauen(w, d.get("fest", {}))
		brett = Brett.new()
		brett.name = "Brett"
		add_child(brett)
		brett.aufbauen(w, d.get("brett", {}))
	if thema.nr >= 10:
		stuerme = Stuerme.new()
		stuerme.name = "Stuerme"
		add_child(stuerme)
		stuerme.aufbauen(w)
		armee = Milbenarmee.new()
		armee.name = "Milbenarmee"
		add_child(armee)
		armee.welt = w
		glocken = Hochzeitsglocken.new()
		glocken.name = "Hochzeitsglocken"
		add_child(glocken)
		glocken.aufbauen(w, d.get("glocken", {}))
	if thema.urnest:
		nest = Urfusselnest.new()
		nest.name = "Urfusselnest"
		add_child(nest)
		nest.aufbauen(w, brocken as Fell, d.get("nest", {}))
		var strahl := Krustenstrahl.new()
		add_child(strahl)
		strahl.aufbauen(w)
	if schlote:
		gas = Gas.new()
		add_child(gas)
		gas.aufbauen(w, d.get("gas", {}))
		laeufer = Laufsauger.new()
		laeufer.welt = w
		laeufer.gesichert = d.get("laeufer", [])
		add_child(laeufer)
		bohnen = Bohnenkanone.new()
		add_child(bohnen)
		bohnen.aufbauen(w, d.get("bohnen", {}))
		orgel = Orgel.new()
		add_child(orgel)
		orgel.aufbauen(w, d.get("orgel", {}))
	if thema.salz:
		licht = Lichtwerk.new()
		add_child(licht)
		licht.aufbauen(w, d.get("licht", {}))
		licht.ton_gehoert.connect(muehlen.gehoert)
		kathedrale = Kathedrale.new()
		add_child(kathedrale)
		kathedrale.aufbauen(w, d.get("kathedrale", {}))
		schnitt = Regenbogenschnitt.new()
		add_child(schnitt)
		schnitt.aufbauen(w, d.get("schnitt", {}))
	trommel.wartet = float(d.get("trommel", trommel.wartet))
	kugel.auspacken(d.get("kugel", {}))
	rutschen.aufbauen(w, d.get("rutschen", []))
	boot.gesichert = d.get("boot", [])
	mobil.gesichert = d.get("mobil", [])
	_magen = float(d.get("magen", 200.0))

func packen() -> Dictionary:
	var m := masse.packen()
	var feld := welt.fusselfeld
	var lose := []
	for i in Fusselfeld.MAX:
		if feld._z[i] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.ROLLT, Fusselfeld.Z.SCHWARM] and Tank.schicht_von(feld._art[i]) == thema.nr:
			var o := feld._ort[i]
			lose.append([snappedf(o.x, 0.1), snappedf(o.y, 0.1), snappedf(o.z, 0.1), feld._menge[i], feld._wert[i], feld._art[i], feld._farbe[i].to_html(false)])
	if thema.salz:
		lose.append_array((brocken as Kristalle).fallendes())
	var d := {"masse": m, "lose": lose, "brocken": brocken.packen(), "trichter": trichter.packen(), "magen": _magen, "adern": brocken.adern_offen()}
	d["boot"] = boot.packen()
	d["mobil"] = mobil.packen()
	d["kugel"] = kugel.packen()
	d["rutschen"] = rutschen.packen()
	d["trommel"] = trommel.packen()
	if knoten:
		d["faeden"] = knoten.packen()
	if finger:
		d["finger"] = finger.vorbei
		d["finger_zweimal"] = finger.zweimal
	if regen:
		d["schweiss"] = snappedf(_schweiss, 1.0)
	if chip:
		d["chip"] = chip.packen()
	if blase:
		d["blase"] = snappedf(blase.stand, 0.01)
	if murmel:
		d["murmel"] = murmel.packen()
		d["gross"] = gross.packen()
		d["karte"] = karte.packen()
		d["maus"] = snappedf(maus.uhr, 1.0)
		d["tasche"] = tasche.vorbei
	if stadt:
		d["ereignisse"] = ereignisse.packen()
		d["fest"] = fest.packen()
		d["brett"] = brett.packen()
	if nest:
		d["nest"] = nest.packen()
	if welt.finale.bild > 0:
		d["finale"] = welt.finale.packen()
	if glocken:
		d["glocken"] = glocken.packen()
	if schlote:
		d["schlote"] = schlote.packen()
		d["gas"] = gas.packen()
		d["laeufer"] = laeufer.packen()
		d["bohnen"] = bohnen.packen()
		d["orgel"] = orgel.packen()
	if licht:
		d["licht"] = licht.packen()
		d["kathedrale"] = kathedrale.packen()
		d["schnitt"] = schnitt.packen()
	if haarspray:
		d["haarspray"] = haarspray.packen()
	if moor:
		d["moor"] = moor.packen()
	if piercing:
		d["piercing"] = piercing.packen()
	if graben:
		d["graben"] = graben.packen()
	if druck:
		d["monitorboxen"] = druck.boxen.packen()
	if wolken:
		d["wolken"] = wolken.packen()
	if zimmer:
		d["zimmer"] = zimmer.packen()
	if festplatz:
		d["festplatz"] = festplatz.packen()
	if see:
		d["see"] = see.packen()
		d["stoepsel"] = floorf(stoepsel.arbeit)
	return d

## Woher der Sog dieses Spielers kommt, wenn nicht aus dem Sauger in der Hand. Leer = aus der Hand
func sogquelle(id: int) -> Dictionary:
	if mobil.da and mobil.sitze[0] == id:
		var r := mobil.ruessel()
		r["weite"] = Spiel.wert("saug_reichweite") * Saugmobil.RUESSEL_WEIT
		r["cos"] = cos(deg_to_rad(float(Schlamm.zahlen(Spiel.bal)["saugmobil"]["saug_winkel_grad"])))
		return r
	if laeufer and laeufer.da and laeufer.sitze.has(id):
		return laeufer.quelle(id)
	if pumpen.bereit(id):
		return {"ort": pumpen.quelle(id), "richtung": Vector3.UP, "weite": Tauchpumpe.SOG, "cos": -1.0}
	return beutelwerk.quelle(id) if beutelwerk else {}

## Beim Orgelakkord gehen Korken und Zündschnur vor: Dann steigt E nirgends ein.
func e_vergeben(p: Vector3) -> bool:
	if licht and (licht.staender_nah(p) or schnitt.kino() or schnitt.phase == Regenbogenschnitt.P.SPIEGEL and schnitt.nah(p) >= 0):
		return true
	if muehlen.nah(p):
		return true
	return orgel != null and orgel.laeuft() and (orgel.kino() or orgel.traegt(welt.ich.id) >= 0 or orgel.nah(p))

## Das Fahrzeug, in das man von hier aus einsteigen kann
func fahrzeug_nah(p: Vector3) -> Fahrzeug:
	if e_vergeben(p):
		return null
	for f: Fahrzeug in [laeufer, boot, mobil]:
		if f and f.nah(p):
			return f
	return null

## Der große Moment am Ende einer Schicht trägt nur die Leute, nicht ihre Fahrzeuge.
func alle_absteigen() -> void:
	var ich := welt.ich
	for f: Fahrzeug in [laeufer, boot, mobil]:
		if f:
			f.raus(ich.id)
	schlitten._raus(ich.id, Vector3.ZERO)
	trichter.fahrt.erase(ich.id)
	if welt.seilbahn.faehrt >= 0:
		welt.seilbahn.aussteigen()
	if welt.reitmilbe.reitet:
		welt.reitmilbe.absteigen(false)
	welt.lianen.an = -1
	ich.sitzt = false

## Steht man am Trichter und der Laufsauger ist weit weg, kann man ihn rufen.
func laeufer_rufbar() -> bool:
	if laeufer == null or welt.ich.sitzt or not laeufer.da:
		return false
	var nr := trichter.in_der_naehe(welt.ich.ort)
	if nr < 0:
		return false
	var t: Variant = trichter.liste[nr]
	return laeufer.rufbar(Vector3(t.x, 0, t.z))

## Was mitten im Nabel im Weg steht.
func hindernis_weg(p: Vector3, r: float, haufen := true) -> Vector3:
	if knoten:
		p = knoten.hindernis_weg(p, r)
	if haufen or hoehle or stadt or thema.salz or haarspray or graben or wolken or zimmer: # Klumpen hängen im Weg, liegende Haufen besteigt man
		p = brocken.hindernis_weg(p, r)
	p = trommel.hindernis_weg(trichter.hindernis_weg(p, r), r)
	if nest:
		p = nest.hindernis_weg(p, r)
	p = muehlen.hindernis_weg(p, r)
	if schnitt:
		p = schnitt.hindernis_weg(p, r)
	if schlote:
		p = schlote.hindernis_weg(p, r)
		if bohnen: # beim Aufbauen fragt schon jemand, bevor alles steht
			p = bohnen.hindernis_weg(p, r)
	if murmel:
		p = tasche.hindernis_weg(gross.hindernis_weg(murmel.hindernis_weg(p, r), r), r)
	if haarspray:
		p = haarspray.tolle.hindernis_weg(p, r)
	if piercing:
		p = Ringlauf.hindernis_weg(p, r)
	if graben:
		p = graben.hindernis_weg(p, r)
	if druck:
		p = band.hindernis_weg(druck.boxen.hindernis_weg(p, r), r)
	if zimmer:
		p = zimmer.hindernis_weg(p, r)
	if festplatz:
		p = festplatz.hindernis_weg(p, r)
	p = stand.hindernis_weg(p, r)
	return see.ente.hindernis_weg(p) if see else p

## Nach dem Laden: was lose herumlag, liegt wieder da. Mitspieler bekommen es vom Gastgeber.
func lose_zurueck() -> void:
	if not Spiel.bin_gastgeber():
		return
	for a: Array in Spiel.stand.lagen[thema.nr]["welt"].get("lose", []):
		if a.size() == 3: # alte Stände kannten nur die Menge
			masse.schuetten(a[0], a[1], a[2], 6.0)
			continue
		var p := Vector3(a[0], maxf(a[1], welt.gelaende.hoehe(a[0], a[2]) + 0.2), a[2])
		welt.fusselfeld.anlegen(p, Vector3.ZERO, a[3], a[4], Color(str(a[6])), int(a[5]))

func _process(dt: float) -> void:
	if not Spiel.laeuft or not Spiel.bin_gastgeber() or Spiel.stand.unten_offen():
		return
	_abgleich += dt
	if Netz.verbunden and _abgleich > MASSE_ABGLEICH_S:
		_abgleich = 0.0
		_masse_setzen.rpc(masse.packen())
		_lose_abgleichen.rpc(welt.fusselfeld.liegende_kennungen())
	var m := Kaeufe.muerbe(Spiel.bal, Spiel.stand)
	if m > _muerbe * 1.9:
		_muerbe = m
		_muerbe_werden.rpc(m, randi())
	elif m <= 1.0:
		_muerbe = 1.0
	# mit "Hungriger Bauch" knurrt er öfter
	_magen -= dt * (1.4 if Spiel.stand.stufen.has("hungriger_bauch") else 1.0)
	if regen and not welt.kitzel.lacht() and not finger.laeuft():
		_schweiss -= dt
		if _schweiss <= 0.0:
			_schweiss = Schweissregen.ALLE_S
			_schwitzen.rpc()
	if _magen <= 0.0 and ruhig() and not trommel.laeuft():
		_magen = randf_range(240.0, 360.0)
		if kekse:
			var n := 40
			_mampfen.rpc(randi(), n, welt.fusselfeld.kennungen_holen(n))
		elif hoehle and randf() < 0.55:
			_bruno_kaut.rpc()
		else:
			_magenknurren.rpc(randi())
	if finger and finger.vorbei and not finger.zweimal and not finger.laeuft() and Nachwirkung.hat(Spiel.stand, "kribbeln") and Spiel.stand.anteil(Spiel.bal) > FINGER_NOCHMAL:
		finger.zweimal = true
		finger.vorbei = false
	if finger and not finger.vorbei and Spiel.stand.anteil(Spiel.bal) > FINGER_AB and not (regen and regen.laeuft()) and not welt.kitzel.lacht() and not welt.nacht.laeuft():
		_finger.rpc()

## Gerade kein anderes Ereignis: Es kommt nie zweierlei zugleich.
func ruhig() -> bool:
	return not (welt.nacht.laeuft() or finger and finger.laeuft() or regen and regen.laeuft() or maus and maus.da or tasche and tasche.laeuft() or ereignisse and ereignisse.laeuft() or fest and fest.laeuft() or schlote and schlote.laeuft() or orgel and orgel.laeuft() or kathedrale and kathedrale.laeuft() or schnitt and schnitt.laeuft() or haarspray and haarspray.laeuft() or moor and moor.laeuft() or piercing and piercing.laeuft() or graben and graben.laeuft() or wolken and wolken.laeuft() or festplatz and festplatz.laeuft() or welt.takt.droppt() or nest and nest.beschaeftigt() or zimmer and zimmer.laeuft())

## Die Bauchtrommel hat ihn geweckt. Das nächste Knurren von selbst rückt etwas weg.
func knurren_ausloesen() -> void:
	_magen = maxf(_magen, 90.0)
	_magenknurren.rpc(randi(), true)

## Ein paar Teile spritzen um diese Stelle herum hoch
func spritzen(o: Vector3, n: int, basis: int, saat: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for k in n:
		var a := z.randf() * TAU
		var v := Vector3(sin(a) * z.randf_range(2.0, 7.0), z.randf_range(8.0, 15.0), cos(a) * z.randf_range(2.0, 7.0))
		var menge := Spiel.bal.flocke(thema.nr) * z.randf_range(1.0, 4.0)
		welt.fusselfeld.anlegen(o + Vector3(sin(a), 0.6, cos(a)), v, menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + k)

@rpc("any_peer", "call_local", "reliable")
func splittern(o: Vector3, wucht: float) -> void:
	if not o.is_finite():
		return
	wucht = clampf(wucht, 0.0, 1.0)
	Klang.spiele("splitterschlag", o, 1.0, 0.5 + 0.5 * wucht)
	for k in 7:
		var a := k * TAU / 7.0
		var r := 0.0 if k == 0 else 3.6
		var p := o + Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + 0.6
		welt.effekte.zeigen("eisstaub", p)
	welt.fusselfeld.stossen(o, 6.0, Vector3.UP * 11.0 * wucht)

## Ein Schlag trifft viele auf einmal: Die Arbeit verteilt sich gleichmäßig. nach_s: So lange steht noch alles.
func auf_alle(ziele: Array, arbeit: float, nach_s: float) -> void:
	if ziele.is_empty():
		return
	if nach_s > 0.0:
		await get_tree().create_timer(nach_s, false).timeout
	var kraft := Lichtwerk.kraft_von(Spiel.profil)
	if hoehle:
		frieren_melden(PackedInt32Array(ziele), arbeit, kraft)
		for k: int in ziele:
			if (brocken as Klumpen).gefroren(k):
				schlag_melden(k)
		return
	for k: int in ziele:
		if licht:
			licht.arbeit_melden(k, arbeit / ziele.size())
		else:
			arbeit_melden(k, arbeit / ziele.size(), kraft / ziele.size())

## Lichtsense: Ein breiter Streifen Licht fährt über den Boden.
@rpc("any_peer", "call_local", "reliable")
func maehen(o: Vector3, hin: Vector3, wucht: float) -> void:
	if not o.is_finite() or not hin.is_finite() or hin.length_squared() < 0.5:
		return
	var s := Sensenlicht.new()
	s.welt = welt
	add_child(s)
	s.los(o, hin.normalized(), clampf(wucht, 0.0, 1.0))
	if welt._absender() != welt.ich.id:
		Klang.spiele("sense", o)
	welt.fusselfeld.stossen(o + hin * 6.0, 6.0, Vector3.UP * 5.0 * wucht)

## Nasenhaar-Peitsche: Es knallt am Ende des Haars.
@rpc("any_peer", "call_local", "reliable")
func knallen(von: Vector3, bis: Vector3) -> void:
	if von.is_finite() and bis.is_finite():
		var weg := bis - von
		Klang.spiele("peitsche_knall", von + weg.limit_length(9.0))
		for k in 4:
			var p := von + weg * (0.25 + 0.25 * k)
			p.y = maxf(p.y, welt.gelaende.hoehe(p.x, p.z) + 0.4)
			welt.effekte.zeigen("staub", p)
			welt.fusselfeld.stossen(p, 1.6, Vector3.UP * 4.0 + weg.normalized() * 3.0)
		if kathedrale:
			kathedrale.laut(von)

@rpc("authority", "call_remote", "reliable")
func _masse_setzen(t: String) -> void:
	masse.auspacken(t)

@rpc("authority", "call_remote", "reliable")
func _lose_abgleichen(l: PackedInt64Array) -> void:
	welt.fusselfeld.abgleichen(l)

# ---------- Brocken lösen ----------

func arbeit_melden(k: int, geleistet: float, kraft: float) -> void:
	geleistet *= Andenken.mal(Spiel.bal, Spiel.stand, Spiel.profil, welt.ich.werkzeug)
	geleistet *= welt.takt.arbeit_mal()
	if Spiel.bin_gastgeber():
		_haus_wunsch(k, geleistet, welt.ich)
		brocken.arbeiten(k, geleistet * brocken.werkzeug_mal(k, welt.ich.werkzeug), kraft, welt.ich.ort)
	else:
		_arbeit.rpc_id(1, k, geleistet, kraft)
	if Netz.verbunden:
		_zieht_an.rpc(k)

@rpc("any_peer", "call_remote", "reliable")
func _arbeit(k: int, geleistet: float, kraft: float) -> void:
	var s: Spieler = welt.spieler.get(multiplayer.get_remote_sender_id())
	if Spiel.bin_gastgeber() and s and k >= 0 and k < brocken.liste.size() and geleistet > 0.0 and is_finite(geleistet) and is_finite(kraft):
		geleistet = minf(geleistet, Spiel.wert("loesekraft") * 6.0)
		_haus_wunsch(k, geleistet, s)
		brocken.arbeiten(k, geleistet * brocken.werkzeug_mal(k, s.werkzeug), kraft, s.ort)

## Manche Milben wünschen sich ein bestimmtes Werkzeug
func _haus_wunsch(k: int, geleistet: float, s: Spieler) -> void:
	if brett:
		brett.haus_arbeit(k, geleistet, s.werkzeug)

@rpc("any_peer", "call_remote", "unreliable")
func _zieht_an(k: int) -> void:
	var s: Spieler = welt.spieler.get(multiplayer.get_remote_sender_id())
	if s and k >= 0 and k < brocken.liste.size():
		brocken.zieht_an(k, s.ort)

func schub_senden(k: int, flocken: float, letzter: bool, von: Vector3, hoechstens := 26) -> void:
	var mittel := 3.0 if Spiel.frei("lawinenspalter") else 12.0
	var teile := clampi(roundi(flocken * 0.45 / mittel), 1, 26 if Spiel.frei("lawinenspalter") else 12)
	if thema.schlamm: # das meiste läuft als Bach davon
		teile = clampi(roundi(flocken * 0.08), 1, 5)
	elif thema.festival: # jede Motte trägt ein Stück
		teile = clampi(roundi(flocken / 3.0), 2, mini(40, welt.fusselfeld.plaetze_frei() - 300))
	elif thema.stein: # Fels zerfällt ganz in Stücke
		teile = clampi(roundi(flocken / 4.5), 2, mini(26, welt.fusselfeld.plaetze_frei() - 300))
	teile = mini(teile, hoechstens)
	_schub.rpc(k, flocken, letzter, von, welt.fusselfeld.kennungen_holen(maxi(teile, 0)), maxi(teile, 0))

@rpc("authority", "call_local", "reliable")
func _schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	brocken.schub(k, flocken, letzter, von, basis, teile)

## Der Gastgeber meldet, wie weit ein Fels ist, damit alle dieselben Risse sehen.
@rpc("authority", "call_remote", "reliable")
func riss_melden(k: int, arbeit: float) -> void:
	brocken.liste[k].arbeit = arbeit

@rpc("authority", "call_local", "reliable")
func ader_zuenden(nr: int, k: int) -> void:
	brocken.ader_laufen(nr, k)

# ---------- Ganze Felsen schlucken (Hamsterbacken) ----------

func schlucken_melden(k: int) -> void:
	if Spiel.bin_gastgeber():
		_schlucken_pruefen(k, welt.ich.id)
	else:
		_schlucken_anfragen.rpc_id(1, k)

@rpc("any_peer", "call_remote", "reliable")
func _schlucken_anfragen(k: int) -> void:
	if Spiel.bin_gastgeber():
		_schlucken_pruefen(k, multiplayer.get_remote_sender_id())

func _schlucken_pruefen(k: int, wer: int) -> void:
	if k >= 0 and k < brocken.liste.size() and brocken.schluckbar(k):
		_geschluckt.rpc(k, wer, welt.fusselfeld.kennungen_holen(1))

@rpc("authority", "call_local", "reliable")
func _geschluckt(k: int, wer: int, kennung: int) -> void:
	brocken.verschlucken(k, wer, kennung)

# ---------- Kartoffelchip-Boden ----------

func chip_hauen(k: int, s: float) -> void:
	_chip_hauen.rpc(k, s)

@rpc("any_peer", "call_local", "reliable")
func _chip_hauen(k: int, s: float) -> void:
	if chip and k >= 0 and k < 5 and s > 0.0 and is_finite(s):
		chip.hauen(k, minf(s, Chipboden.RISS_S))

@rpc("authority", "call_local", "reliable")
func chip_bricht() -> void:
	chip.brechen()

# ---------- Kaugummihöhle ----------

func frieren_melden(ziele: PackedInt32Array, geleistet: float, kraft: float) -> void:
	if Spiel.bin_gastgeber():
		(brocken as Klumpen).frieren(ziele, geleistet, kraft)
	else:
		_frieren.rpc_id(1, ziele, geleistet, kraft)

@rpc("any_peer", "call_remote", "reliable")
func _frieren(ziele: PackedInt32Array, geleistet: float, kraft: float) -> void:
	if Spiel.bin_gastgeber() and hoehle and ziele.size() < 60 and geleistet > 0.0 and is_finite(geleistet) and is_finite(kraft):
		(brocken as Klumpen).frieren(ziele, minf(geleistet, Spiel.wert("loesekraft") * 6.0), kraft)

@rpc("authority", "call_remote", "reliable")
func frost_stand(k: int, arbeit: float, hart: float) -> void:
	if hoehle and k >= 0 and k < brocken.liste.size():
		(brocken as Klumpen).stand_setzen(k, arbeit, hart)

## Ein Schuss, Sprung oder Wurf hat Gefrorenes getroffen.
func schlag_melden(k: int) -> void:
	if Spiel.bin_gastgeber():
		(brocken as Klumpen).zerschlagen(k)
	else:
		_schlag.rpc_id(1, k)

@rpc("any_peer", "call_remote", "reliable")
func _schlag(k: int) -> void:
	if Spiel.bin_gastgeber() and hoehle:
		(brocken as Klumpen).zerschlagen(k)

@rpc("authority", "call_local", "reliable")
func klirren(ks: PackedInt32Array, wann: PackedInt32Array, basis: int, teile: int) -> void:
	(brocken as Klumpen).klirren(ks, wann, basis, teile)

@rpc("authority", "call_local", "reliable")
func klumpen_fallen(ks: PackedInt32Array) -> void:
	for k in ks:
		(brocken as Klumpen).fallen(k)

func aufpumpen_melden(k: int) -> void:
	_aufpumpen.rpc_id(1, k)

@rpc("any_peer", "call_local", "reliable")
func _aufpumpen(k: int) -> void:
	if Spiel.bin_gastgeber() and hoehle and k >= 0 and k < brocken.liste.size() and (brocken as Klumpen).aufpumpbar(k):
		klumpen_steigt.rpc(k)

@rpc("authority", "call_local", "reliable")
func klumpen_steigt(k: int) -> void:
	if hoehle:
		(brocken as Klumpen).steigen(k)

@rpc("any_peer", "call_local", "unreliable_ordered")
func blase_pusten() -> void:
	if blase:
		blase.pustet(welt._absender())

@rpc("authority", "call_remote", "unreliable_ordered")
func blase_stand(s: float) -> void:
	if blase:
		blase.stand_setzen(s)

@rpc("authority", "call_local", "reliable")
func blase_zittert() -> void:
	blase.zittern()

# ---------- Fundgrube ----------

const FEDER_WEIT := 4.5               # so nah erwischt einen die Springfeder

var _krempel_uhr := -99.0

## Ein Haufen ist ganz weg: Was darin steckte, zeigt sich bei allen.
func _haufen_offen(k: int, was: String) -> void:
	var o := brocken.ort(k)
	karte.haufen_offen(o)
	match was:
		"springfeder":
			Klang.spiele("springfeder", o)
			welt.effekte.zeigen("funken", o)
			welt.fusselfeld.stossen(o, FEDER_WEIT, Vector3.UP * 26.0)
			var weg := (welt.ich.ort - o) * Vector3(1, 0, 1)
			if weg.length() < FEDER_WEIT and not welt.ich.gebunden and not welt.ich.sitzt:
				var hoch := float(Fundgrube.zahlen(Spiel.bal)["inhalt"]["springfeder"]["wurf_m"])
				welt.ich.schleudern(weg.normalized() * 2.0 + Vector3.UP * sqrt(2.0 * Spieler.FALL * hoch))
				welt.ich.kopfstoss(Vector3(0, -3.0, 0))
				welt.hinweis.emit("Boing! Da war eine Springfeder drin.")
		"fund":
			funde.vorziehen(o.x, o.z)
		"metallkern":
			Klang.spiele("muenzlawine_klein", o)
			welt.effekte.zeigen("muenzen", o + Vector3.UP)
		"krempel":
			if Spiel.stand.spielzeit - _krempel_uhr > 70.0 and o.distance_to(welt.ich.ort) < 14.0:
				_krempel_uhr = Spiel.stand.spielzeit
				welt.hinweis.emit("Darin war: %s." % Fundgrube.KREMPEL[k % Fundgrube.KREMPEL.size()])

@rpc("authority", "call_local", "reliable")
func grossfund_legen(art: String, x: float, z: float) -> void:
	gross.legen(art, x, z)

@rpc("any_peer", "call_local", "unreliable_ordered")
func seil_haelt(k: int) -> void:
	if gross:
		gross.haelt(welt._absender(), k)

@rpc("any_peer", "call_local", "reliable")
func seil_ruck(k: int, gut: bool) -> void:
	if gross:
		gross.ruck(welt._absender(), k, gut)

@rpc("authority", "call_remote", "unreliable_ordered")
func grossfund_stand(z: float) -> void:
	if gross:
		gross.stand_setzen(z)

## Zählt wie ein seltener Fund und nimmt den Platz des nächsten normalen ein, so bleibt das Geld gleich.
@rpc("authority", "call_local", "reliable")
func grossfund_frei() -> void:
	var id := "grossfund_" + gross.art
	gross.befreien()
	if Spiel.bin_gastgeber():
		funde.ueberspringen()
		Spiel.bonus_geben(Fundstuecke.wert(float(Hauruck.zahlen(Spiel.bal)["fund_mal"])), id)

@rpc("authority", "call_local", "reliable")
func kartenteil_legen(k: int, x: float, z: float) -> void:
	karte.teil_legen(k, x, z)

@rpc("any_peer", "call_local", "reliable")
func kartenteil_nehmen(k: int) -> void:
	karte.teil_nehmen(k, welt._absender())

@rpc("authority", "call_local", "reliable")
func kreuz_setzen(x: float, z: float) -> void:
	karte.kreuz_setzen(x, z)

@rpc("any_peer", "call_local", "unreliable_ordered")
func kreuz_graben() -> void:
	karte.graben(welt._absender())

@rpc("any_peer", "call_local", "unreliable_ordered")
func murmel_schieben() -> void:
	if murmel:
		murmel.geschoben(welt._absender())

@rpc("authority", "call_remote", "unreliable_ordered")
func murmel_stand(s: float, v: float) -> void:
	if murmel:
		murmel.stand_setzen(s, v)

@rpc("authority", "call_local", "reliable")
func murmel_rastet() -> void:
	murmel.rasten()

# ---------- Schlammsee ----------

func schaum_melden(inseln: PackedInt32Array) -> void:
	_schaum.rpc(inseln)

@rpc("any_peer", "call_local", "unreliable")
func _schaum(inseln: PackedInt32Array) -> void:
	for k in inseln:
		if thema.schlamm and k >= 0 and k < brocken.liste.size():
			brocken.einschaeumen(k)

func fleck_melden(ort: Vector3) -> void:
	if ort != Vector3.INF:
		_fleck.rpc(ort)

@rpc("any_peer", "call_local", "unreliable")
func _fleck(ort: Vector3) -> void:
	if see and ort.is_finite():
		see.flecken.dazu(ort)

func welle_melden(ort: Vector3, hin: Vector3, inseln: PackedInt32Array) -> void:
	_welle.rpc(ort, hin, inseln)

@rpc("any_peer", "call_local", "reliable")
func _welle(ort: Vector3, hin: Vector3, inseln: PackedInt32Array) -> void:
	if see and ort.is_finite() and hin.is_finite():
		see.flutwelle(ort, hin, inseln)

@rpc("authority", "call_remote", "unreliable_ordered")
func brei_setzen(b: float) -> void:
	if see:
		see.masse.brei = b

@rpc("authority", "call_local", "reliable")
func insel_taucht_auf(k: int) -> void:
	brocken.auftauchen(k)

@rpc("any_peer", "call_local", "reliable")
func ente_quietscht() -> void:
	if see:
		see.ente.quietschen()

@rpc("any_peer", "call_local", "reliable")
func ente_ausraeumen() -> void:
	if Spiel.bin_gastgeber() and see and not see.ente.geleert:
		_ente_leer.rpc(welt.fusselfeld.kennungen_holen(5))

@rpc("authority", "call_local", "reliable")
func _ente_leer(basis: int) -> void:
	see.ente.ausraeumen(basis)

@rpc("any_peer", "call_local", "unreliable_ordered")
func kette_zieht() -> void:
	if stoepsel:
		stoepsel.zieht(welt._absender())

@rpc("authority", "call_local", "reliable")
func stoepsel_los() -> void:
	stoepsel.ziehen_fertig()

# ---------- Sprengbrause ----------

func brause_werfen(ort: Vector3, tempo: Vector3) -> void:
	_brause.rpc(ort, tempo)

@rpc("any_peer", "call_local", "reliable")
func _brause(ort: Vector3, tempo: Vector3) -> void:
	if Spiel.frei("sprengbrause"):
		brause.werfen(ort, tempo)

# ---------- Ereignisse ----------

## Alles gekauft und trotzdem noch nicht durch: die Schicht gibt von selbst nach.
@rpc("authority", "call_local", "reliable")
func _muerbe_werden(mal: float, saat: int) -> void:
	welt.hinweis.emit("Es knirscht im Boden: Die Schicht wird mürbe. Alles zählt %d-fach!" % roundi(mal))
	Klang.spiele_flach("geroell_klein", 0.7)
	welt.ich.wackeln(0.5)
	var z := RandomNumberGenerator.new()
	z.seed = saat
	for k in 5:
		var a := z.randf() * TAU
		var r := z.randf_range(4.0, 15.0)
		masse.lockern(sin(a) * r, cos(a) * r, 4.5, 2.0)
		welt.effekte.zeigen("staub", Vector3(sin(a) * r, masse.hoehe(sin(a) * r, cos(a) * r) + 0.5, cos(a) * r))

@rpc("authority", "call_local", "reliable")
func _magenknurren(saat: int, getrommelt := false) -> void:
	var hungrig := Spiel.stand.stufen.has("hungriger_bauch")
	if hungrig and not getrommelt:
		welt.hinweis.emit("Bruno hat Hunger. Gleich knurrt es …")
		welt.vorwarnung = 10.0
		await get_tree().create_timer(10.0, false).timeout
	welt.knurren(8.0)
	welt.hinweis.emit("Ein Volltreffer! Brunos Magen antwortet." if getrommelt else "Brunos Magen knurrt! Es rieselt.")
	var z := RandomNumberGenerator.new()
	z.seed = saat
	if see: # der See schwappt hin und her
		see.anstossen(Vector3(z.randf_range(-1, 1), 0, z.randf_range(-1, 1)).normalized() * 9.0)
	for k in (0 if see else 2): # zwei Hänge rutschen von selbst
		var a := z.randf() * TAU
		masse.lockern(sin(a) * 12.0, cos(a) * 12.0, 6.0, 3.0)
	Klang.spiele(thema.klang_rutsch, Vector3(0, masse.hoehe(0, 0), 0), 0.9, 0.7)
	if Spiel.bin_gastgeber():
		var n := roundi(30.0 * Spiel.wert("ereignis_menge"))
		_rieseln.rpc(n, saat, welt.fusselfeld.kennungen_holen(n))

@rpc("authority", "call_local", "reliable")
func _bruno_kaut() -> void:
	hoehle.kauen()

## Bruno isst im Schlaf: Ein Keks fällt herunter und zerspringt.
@rpc("authority", "call_local", "reliable")
func _mampfen(saat: int, n: int, basis: int) -> void:
	kekse.starten(saat, n, basis)

## Glückskeks: vierzig goldene Brocken, jeder fünfmal so viel wert
func gold_regnen() -> void:
	_rieseln.rpc(40, randi(), welt.fusselfeld.kennungen_holen(40), 4, 5.0)

@rpc("authority", "call_local", "reliable")
func _rieseln(n: int, saat: int, basis: int, form := 0, mal := 1.0) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for k in n:
		var a := z.randf() * TAU
		var r := 17.0 * sqrt(z.randf())
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		p.y = welt.gelaende.hoehe(p.x, p.z) + 7.0 + z.randf() * 14.0
		if hoehle: # rieselt von der Decke, nicht durch sie hindurch
			p.y = hoehle.decke_ueber(p.x, p.z) - 0.5 - z.randf() * 2.0
		var menge := flocke * z.randf_range(1.0, 6.0)
		welt.fusselfeld.anlegen(p, Vector3(z.randf_range(-1, 1), 0, z.randf_range(-1, 1)), menge, menge * wert * mal, thema.farbe(z), Tank.art_fuer(form, thema.nr), basis + k)

@rpc("authority", "call_local", "reliable")
func _schwitzen() -> void:
	regen.starten()

@rpc("authority", "call_local", "reliable")
func _finger() -> void:
	finger.starten()

@rpc("authority", "call_local", "reliable")
func furche(basis: int) -> void:
	finger.furche(basis)

# ---------- Überraschungskugel ----------

@rpc("authority", "call_local", "reliable")
func kugel_legen(art: String, wo: Vector3, halt: int) -> void:
	kugel.legen(art, wo, halt)

@rpc("any_peer", "call_local", "reliable")
func kugel_nehmen() -> void:
	if Spiel.bin_gastgeber() and kugel.da():
		_kugel_auf.rpc()

@rpc("authority", "call_local", "reliable")
func _kugel_auf() -> void:
	kugel.genommen()

@rpc("any_peer", "call_local", "reliable")
func eisbahn_legen(von: Vector3, gier: float) -> void:
	if von.is_finite() and is_finite(gier) and Umbau.hat(Spiel.stand, "eislawine"):
		bahnen.legen(von, gier)

@rpc("any_peer", "call_local", "reliable")
func rutsche_legen(von: Vector3, bis: Vector3) -> void:
	if Spiel.frei("schleimrutsche"):
		rutschen.legen(von, bis)

# ---------- Trichter ----------

func trichter_setzen(x: float, z: float) -> void:
	_trichter.rpc(1, x, z)

@rpc("any_peer", "call_local", "reliable")
func _trichter(nr: int, x: float, z: float) -> void:
	if nr == 1 and Spiel.wert("fangtrichter") >= 2.0 and Masse.liegt_drin(x, z):
		trichter.setzen(nr, x, z)
		Klang.spiele("trichter_stellen", Vector3(x, welt.gelaende.hoehe(x, z), z))

func fahren(nr: int) -> void:
	_fahrt.rpc(nr)

@rpc("any_peer", "call_local", "reliable")
func _fahrt(nr: int) -> void:
	var s: Spieler = welt.spieler.get(welt._absender())
	if s and nr >= 0 and nr < trichter.liste.size():
		trichter.einsteigen(s, nr)

# ---------- Knoten und Funde ----------

@rpc("any_peer", "call_local", "unreliable_ordered")
func faden_zieht(k: int) -> void:
	if k >= 0 and k < 3:
		knoten.zieher[k] = [welt._absender(), 0.3]

@rpc("authority", "call_local", "reliable")
func faden_los(k: int) -> void:
	knoten.los(k)

@rpc("authority", "call_local", "reliable")
func knoten_rollt() -> void:
	knoten.rollen()

@rpc("authority", "call_local", "reliable")
func fund_legen(id: String, x: float, z: float, uralt := false) -> void:
	funde.legen(id, x, z, uralt)

@rpc("authority", "call_local", "reliable")
func fund_innen(id: String, x: float, z: float, tiefe: int) -> void:
	funde.innen(id, x, z, clampi(tiefe, 2, 4))

@rpc("any_peer", "call_local", "reliable")
func fund_nehmen() -> void:
	funde.nehmen()

# ---------- Beitritt ----------

func welt_packen() -> Dictionary:
	return {"masse": masse.packen(), "decke": decke.packen(), "see": see.packen() if see else {}, "schlote": schlote.packen() if schlote else {}, "gas": gas.packen() if gas else {}, "orgel": orgel.packen() if orgel else {}, "licht": licht.packen() if licht else {}, "kathedrale": kathedrale.packen() if licht else {}, "schnitt": schnitt.packen() if licht else {}, "moor": moor.welt_packen() if moor else {}, "piercing": piercing.welt_packen() if piercing else {}, "wolken": wolken.welt_packen() if wolken else {}, "zimmer": zimmer.packen() if zimmer else {}, "festplatz": festplatz.welt_packen() if festplatz else {}, "graben": graben.welt_packen() if graben else {}, "monitorboxen": druck.boxen.welt_packen() if druck else []}

func welt_auspacken(d: Dictionary) -> void:
	masse.auspacken(d["masse"])
	masse.geaendert.clear()
	if see:
		see.masse.brei = float(d["see"]["brei"])
		see.ente.leer_zeigen(bool(d["see"].get("ente", false)))
	if schlote:
		schlote.auspacken(d["schlote"])
		gas.auspacken(d["gas"])
		orgel.auspacken(d["orgel"])
	if licht:
		licht.auspacken(d["licht"])
		kathedrale.auspacken(d["kathedrale"])
		schnitt.auspacken(d["schnitt"])
	if moor:
		moor.welt_auspacken(d["moor"])
	if piercing:
		piercing.welt_auspacken(d["piercing"])
	if graben:
		graben.welt_auspacken(d["graben"])
	if druck:
		druck.boxen.welt_auspacken(d["monitorboxen"])
	if wolken:
		wolken.welt_auspacken(d["wolken"])
	if zimmer:
		zimmer.auspacken(d["zimmer"])
	if festplatz:
		festplatz.welt_auspacken(d["festplatz"])
	bild.alles_neu()
	decke.auspacken(d["decke"])
