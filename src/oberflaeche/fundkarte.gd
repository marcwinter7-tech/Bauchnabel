class_name Fundkarte
extends VBoxContainer
## Rechts im Bild: ein frischer Fund, den man mit H versteigern kann, und darunter die laufenden Gebote.

var _angebot: PanelContainer
var _titel: Label
var _wert: Label
var _balken: ProgressBar
var _reihen: Array[Label] = []
var _gebote: PanelContainer
var _da := 0.0
var _schritte: Dictionary = {}        # Kennung und Betrag -> letzter gezeigter Schritt
var _hammer := 0.0                    # so lange steht das Ergebnis noch da
var _ergebnis: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_CENTER
	custom_minimum_size.x = 300

func _ready() -> void:
	_angebot = Stil.kasten(Stil.CREME, 10.0)
	var v := VBoxContainer.new()
	_titel = Stil.schrift("", 24, Stil.TINTE, true)
	_wert = Stil.schrift("", 21, Stil.TINTE)
	var h := Stil.schrift("H: versteigern lassen", 21, Stil.KORALLE, true)
	_balken = ProgressBar.new()
	_balken.show_percentage = false
	_balken.max_value = 1.0
	_balken.step = 0.001
	_balken.custom_minimum_size.y = 6
	var voll := StyleBoxFlat.new()
	voll.bg_color = Stil.KORALLE
	voll.set_corner_radius_all(3)
	var leer := StyleBoxFlat.new()
	leer.bg_color = Color(Stil.TINTE, 0.15)
	leer.set_corner_radius_all(3)
	_balken.add_theme_stylebox_override("fill", voll)
	_balken.add_theme_stylebox_override("background", leer)
	for n: Control in [_titel, _wert, h, _balken]:
		v.add_child(n)
	_angebot.add_child(v)
	add_child(_angebot)
	_gebote = Stil.kasten(Stil.FILZ, 14.0)
	var g := VBoxContainer.new()
	for k in Versteigerung.PLAETZE:
		var l := Stil.schrift("", 18, Stil.CREME)
		g.add_child(l)
		_reihen.append(l)
	_ergebnis = Stil.schrift("", 21, Stil.GARN, true)
	g.add_child(_ergebnis)
	_gebote.add_child(g)
	add_child(_gebote)
	_angebot.visible = false
	_gebote.visible = false
	Spiel.zugeschlagen.connect(_zugeschlagen)

func _zugeschlagen(id: String, betrag: float, mal: float) -> void:
	_hammer = 5.0
	_ergebnis.text = "%s!  %s" % ["Zuschlag" if mal > 1.0 else "Verkauft" if mal == 1.0 else "Nur die Hälfte", Zahlen.geld(betrag)]
	_ergebnis.modulate = Color.WHITE if mal >= 1.0 else Color(1, 0.75, 0.7)
	Klang.spiele_flach("auktion_hammer")
	if mal > 1.0:
		Klang.spiele_flach("muenzlawine_klein", 1.1, 0.7)
	else:
		Klang.spiele_flach("fund_nehmen", 0.8 if mal < 1.0 else 1.0, 0.6)

func zeigen(dt: float) -> void:
	var st := Spiel.stand
	var offen := not st.angebote.is_empty()
	_da = move_toward(_da, 1.0 if offen else 0.0, dt * 5.0)
	_angebot.visible = _da > 0.0
	if offen:
		var a: Array = st.angebote[0]
		_titel.text = Fundstuecke.name_von(str(a[0]))
		_wert.text = "bringt %s" % Zahlen.geld(float(a[1]))
		_balken.value = float(a[2]) / Versteigerung.BEDENKEN_S
	_angebot.pivot_offset = _angebot.size * Vector2(1, 0.5)
	_angebot.scale = Vector2(_da, 0.7 + 0.3 * _da)
	_angebot.rotation = -0.02
	_hammer = maxf(0.0, _hammer - dt)
	_gebote.visible = not st.auktionen.is_empty() or _hammer > 0.0
	for k in _reihen.size():
		_reihen[k].visible = k < st.auktionen.size()
		if not _reihen[k].visible:
			continue
		var a: Array = st.auktionen[k]
		var s := Versteigerung.schritt(Spiel.bal, float(a[2]))
		_reihen[k].text = "%s:  %s  (%d s)" % [Fundstuecke.name_von(str(a[0])), Zahlen.geld(float(a[1]) * Versteigerung.gebot(s)), ceili(float(a[2]))]
		var wer := "%s%s" % [a[0], a[1]]
		if int(_schritte.get(wer, -1)) != s:
			_schritte[wer] = s
			Klang.spiele_flach("gebot", 0.9 + 0.06 * s, 0.45)
	if st.auktionen.is_empty():
		_schritte.clear()
	_ergebnis.visible = _hammer > 0.0
