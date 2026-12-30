class_name MasseBild
extends MeshInstance3D
## Zeichnet die Oberfläche der Masse unter den einzelnen Teilen. Die Höhen gehen als Textur an die Grafikkarte.

var masse: Masse
var _hoch: PackedFloat32Array
var _neu := false
var mithoerer := Callable()       # will wissen, wo sich etwas geändert hat (Milbenstadt: gekehrtes Pflaster)
var _glatt := false               # Salz: der Grund ist überall glatt zu sehen und taucht nirgends weg
var _kante := PackedFloat32Array() # Milbenstadt: an hohen Stufen taucht der leere Grund tiefer weg, sonst sticht er heraus
var _wand := false                # senkrechte Wände: der Grund läuft bis unter sie durch
var _aussen: Dictionary = {}      # Punkt am Rand der Masse -> Punkte dahinter, die seine Höhe zeigen
var _bild: Image
var _textur: ImageTexture

func aufbauen(m: Masse, t: Thema) -> void:
	masse = m
	_wand = t.nr >= 3 and not t.sterne
	_glatt = t.salz
	if t.milben:
		_kanten_messen()
	_hoch = m.hoch.duplicate()
	if _wand:
		_rand_zuordnen()
	alles_neu()
	_bild = Image.create_from_data(Masse.N, Masse.N, false, Image.FORMAT_RF, _hoch.to_byte_array())
	_textur = ImageTexture.create_from_image(_bild)
	var s: ShaderMaterial = Look.material(t.stoff_boden)
	s.set_shader_parameter("hoehen", _textur)
	material_override = s
	mesh = _scheibe()
	custom_aabb = AABB(Vector3(-21, -200, -21), Vector3(42, 210, 42))

## Kreisrundes Netz, doppelt so fein wie die Masse, damit die Ränder weich aussehen.
func _scheibe() -> ArrayMesh:
	var n := (Masse.N - 1) * 2 + 1
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n:
		for i in n:
			v.append(Vector3(i * Masse.M * 0.5 - Masse.HALB, 0, j * Masse.M * 0.5 - Masse.HALB))
	for j in n - 1:
		for i in n - 1:
			var k := j * n + i
			if Vector2(v[k].x + 0.12, v[k].z + 0.12).length() < (19.8 if _wand else Masse.rand + 0.5):
				ix.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## Hinter dem Rand der Masse, bis unter die Hautfalten, geht der Grund auf gleicher Höhe weiter.
func _rand_zuordnen() -> void:
	for k in _hoch.size():
		var p := Vector2(k % Masse.N, k / Masse.N) * Masse.M - Vector2.ONE * Masse.HALB
		if p.length() < Masse.rand:
			continue
		var q := (p.normalized() * (Masse.rand - 0.6) + Vector2.ONE * Masse.HALB) / Masse.M
		var innen := roundi(q.y) * Masse.N + roundi(q.x)
		if not _aussen.has(innen):
			_aussen[innen] = PackedInt32Array()
		var l: PackedInt32Array = _aussen[innen]
		l.append(k)
		_aussen[innen] = l

## Wo nichts mehr liegt, taucht der Grund unter Haut oder Boden, damit beide nicht flimmern.
func _sichtbar(k: int) -> float:
	if _glatt:
		return masse.hoch[k]
	return masse.hoch[k] - (0.7 if _kante.is_empty() else 0.7 + _kante[k]) * (1.0 - smoothstep(0.05, 0.55, masse.hoch[k] - masse.boden[k]))

func _kanten_messen() -> void:
	var n := Masse.N
	_kante.resize(n * n)
	for k in n * n:
		var i := k % n
		var j := k / n
		var h := 0.0
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			h = maxf(h, absf(masse.boden[clampi(j + d.y, 0, n - 1) * n + clampi(i + d.x, 0, n - 1)] - masse.boden[k]))
		_kante[k] = h * 1.2

## punkte = Schlüssel aus Masse.geaendert
func nachziehen(punkte: Dictionary) -> void:
	for k: int in punkte:
		_hoch[k] = _sichtbar(k)
		if _aussen.has(k):
			for q in _aussen[k]:
				_hoch[q] = _hoch[k]
	if mithoerer.is_valid() and not punkte.is_empty():
		mithoerer.call(punkte)
	_neu = _neu or not punkte.is_empty()

func alles_neu() -> void:
	if mithoerer.is_valid():
		mithoerer.call({})
	for k in _hoch.size():
		_hoch[k] = _sichtbar(k)
	for k: int in _aussen:
		for q in _aussen[k]:
			_hoch[q] = _hoch[k]
	_neu = true

func _process(_dt: float) -> void:
	if _neu:
		_neu = false
		_bild.set_data(Masse.N, Masse.N, false, Image.FORMAT_RF, _hoch.to_byte_array())
		_textur.update(_bild)
