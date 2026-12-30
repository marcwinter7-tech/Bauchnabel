class_name Lachfalte
extends Control
## Kitzelanzeige unter dem Fadenkreuz: ein Mundwinkel, der sich zum Grinsen füllt. Voll wackelt er vor Lachen.

const BREIT := 104.0
const TIEF := 40.0

var welt: Welt
var _zeigt := 0.0
var _alt := 0.0
var _da := 0.0
var _uhr := 0.0

func _process(dt: float) -> void:
	_uhr += dt
	var k := welt.kitzel
	var feder := welt.ich.werkzeug == "feder"
	if absf(k.regel.anzeige - _alt) > 1.5:
		_alt = k.regel.anzeige
		_da = 2.5
	if Knallbild.kracht():
		modulate.a = 0.0
		visible = false
		return
	_da = maxf(0.0, _da - dt)
	_zeigt = lerpf(_zeigt, k.regel.anzeige / 100.0, 1.0 - exp(-dt * 8.0))
	var soll := 1.0 if Spiel.frei("kitzelrausch") and not k.lacht() and (feder or _da > 0.0 or _zeigt > 0.985) else 0.0
	modulate.a = move_toward(modulate.a, soll, dt * 4.0)
	visible = modulate.a > 0.0 and not welt.finale.laeuft()
	if visible:
		queue_redraw()

func _draw() -> void:
	var m := size * 0.5 + Vector2(0, 74)
	var voll := _zeigt > 0.985
	var wackel := sin(_uhr * 26.0) * 2.5 if voll else 0.0
	var muede := welt.kitzel.regel.pause > 0.0
	var punkte := PackedVector2Array()
	var n := 40
	# müde: der Mund hängt gerade; je voller, desto breiter das Grinsen
	var tief := TIEF * (0.25 if muede else 0.45 + 0.55 * _zeigt)
	for i in n + 1:
		var x := i / float(n) * 2.0 - 1.0
		punkte.append(m + Vector2(x * BREIT, tief * (1.0 - x * x) + wackel * sin(x * 7.0 + _uhr * 20.0) * 0.6))
	draw_polyline(punkte, Color(Stil.TINTE, 0.55), 13.0, true)
	draw_polyline(punkte, Color(Stil.CREME_DUNKEL, 0.35), 7.0, true)
	var bis := int(_zeigt * n)
	if bis >= 1 and not muede:
		draw_polyline(punkte.slice(0, bis + 1), Stil.GARN if voll else Stil.KORALLE, 7.0, true)
	for s: float in [-1.0, 1.0]: # Grübchen
		var g := m + Vector2(s * (BREIT + 7.0), -3.0 + wackel)
		draw_arc(g, 9.0, -PI * 0.5 + (0.0 if s > 0 else PI) - 0.9, -PI * 0.5 + (0.0 if s > 0 else PI) + 1.6, 10, Color(Stil.TINTE, 0.55), 7.0, true)
		draw_arc(g, 9.0, -PI * 0.5 + (0.0 if s > 0 else PI) - 0.9, -PI * 0.5 + (0.0 if s > 0 else PI) + 1.6, 10, Stil.GARN if voll else Stil.CREME, 3.0, true)
