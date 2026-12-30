class_name Verstaerkerbox
extends Node3D
## Verstärker: eine Box neben der Mühle. Der Zeiger zeigt den Schwung, die Membran schlägt im Takt.
## Bei vollem Ausschlag hüpft alles Lose um sie herum mit.

const ORT := Vector2(-3.7, 28.3)
const UMKREIS := 6.0

var welt: Welt
var _bild: Node3D
var _membran: Node3D
var _zeiger: Node3D
var _nadel := Feder.new(120.0, 10.0)
var _stoss := Feder.new(500.0, 22.0)

func aufbauen() -> void:
	name = "Verstaerkerbox"
	Spiel.gekauft.connect(func(id: String, _stufe: int) -> void:
		if id == "verstaerker":
			_hinstellen()
			Klang.spiele("box_an", global_position)
			welt.ich.wackeln(0.3))
	Klang.takt.geschlagen.connect(_schlag)
	if Spiel.frei("verstaerker"):
		_hinstellen()

func _hinstellen() -> void:
	if _bild:
		return
	_bild = RockoPlatzhalter.modell("verstaerkerbox")
	_membran = _bild.find_child("Membran", true, false)
	_zeiger = _bild.find_child("Zeiger", true, false)
	add_child(_bild)
	rotation.y = atan2(Gelaende.START.x - ORT.x, Gelaende.START.y - ORT.y)
	welt.hindernis_dazu(Vector3(ORT.x, 0.95, ORT.y))

func _schlag(_nr: int) -> void:
	if _bild == null:
		return
	var s := Spiel.muehlenwerk.schwung
	_stoss.stoss(Vector3(0, 0, 1.0 + 4.0 * s))
	if s > 0.9:
		var feld := welt.fusselfeld
		for i in feld.im_kegel(Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y), ORT.y), Vector3.UP, UMKREIS, -1.0).slice(0, 60):
			feld.zupfen(i, Vector3.UP * randf_range(1.4, 2.6))

func _process(dt: float) -> void:
	if _bild == null:
		return
	position = Vector3(ORT.x, welt.gelaende.hoehe(ORT.x, ORT.y) - 0.06 + welt.gelaende.versatz(ORT.x, ORT.y), ORT.y)
	_nadel.ziel.z = lerpf(0.95, -0.95, Spiel.muehlenwerk.schwung)
	_zeiger.rotation.z = _nadel.schritt(dt).z + 0.04 * sin(Time.get_ticks_msec() * 0.05) * Spiel.muehlenwerk.schwung
	var h := _stoss.schritt(dt).z
	_membran.scale = Vector3(1, 1, 1) * (1.0 + 0.6 * h)
	_bild.scale = Vector3(1.0 + 0.10 * h, 1.0 - 0.06 * h, 1.0 + 0.10 * h)
