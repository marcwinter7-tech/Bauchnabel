extends Node
## Knopftafel zu zweit: Der Gast näht an, beide sehen es und beiden fehlt dasselbe Geld.
## Danach greifen beide gleichzeitig zum selben Knopf. Aufruf: werkzeuge/koop.sh tafel

var rolle := "gastgeber"
var tafel: Tafel
var fehler := 0

func pruefe(name: String, ja: bool) -> void:
	print("%s %-9s %s" % ["ok     " if ja else "FEHLER ", rolle, name])
	if not ja: fehler += 1

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rolle="): rolle = a.substr(6)
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	if rolle == "gastgeber":
		Spiel.neues_spiel(97)
		assert(Netz.gastgeber_werden() == OK)
		_los()
	else:
		await get_tree().create_timer(3.0).timeout
		Netz.beigetreten.connect(func() -> void:
			Spiel.profil = "gast%d" % Netz.eigene_id()
			Spiel.stand_erbitten())
		Spiel.stand_ersetzt.connect(_los, CONNECT_ONE_SHOT)
		assert(Netz.beitreten("127.0.0.1") == OK)

func bis(ja: Callable, sek := 15.0) -> bool:
	var t := 0.0
	while not ja.call() and t < sek:
		await get_tree().process_frame
		t += get_process_delta_time()
	return ja.call()

func naehen(id: String) -> void:
	var k: TafelKnopf = tafel._brett.knoepfe[id]
	tafel._waehlen(k)
	tafel._druecken(k)

func _los() -> void:
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	get_tree().root.add_child.call_deferred(sz)
	await sz.ready
	tafel = sz.get("tafel")
	tafel.oeffnen()
	var welt: Welt = sz.get_node("Welt")
	await bis(func() -> bool: return welt.spieler.size() == 2)
	await get_tree().create_timer(1.0).timeout
	if rolle == "gastgeber":
		Spiel._gutschrift.rpc(100.0, 1.0, 0.0, 1, 0.0, Spiel.stand.geld + 100.0, 0.0)
	pruefe("Geld ist da", await bis(func() -> bool: return Spiel.stand.geld >= 100.0))
	var k: TafelKnopf = tafel._brett.knoepfe["handsauger"]
	var preis := Kaeufe.preis(Spiel.bal, Spiel.stand, "handsauger")
	if rolle == "gast":
		naehen("handsauger")
	pruefe("Knopf des Gastes ist angenäht", await bis(func() -> bool: return k.stufe == 1))
	pruefe("und wird gerade festgezogen", k._fest < 1.0)
	pruefe("einmal bezahlt (%.0f)" % Spiel.stand.geld, await bis(func() -> bool: return is_equal_approx(Spiel.stand.geld, 100.0 - preis), 1.0))
	tafel._loslassen()
	await get_tree().create_timer(2.0).timeout
	# beide zugleich: ein Knopf, der nur für einen reicht
	var ziel := ""
	for x: TafelKnopf in tafel._brett.knoepfe.values():
		if x.ist_kaufbar() and x.stufen > 1: ziel = x.id; break
	print(rolle, " näht zugleich ", ziel)
	naehen(ziel)
	await get_tree().create_timer(0.7).timeout
	tafel._loslassen()
	await get_tree().create_timer(3.0).timeout
	print("ENDE %-9s geld %.2f %s stufe %d naht %.1f fehler %d" % [rolle, Spiel.stand.geld, ziel, Kaeufe.stufe(Spiel.stand, ziel), (tafel._brett.knoepfe[ziel] as TafelKnopf).naht, fehler])
	await get_tree().create_timer(3.0 if rolle == "gastgeber" else 0.5).timeout
	get_tree().quit(1 if fehler else 0)
