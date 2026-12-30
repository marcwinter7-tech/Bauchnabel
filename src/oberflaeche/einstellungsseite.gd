class_name Einstellungsseite
extends VBoxContainer
## Regler und Schalter für alle Einstellungen.

const REGLER := [["laut_gesamt", "Lautstärke", 0.0, 1.0, 0.05], ["laut_effekte", "Geräusche", 0.0, 1.0, 0.05], ["laut_musik", "Musik", 0.0, 1.0, 0.05], ["maus", "Mausgeschwindigkeit", 0.2, 3.0, 0.05], ["sichtfeld", "Blickwinkel", 65.0, 105.0, 1.0]]
const SCHALTER := [["vollbild", "Vollbild"], ["wackeln", "Kamera wackelt mit"], ["ruhiger_horizont", "Ruhiger Horizont (kopfüber)"], ["atmen", "Bauch atmet"], ["maus_umkehren", "Maus hoch und runter umkehren"]]

const ROCKO := [["taktring", "Rocko: Ring am Boden auf jeden Schlag"], ["taktkreis", "Rocko: Kreis am Fadenkreuz"]]
const TIPPER := 8

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var regler := REGLER.duplicate()
	if Spiel.stand != null and Spiel.stand.schicht_nr >= 16: # vorher wüsste niemand, wovon die Rede ist
		regler.insert(3, ["laut_ohrwurm", "Ohrwurm", 0.0, 1.0, 0.05])
	var rocko := Spiel.stand != null and Spiel.stand.tiefste >= 11
	if rocko:
		regler.append(["klang_versatz_ms", "Klang kommt zu spät", -50.0, 350.0, 5.0])
	for r: Array in regler:
		var h := HBoxContainer.new()
		var l := Stil.schrift(r[1], 22)
		l.custom_minimum_size = Vector2(270, 0)
		h.add_child(l)
		var s := HSlider.new()
		s.min_value = r[2]; s.max_value = r[3]; s.step = r[4]
		s.value = float(Einstellungen.hole(r[0]))
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.custom_minimum_size = Vector2(280, 30)
		var name: String = r[0]
		if name == "klang_versatz_ms":
			_versatz = s
		s.value_changed.connect(func(v: float) -> void: Einstellungen.setzen(name, v))
		h.add_child(s)
		add_child(h)
	if rocko:
		_mittippen()
	for r: Array in SCHALTER + (ROCKO if rocko else []):
		var c := CheckButton.new()
		c.text = r[1]
		c.button_pressed = bool(Einstellungen.hole(r[0]))
		c.add_theme_font_override("font", Stil.text())
		c.add_theme_font_size_override("font_size", 22)
		var name: String = r[0]
		c.toggled.connect(func(an: bool) -> void: Einstellungen.setzen(name, an))
		add_child(c)
	var q := HBoxContainer.new()
	var ql := Stil.schrift("Grafik", 22)
	ql.custom_minimum_size = Vector2(270, 0)
	q.add_child(ql)
	var o := OptionButton.new()
	for t: String in Grafik.NAMEN:
		o.add_item(t)
	o.selected = int(Einstellungen.hole("qualitaet"))
	o.add_theme_font_override("font", Stil.text())
	o.add_theme_font_size_override("font_size", 22)
	o.item_selected.connect(func(i: int) -> void:
		Einstellungen.setzen("qualitaet", i))
	Einstellungen.geaendert.connect(func() -> void: o.select(Grafik.stufe()))
	q.add_child(o)
	q.add_child(Stil.schrift("  F3 zeigt die Bilder je Sekunde", 17, Color(Stil.CREME, 0.6)))
	add_child(q)

var _versatz: HSlider
var _getippt: Array[float] = []

## Kabellose Kopfhörer hinken hinterher: achtmal im Takt klicken, und der Regler steht richtig.
func _mittippen() -> void:
	var h := HBoxContainer.new()
	var k := Stil.knopf("Im Takt mittippen", 20, Stil.FILZ_HELL)
	h.add_child(k)
	var l := Stil.schrift("  Klickt %d-mal genau dann, wenn ihr den Schlag hört." % TIPPER, 17, Color(Stil.CREME, 0.6))
	h.add_child(l)
	add_child(h)
	k.button_down.connect(func() -> void:
		if not Klang.takt.laeuft():
			l.text = "  Das geht nur, solange Rockos Musik läuft."
			return
		_getippt.append(neben_ms(Klang.takt.schlag(), Klang.takt.schlag_s()))
		l.text = "  Noch %d-mal" % (TIPPER - _getippt.size())
		if _getippt.size() >= TIPPER:
			_versatz.value = clampf(float(Einstellungen.hole("klang_versatz_ms")) + mitte(_getippt), _versatz.min_value, _versatz.max_value)
			_getippt.clear()
			l.text = "  Fertig: %d Millisekunden." % roundi(_versatz.value))

## So viele Millisekunden nach dem nächstgelegenen Schlag wurde geklickt. Vorher ist unter null.
static func neben_ms(schlag: float, schlag_s: float) -> float:
	return (schlag - roundf(schlag)) * schlag_s * 1000.0

## Der mittlere Wert: Ein einzelner Fehlklick zählt nicht.
static func mitte(werte: Array[float]) -> float:
	var l := werte.duplicate()
	l.sort()
	return (l[(l.size() - 1) / 2] + l[l.size() / 2]) * 0.5
