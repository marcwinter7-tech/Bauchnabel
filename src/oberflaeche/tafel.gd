class_name Tafel
extends CanvasLayer
## Die Upgrade-Tafel. Öffnet mit Tab überall und mit E an der Werkstatt.

signal geschlossen

const ZWEIGE := {"sauger": "Sauger", "werkzeuge": "Werkzeuge", "muehle": "Fusselmühle", "bewegung": "Bewegung"}

var _grund: Control
var _spalten: HBoxContainer
var _geld: Label
var _karten: Dictionary = {}

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_grund = Control.new()
	_grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_grund)
	var dunkel := ColorRect.new()
	dunkel.color = Color(0.06, 0.03, 0.02, 0.55)
	dunkel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grund.add_child(dunkel)
	var k := Stil.kasten(Stil.FILZ, 40.0)
	k.set_anchors_preset(Control.PRESET_FULL_RECT)
	k.offset_left = 90; k.offset_right = -90; k.offset_top = 60; k.offset_bottom = -60
	_grund.add_child(k)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	k.add_child(v)
	var kopf := HBoxContainer.new()
	v.add_child(kopf)
	var titel := Stil.schrift("Werkstatt", 52, Stil.CREME, true, 8)
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(titel)
	_geld = Stil.schrift("", 48, Stil.GARN, true, 8)
	kopf.add_child(_geld)
	_spalten = HBoxContainer.new()
	_spalten.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_spalten.add_theme_constant_override("separation", 22)
	v.add_child(_spalten)
	for z: String in ZWEIGE:
		var s := VBoxContainer.new()
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.add_theme_constant_override("separation", 12)
		var l := Stil.schrift(ZWEIGE[z], 30, Stil.HAUT, true)
		s.add_child(l)
		_spalten.add_child(s)
		for u in Spiel.bal.upgrades:
			if u["zweig"] == z:
				var karte := UpgradeKarte.new()
				karte.id = u["id"]
				s.add_child(karte)
				_karten[u["id"]] = karte
	Spiel.geld_geaendert.connect(func(_n: float, _d: float) -> void: auffrischen())
	Spiel.werte_geaendert.connect(auffrischen)
	Spiel.gekauft.connect(func(id: String, _s: int) -> void:
		if _karten.has(id): (_karten[id] as UpgradeKarte).feiern())

func umschalten() -> void:
	if visible: schliessen()
	else: oeffnen()

func oeffnen() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Klang.spiele_flach("tafel_auf")
	auffrischen()
	_grund.modulate.a = 0.0
	_grund.position.y = 40.0
	var t := create_tween().set_parallel()
	t.tween_property(_grund, "modulate:a", 1.0, 0.12)
	t.tween_property(_grund, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func schliessen() -> void:
	if not visible:
		return
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Klang.spiele_flach("tafel_zu")
	geschlossen.emit()

func auffrischen() -> void:
	if not visible:
		return
	_geld.text = Zahlen.geld(Spiel.stand.geld)
	for k: UpgradeKarte in _karten.values():
		k.auffrischen()
