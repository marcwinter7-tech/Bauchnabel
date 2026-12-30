class_name Speicher
extends RefCounted
## Schreibt und liest Spielstände. Alte Versionen werden Schritt für Schritt umgewandelt.

const ORDNER := "user://spielstaende"

static func pfad(platz: int) -> String:
	return "%s/platz%d.json" % [ORDNER, platz]

static func sichern(stand: Spielstand, platz: int) -> bool:
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var ziel := pfad(platz)
	var neu := ziel + ".neu"
	var f := FileAccess.open(neu, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(stand.als_daten()))
	f.close()
	# Erst wenn die neue Datei lesbar ist, ersetzt sie die alte. Die alte bleibt als Sicherung.
	if not (JSON.parse_string(FileAccess.get_file_as_string(neu)) is Dictionary):
		return false
	if FileAccess.file_exists(ziel):
		DirAccess.rename_absolute(ziel, ziel + ".alt")
	return DirAccess.rename_absolute(neu, ziel) == OK

static func laden(platz: int) -> Spielstand:
	for p: String in [pfad(platz), pfad(platz) + ".alt"]:
		if not FileAccess.file_exists(p):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and d.has("version"):
			var neu := umwandeln(d)
			if not neu.is_empty():
				return Spielstand.aus_daten(neu)
	return null

## Mitgelieferte Stände zum Ausprobieren (Start mit "-- probe=nieser") liegen auf einem eigenen Platz, der echte Stand bleibt unberührt.
const PROBE_PLATZ := 90
const GAST_PLATZ := 92               # wer bei jemandem mitspielt, schreibt nie in seinen eigenen Stand

static func probe_hinlegen(name: String) -> bool:
	var von := "res://daten/probe_%s.json" % name
	if not FileAccess.file_exists(von):
		return false
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(pfad(PROBE_PLATZ), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(FileAccess.get_file_as_string(von))
	return true

static func vorhanden(platz: int) -> bool:
	return FileAccess.file_exists(pfad(platz)) or FileAccess.file_exists(pfad(platz) + ".alt")

static func loeschen(platz: int) -> void:
	for p: String in [pfad(platz), pfad(platz) + ".alt", pfad(platz) + ".neu"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	for n in range(1, 11):
		if FileAccess.file_exists("%s.vor_nieser%d" % [pfad(platz), n]):
			DirAccess.remove_absolute("%s.vor_nieser%d" % [pfad(platz), n])

## Hebt alte Spielstände auf die heutige Version. Für jede neue Version kommt hier ein Schritt dazu.
static func umwandeln(d: Dictionary) -> Dictionary:
	var v := int(d["version"])
	if v > Spielstand.VERSION:
		return {} # aus einem neueren Spiel, lieber nicht anfassen
	if v == 1:
		d = _von_1_auf_2(d)
	if v <= 2:
		d = _von_2_auf_3(d)
	if v <= 3:
		d = _von_3_auf_4(d)
	d["version"] = Spielstand.VERSION
	return d

## Version 4: Das Haarkatapult gibt es nicht mehr. Wer es gekauft hatte, verliert nur diesen Knopf.
static func _von_3_auf_4(d: Dictionary) -> Dictionary:
	for feld: String in ["stufen", "hoechst"]:
		if d.get(feld) is Dictionary:
			(d[feld] as Dictionary).erase("haarkatapult")
	return d

## Version 3: der Große Nieser. Wer schon weiter war, bekommt "geschafft" aus den offenen Schichten.
static func _von_2_auf_3(d: Dictionary) -> Dictionary:
	var nr := int(d.get("schicht_nr", 1))
	d["tiefste"] = nr
	d["geschafft"] = nr if bool((d.get("lagen", {}) as Dictionary).get(str(nr), {}).get("durchbruch", false)) else nr - 1
	return d

## Vor jedem Großen Nieser bleibt der alte Stand daneben liegen.
static func kopie_vor_nieser(platz: int, nieser: int) -> void:
	if FileAccess.file_exists(pfad(platz)):
		DirAccess.copy_absolute(pfad(platz), "%s.vor_nieser%d" % [pfad(platz), nieser + 1])

## Vor dem Umzug auf den nächsten Riesen bleibt der alte Stand ebenfalls daneben liegen.
static func kopie_vor_umzug(platz: int) -> void:
	if FileAccess.file_exists(pfad(platz)):
		DirAccess.copy_absolute(pfad(platz), "%s.vor_rocko" % pfad(platz))

## Version 2: ab Schicht 2 hat jede Schicht ihren eigenen Block. Wer schon durch den Haarpfropf war, steht jetzt in Schicht 2.
static func _von_1_auf_2(d: Dictionary) -> Dictionary:
	var s1: Dictionary = d.get("schicht1", {})
	d["letzter_knopf"] = d.get("spielzeit", 0.0)
	if s1.get("durchbruch", false):
		var s := Spielstand.new()
		s.spielerzahl_preis = int(d.get("spielerzahl_preis", 1))
		s.schicht_nr = 2
		s.lage_beginnen(Spiel.bal, 2)
		d["schicht_nr"] = 2
		d["lagen"] = s._lagen_text()
	return d
