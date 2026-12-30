extends Node
## Bilder der Knopftafel ohne die 3D-Welt: werkzeuge/tafelbild.sh lage=anfang|mitte|spaet|... aus=<ordner> gr=1920x1080
var _arg := {"lage": "anfang", "aus": "/tmp/bilder", "gr": "1920x1080", "knopf": "rasierhobel"}
var tafel: Tafel
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var t := a.split("=")
		if t.size() == 2: _arg[t[0]] = t[1]
	DirAccess.make_dir_recursive_absolute(_arg["aus"])
	var gr: PackedStringArray = str(_arg["gr"]).split("x")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(int(gr[0]), int(gr[1]))
	Spiel.speichern_erlaubt = false
	Spiel.neues_spiel(97)
	Spiel.laeuft = false   # nur Bilder, die Uhr steht
	tafel = Tafel.new()
	add_child(tafel)
	for l: String in str(_arg["lage"]).split(","):
		await call("lage_" + l)
	get_tree().quit()
func warte(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += minf(get_process_delta_time(), 0.05)
func knips(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_arg["aus"], name])
	print("Bild: ", name)
func stand(schicht: int, anteil: float, geld_mal := 1.0) -> void:
	## Kauft alles bis zu dieser Schicht und einen Teil der offenen
	Spiel.stand.schicht_nr = schicht
	Spiel.stand.tiefste = schicht
	Spiel.stand.letzter_knopf = Spiel.stand.spielzeit
	Spiel.stand.stufen.clear()
	var offen: Array[Dictionary] = []
	for u in Spiel.bal.upgrades:
		if int(u["schicht"]) < schicht: Spiel.stand.stufen[u["id"]] = int(u["stufen"])
		elif int(u["schicht"]) == schicht: offen.append(u)
	offen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["preis"] < b["preis"])
	var n := int(offen.size() * anteil)
	for i in n: Spiel.stand.stufen[offen[i]["id"]] = 1
	Spiel.stand.geld = float(offen[mini(n + 1, offen.size() - 1)]["preis"]) * 1.02 * geld_mal
	Spiel._werte_puffer.clear()
	Spiel.stand_ersetzt.emit()
func auf(zweig := "") -> void:
	tafel.schliessen()
	tafel.oeffnen(zweig)
	await warte(0.9)
func lage_anfang() -> void:
	Spiel.stand.geld = 14.0
	await auf()
	await knips("1-anfang-erster-knopf")
	Spiel.stand.stufen = {"handsauger": 1, "motor": 2, "tank": 1, "schwung": 1, "rasierer": 1, "mahlwerk": 1}
	Spiel.stand.geld = 140.0
	Spiel._werte_puffer.clear()
	await auf()
	await knips("2-anfang")
func lage_zettel() -> void:
	Spiel.stand.stufen = {"handsauger": 1, "motor": 2, "tank": 1, "schwung": 1, "rasierer": 1, "mahlwerk": 1}
	Spiel.stand.geld = 140.0
	Spiel._werte_puffer.clear()
	await auf("sauger")
	await knips("3-zettel")
func lage_mitte() -> void:
	stand(5, 0.5)
	await auf()
	await knips("4-mitte")
func lage_spaet() -> void:
	stand(10, 0.6)
	await auf()
	await knips("5-spaet")
	tafel._ziel_zoom = tafel._kleinster_zoom(); tafel._ziel_ort = Vector2.ZERO
	await warte(0.9)
	await knips("6-spaet-ganz")
func lage_rocko() -> void:
	stand(13, 0.5)
	await auf()
	await knips("7-rocko")
func lage_dritter() -> void:
	stand(20, 0.5)
	await auf()
	await knips("8-dritter")
func lage_kauf() -> void:
	Spiel.stand.stufen = {"handsauger": 1, "motor": 1, "schwung": 1}
	Spiel.stand.geld = 640.0
	Spiel._werte_puffer.clear()
	await auf()
	var k: TafelKnopf = tafel._brett.knoepfe["grosses_maul"]
	tafel._waehlen(k)
	tafel._ziel_zoom = 120.0; tafel._ziel_ort = k.position / 100.0
	await warte(0.9)
	k.halten = true
	for i in 14:
		await knips("kauf_%02d" % i)
		await warte(0.05)
func lage_durchbruch() -> void:
	stand(2, 1.0)
	await auf()
	tafel.schliessen()
	Spiel.stand.schicht_nr = 3
	Spiel.stand.tiefste = 3
	tafel.oeffnen()
	for i in 8:
		await warte(0.4)
		await knips("durchbruch_%02d" % i)
func lage_detail() -> void:
	stand(8, 0.6)
	await auf()
	var k: TafelKnopf = tafel._naechster_kauf("milben")
	tafel._ziel_zoom = 150.0; tafel._ziel_ort = k.position / 100.0
	await warte(0.9)
	await knips("9-detail")
## Schicht 3 fertig, dann der erste Große Nieser über die echten Regeln
func _nach_nieser() -> void:
	Spiel.neues_spiel(97)
	Spiel.laeuft = false
	Ausgangsstand.setzen(4)
	for id: String in ["rotzrakete", "troepfchenlupe"]: Spiel.stand.stufen.erase(id)
	Spiel.stand.nieser = 0
	Spiel.stand.verdient = 9e6
	Spiel.stand.schicht_nr = 3
	Spiel.stand.tiefste = 3
	Spiel.stand.lagen.erase(4)
func lage_vornieser() -> void:
	_nach_nieser()
	Spiel._werte_puffer.clear()
	Spiel.stand_ersetzt.emit()
	await auf()
	tafel._waehlen(tafel._brett.knoepfe["troepfchenlupe"])
	await warte(0.5)
	await knips("12-vor-dem-nieser")
func lage_nachnieser() -> void:
	_nach_nieser()
	Spiel.stand_ersetzt.emit()
	Nieser.neue_runde(Spiel.bal, Spiel.stand)
	Spiel.runde_neu.emit(1)
	Spiel._werte_puffer.clear()
	tafel.schliessen(); tafel.oeffnen()
	for i in 6:
		await warte(0.25)
		await knips("nieser_%02d" % i)
	await warte(1.0)
	await knips("13-nach-dem-nieser")
	tafel._waehlen(tafel._brett.knoepfe["klinge"])
	await warte(0.5)
	await knips("13b-zettel-rueckkauf")
	tafel._waehlen(null)
	Spiel.alles_zurueckkaufen()
	await warte(0.35)
	await knips("14-zurueckgekauft")
func lage_angebot() -> void:
	stand(5, 0.5)
	Spiel.stand.tiefste = 5
	Spiel.stand.spielzeit = 5000.0
	Spiel.stand.letzter_knopf = 5000.0 - 300.0 - 55.0
	await auf()
	tafel._waehlen(tafel._brett.knoepfe["zuruecksaugen"] if tafel._brett.knoepfe.has("zuruecksaugen") else tafel._naechster_kauf("funde"))
	await warte(0.5)
	await knips("15-sonderangebot")
func lage_knopf() -> void:
	## Ein oder mehrere bestimmte Knöpfe in ihrer Schicht, mit Zettel: knopf=rasierhobel,tourkoffer
	for id: String in str(_arg["knopf"]).split(","):
		var u: Dictionary = Spiel.bal.nach_id[id]
		Spiel.stand.nieser = maxi(Spiel.stand.nieser, int(u.get("nach_nieser", 0)))
		stand(int(u["schicht"]), 0.5)
		for b: String in u["braucht"]: Spiel.stand.stufen[b] = maxi(1, int(Spiel.stand.stufen.get(b, 0)))
		Spiel.stand.stufen.erase(id)
		Spiel.stand_ersetzt.emit()
		await auf()
		tafel._waehlen(tafel._brett.knoepfe[id])
		await warte(0.9)
		await knips("knopf-" + id)
func lage_ueber() -> void:
	stand(3, 1.0)
	Spiel.stand.tiefste = 3
	Spiel.stand.stufen.merge({"motor": 8, "tank": 9, "saugerklasse": 15, "druckkessel": 6, "klinge": 9, "mahlwerk": 8}, true)
	Spiel._werte_puffer.clear()
	Spiel.stand.geld = 8e6
	await auf()
	tafel._waehlen(tafel._brett.knoepfe["motor"])
	await warte(0.6)
	await knips("16-ueberstufen")
