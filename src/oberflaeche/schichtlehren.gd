class_name Schichtlehren
extends RefCounted
## Die braunen Lehrzeilen ab Schicht 3: Jedes neue Können seiner Schicht wird einmal erklärt und verschwindet, sobald man es benutzt hat.
## Wer etwas nicht ausprobieren mag, wird nicht weiter damit behelligt. Die ersten Handgriffe stehen in grundlehren.gd.

var welt: Welt
var schon: Dictionary                   # gehört der Anzeige und kommt in den Spielstand
var _uhr: Dictionary = {}               # Satz -> so lange stand er schon da
var _geballt := false

func _init(w: Welt, gelernt: Dictionary) -> void:
	welt = w
	schon = gelernt

## Die Lehrzeile für die Schicht, in der man gerade steht. dt ist die Zeit, in der man lesen konnte.
func lehre(dt: float) -> String:
	var st := Spiel.stand
	var s := welt.ich
	if not s.im_nabel() or Spiel.ist_bereit() or st.unten_offen():
		return ""
	var liste: Array = []
	match st.schicht_nr:
		3: liste = _kruemelbruch(s)
		4: liste = _schlammsee(s)
		5: liste = _kaugummi(s)
		6: liste = _fundgrube(s)
		7: liste = _stadt(s)
		8: liste = _schlote(s)
		9: liste = _salz(s)
		10: liste = _nest(s)
	return _erste(liste, s, dt)

## Je Zeile: Kennung, hat es gerade geklappt, ist es jetzt möglich, Satz
func _erste(liste: Array, s: Spieler, dt: float) -> String:
	for d: Array in liste:
		if d[1]:
			schon[d[0]] = true
	if s.sitzt:
		return ""
	for d: Array in liste:
		var satz: String = d[3]
		if schon.has(d[0]) or not d[2] or schon.has(satz):
			continue
		_uhr[satz] = float(_uhr.get(satz, 0.0)) + dt
		if _uhr[satz] > Grundlehren.HOECHSTENS_S:
			schon[satz] = true
		return satz
	return ""

func _umbau(id: String) -> bool:
	return Umbau.hat(Spiel.stand, id)

func _kruemelbruch(s: Spieler) -> Array:
	return [
		["hammer", s.hammer.an and s.hammer.ziel >= 0, Spiel.frei("hammer"), "2 drücken: Presslufthammer nehmen, linke Maustaste halten" if s.werkzeug != "hammer" else "Auf einen Keksfelsen zielen und linke Maustaste halten"],
		["brause", s.steuerung.werfen_neu and Spiel.frei("sprengbrause"), Spiel.frei("sprengbrause"), "G drücken: Sprengbrause werfen, und dann weglaufen"],
	]

func _schlammsee(s: Spieler) -> Array:
	return [
		["schaum", s.schaum.an and s.schaum.ziel >= 0, Spiel.frei("schaum"), "2 drücken: Schaumkanone nehmen" if s.werkzeug != "schaum" else "Eine Schlamminsel einschäumen: linke Maustaste halten"],
		["pumpe", s.steuerung.pumpe_neu and Spiel.frei("pumpe"), Spiel.frei("pumpe"), "V drücken: Tauchpumpe in den Schlamm werfen"],
	]

func _kaugummi(s: Spieler) -> Array:
	var rutschen := welt.schichtwelt.rutschen
	return [
		["frost", s.frost.an and s.frost.gemerkt > 0.3, Spiel.frei("frost"), "2 drücken: Frostsprüher nehmen" if s.werkzeug != "frost" else "Einen Klumpen einfrieren: linke Maustaste halten"],
		["wurf", s.steuerung.schiessen and s.werkzeug == "frost", s.werkzeug == "frost" and s.frost.klumpen() != null and s.frost.glas_im_blick(s.frost.klumpen()) >= 0, "Voll gefroren! Rechte Maustaste: Eiswürfel hinschnippen"],
		["umbau", s.lawine.an, not Spiel.stand.umbauten.is_empty(), "5 drücken: Eislawine nehmen" if not s.werkzeug in Umbau.GEBAUT else "Linke Maustaste halten: Schaum, der sofort gefriert. Danach auf der Eisbahn rutschen"],
		["spuelung", s.steuerung.blasen and Spiel.frei("rueckspuelung"), Spiel.frei("rueckspuelung"), "C halten: in einen weichen Klumpen pusten, bis er aufsteigt"],
		["rutsche", rutschen != null and not rutschen.liste.is_empty(), Spiel.frei("schleimrutsche"), "Umschalt und T: Schleimrutsche dorthin spannen, wo du hinschaust"],
		["klettern", s.kleben.haelt, float(Spiel.stand.lage()["zeit"]) > 60.0, "Umschalt halten: an Fäden und Klumpen kleben und klettern"],
	]

func _fundgrube(s: Spieler) -> Array:
	var art := s.magnet.art()
	return [
		["magnet", s.magnet.an and s.magnet.ziel >= 0, Spiel.frei("magnet"), "Auf einen Haufen zielen und linke Maustaste halten: Das Metall steht auf und fliegt heraus" if s.werkzeug == "magnet" else "2 drücken: Magnet nehmen"],
		["roentgen", s.steuerung.brille_neu, Spiel.frei("roentgen"), "X drücken: Röntgenbrille aufsetzen. Sterne sind Funde"],
		["haken", s.steuerung.haken, Spiel.frei("haken"), "Y halten: Angelhaken schießen und hinfliegen"],
		["greifstrahl", s.magnet.an and art == "greifstrahl", Spiel.frei("greifstrahl") and art == "greifstrahl", "Neu am Magneten: linke Maustaste halten und das Riesending in die Haufen schwingen"],
		["magnetsturm", s.magnet.stuermt(), Spiel.frei("magnetsturm") and art == "magnetsturm", "Neu am Magneten: linke Maustaste halten und mitten durch die Haufen laufen"],
		["schwungspeicher", s.steuerung.feder_neu, Spiel.frei("schwungspeicher") and Spiel.stand.feder > 0.0, "B drücken: Die Uhrfeder am Trichter zahlt ihr Gespartes sofort aus"],
		["deorakete", s.rakete.an, Spiel.frei("deorakete"), "In der Luft Umschalt halten: Deo-Rakete"],
		["bauchtrommel", welt.schichtwelt.trommel.laeuft(), Spiel.frei("bauchtrommel"), "Neben dem Trichter steht die Bauchtrommel: E drücken, wenn sie leuchtet"],
		["splitterschlag", s.splitter.laedt(), _umbau("splitterschlag"), "Linke Maustaste halten, bis er voll geladen ist: Alles im Umkreis zerspringt" if s.werkzeug == "splitterschlag" else "5 drücken: Splitterschlag nehmen"],
	]

func _stadt(s: Spieler) -> Array:
	return [
		["milben", s.pfeife.benutzt, Spiel.frei("milben"), "6 drücken: Milbenpfeife nehmen" if s.werkzeug != "pfeife" else "Auf ein verschüttetes Haus zeigen und linke Maustaste tippen: Alle Milben laufen hin"],
		["mineure", s.mineure.benutzt, Spiel.frei("mineure") and _umbau("milben_mineure"), "5 drücken: Milben-Mineure nehmen" if s.werkzeug != "milben_mineure" else "Auf eine Kruste zeigen und linke Maustaste drücken: Sie tragen die Ladung hin"],
		["reitmilbe", welt.reitmilbe.geritten_m > 5.0, Spiel.frei("reitmilbe"), "N drücken: Reitmilbe rufen, noch einmal N: aufsteigen"],
	]

func _schlote(s: Spieler) -> Array:
	var sw := welt.schichtwelt
	return [
		["gasballon", s.ballon.gefuellt_s > 2.0 and s.ballon.ladung <= 0.0, Spiel.frei("gasballon"), "2 drücken: Gasballon nehmen" if s.werkzeug != "gasballon" else "Auf einen puffenden Schlot oder eine Gaswolke zielen und linke Maustaste halten" if s.ballon.ladung <= 0.0 else "Loslassen: Er treibt mit dem Wind. Die Bänder zeigen, wohin"],
		["zuender", sw.gas.ketten.size() > 0, Spiel.frei("zuender") and s.werkzeug in ["gasballon", "zuender"], "Rechte Maustaste: Ballon über einer Kruste absetzen" if sw.gas.an_der_schnur(s.id) else "Rechte Maustaste: Funken auf den Ballon werfen" if not sw.gas.eigene(s.id).is_empty() else "Erst einen Ballon füllen, dann kommt der Funke"],
		["schlotsurfen", sw.schlote.luftzeit > 2.0, Spiel.frei("schlotsurfen"), "Auf einen Schlot klettern und beim Puff Leertaste drücken"],
		["laufsauger", s.sitzt, Spiel.frei("laufsauger"), "Am Trichter steht der Laufsauger. E: hinaufklettern"],
		["bohnenkanone", sw.bohnen.schuesse > 0, Spiel.frei("bohnenkanone"), "Am Trichter steht die Bohnenkanone. E: Bruno eine Bohne in den Mund schießen"],
		["blubberbombe", s.blubber.laedt(), _umbau("blubberbombe"), "Linke Maustaste halten, bis sie voll ist: zwölf Seifenblasen voller Gas" if s.werkzeug == "blubberbombe" else "5 drücken: Blubberbombe nehmen"],
	]

func _salz(s: Spieler) -> Array:
	var licht := welt.schichtwelt.licht
	return [
		["laser", s.laser.geleuchtet_s > 4.0, Spiel.frei("laser"), "2 drücken: Laserpointer nehmen" if s.werkzeug != "laserpointer" else "Linke Maustaste halten und auf einen Kristall leuchten"],
		["spiegel", s.handspiegel.gedreht_s > 1.5, Spiel.frei("spiegel"), "Noch einmal 2 drücken: Taschenspiegel nehmen" if s.werkzeug == "laserpointer" else "Zweimal 2 drücken: Taschenspiegel nehmen" if s.werkzeug != "taschenspiegel" else "Linke Maustaste setzt einen Spiegel. Gedrückt halten und schauen dreht ihn"],
		["staender", s.laser.abgestellt > 0, Spiel.frei("laser") and schon.has("spiegel"), "E mit dem Laserpointer in der Hand: auf den Ständer stellen. Er leuchtet weiter, mit halber Kraft"],
		["kristallsegel", s.segel.luft_s > 1.5, Spiel.frei("kristallsegel"), "In der Luft Leertaste halten: Das Kristallsegel trägt dich"],
		["glaston", licht.klingt.count(1) > 0, Spiel.frei("glaston"), "Drei Kristalle derselben Farbe kurz nacheinander anstoßen oder beschießen"],
		["lichtsense", s.sense.gemaeht > 0, _umbau("lichtsense"), "Linke Maustaste halten, bis die Sense voll ist: Sie mäht alles vor dir ab" if s.werkzeug == "lichtsense" else "5 drücken: Lichtsense nehmen"],
	]

func _nest(s: Spieler) -> Array:
	var sw := welt.schichtwelt
	var wirbelt := sw.stuerme.eigener(s.id) != null
	_geballt = _geballt or s.saugen.ladung > 0.8
	return [
		["wirbelsturm", wirbelt and s.steuerung.saugen, Spiel.frei("wirbelsturm"), "2 drücken: Wirbelsturm im Glas nehmen" if not s.werkzeug in ["wirbelglas", "schatztornado"] else "Linke Maustaste halten: Er folgt deinem Blick. Führ ihn über den Trichter!" if wirbelt else "Linke Maustaste halten, bis der Deckel klappert, dann loslassen"],
		["sturmritt", sw.stuerme.reitet(), Spiel.frei("sturmritt"), "Lauf mitten in deinen Wirbel hinein: Du lenkst ihn von innen"],
		["hochzeitsglocken", sw.glocken.geklungen > 0 or sw.glocken.reis > 0.0, Spiel.frei("hochzeitsglocken"), "Genau in die Mitte des Trichters zielen: Jeder perfekte Schuss läutet eine Glocke"],
		["ringschlitten", s.schlitten.runden > 0.6, Spiel.frei("ringschlitten"), "Umschalt halten und im Kreis rodeln: Jede Runde macht dich schneller"],
		["ueberdruck", s.druck.geholt > 0, Spiel.frei("ueberdruck"), "Mausrad gedrückt halten: Luft anhalten, dann saugst du alles ringsum ein"],
		["milbenarmee", sw.armee.gestuermt > 0, Spiel.frei("milbenarmee"), "6 drücken: Milbenpfeife nehmen" if s.werkzeug != "pfeife" else "Rechte Maustaste halten: Fahne schwenken. Tausende stürmen los!"],
		["volle_ladung", _geballt, Spiel.frei("volle_ladung"), "Tank ganz voll saugen, dann rechte Maustaste halten: eine einzige Riesenkugel"],
	]
