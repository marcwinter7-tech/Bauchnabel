class_name Tritt
extends RefCounted
## Wie die Füße dem Boden folgen: Weiche Haufen steigt man hinauf statt abzuprallen, steile Hänge bremsen, statt einen
## hochzureißen, und über eine Kante fällt man, statt hinunterzuspringen. Alles ändert sich nur so schnell, wie ein Körper es kann.

const STEIGEN := 5.2                  # Meter je Sekunde, so schnell kommt man eine steile Flanke hoch
const HANG := 1.15                    # bis zu dieser Steigung läuft man ungebremst (Höhe je Meter)
const KLEBT := 1.25                   # bis zu diesem Gefälle bleiben die Füße am Boden
const FEDER := 15.0                   # wie straff die Kamera den Füßen folgt

var _f := 1.0                         # Bremse am Hang, geglättet
var _v := 0.0                         # senkrechtes Tempo am Boden
var _alt := INF                       # letzte Fußhöhe
var _kam := 0.0
var _kam_v := 0.0
var _fuss_v := 0.0

## neu = Ort nach dem Schritt in der Luft gerechnet. boden = Aufruf(Vector3) -> Höhe unter diesem Ort.
## Liefert [Ort, steht, Wucht]. Wucht > 0, wenn man gerade aufgekommen ist.
func schritt(ort: Vector3, neu: Vector3, tempo_y: float, stand: bool, boden: Callable, dt: float) -> Array:
	var flach := Vector2(neu.x - ort.x, neu.z - ort.z).length()
	var darf := maxf(STEIGEN * dt, flach * HANG)
	var h: float = boden.call(neu)
	var hoch := h - (ort.y if stand else maxf(ort.y, neu.y))
	var ziel := 1.0
	if hoch > darf:
		ziel = clampf(darf / hoch, 0.06, 1.0)
	_f = lerpf(_f, ziel, 1.0 - exp(-dt * (14.0 if ziel > _f else 30.0)))
	if _f < 0.99:
		neu.x = lerpf(ort.x, neu.x, _f)
		neu.z = lerpf(ort.z, neu.z, _f)
		h = boden.call(neu)
	if not stand and (neu.y > h or tempo_y > 0.0): # in der Luft; wer gegen eine Flanke springt, steigt weiter
		_v = tempo_y
		return [neu, false, 0.0]
	if stand and tempo_y > 0.0:
		_v = tempo_y
		return [neu, false, 0.0]
	var gefaelle := maxf(flach * _f * KLEBT, 1.2 * dt)
	if stand and ort.y - h > gefaelle and neu.y > h: # Kante oder Steilhang: loslassen, das Tempo nach unten bleibt
		_v = clampf(_v, -9.0, 0.0)
		neu.y = maxf(h, ort.y + minf(_v - Spieler.FALL * dt, 0.0) * dt)
		return [neu, neu.y <= h + 0.001, 0.0]
	var wucht := 0.0 if stand else -tempo_y
	var y := minf(h, ort.y + darf) if h > ort.y else h
	if stand:
		_v = (y - ort.y) / maxf(dt, 0.001)
	else:
		_v = 0.0
	neu.y = y
	return [neu, true, wucht]

## Senkrechtes Tempo, mit dem man eine Kante verlässt
func fall_tempo() -> float:
	return minf(_v, 0.0)

## Höhe für die Kamera: folgt wie an einer weichen Feder und kennt das Tempo der Füße, hinkt also auf Hängen nicht nach.
func kamera(y: float, dt: float) -> float:
	if _alt == INF or absf(y - _alt) > 3.0: # woanders hingesetzt
		_kam = y
		_kam_v = 0.0
		_fuss_v = 0.0
	else:
		var v := (y - _alt) / maxf(dt, 0.001)
		var rest := dt
		while rest > 0.0: # in kleinen Schritten, damit es auch bei wenig Bildern ruhig bleibt
			var t := minf(rest, 0.01)
			rest -= t
			_fuss_v = lerpf(_fuss_v, v, 1.0 - exp(-t * 16.0))
			_kam_v += ((y - v * rest - _kam) * FEDER * FEDER - (_kam_v - _fuss_v) * 2.0 * FEDER) * t
			_kam += _kam_v * t
		_kam = clampf(_kam, y - 0.7, y + 1.0)
	_alt = y
	return _kam
