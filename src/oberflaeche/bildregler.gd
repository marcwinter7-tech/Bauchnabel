class_name Bildregler
extends Node
## Hält das Spiel flüssig: Fällt die Bildrate, weil die Grafikkarte nicht nachkommt, rechnet die 3D-Welt mit etwas weniger
## Bildpunkten, und bei Luft wieder mit mehr. Schrift und Menüs bleiben immer scharf. Nur bei Grafik "Automatisch".

const ZU_LANGSAM_MS := 17.6             # ab hier sind es weniger als 57 Bilder je Sekunde
const LUFT_MS := 12.5                   # so lange darf die Karte nach dem Hochstellen höchstens brauchen
const SCHRITT := 0.88
const WENIGSTENS := 0.6
const NIEDER_NACH_S := 1.5
const HOCH_NACH_S := 10.0

var karte_ms := 0.0                     # geglättet, für F3
var _abstand := 16.0
var _eng := 0.0
var _luft := 0.0
var _ruhe := 3.0

func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)

func _process(dt: float) -> void:
	var ms := dt * 1000.0
	var k := RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	if ms > 120.0: # einzelner Hänger, hat nichts mit der Bildgröße zu tun
		return
	karte_ms = lerpf(karte_ms, k, 1.0 - exp(-dt * 3.0))
	if not Spiel.laeuft or get_tree().paused or is_instance_valid(Ladebild.da) or not bool(Einstellungen.hole("grafik_auto")):
		_ruhe = 2.0
		return
	var x := regeln(dt, karte_ms, Grafik.nachlass)
	if x != Grafik.nachlass:
		Grafik.nachlass = x
		Einstellungen.merken("grafik_nachlass", x)
		Grafik.aufloesung_anwenden(get_tree().root)

## Reine Regel: dt = Abstand zum letzten Bild, karte = Rechenzeit der Grafikkarte in ms, jetzt = Anteil. Gibt den neuen Anteil zurück.
func regeln(dt: float, karte: float, jetzt: float) -> float:
	_abstand = lerpf(_abstand, dt * 1000.0, 1.0 - exp(-dt * 3.0))
	_ruhe -= dt
	if _ruhe > 0.0:
		return jetzt
	# Nur wenn wirklich die Karte bremst. Rechnet der Prozessor zu lange, hilft ein gröberes Bild nicht.
	var eng := _abstand > ZU_LANGSAM_MS and karte > _abstand * 0.7
	_eng = _eng + dt if eng else maxf(0.0, _eng - dt * 2.0)
	var hoeher := minf(1.0, jetzt / SCHRITT)
	var luft := jetzt < 1.0 and karte * pow(hoeher / jetzt, 2.0) < LUFT_MS
	_luft = _luft + dt if luft else 0.0
	if _eng > NIEDER_NACH_S and jetzt > WENIGSTENS:
		return _neu(maxf(WENIGSTENS, jetzt * SCHRITT))
	if _luft > HOCH_NACH_S:
		return _neu(hoeher)
	return jetzt

func _neu(x: float) -> float:
	_eng = 0.0
	_luft = 0.0
	_ruhe = 2.0
	return x
