class_name RockosFinale
extends Finale
## Rockos Finale: sieben Bilder in einer Nacht, vom Telefon bis zum Pfeffer. Der Ablauf ist derselbe wie bei Bruno (finale.gd).

var ausguck: Ausguck                  # Blick aus der Jacke, ab Bild 3
var glas: Wurmglas                    # der Ohrwurm im Einmachglas reist mit

func bilder() -> int:
	return 7

func _neues(nr: int) -> Finalebild:
	match nr:
		1: return RockoTelefon.new()
		2: return RockoHinauf.new()
		3: return RockoNachtfahrt.new()
		4: return RockoMutti.new()
		5: return RockoKonzert.new()
		6: return RockoWahl.new()
	return RockoPfeffer.new()

func laeuft() -> bool:
	return bild > 0

## Heute Nacht wird nicht gearbeitet, die Hände bleiben leer.
func _process(dt: float) -> void:
	super(dt)
	if laeuft():
		welt.ich.ansicht.visible = false

## Der Ohrwurm sitzt im Glas, die Schicht ist geschafft.
func _beginnt() -> bool:
	return Riese.ist_letzte(Spiel.bal, Spiel.stand.schicht_nr) and Spiel.stand.unten_offen() \
		and not (Spiel.stand.rocko.get("finale_vorbei", false) and not _geht_weiter())

func _oben_ab() -> int:
	return 2

func _springbar() -> Array:
	return [1, 2, 3, 4, 5, 7]

func _gesehen_datei() -> String:
	return "user://finale_2_gesehen"

## Solange der nächste Riese noch nicht gebaut ist, geht es danach im Lager weiter.
func _geht_weiter() -> bool:
	return Riese.gebaut(Spiel.bal, Spiel.stand.schicht_nr + 1)

func _abschluss() -> void:
	Spiel.rocko_merken("wurm_im_glas", true)
	Spiel.rocko_merken("kuchen", true)
	Spiel.rocko_merken("finale_vorbei", true)
	if _geht_weiter():
		Spiel.umzug_vollenden()
	else:
		Spiel.sichern()
		Spiel.stand_austauschen(Spiel.stand, Spiel.platz)

func ausguck_holen() -> Ausguck:
	if ausguck == null:
		ausguck = Ausguck.new()
		ausguck.welt = welt
		add_child(ausguck)
	return ausguck

func glas_holen() -> Wurmglas:
	if glas == null:
		glas = Wurmglas.new()
		add_child(glas)
	return glas
