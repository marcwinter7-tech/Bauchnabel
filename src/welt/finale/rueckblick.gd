class_name Rueckblick
extends Node3D
## Die neun Schichten, durch die der Ring nach oben fährt: Bühnenbilder von Look. Höchstens drei zugleich, die nächste ist im Voraus gebaut.

const HOCH := 14.0

var welt: Welt
var _da: Dictionary = {}              # Schicht -> Node3D

## y = Höhe des Rings
func zeigen(nr: int, y: float, zeit: float) -> void:
	for n: int in [nr, nr - 1]:
		if n >= 1 and n <= 9 and not _da.has(n):
			_da[n] = Look.rueckblick(self, n)
			break # nie zwei in einem Bild bauen
	for n: int in _da.keys():
		if y > -HOCH * (n - 1) + 10.0:
			(_da[n] as Node3D).queue_free()
			_da.erase(n)
		else:
			Look.rueckblick_bewegen(_da[n], clampf(y / HOCH + n, 0.0, 1.0), zeit)
	Look.rueckblick_licht(minf(y, -1.0))

## Beim Durchfahren grüßt jede Schicht auf ihre Art.
func gruessen(nr: int) -> void:
	var o := Vector3(0, -14.0 * nr + 4.0, 0)
	match nr:
		9: Klang.spiele_flach("fuenf_toene_0", 1.0, 0.6)
		8: Klang.spiele_flach("orgel_akkord", 1.0, 0.7)
		7:
			for k in 6:
				Klang.spiele("milben_hey", o + Vector3(sin(k * 1.05), 0, cos(k * 1.05)) * 11.0, 0.9 + 0.05 * k, 0.8)
		6: Klang.spiele("muenzlawine_klein", o + Vector3(9, 0, 0))
		5: Klang.spiele_flach("faden_boing", 0.7)
		4: Klang.spiele("ente_quietscht", o + Vector3(8, 0, 5))
		3: Klang.spiele("keks_bricht", o + Vector3(-7, 0, 0), 0.6)
		2: Klang.spiele("knoten_rollt", o + Vector3(8, 0, -4), 0.9, 0.7)
	if nr <= 7:
		for k in 5:
			welt.effekte.zeigen(BildFahrt.SCHICHT[nr][1], o + Vector3(sin(k * 1.26), randf() * 0.5, cos(k * 1.26)) * 7.0)
