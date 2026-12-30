class_name Grafikwahl
extends Node
## Misst beim allerersten Start im Hauptmenü, wie schnell der Rechner die echte Welt zeichnet,
## und stellt danach die passende Grafikstufe ein. In den Einstellungen lässt sich das wiederholen.

signal fertig(stufe: int)

const ZIEL_BILDER := 80.0 # im Menü gemessen; beim Spielen fliegt mehr herum, darum Luft bis 60
const EINPENDELN_S := 1.2
const MESSEN_S := 2.2

var _uhr := 0.0
var _bilder := 0
var _tick := 0

static func noetig() -> bool:
	return int(Einstellungen.hole("grafik_gemessen")) == 0 and DisplayServer.get_name() != "headless"

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Einstellungen.setzen("qualitaet", 2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)

func _process(_dt: float) -> void:
	var jetzt := Time.get_ticks_usec()
	if _tick > 0:
		_uhr += minf((jetzt - _tick) / 1e6, 0.5)
	_tick = jetzt
	if _uhr < EINPENDELN_S:
		return
	_bilder += 1
	if _uhr < EINPENDELN_S + MESSEN_S:
		return
	var je_sekunde := _bilder / (_uhr - EINPENDELN_S)
	var q := Grafik.stufe()
	print("Grafikmessung: %s %.0f Bilder je Sekunde" % [Grafik.NAMEN[q], je_sekunde])
	if je_sekunde < ZIEL_BILDER and q > 0:
		# bei weit zu wenig Bildern gleich zwei Stufen herunter
		Einstellungen.setzen("qualitaet", 0 if je_sekunde < ZIEL_BILDER * 0.4 else q - 1)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_uhr = 0.0
		_bilder = 0
		return
	Einstellungen.setzen("grafik_gemessen", 1) # stellt auch die Bildsperre wieder her
	fertig.emit(q)
	queue_free()
