class_name Moorklumpen
extends Brocken
## Glitzerklumpen im Moor: Licht, Stampfer oder Hammer trocknen sie. In vier Schüben springt die Schale ab,
## darunter sind sie wieder nass. Die Arbeit bucht der Gastgeber.

const MELDEN_S := 0.4                 # so oft hören die Mitspieler, wie trocken etwas ist
const ZEIGT_JE_S := 1.6
const SCHALE_S := 0.45               # so schnell rutscht eine trockene Schale von oben nach unten ab
const FREI_KLEINER := 0.72
const STEHT := 0.9                    # Fuß des Klumpens: ein Zehntel steckt im Moor

var _neu: Dictionary = {}             # Klumpen mit neuer Arbeit seit der letzten Meldung
var _melde_uhr := 0.0
var _schale: Dictionary = {}          # Klumpen -> wie weit die Schale schon ab ist, 0 bis 1

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, adern_gesichert: Array = []) -> void:
	super.aufbauen(w, m, t, anzahl, gesichert, adern_gesichert)
	for b in liste: # sie stehen frei im Moor und wirken deshalb größer als Brocken, die zur Hälfte im Boden stecken
		b.radius *= FREI_KLEINER
		b.y = _soll(b)
		_stellen(b)

## Trifft der Strahl diesen Klumpen? Er ist unten breit und läuft nach oben zu: eine halbe Kuppel über seinem Fuß. INF = vorbei, sonst Meter
func getroffen(k: int, von: Vector3, d: Vector3) -> float:
	var b := liste[k]
	var g := groesse(b)
	var mass := Vector3(1.0 / g, 1.0 / (g * (STEHT + b.sorte.dicke)), 1.0 / g) * 1.08
	var o := (von - Vector3(b.x, b.y - g * STEHT, b.z)) * mass
	var r := d * mass
	var a := r.length_squared()
	var h := o.dot(r)
	var w := h * h - a * (o.length_squared() - 1.0)
	return (-h - sqrt(w)) / a if w > 0.0 and h < 0.0 else INF

func aussen(k: int, p: Vector3) -> Vector3:
	var b := liste[k]
	var g := groesse(b)
	return ((p - Vector3(b.x, b.y - g * STEHT, b.z)) / Vector3(g * g, pow(g * (STEHT + b.sorte.dicke), 2.0), g * g)).normalized()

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

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := super._bild_bauen(k, z)
	n.rotation *= Vector3(0.5, 1.0, 0.5)
	for mi: MultiMeshInstance3D in n.get_children():
		mi.multimesh.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.5)))
		mi.multimesh.set_instance_color(0, Color.WHITE)
	return n

## Er steht im Moor und sinkt mit, wenn es ringsum weniger wird.
func _soll(b: Berg) -> float:
	return masse.hoehe(b.x, b.z) + groesse(b) * STEHT

## Nass ist er dunkel und glänzt, trocken hell und rissig. Springt eine Schale ab, rutscht sie von oben nach unten weg.
func _risse_zeigen(b: Berg) -> void:
	var soll := Glitzermoor.trocken(b.arbeit) if b.rest > 0.0 else 0.0
	if soll < b.frost - 0.25 and not _schale.has(b):
		_schale[b] = 0.0
	if _schale.has(b):
		_schale[b] += get_process_delta_time() / SCHALE_S
		if _schale[b] >= 1.0:
			_schale.erase(b)
			b.frost = 0.0
	else:
		b.frost = move_toward(b.frost, soll, get_process_delta_time() * ZEIGT_JE_S)
	var ab: float = _schale.get(b, 0.0)
	var st := roundi(b.frost * 60.0) * 100 + roundi(ab * 60.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.frost, ab, 0, c.a))

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	super.schub(k, flocken, letzter, von, basis, teile)
	var o := ort(k)
	Klang.spiele("klumpen_fump", o)
	for q in 3 if letzter else 1:
		welt.effekte.zeigen("glitzer", o + Vector3(randf_range(-1, 1), groesse(liste[k]), randf_range(-1, 1)))
