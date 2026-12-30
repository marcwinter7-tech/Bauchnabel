class_name Aufwaermen
extends RefCounted
## Übersetzt alle Oberflächen einmal, BEVOR die Welt entsteht.
## Grund: Wird in Godot 4.8 eine neue Oberfläche übersetzt, während schon Netze in der Warteschlange stehen,
## sperren sich die Rechenfäden gegenseitig und das Spiel bleibt beim ersten Bild stehen.

const WERKZEUGE := ["haende", "sauger", "rucksacksauger", "schere", "rasierer", "fusselharke", "meissel", "schaumkanone", "kitzelfeder", "fusselangel", "fangtrichter", "sprengbrause", "chips_schlitten", "saugmobil", "boot", "schrubbi", "feuerring", "tauchpumpe"]
## Alles, was sonst erst mitten im Spiel von der Platte käme, 5 bis 50 ms je Stück
const UNTERWEGS := [
	"angelhaken", "angelhaken_fern", "assel", "aufziehmaus", "auktionspult", "badeente", "badeteich", "bauchtrommel", "deo_rakete", "eislawine", "federspeicher",
	"feuer", "finger", "hand", "rocko_schmuck", "frostsprueher", "gasballon", "gasballon_welt", "gasblase", "gaslaterne", "gasometer", "bohne", "bohnenkanone", "blubberbombe", "blubberbombe_fern", "knallfrosch", "laufsauger", "laufsauger_fern", "russdiamant", "schlotkorken", "zuender", "zuender_fern", "gasballon_fern", "funde_8", "fundbuero", "funde_2", "funde_3", "funde_4", "funde_5", "funde_6", "funde_7", "fundregal", "fusselballen", "garage",
	"glueckskeks", "grosser_knoten", "grossfund_kreisel", "grossfund_ritter", "grossfund_uhr", "haarpfropf", "handpumpe", "hatschi", "hundehuette", "kaugummi_decke",
	"keks_boden", "kellerluke", "kellerschluessel", "kette", "kettenglied", "kicherpunkt", "klavier", "knopf_rot", "koenigin", "lampions", "laufrad", "magnet",
	"magnet_fern", "milbe", "milbe_mittel", "milbenarche", "milbenbahn", "milbenkind", "milbenmuehle", "milben_mineure_welt", "milbe_fern", "milbenpfeife", "milbenpfeife_fern", "mitspieler", "muenzboden", "muenze", "muenzpraege", "nieswurz", "papierschirm", "reitmilbe",
	"pegellatte", "pfefferkanone", "rasierhobel", "rasierhobel_fern", "riesenmurmel", "roentgenbrille", "roentgenbrille_fern", "rucksackblase", "sauger_verstopft",
	"saugmobil_fern", "splitterschlag", "splitterschlag_fern", "stoepsel", "stoppuhr", "taschentuch", "trampolin", "ueberraschungskugel", "umbaubank", "umbaubank_dach",
	"alter_spiegel", "andenken_1", "andenken_2", "beutel_ohne_boden", "kuchenkruemel", "notenfaenger", "scheinwerfermilbe", "autogramme", "buehnenhaken", "buehnenkugel", "dankesbrief", "discokugel_welt", "discolaser_welt", "discozelt", "ehering", "einmachglas",
	"friseursalon", "frisuren", "funde_11", "funde_12", "funde_13", "funde_16", "funde_9", "fundregal_2", "fusseljunges", "gestein_rostkrume", "gestein_rostplatte",
	"glitzerbombe", "glitzerfilter", "glockenring", "glockenturm", "goldkissen", "gummihandschuh", "haarhurrikan", "haarhurrikan_fern", "haarsprayfackel",
	"haarsprayfackel_fern", "hemd", "hochzeitsglocken", "hochzeitstorte_stueck", "kassette_mutti", "klangprisma", "klangprisma_fern", "kletterseil", "kristallsegel",
	"kristallspieluhr", "kristalltank", "lackscherbe", "lametta", "laserpointer", "laserpointer_fern", "laserpointer_welt", "lederjacke", "lichtmuehle", "lichtsense",
	"lichtsense_fern", "lockenwickler", "magnetschuhe", "milbenspiegel", "mischpult", "muetzchen", "nasenhaarpeitsche", "nasenhaarpeitsche_fern", "niesklappe",
	"nietenband", "ohrwurm", "ohrwurm_schmuck", "piercingring", "ringplatz", "roadies", "roadies_fern", "rocko_brille", "rocko_hand", "rocko_ring", "rockofahnen",
	"rostbogen", "rostfresser", "schalldaempfer", "schloss", "schlund", "schlund_fern", "spiegelstiefel", "spieluhr", "spieluhr_fern", "stachelschlucker",
	"stachelschlucker_fern", "sternwarte", "stielkamm", "stielkamm_fern", "stimmgabel", "stimmgabel_fern", "stirnband", "stylistenkamm", "taschenspiegel",
	"taschenspiegel_fern", "taschenspiegel_welt", "tolle", "umschlag", "umzugskiste", "urfussel", "urfussel_augen", "urkrusten", "ventil", "verstaerkerbox",
	"waescheleine", "walfischmaul", "walfischmaul_fern", "winkerkellen", "wirbelglas_fern", "zelt"]

const VORAB := "res://assets/vorab.scn"  # entsteht beim Bauen, siehe werkzeuge/vorab.gd

static var fertig := false
static var _halten: Array[Resource] = []

## Alle Oberflächen, die im Spiel vorkommen. Daraus übersetzt werkzeuge/vorab.gd beim Bauen auch die Shader für das fertige Programm.
static func liste() -> Array[Material]:
	var stoffe: Array[Material] = [Formen.mat(Color.WHITE)]
	for name: String in ["haut", "tal", "fussel", "nest", "haar", "haar_dick", "flaum", "schlamm", "honig", "kruemel", "fell", "unterwolle", "wand", "fussel_boden", "keks_boden", "lichtstrahl",
			"keks", "zwieback", "chips", "kristall", "keks_fern", "zwieback_fern", "chips_fern", "kristall_fern",
			"insel", "insel_fern", "batzen", "batzen_fern", "ente", "ente_fern", "schlamm_boden", "schlamm_see", "schlamm_bach", "schaum_fleck", "dampf",
			"klumpen", "klumpen_fern", "kugel", "kugel_fern", "kaugummi_boden", "kaugummi_decke", "kaugummi_faden", "kaugummi_blase", "eissplitter",
			"geruempel", "geruempel_fern", "metallstachel", "kleinkram", "kleinkram_fern", "fundgrube_boden", "roentgen_inhalt", "kette",
			"schlot", "schlot_fern", "schlot_boden", "schlot_decke", "russ", "russ_fern", "gas_saeule", "milben_boden", "milbenhaus", "milbenkruste", "fluse", "milbe", "salz", "salz_fern", "ringmetall", "rostplatte", "rostfels", "rostkrume", "rostschuppe", "rost_boden", "ringschein"]:
		stoffe.append(Look.material(name))
	for name: String in ["kontakt", "schaumdecke"]: # tauchen erst mitten im Spiel auf
		if ResourceLoader.exists("res://assets/shader/%s.gdshader" % name):
			stoffe.append(Look.material(name))
	for ordner: String in ["res://src/welt/", "res://assets/shader/"]: # was erst mitten im Spiel auftaucht, etwa Reif
		for d in ResourceLoader.list_directory(ordner):
			if d.ends_with(".gdshader") and (load(ordner + d) as Shader).get_mode() == Shader.MODE_SPATIAL:
				var m := ShaderMaterial.new()
				m.shader = load(ordner + d)
				stoffe.append(m)
	for name: String in Look.STOFFE.keys() + ["Glas", "Lampe", "Flamme", "Hatschi", "HatschiKern", "Seifenblase", "Teich"]:
		stoffe.append(Look.stoff(name))
		stoffe.append(Look.stoff(name, true))
	stoffe.append(Fusselfeld.kugel_stoff())
	stoffe.append(Schaumstrahl.stoff())
	stoffe.append(Froststrahl.stoff())
	stoffe.append(Discokugeln.fleckstoff())
	stoffe.append(RockoPlatzhalter.moorschlamm())
	for name: String in ["rillen_boden", "klangwabe", "klangnote", "saeule", "wurmhaut"]:
		stoffe.append(Look.material(name))
	stoffe.append_array([FestivalPlatzhalter.seide(), FestivalPlatzhalter.mottenstoff(), FestivalPlatzhalter.leuchtet(Color(1.0, 0.7, 0.3)), FestivalPlatzhalter.zuglicht(Color.WHITE)])
	if ResourceLoader.exists(VORAB): # im fertigen Programm: alles, was sonst noch irgendwo in der Welt steckt
		for n in load(VORAB).instantiate().get_children():
			if n is MeshInstance3D:
				stoffe.append(n.material_override)
			n.get_parent().remove_child(n)
			n.free()
	return stoffe

## Zwei Oberflächen mit gleicher Kennung brauchen denselben Shader, egal welche Farbe oder welches Bild sie tragen.
static func kennung(m: Material) -> String:
	if m is ShaderMaterial:
		return str(m.shader.get_rid()) if m.shader else ""
	var k := m.get_class()
	for p in m.get_property_list():
		if p["usage"] & PROPERTY_USAGE_STORAGE and p["type"] in [TYPE_BOOL, TYPE_INT]:
			k += "|%s=%s" % [p["name"], m.get(p["name"])]
	return k

## Sonst hakt es, wenn man etwas kauft oder ihm zum ersten Mal begegnet.
static func modelle_holen() -> void:
	for name: String in WERKZEUGE + UNTERWEGS:
		if ResourceLoader.exists(Look.M + name + ".glb"):
			_halten.append(load(Look.M + name + ".glb"))

## melden bekommt nach jedem Schritt den Fortschritt von 0 bis 1.
static func alles(baum: SceneTree, melden := Callable()) -> void:
	if DisplayServer.get_name() == "headless":
		fertig = true
	if fertig:
		return
	if not _halten.is_empty(): # läuft schon, nur mitwarten
		while not fertig:
			await baum.process_frame
		return
	_halten.append(Look.material("haut"))
	# Eine winzige Probewelt mit eigenem Bild: gleiches Licht, von jeder Oberfläche ein Würfel, einer pro Bild
	var bild := SubViewport.new()
	bild.size = Vector2i(64, 64)
	bild.own_world_3d = true
	bild.msaa_3d = baum.root.msaa_3d # sonst übersetzt die Karte alles für das große Bild noch einmal
	bild.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await baum.process_frame
	baum.root.add_child(bild)
	var kamera := Camera3D.new()
	kamera.position = Vector3(0, 0, 4)
	bild.add_child(kamera)
	Look.licht_aufbauen(bild)
	await baum.process_frame
	var stoffe := liste()
	for name: String in ["nase_auf.webp", "augen_auf.webp", "lachen_auf.webp", "lachen_zu.webp", "lachen_fluss.png", "ruhe_matt.webp", "fernrohr.webp"]:
		_halten.append(load("res://assets/texturen/" + name))
	modelle_holen()
	_halten.append_array(stoffe)
	var verschieden := {}
	for m in stoffe:
		if not verschieden.has(kennung(m)):
			verschieden[kennung(m)] = m
	var nr := 0
	for m: Material in verschieden.values():
		if melden.is_valid():
			melden.call(float(nr) / verschieden.size())
		nr += 1
		var w := MeshInstance3D.new()
		w.mesh = BoxMesh.new()
		w.material_override = m
		bild.add_child(w)
		await baum.process_frame
	bild.add_child(Nieserwetter.new())
	var welle := ColorRect.new()
	welle.size = Vector2(64, 64)
	var wm := ShaderMaterial.new()
	wm.shader = load("res://src/oberflaeche/druckwelle.gdshader")
	welle.material = wm
	bild.add_child(welle)
	var schlamm := Schlammblende.new()
	schlamm.set_process(false)
	bild.add_child(schlamm)
	var gummi := Kaugummiblende.new()
	gummi.set_process(false)
	bild.add_child(gummi)
	var zettel := Zettel.new()
	bild.add_child(zettel)
	zettel.sagen("Hallo")
	zettel.scale = Vector3.ONE
	bild.add_child(Effekte.new()) # Staub und Funken bringen eigene Oberflächen mit
	for i in 3:
		await baum.process_frame
	bild.queue_free()
	fertig = true
