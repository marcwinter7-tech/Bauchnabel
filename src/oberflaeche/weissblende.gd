class_name Weissblende
extends CanvasLayer
## Nach dem Orgelakkord: alles weiß, drei Sekunden lang kein Laut, dann ein einzelner gläserner Ton.
## Hängt über der Spielszene und überlebt den Wechsel der Schicht.

signal klar                           # man sieht wieder etwas

const WEISS := Color("f7fbff")
const STILLE_S := 3.0
const AUF_S := 2.8

static var da: Weissblende = null

var _flaeche := ColorRect.new()
var _uhr := -1.0

static func holen(baum: SceneTree) -> Weissblende:
	if not is_instance_valid(da):
		da = Weissblende.new()
		baum.root.add_child(da)
	return da

func _ready() -> void:
	layer = 90
	_flaeche.color = Color(WEISS, 0.0)
	_flaeche.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flaeche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flaeche)

func weiss(anteil: float) -> void:
	if _uhr < 0.0:
		_flaeche.color.a = clampf(anteil, 0.0, 1.0)

## Ganz weiß, ab jetzt läuft die Stille von selbst weiter.
func stille() -> void:
	if _uhr < 0.0:
		_uhr = 0.0
		_flaeche.color.a = 1.0

func _process(dt: float) -> void:
	if not Spiel.laeuft:
		_weg()
		return
	if _uhr < 0.0:
		return
	var vor := _uhr
	_uhr += minf(dt, 0.05)
	Einstellungen.verstummen(1.0 if _uhr < STILLE_S else 1.0 - smoothstep(STILLE_S, STILLE_S + 0.1, _uhr))
	if vor < STILLE_S + 0.1 and _uhr >= STILLE_S + 0.1:
		Klang.spiele_flach("salz_ton_4")
		klar.emit()
	_flaeche.color.a = 1.0 - smoothstep(STILLE_S + 0.2, STILLE_S + 0.2 + AUF_S, _uhr)
	if _uhr > STILLE_S + AUF_S + 0.3:
		_weg()

func _weg() -> void:
	Einstellungen.verstummen(0.0)
	if da == self:
		da = null
	queue_free()
