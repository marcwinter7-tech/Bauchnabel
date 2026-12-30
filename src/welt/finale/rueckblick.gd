class_name Rueckblick
extends Node3D
## Die neun Schichten, durch die der Ring nach oben fährt: Bühnenbild von Look, höchstens zwei auf einmal, eine im Voraus gebaut.

var welt: Welt
var _da: Dictionary = {}              # Schicht -> Node3D
var _nr := 10

func zeigen(nr: int, hoehe: float) -> void:
	_nr = nr
	if nr - 1 >= 1 and hoehe > -14.0 * nr + 5.0 or nr == 10:
		_bauen(nr - 1)
	_bauen(nr)
	for n: int in _da.keys():
		if n > nr + 1 or n == nr + 1 and hoehe > -14.0 * n + 14.0 + 3.0:
			(_da[n] as Node3D).queue_free()
			_da.erase(n)
	for n: int in _da: # die nächste Schicht sieht man durch ihr Loch schon über sich
		(_da[n] as Node3D).visible = n >= nr - 1

func _bauen(nr: int) -> void:
	if nr < 1 or nr > 9 or _da.has(nr):
		return
	var n := Look.rueckblick(nr)
	add_child(n)
	_da[nr] = n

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
