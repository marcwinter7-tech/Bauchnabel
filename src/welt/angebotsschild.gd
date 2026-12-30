class_name Angebotsschild
extends Node3D
## "Heute billiger!" am Lagerfeuer: hängt nur dort, wenn der nächste Knopf wegen langer Pause im Angebot ist.

var _brett: Node3D
var _text: Label3D
var _feder := Feder.new(60.0, 2.6)
var _uhr := 0.0

func _ready() -> void:
	for s: float in [-1.0, 1.0]:
		Formen.teil(self, Formen.zylinder(0.055, 0.085, 2.1, 10), Look.stoff("HolzDunkel"), Vector3(0.95 * s, 1.0, 0), Vector3(0, 0, 0.05 * s))
	Formen.teil(self, Formen.zylinder(0.05, 0.06, 2.4, 10), Look.stoff("HolzHell"), Vector3(0, 1.95, 0), Vector3(0, 0, PI / 2 + 0.03))
	_brett = Node3D.new()
	_brett.position = Vector3(0, 1.93, 0)
	add_child(_brett)
	for s: float in [-0.6, 0.6]:
		Formen.teil(_brett, Formen.zylinder(0.018, 0.018, 0.34, 6), Look.stoff("Seil"), Vector3(s, -0.15, 0))
	Formen.teil(_brett, Formen.kiste(1.62, 0.86, 0.07), Look.stoff("HolzHell"), Vector3(0, -0.72, 0))
	Formen.teil(_brett, Formen.kiste(1.46, 0.7, 0.09), Look.stoff("Pappe"), Vector3(0, -0.72, 0))
	for x: float in [-0.64, 0.64]:
		for y: float in [-1.0, -0.44]:
			Formen.teil(_brett, Formen.zylinder(0.035, 0.035, 0.12, 12), Look.stoff("Messing"), Vector3(x, y, 0), Vector3(PI / 2, 0, 0))
	_text = Label3D.new()
	_text.font = Stil.anzeige()
	_text.font_size = 72
	_text.outline_size = 0
	_text.pixel_size = 0.0036
	_text.modulate = Color("a8321a")
	_text.shaded = true
	_text.position = Vector3(0, -0.72, 0.052)
	_brett.add_child(_text)
	visible = false

func _process(dt: float) -> void:
	var a := Kaeufe.angebot(Spiel.bal, Spiel.stand) if Spiel.laeuft else 1.0
	var da := a < 0.99
	if da and not visible:
		_feder.stoss(Vector3(0, 0, 4.0))
		Klang.spiele("trichter_stellen", global_position, 1.4, 0.6)
	visible = da
	if not da:
		return
	_uhr += dt
	_text.text = "Heute billiger!\n−%d %%" % roundi((1.0 - a) * 100.0)
	_brett.rotation = Vector3(0.05 * sin(_uhr * 1.3), 0, _feder.schritt(dt).z * 0.08)
