class_name Netzsparer
extends RefCounted
## Macht aus den feinen Netzen sparsame Fassungen, die man dort nimmt, wo man den Unterschied nicht sieht:
## in mittlerer Entfernung und für den Schatten.

const FADEN := 1.5 # ab diesem UV2.x sind es lose Fäden, darunter Kern (0) und Faserschalen (bis 1)

static var _fertig: Dictionary = {}

## Fussel ohne Schalen und Fäden: wirft fast den gleichen Schatten.
static func kern(netz: Mesh) -> Mesh:
	return _filtern(netz, "kern", func(lage: float, _faden: int) -> bool: return lage < 0.05)

## Fussel für 10 bis 20 m: Kern, äußerste Schale und jeder dritte Faden.
static func weit(netz: Mesh) -> Mesh:
	return _filtern(netz, "weit", func(lage: float, faden: int) -> bool: return lage < 0.05 or (lage > 0.95 and lage < FADEN) or (lage >= FADEN and faden % 3 == 0))

static func _filtern(netz: Mesh, art: String, nehmen: Callable) -> Mesh:
	var k := "%s%d" % [art, netz.get_rid().get_id()]
	if _fertig.has(k):
		return _fertig[k][0]
	var a := netz.surface_get_arrays(0)
	if a[Mesh.ARRAY_TEX_UV2] == null or a[Mesh.ARRAY_INDEX] == null:
		return netz
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var gruppe := _gruppen(uv.size(), ix)
	var neu := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if nehmen.call(uv[ix[t]].x, gruppe[ix[t]]):
			neu.append_array([ix[t], ix[t + 1], ix[t + 2]])
	if neu.is_empty():
		return netz
	# nur die Ecken behalten, die noch gebraucht werden: auch jede unbenutzte kostet Speicher
	var platz := PackedInt32Array()
	platz.resize(uv.size())
	platz.fill(-1)
	var wahl := PackedInt32Array()
	for i in neu.size():
		var v := neu[i]
		if platz[v] < 0:
			platz[v] = wahl.size()
			wahl.append(v)
		neu[i] = platz[v]
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for f: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if a[f] == null:
			continue
		var alt: Variant = a[f]
		var kurz: Variant = alt.duplicate()
		kurz.resize(wahl.size())
		for i in wahl.size():
			kurz[i] = alt[wahl[i]]
		b[f] = kurz
	b[Mesh.ARRAY_INDEX] = neu
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
	_fertig[k] = [m, netz] # das alte Netz mit festhalten, sonst wird seine Nummer neu vergeben
	return m

## Zusammenhängende Teile durchnummerieren, damit Fäden ganz bleiben oder ganz wegfallen.
static func _gruppen(ecken: int, ix: PackedInt32Array) -> PackedInt32Array:
	var chef := PackedInt32Array()
	chef.resize(ecken)
	for i in ecken:
		chef[i] = i
	for t in range(0, ix.size(), 3):
		var a := _oberster(chef, ix[t])
		for e in [1, 2]:
			chef[_oberster(chef, ix[t + e])] = a
	var nummer := {}
	var aus := PackedInt32Array()
	aus.resize(ecken)
	for i in ecken:
		var c := _oberster(chef, i)
		if not nummer.has(c):
			nummer[c] = nummer.size()
		aus[i] = nummer[c]
	return aus

static func _oberster(chef: PackedInt32Array, i: int) -> int:
	while chef[i] != i:
		i = chef[i]
	return i
