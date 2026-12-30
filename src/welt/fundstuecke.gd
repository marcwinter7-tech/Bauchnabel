class_name Fundstuecke
extends Node3D
## Etwa alle zwei Minuten taucht auf der Masse ein Fundstück auf. Drüberlaufen oder ansaugen: Geld, mal wenig, mal sehr viel.

const ARTEN := {
	2: [["sockenfaden", "Sockenfaden", "sockenfaden"], ["hemdknopf", "Hemdknopf", "hemdknopf"], ["pflasterrest", "Pflasterrest", "pflaster"], ["baustein", "Bunter Baustein", "noppenstein"], ["wattestaebchen", "Wattestäbchen", "wattestaebchen"]],
	3: [["bueroklammer", "Büroklammer", "bueroklammer"], ["kaugummipapier", "Kaugummipapier", "kaugummipapier"], ["wuerfel", "Würfel", "wuerfel"], ["haarspange", "Haarspange", "haarspange"], ["spielfigur", "Spielfigur", "spielfigur"], ["muenze_alt", "Alte Münze", "muenze"]],
	5: [["papierwitz", "Kaugummipapier mit Witz", "papier"], ["milchzahn", "Milchzahn", "milchzahn"], ["automatenring", "Spielzeugring aus dem Automaten", "ring"], ["dino", "Plastikdino", "dino"], ["murmel", "Murmel", "murmel"], ["zahnspange", "Brunos Zahnspange", "zahnspange"]],
	6: [["zinnsoldat", "Zinnsoldat", "zinnsoldat"], ["sechserwuerfel", "Würfel mit lauter Sechsen", "wuerfel"], ["medaille", "Medaille fürs Seepferdchen", "medaille"], ["schluessel", "Schlüssel, der nirgends passt", "schluessel"], ["kirmeskarte", "Freikarte für die Kirmes", "kirmeskarte"], ["matroschka", "Matroschka", "matroschka"]],
	9: [["salzstreuer", "Salzstreuer in Hahnform", "salzstreuer"], ["brillenglas", "Brillenglas", "brillenglas"], ["teddyauge", "Glasauge eines Teddys", "teddyauge"], ["christbaumkugel", "Christbaumkugel", "christbaumkugel"], ["schneekugel", "Schneekugel mit Brunos Haus", "schneekugel"], ["kronleuchter", "Prisma aus einem Kronleuchter", "kronleuchter"]],
	8: [["duftbaum", "Duftbaum ohne Duft", "duftbaum"], ["bohnendose", "Leere Bohnendose", "bohnendose"], ["kohleherz", "Kohle in Herzform", "kohleherz"], ["gasrechnung", "Gasrechnung von 1987", "gasrechnung"], ["troete", "Verschmorte Tröte", "troete"], ["wunderkerze", "Wunderkerze", "wunderkerze"]],
	10: [["schnuller", "Brunos Schnuller", "schnuller"], ["zahnkette", "Milchzahnkette", "zahnkette"], ["schleife", "Stück Nabelschnur mit Schleife", "schleife"], ["mammut", "Mammutfigur", "mammut"], ["kinderfoto", "Brunos erstes Kinderfoto", "kinderfoto"], ["einladung", "Einladungskarte zur Hochzeit", "einladung"]],
	4: [["badesalz", "Badesalzkugel", "badesalz"], ["schwammrest", "Schwammrest", "schwamm"], ["haargummi", "Haargummi", "haargummi"], ["entchen", "Quietscheentchen", "entchen"], ["seifenstueck", "Seifenstück mit Abdruck", "seife"], ["anker", "Büroklammer-Anker", "anker"]],
	11: [["blockfloete", "Blockflöte", "blockfloete"], ["kassette", "Kassette", "kassette"], ["plektrum", "Zerbrochenes Plektrum", "plektrum"], ["spraydeckel", "Haarspraydeckel", "spraydeckel"], ["ohrstoepsel", "Ohrstöpsel", "ohrstoepsel"], ["buehnenpass", "Bühnenpass", "buehnenpass"]],
	7: [["zeitung", "Milbenzeitung", "zeitung"], ["geige", "Geige aus einer Erdnussschale", "geige"], ["briefmarke", "Briefmarke mit der Königin", "briefmarke"], ["pokal", "Pokal im Kullern", "pokal"], ["fernrohr", "Fernrohr aus einer Nudel", "fernrohr"], ["liebesbrief", "Liebesbrief ohne Namen", "liebesbrief"]],
	13: [["nietenarmband", "Nietenarmband", "nietenarmband"], ["sicherheitsnadel", "Sicherheitsnadel", "sicherheitsnadel"], ["dietrich", "Dietrich", "dietrich"], ["saite", "Gitarrensaite", "saite"], ["lochmuenze", "Münze mit Loch", "lochmuenze"], ["ohrstecker", "Rockos erster Ohrstecker", "ohrstecker"]],
	14: [["trommelstock", "Trommelstock", "trommelstock"], ["festivalbaendchen", "Festivalbändchen", "baendchen"], ["feuerzeug", "Feuerzeug", "feuerzeug"], ["saite_kringel", "Gerissene Gitarrensaite", "saite"], ["fanstofftier", "Stofftier mit Brief: „Für Rocko!“", "stofftier"], ["luftgitarre", "Luftgitarre, ordentlich beschriftet", "luftgitarre"]],
	19: [["drachenschnur", "Drachenschnur", "drachen"], ["pilotenbrille", "Pilotenbrille", "pilotenbrille"], ["luftballon", "Verirrter Luftballon", "ballon"], ["wetterhahn", "Wetterhahn", "wetterhahn"], ["schirm", "Regenschirm von innen nach außen", "schirm_umgeklappt"], ["flaschenpost", "Flaschenpost mit einer Wolke darin", "flaschenpost"]],
	12: [["plateauschuh", "Plateauschuh", "plateauschuh"], ["mikrofon", "Mikrofon", "mikrofon"], ["discobrille", "Discobrille", "discobrille"], ["stirnband", "Stirnband", "stirnband"], ["rollschuh", "Einzelner Rollschuh", "rollschuh"], ["gaesteliste", "Gästeliste mit eurem Namen", "gaesteliste"]],
	17: [["zahnbuerste", "Brunos Zahnbürste", "zahnbuerste"], ["pantoffel", "Pantoffel, der linke", "pantoffel"], ["tuerschluessel", "Haustürschlüssel", "schluessel"], ["ringschachtel", "Leere Ringschachtel", "ringschachtel"], ["schnarchtasse", "Tasse „Bester Schnarcher“", "tasse"], ["fernbedienung", "Fernbedienung. Weit weg geht etwas an", "fernbedienung"]],
	15: [["gummistiefel", "Einzelner Gummistiefel", "gummistiefel"], ["hering", "Zelthering", "hering"], ["festivalhut", "Festivalhut", "hut"], ["grillzange", "Grillzange", "grillzange"], ["sofortbild", "Sofortbild von euch", "sofortbild"], ["stempel", "Stempel „Einlass“", "stempel"]],
}

const SIGNIERT := "autogramm_"

var welt: Welt
var liegt := ""                   # Kennung des Fundstücks, das gerade daliegt
var ort := Vector3.ZERO
var _uhr := 0.0
var _zeit := 0.0
var _bild: Node3D
var _licht: OmniLight3D
var _schein: MeshInstance3D
var uralt := false                # Urfund: einer je Schicht, zählt so viel wie der größte Glückstreffer
var _hoch := 0.0                  # hüpft gerade heraus

func _ready() -> void:
	Spiel.gekauft.connect(func(id: String, _s: int) -> void:
		if id == "urfund":
			_uhr = minf(_uhr, 4.0)) # gleich der erste
	_uhr = float(Spiel.bal.roh["funde"]["alle_s"]) * 0.6
	Spiel.fund_gemacht.connect(_gemacht)

static func name_von(id: String) -> String:
	if id == "graues_haar":
		return "Ein graues Haar"
	if signiert(id):
		return Haarspray.AUTOGRAMME[int(id.trim_prefix(SIGNIERT))][0] + ", signiert"
	if id.begins_with(Erinnerungen.VORNE):
		return Erinnerungen.LISTE[int(id.trim_prefix(Erinnerungen.VORNE))][0]
	if Hauruck.TITEL.has(id):
		return Hauruck.TITEL[id]
	if id == "russdiamant":
		return "Rußdiamant"
	for nr: int in ARTEN:
		for a: Array in ARTEN[nr]:
			if a[0] == id:
				return a[1]
	return id

## Der nächste fällige Fund liegt genau hier. Danach dauert es entsprechend länger bis zum übernächsten.
func vorziehen(x: float, z: float) -> void:
	if not Spiel.bin_gastgeber() or liegt != "":
		return
	_uhr += float(Spiel.bal.roh["funde"]["alle_s"])
	welt.schichtwelt.fund_legen.rpc(_naechster(), x, z)

## Etwas Größeres hat seinen Platz eingenommen: Der nächste normale Fund fällt aus.
func ueberspringen() -> void:
	_uhr += float(Spiel.bal.roh["funde"]["alle_s"])

## Steckt in dieser Schicht noch der uralte Fund?
func urfund_da() -> bool:
	return Spiel.frei("urfund") and Spiel.stand.lagen.has(welt.schichtwelt.thema.nr) and not Spiel.stand.lage().get("urfund", false)

func art_ziehen() -> String:
	return _art()[0]

static func signiert(id: String) -> bool:
	return id.begins_with(SIGNIERT)

## Autogrammjäger: Jeder fünfte Fund ist von Rocko signiert, der Reihe nach, damit die Geschichte stimmt.
func _naechster() -> String:
	if not Spiel.frei("autogramme"):
		return _art()[0]
	var z: Dictionary = Haarspray.zahlen(Spiel.bal)["autogramme"]
	var seit := int(Spiel.stand.rocko.get("funde_seit", 0)) + 1
	if seit < roundi(1.0 / float(z["anteil_der_funde"])):
		Spiel.stand.rocko["funde_seit"] = seit
		return _art()[0]
	Spiel.stand.rocko["funde_seit"] = 0
	return SIGNIERT + str(int(Spiel.stand.rocko.get("autogramme", 0)) % Haarspray.AUTOGRAMME.size())

func _art() -> Array:
	var nr := welt.schichtwelt.thema.nr
	var arten: Array = ARTEN[nr if ARTEN.has(nr) and (Modelle.da("funde_%d" % nr) or nr in [11, 12, 13, 15, 17, 19]) else 2]
	return arten[randi() % arten.size()]

func _process(dt: float) -> void:
	_zeit += dt
	if liegt == "":
		if Spiel.bin_gastgeber() and not Spiel.stand.unten_offen():
			_uhr -= dt
			if _uhr <= 0.0:
				_uhr = float(Spiel.bal.roh["funde"]["alle_s"])
				var a := randf() * TAU
				var r := randf_range(7.0, 15.0)
				var o := Vector2(sin(a), cos(a)) * r
				for versuch in 20: # im Boxengraben unten in der Schlucht und nicht im Turm
					if welt.schichtwelt.graben == null or Boxengraben.in_schlucht(o.x, o.y, 1.2) and not welt.schichtwelt.brocken.im_weg(Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + 0.3, o.y), 0.6):
						break
					o = Vector2(randf_range(-5.8, 5.8), randf_range(-13.5, 13.5))
				if urfund_da(): # nimmt den Platz des nächsten gewöhnlichen ein. Der erste im Nest ist Brunos Schnuller
					welt.schichtwelt.fund_legen.rpc("schnuller" if welt.schichtwelt.thema.nr == 10 else str(_art()[0]), o.x, o.y, true)
				elif welt.lichtshow.faellig():
					welt.lichtshow.ankuendigen(_naechster(), o.x, o.y)
				else:
					welt.schichtwelt.fund_legen.rpc(_naechster(), o.x, o.y)
		return
	# Steckt halb im Haufen und dreht sich langsam heraus
	_hoch = move_toward(_hoch, 0.0, dt * 4.0)
	ort.y = welt.gelaende.hoehe(ort.x, ort.z) + 0.75 + sin(minf(_hoch / 2.6, 1.0) * PI) * 1.8
	_bild.position = ort + Vector3.UP * (welt.gelaende.versatz(ort.x, ort.z) + 0.12 * sin(_zeit * 2.2))
	_bild.rotation.y += dt * 1.1
	_schein.visible = Spiel.frei("spuernase") or uralt
	if _huegel:
		_huegel.position = Vector3(ort.x, welt.gelaende.hoehe(ort.x, ort.z) + welt.gelaende.versatz(ort.x, ort.z), ort.z)
		_huegel.scale = Vector3.ONE * move_toward(_huegel.scale.x, 1.0, dt / HUEGEL_S)
	_licht.light_energy = 1.4 + 0.5 * sin(_zeit * 3.0)
	if _hoch <= 0.0 and (welt.ich.ort.distance_to(ort) < 2.4 or welt.ich.saugen.an and welt.ich.auge().distance_to(ort) < 5.0 and welt.ich.blick().dot((ort - welt.ich.auge()).normalized()) > 0.9):
		var id := liegt
		liegt = "" # nicht doppelt melden
		_bild.visible = false
		if id != "":
			_genommen = id
			welt.schichtwelt.fund_nehmen.rpc()

var _genommen := ""
var _tiefe := 1                   # der wievielte Fund ineinander (Doppelter Boden)
const INNEN_S := 0.9

## Aus dem aufgedrehten Fund springt der nächste heraus.
func innen(id: String, x: float, z: float, tiefe: int) -> void:
	legen(id, x, z)
	_tiefe = tiefe
	_hoch = 2.6
	Klang.spiele("matroschka", ort + Vector3.UP * welt.gelaende.hoehe(x, z), 1.0 + 0.15 * (tiefe - 2))
	welt.effekte.zeigen("funken", Vector3(x, welt.gelaende.hoehe(x, z) + 1.0, z))
	welt.hinweis.emit(["", "", "Doppelter Boden! Da steckt noch einer drin.", "Und noch einer!", "Schon wieder einer. Das ist der letzte."][tiefe])

func legen(id: String, x: float, z: float, alt := false) -> void:
	liegt = id
	uralt = alt
	_tiefe = 1
	_hoch = 0.0
	_genommen = ""
	ort = Vector3(x, 0, z)
	if _bild:
		_bild.queue_free()
	_bild = modell(id)
	add_child(_bild)
	if alt:
		_versteinern()
	_licht = OmniLight3D.new()
	_licht.light_color = Color("ffe08a")
	_licht.omni_range = 4.5
	_licht.position.y = 0.6
	_bild.add_child(_licht)
	_schein = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.2, 3.2)
	_schein.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.no_depth_test = true
	m.albedo_texture = Effekte._weich()
	m.albedo_color = Color(1.0, 0.8, 0.35, 0.55)
	_schein.material_override = m
	_bild.add_child(_schein)
	_huegel_bauen(x, z)
	Klang.spiele("fund", Vector3(x, welt.gelaende.hoehe(x, z), z), 0.6 if alt else 1.0)
	if alt:
		welt.hinweis.emit("Der Stein da glüht ja. Das ist gar kein Stein!")

## Uralt: größer als die anderen und mit einer Kruste aus Stein, durch die es golden schimmert.
func _versteinern() -> void:
	for n: MeshInstance3D in _bild.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.42, 0.37, 0.33, 0.62)
		m.roughness = 0.95
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color("7a4a12")
		m.emission_energy_multiplier = 0.5
		n.material_overlay = m
	(_bild.get_child(0) as Node3D).scale *= 1.7

## Schatzglanz: Glitzer sammelt sich über dem Fund zu einem funkelnden Hügel, darüber steht ein Schimmer, den man von überall sieht.
const HUEGEL_S := 6.0
var _huegel: Node3D

func _huegel_bauen(x: float, z: float) -> void:
	if _huegel:
		_huegel.queue_free()
		_huegel = null
	if not Spiel.frei("schatzglanz"):
		return
	_huegel = RockoPlatzhalter.glitzerhuegel()
	add_child(_huegel)
	_huegel.position = Vector3(x, welt.gelaende.hoehe(x, z), z)
	_huegel.scale = Vector3.ONE * 0.01

func nehmen() -> void:
	var id := liegt if liegt != "" else _genommen
	if id == "":
		return
	liegt = ""
	_genommen = ""
	_bild.visible = false
	if _huegel:
		_huegel.queue_free()
		_huegel = null
		welt.effekte.zeigen("glitzer", ort)
	welt.effekte.zeigen("funken", ort)
	var alt := uralt
	uralt = false
	if alt:
		Spiel.stand.lage()["urfund"] = true
		welt.effekte.zeigen("muenzen", ort + Vector3.UP)
		welt.einblendung.emit("Ein Urfund!", "%s, älter als alles hier" % name_von(id))
	if signiert(id):
		var a: Array = Haarspray.AUTOGRAMME[int(id.trim_prefix(SIGNIERT))]
		welt.einblendung.emit(a[0], "„%s“" % a[1])
	if Spiel.bin_gastgeber():
		Spiel.fund_auszahlen(wert(float(Spiel.bal.roh["funde"]["hoechstens_mal"]) if alt else 0.0) * (float(Haarspray.zahlen(Spiel.bal)["autogramme"]["wert_mal"]) if signiert(id) else 1.0), id)
		if signiert(id):
			Spiel.rocko_merken("autogramme", int(Spiel.stand.rocko.get("autogramme", 0)) + 1)
		if Fundgrube.noch_einer(Spiel.bal, Spiel.werte("gastgeber"), _tiefe, randf()):
			var t := _tiefe + 1
			var wo := ort
			get_tree().create_timer(INNEN_S, false).timeout.connect(func() -> void:
				if liegt == "" and not Spiel.stand.unten_offen():
					welt.schichtwelt.fund_innen.rpc(_naechster(), wo.x, wo.z, t))

## 18 s x Fundbonus x Einnahmen je Sekunde x Zufall, nie leer. Zufall und Zuschläge zusammen haben einen Deckel.
static func wert(festes_mal := 0.0) -> float:
	var f: Dictionary = Spiel.bal.roh["funde"]
	var x := randf()
	var mal := 1.0
	for v: Array in f["verteilung"]:
		x -= float(v[0])
		if x <= 0.0:
			mal = float(v[1])
			break
	if festes_mal > 0.0:
		mal = festes_mal
	mal = minf(mal, float(f["hoechstens_mal"]))
	return maxf(10.0, float(f["basis_s_je_funde_bonus"]) * Spiel.wert("funde_bonus") * Spiel.fund_einnahmen() * mal)

func _gemacht(id: String, betrag: float) -> void:
	Klang.spiele_flach("fund_nehmen")
	var neu := Spiel.frei("fundalbum") and int(Spiel.stand.funde.get(id, 0)) == 1
	welt.hinweis.emit("%s gefunden: %s%s" % [name_von(id), Zahlen.geld(betrag), ".  Neu im Album: für immer +2 %!" if neu else ""])

## Ein einzelnes Stück aus der Sammeldatei der Schicht
static func modell(id: String) -> Node3D:
	var alle: Node3D
	var name: String = "Fund_" + id
	if signiert(id):
		name = Haarspray.AUTOGRAMM_BILD[int(id.trim_prefix(SIGNIERT))]
		alle = Modelle.laden("autogramme" if name.begins_with("Auto_") else "funde_11")
	for nr: int in ARTEN:
		for a: Array in ARTEN[nr]:
			if a[0] == id:
				alle = WolkenPlatzhalter.funde() if nr == 19 else RockoPlatzhalter.modell("funde_%d" % nr)
				name = "Fund_" + str(a[2])
	var n := alle.find_child(name, true, false) as Node3D
	n.owner = null
	n.get_parent().remove_child(n)
	alle.free()
	var halter := Node3D.new()
	n.position = Vector3.ZERO
	halter.add_child(n)
	return halter
