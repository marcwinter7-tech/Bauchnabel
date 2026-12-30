class_name Trockenkarte
extends RefCounted
## Wo das Moor schon Tanzfläche ist: 128 x 128 Punkte, 0 nass bis 255 glatt. Dazu eine kurze Spur der Spiegelstiefel, die wieder vergeht.

const N := 128
const HALB := 20.0                    # die Karte reicht von -20 bis 20 m
const M := HALB * 2.0 / N
const FEST := 128                     # ab hier trägt der Boden

var punkte := PackedByteArray()
var geaendert := false                # seit dem letzten Abholen durch das Bild
var _spur: Dictionary = {}            # Punkt -> Restzeit

func _init() -> void:
	punkte.resize(N * N)

static func punkt(x: float, z: float) -> int:
	return clampi(int((z + HALB) / M), 0, N - 1) * N + clampi(int((x + HALB) / M), 0, N - 1)

func trocken(x: float, z: float) -> float:
	var k := punkt(x, z)
	return 1.0 if _spur.has(k) else punkte[k] / 255.0

func traegt(x: float, z: float) -> bool:
	var k := punkt(x, z)
	return punkte[k] >= FEST or _spur.has(k)

## Trocknet einen runden Fleck, in der Mitte am meisten. menge 1 = sofort glatt
func trocknen(x: float, z: float, radius: float, menge: float) -> void:
	for k in _im_kreis(x, z, radius):
		var ab := Vector2(((k % N) + 0.5) * M - HALB - x, ((k / N) + 0.5) * M - HALB - z).length() / radius
		var neu := mini(255, punkte[k] + ceili(255.0 * menge * (1.0 - ab * ab * 0.6)))
		if neu != punkte[k]:
			punkte[k] = neu
			geaendert = true

func spur(x: float, z: float, radius: float, dauer: float) -> void:
	for k in _im_kreis(x, z, radius):
		_spur[k] = dauer
	geaendert = true

func vergehen(dt: float) -> void:
	for k: int in _spur.keys():
		_spur[k] -= dt
		if _spur[k] <= 0.0:
			_spur.erase(k)
			geaendert = true

func alles() -> void:
	punkte.fill(255)
	geaendert = true

func _im_kreis(x: float, z: float, radius: float) -> PackedInt32Array:
	var aus := PackedInt32Array()
	var r := ceili(radius / M)
	var ci := floori((x + HALB) / M)
	var cj := floori((z + HALB) / M)
	for j in range(maxi(0, cj - r), mini(N, cj + r + 1)):
		for i in range(maxi(0, ci - r), mini(N, ci + r + 1)):
			if Vector2((i + 0.5) * M - HALB - x, (j + 0.5) * M - HALB - z).length() < radius:
				aus.append(j * N + i)
	return aus

## Anteil der Fläche im Nabel, auf der man schon tanzen kann
func anteil(rand := 17.0) -> float:
	var da := 0
	var fest := 0
	for k in range(0, N * N, 3):
		if Vector2(((k % N) + 0.5) * M - HALB, ((k / N) + 0.5) * M - HALB).length() < rand:
			da += 1
			fest += int(punkte[k] >= FEST)
	return float(fest) / maxi(1, da)

## Für das Bild: Spur und Karte zusammen
func bytes() -> PackedByteArray:
	if _spur.is_empty():
		return punkte
	var b := punkte.duplicate()
	for k: int in _spur:
		b[k] = maxi(b[k], int(255.0 * minf(1.0, _spur[k] / 2.0)))
	return b

func packen() -> String:
	return Marshalls.raw_to_base64(punkte.compress(FileAccess.COMPRESSION_DEFLATE))

func auspacken(t: String) -> void:
	var b := Marshalls.base64_to_raw(t).decompress(N * N, FileAccess.COMPRESSION_DEFLATE) if t != "" else PackedByteArray()
	if b.size() == N * N:
		punkte = b
		geaendert = true
