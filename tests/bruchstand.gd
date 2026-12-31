extends Node
## Beim Durchbruch wird gespeichert, wenn die neue Schicht noch nicht steht. Sie muss trotzdem voll sein und nicht so leer wie die alte.
## godot --headless --path . res://tests/bruchstand.tscn [-- schicht=5]   (ohne Angabe Schicht 2 bis 9)

const PLATZ := 97
var _fehler := 0

func _ready() -> void:
	Steuerung.tasten_anlegen()
	Spiel.speichern_erlaubt = false
	var welche: Array = range(2, 10)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("schicht="): welche = [int(a.substr(8))]
	for nr: int in welche:
		await _probe(nr)
	Speicher.loeschen(PLATZ)
	print("BRUCHSTAND: %d Fehler" % _fehler)
	get_tree().quit(1 if _fehler > 0 else 0)

func _probe(nr: int) -> void:
	Spiel.neues_spiel(PLATZ)
	Ausgangsstand.setzen(nr)
	var sz: Node = load("res://src/oberflaeche/spielszene.tscn").instantiate()
	add_child(sz)
	var w: Welt = sz.get_node("Welt")
	for i in 5: await get_tree().process_frame
	# die alte Schicht ist ausgeräumt, Brunos Finger war schon da
	for b in w.schichtwelt.brocken.liste: b.rest = 0.0
	for k in w.schichtwelt.masse.hoch.size(): w.schichtwelt.masse.hoch[k] = w.schichtwelt.masse.boden[k]
	if w.schichtwelt.finger: w.schichtwelt.finger.vorbei = true
	Spiel.stand.lage()["geraeumt"] = float(Spiel.stand.lage()["noetig"])
	Spiel.speichern_erlaubt = true
	w.durchbruch()
	for i in 5: await get_tree().process_frame
	Spiel.speichern_erlaubt = false
	var sw := w.schichtwelt
	var weg := sw.brocken.liste.filter(func(b: Variant) -> bool: return b.rest <= 0.0).size()
	var gut := Spiel.stand.schicht_nr == nr + 1 and sw.thema.nr == nr + 1 and sw.masse.flocken() > 100.0 and weg == 0 and not (sw.finger and sw.finger.vorbei)
	_fehler += 0 if gut else 1
	print("%s Schicht %d nach dem Durchbruch: Masse %.0f, %d von %d Brocken fehlen, Finger war schon da: %s" % ["ok" if gut else "FEHLER", Spiel.stand.schicht_nr, sw.masse.flocken(), weg, sw.brocken.liste.size(), sw.finger != null and sw.finger.vorbei])
	remove_child(sz)
	sz.free()
