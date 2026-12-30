class_name Endtafel
extends CanvasLayer
## Kommt, wenn der bisher gebaute Teil geschafft ist: Rückblick in Zahlen, danach darf man weiterräumen.

signal zum_menue
signal von_vorn                       # nach Brunos Finale: neue Runde bei Bruno

var _kasten: PanelContainer
var _platz: CenterContainer
var _werte: Array = []        # [Label, Ziel, Formatierer]
var _uhr := 0.0
var _titel: Label
var _text: Label
var _klein: Label
var _weiter: Button
var nach_finale := false

func _ready() -> void:
	layer = 20
	visible = false
	_platz = CenterContainer.new()
	var g := _platz
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(g)
	_kasten = Stil.kasten(Stil.FILZ, 40.0)
	_kasten.custom_minimum_size = Vector2(980, 0)
	g.add_child(_kasten)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 22)
	_kasten.add_child(v)
	_titel = _mitte(Stil.schrift("Hier geht es bald weiter", 66, Stil.GARN, true, 16))
	v.add_child(_titel)
	_text = _mitte(Stil.schrift("Die nächste Schicht wird noch gebaut. Bis dahin gibt es hier noch genug wegzuräumen.", 26, Stil.CREME))
	v.add_child(_text)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 26)
	v.add_child(h)
	_zahl(h, "Spielzeit", func() -> float: return Spiel.stand.spielzeit, Zahlen.zeit)
	_zahl(h, "Fusseln weggeräumt", func() -> float: return float(Spiel.stand.fussel_gesamt), Zahlen.kurz)
	_zahl(h, "Verdient", func() -> float: return Spiel.stand.verdient, Zahlen.geld)
	var k := HBoxContainer.new()
	k.alignment = BoxContainer.ALIGNMENT_CENTER
	k.add_theme_constant_override("separation", 20)
	v.add_child(k)
	_weiter = Stil.knopf("Weiterräumen", 32)
	_weiter.pressed.connect(func() -> void:
		schliessen()
		if nach_finale:
			von_vorn.emit())
	k.add_child(_weiter)
	var ende := Stil.knopf("Speichern und zum Hauptmenü", 26, Stil.FILZ_HELL)
	ende.pressed.connect(func() -> void: zum_menue.emit())
	k.add_child(ende)
	_klein = _mitte(Stil.schrift("", 21, Color(Stil.CREME, 0.85)))
	_klein.visible = false
	v.add_child(_klein)

func _mitte(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _zahl(h: HBoxContainer, name: String, wert: Callable, form: Callable) -> void:
	var p := Stil.kasten(Stil.FILZ_HELL, 24.0)
	p.custom_minimum_size = Vector2(280, 130)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var l := _mitte(Stil.schrift("", 46, Stil.CREME, true))
	v.add_child(l)
	v.add_child(_mitte(Stil.schrift(name, 21, Color(Stil.CREME, 0.8))))
	h.add_child(p)
	_werte.append([l, wert, form])

## Das Ende des Spiels, solange nach Bruno Schluss ist. Weiter geht es dann mit einer neuen Runde bei Bruno.
func nach_bruno() -> void:
	nach_finale = true
	_platz.offset_top = 440.0          # oben bleibt die Hochzeit zu sehen
	_titel.text = "Bruno ist verheiratet!"
	_text.text = "Der Ring steckt, das Kleinste hat eine Mütze, und der Nabel blitzt. Danke fürs Räumen!"
	_weiter.text = "Bei Bruno weiterspielen"
	_weiter.visible = Spiel.bin_gastgeber()
	_klein.visible = true
	_klein.text = "Weiter geht es ganz oben, mit allem Angenähten, neuen Hatschis, eurem Andenken und dem goldenen Werkzeug.\nPS: Rocko, der Sänger der Hochzeitsband, kratzt sich seit gestern am Bauch."
	if not Spiel.bin_gastgeber():
		_klein.text = "Der Gastgeber entscheidet, wann es weitergeht.\n" + _klein.text.get_slice("\n", 1)
	oeffnen()

func oeffnen() -> void:
	visible = true
	_uhr = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("fund_nehmen")
	_kasten.modulate.a = 0.0
	await get_tree().process_frame
	_kasten.pivot_offset = _kasten.size * 0.5
	_kasten.scale = Vector2.ONE * 0.8
	var tw := create_tween()
	tw.tween_property(_kasten, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(_kasten, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func schliessen() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(dt: float) -> void:
	if not visible:
		return
	_uhr += dt
	for k in _werte.size():
		var t := clampf((_uhr - 0.3 - k * 0.25) / 0.9, 0.0, 1.0)
		var w: float = (_werte[k][1] as Callable).call()
		(_werte[k][0] as Label).text = (_werte[k][2] as Callable).call(w * (1.0 - pow(1.0 - t, 3.0)))
