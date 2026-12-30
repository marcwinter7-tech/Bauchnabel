class_name Fell
extends Brocken
## Die festen Stücke im Nest: 53 Büschel und 7 Krusten sitzen am Urfussel und gehen mit ihm mit, 67 stecken im Nestwall.
## Arbeit, Schübe und Speichern wie bei jedem Brocken. Wo er hängt, sagt die Figur.

const DICK := 0.19                    # Halbmesser eines Büschels, bezogen auf seine Größe
const KRUSTE_DICK := 0.15
const KLEINSTES := 0.35
const KRUSTE_BILD := 1.7              # halbe Breite der Platte im Modell

var figur: Urfussel
var zeigt_krusten := false            # erst wenn er sich eingerollt hat
var _krusten: Array[Node3D] = []
var _abgelegt := false                # nach dem letzten Büschel: Was noch an ihm hing, liegt im Nest

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 900 + t.nr
	for k in anzahl:
		var b := Berg.new()
		b.sorte = t.grosse[k % t.grosse.size()]
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		if k >= Urnest.AM_LEIB:
			_in_den_wall(b, z)
		b.bild = _platte(Urnest.kruste(k)) if Urnest.kruste(k) >= 0 else _bild_bauen(k, z)
		add_child(b.bild)
		liste.append(b)
		if k >= Urnest.AM_LEIB:
			b.y = _soll(b)
			_stellen(b)

func _in_den_wall(b: Berg, z: RandomNumberGenerator) -> void:
	b.radius = z.randf_range(1.25, 1.95)
	for versuch in 50:
		var a := z.randf_range(0.34, TAU - 0.34) # zum Trichter hin bleibt der Wall offen
		var r := z.randf_range(11.2, 16.4)
		b.x = sin(a) * r
		b.z = cos(a) * r
		var eng := false
		for k in range(Urnest.AM_LEIB, liste.size()):
			if Vector2(liste[k].x - b.x, liste[k].z - b.z).length() < 2.7 * (1.0 - versuch / 70.0):
				eng = true
		if not eng:
			break
	b.y0 = INF

func _platte(nr: int) -> Node3D:
	var alle := Modelle.laden("urkrusten")
	var n := alle.find_child("Kruste_" + str(Urnest.KRUSTEN[nr][0]), true, false) as Node3D
	n.owner = null
	n.get_parent().remove_child(n)
	alle.free()
	n.position = Vector3.ZERO
	n.set_meta("grund", n.basis)
	n.visible = false
	_krusten.append(n)
	return n

func am_leib(k: int) -> bool:
	return k < Urnest.AM_LEIB and not _abgelegt

func groesse(b: Berg) -> float:
	return b.radius * pow(clampf(b.rest / voll, 0.12, 1.0), 0.3)

func _process(dt: float) -> void:
	super(dt)
	if figur == null or _abgelegt:
		return
	for k in mini(Urnest.AM_LEIB, liste.size()):
		_ansetzen(k, dt)

## An seinen Platz auf dem Rücken, Bauch oder Kopf. Je kleiner er ist, desto kleiner und dichter das Fell.
func _ansetzen(k: int, dt: float) -> void:
	var b := liste[k]
	var nr := Urnest.kruste(k)
	b.radius = maxf(KLEINSTES, figur.gross * (KRUSTE_DICK if nr >= 0 else DICK))
	var t := figur.platz(k)
	b.x = t.origin.x; b.y = t.origin.y; b.z = t.origin.z
	b.frei = b.rest > 0.0 and (nr < 0 or zeigt_krusten)
	b.bild.visible = b.frei
	if not b.frei:
		return
	if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
		b.neig.schritt(dt)
	b.bild.position = t.origin + b.neig.x * 0.5
	var g := groesse(b)
	if nr >= 0:
		b.bild.basis = t.basis * (b.bild.get_meta("grund") as Basis).scaled(Vector3.ONE * b.radius / KRUSTE_BILD)
		_risse(b, nr)
	else: # flach angelegt, wie ein Schopf
		var weg := (b.bild.position.distance_to(welt.ich.kamera.global_position) if welt.ich else INF) - KAMERA_LUFT
		b.bild.basis = t.basis.scaled_local(Vector3(1.15, 0.8, 1.15) * minf(g, maxf(weg / 1.2, g * 0.3)) * 2.0)

## Je weiter gelöst, desto mehr klafft die Platte ab und zittert.
func _risse(b: Berg, nr: int) -> void:
	var a := b.arbeit
	b.bild.position += figur.platz(Urnest.FELL + nr).basis.y * a * b.radius * 0.35
	b.bild.rotate_object_local(Vector3.RIGHT, 0.3 * a * a)

func _soll(b: Berg) -> float:
	return masse.hoehe(b.x, b.z) + groesse(b) * 0.3

func _stellen(b: Berg) -> void:
	if b.y0 != INF: # hängt an ihm
		return
	super(b)

func _haerte(b: Berg) -> float:
	return haerte

## Das passende Werkzeug wirkt besser. Wer gerade arbeitet, sagt die Schichtwelt.
func werkzeug_mal(k: int, werkzeug: String) -> float:
	var nr := Urnest.kruste(k)
	return 1.0 if nr < 0 else Urnest.arbeit_mal(Spiel.bal, nr, werkzeug)

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	super(k, flocken, letzter, von, basis, teile)
	if figur == null or not am_leib(k):
		return
	figur.gezupft(ort(k), letzter)
	Klang.spiele("fell_loest", ort(k), randf_range(0.9, 1.1), 0.6 + 0.4 * flocken / voll)
	if letzter and Urnest.kruste(k) >= 0:
		Klang.spiele("glocke_klein", ort(k), 0.8)
		welt.effekte.zeigen("funken", ort(k))

## Beim Finale ist er nackt: Was noch an ihm hing, purzelt rundherum ins Nest und lässt sich weiter wegräumen.
func ablegen(beim_laden := false) -> void:
	if _abgelegt:
		return
	_abgelegt = true
	for k in mini(Urnest.AM_LEIB, liste.size()):
		var b := liste[k]
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		var a := 0.5 + (TAU - 1.0) * (k * 0.618 - floorf(k * 0.618))
		var r := 7.4 + 2.4 * (k * 0.37 - floorf(k * 0.37))
		b.radius = 1.1
		b.x = sin(a) * r
		b.z = cos(a) * r
		b.y0 = INF
		b.fall = 0.0
		if beim_laden: # liegt schon, statt noch einmal herunterzufallen
			b.y = _soll(b)
		if Urnest.kruste(k) >= 0:
			b.bild.basis = (b.bild.get_meta("grund") as Basis).scaled(Vector3.ONE * b.radius / KRUSTE_BILD)

## Schaut man auf eine Kruste, ist sie gemeint, auch wenn ein Büschel daneben näher an der Mitte sitzt.
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var k := super(auge, blick, weite)
	if k < 0 or Urnest.kruste(k) >= 0 or not zeigt_krusten or _abgelegt:
		return k
	var nah := ort(k).distance_to(auge) + 2.0
	for q in range(Urnest.FELL, mini(Urnest.AM_LEIB, liste.size())):
		var d := ort(q) - auge
		if liste[q].frei and d.dot(blick) > 0.0 and d.length() < minf(nah, weite + liste[q].radius) and (d - blick * d.dot(blick)).length() < liste[q].radius * 0.9:
			return q
	return k

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in range(0 if _abgelegt else Urnest.AM_LEIB, liste.size()):
		var b := liste[k]
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62:
				p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

func standhoehe(x: float, z: float, h: float) -> float:
	for k in range(0 if _abgelegt else Urnest.AM_LEIB, liste.size()):
		var b := liste[k]
		if b.frei:
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2))
	return h
