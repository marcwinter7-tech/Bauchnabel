class_name Moorklumpen
extends Brocken
## Glitzerklumpen im Moor: Licht, Stampfer oder Hammer trocknen sie. In vier Schüben springt die Schale ab,
## darunter sind sie wieder nass. Die Arbeit bucht der Gastgeber.

const MELDEN_S := 0.4                 # so oft hören die Mitspieler, wie trocken etwas ist
const ZEIGT_JE_S := 1.6

var _neu: Dictionary = {}             # Klumpen mit neuer Arbeit seit der letzten Meldung
var _melde_uhr := 0.0

func frei_halten(x: float, z: float) -> bool:
	return Moor.freier_platz(x, z) or Vector2(x, z).distance_to(thema.trichter) < 3.4

func angetrocknet(k: int) -> bool:
	return liste[k].frei and liste[k].arbeit > 0.0

## Alle sichtbaren im Umkreis, gemessen bis zu ihrer Oberfläche
func im_kreis(o: Vector3, r: float, nur_angetrocknet := false) -> PackedInt32Array:
	var aus := PackedInt32Array()
	for k in liste.size():
		if liste[k].frei and (not nur_angetrocknet or liste[k].arbeit > 0.0) and ort(k).distance_to(o) - groesse(liste[k]) <= r:
			aus.append(k)
	return aus

## Dieselben, der nächste zuerst
func im_licht(o: Vector3, r: float) -> PackedInt32Array:
	var l := Array(im_kreis(o, r))
	l.sort_custom(func(a: int, b: int) -> bool: return ort(a).distance_squared_to(o) < ort(b).distance_squared_to(o))
	return PackedInt32Array(l)

func naechster(o: Vector3) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if liste[k].frei and ort(k).distance_squared_to(o) < best:
			best = ort(k).distance_squared_to(o)
			aus = k
	return aus

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * _haerte(b)))
	_neu[k] = true
	var soll := voll * (1.0 - Glitzermoor.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

func _process(dt: float) -> void:
	super._process(dt)
	_melde_uhr -= dt
	if _melde_uhr > 0.0 or _neu.is_empty():
		return
	_melde_uhr = MELDEN_S
	if Netz.verbunden and Spiel.bin_gastgeber():
		var ks := PackedInt32Array()
		var werte := PackedFloat32Array()
		for k: int in _neu:
			ks.append(k)
			werte.append(liste[k].arbeit)
		welt.schichtwelt.moor.trocken_stand.rpc(ks, werte)
	_neu.clear()

## Nass ist er dunkel und glänzt, trocken hell und rissig.
func _risse_zeigen(b: Berg) -> void:
	b.frost = move_toward(b.frost, Glitzermoor.trocken(b.arbeit) if b.rest > 0.0 else 0.0, get_process_delta_time() * ZEIGT_JE_S)
	var st := roundi(b.frost * 30.0) * 100 + roundi(b.arbeit * 8.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.frost * 0.35, b.frost * 0.55, 0, c.a))

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	super.schub(k, flocken, letzter, von, basis, teile)
	var o := ort(k)
	Klang.spiele("klumpen_fump", o)
	for q in 3 if letzter else 1:
		welt.effekte.zeigen("glitzer", o + Vector3(randf_range(-1, 1), groesse(liste[k]), randf_range(-1, 1)))
