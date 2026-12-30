class_name Rueckkauf
extends CanvasLayer
## "Alles zurückkaufen": nach einem Nieser holt eine Taste alle bezahlbaren früheren Stufen wieder.
## Die Nähte schnalzen der Reihe nach fest, der Motor heult hoch.

const JE_NAHT := 0.055
const TOENE := [1.0, 1.125, 1.25, 1.5, 1.667, 2.0, 2.25, 2.5, 3.0, 3.333, 4.0]

var welt: Welt
var tafel: Tafel
var _knopf: Button
var _uhr := 0.0
var _anzahl := 0
var _puls := 0.0

func _ready() -> void:
	layer = 21
	process_mode = Node.PROCESS_MODE_ALWAYS
	_knopf = Stil.knopf("", 28, Color("2d6b52"))
	_knopf.focus_mode = Control.FOCUS_NONE
	_knopf.visible = false
	_knopf.pressed.connect(druecken)
	add_child(_knopf)
	Spiel.zurueckgekauft.connect(_gefeiert)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("zurueckkaufen") and _knopf.visible:
		druecken()
		get_viewport().set_input_as_handled()

func druecken() -> void:
	Spiel.alles_zurueckkaufen()

func _process(dt: float) -> void:
	_uhr -= dt
	if _uhr <= 0.0:
		_uhr = 0.3
		_zaehlen()
	_puls += dt
	if _knopf.visible:
		var g := get_viewport().get_visible_rect().size
		_knopf.reset_size()
		_knopf.pivot_offset = _knopf.size * 0.5
		_knopf.position = Vector2((g.x - _knopf.size.x) * 0.5, g.y - 118.0) if tafel.visible else Vector2(g.x - _knopf.size.x - 36.0, 112.0)
		_knopf.scale = Vector2.ONE * (1.0 + 0.025 * sin(_puls * 4.2))

func _zaehlen() -> void:
	_anzahl = 0
	if Spiel.stand.nieser > 0 and not welt.anfall.laeuft and not (is_instance_valid(welt.hatschis) and welt.hatschis.schon == 0):
		var geld := Spiel.stand.geld
		for r: Array in Nieser.rueckkaeufe(Spiel.bal, Spiel.stand):
			geld -= float(r[1])
			if geld < 0.0:
				break
			_anzahl += 1
	_knopf.visible = _anzahl > 0
	_knopf.text = "R   Alles zurückkaufen: %d Stufe%s" % [_anzahl, "" if _anzahl == 1 else "n"]

## Ein Ton je Naht, die Leiter hinauf, dann der Motor.
func _gefeiert(n: int) -> void:
	_uhr = 0.0
	var schritte := mini(n, 18)
	for k in schritte:
		get_tree().create_timer(k * JE_NAHT).timeout.connect(func() -> void:
			Klang.spiele_flach("rueckkauf", TOENE[k % 7] * (2.0 if k >= 7 else 1.0) * (1.5 if k >= 14 else 1.0), 0.5 + 0.5 * k / maxf(1.0, schritte)))
	welt.hinweis.emit("%d Stufe%s wieder angenäht!" % [n, "" if n == 1 else "n"])
	if n < 5:
		return
	await get_tree().create_timer(schritte * JE_NAHT * 0.6).timeout
	if not is_instance_valid(welt) or welt.ich == null:
		return
	Klang.spiele_flach("motor_auf")
	welt.ich.kraftschub()
