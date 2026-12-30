class_name Brocken
extends Node3D
## Die großen, festen Stücke einer Schicht (Bergballen, Keksfelsen). Man löst sie mit Harke oder Hammer,
## dann geben sie Schub für Schub nach. Jeder Schub größer als der vorige, der letzte ist die Lawine.

const ABSTAND := 1.04             # so nah kommt man heran, bezogen auf die Größe
const KAMERA_LUFT := 0.55         # wer ihn mit der Nase berührt, drückt ihn ein, statt hineinzusehen
const FREIE_MITTE := 6.5          # dort liegt der Große Knoten

class Berg:
	var x := 0.0
	var z := 0.0
	var y0 := 0.0                 # hier steckt er, bis der Boden darunter weg ist
	var y := 0.0
	var fall := 0.0
	var rest := 110.0             # Flocken
	var arbeit := 0.0             # 0 bis 1
	var schuebe := 0
	var radius := 2.0
	var bild: Node3D
	var neig := Feder.new(70.0, 7.0)
	var frei := false             # ragt sichtbar heraus
	var zug := Vector3.ZERO
	var zug_uhr := 0.0

var welt: Welt
var masse: Masse
var thema: Thema
var liste: Array[Berg] = []
var voll := 110.0
var haerte := 5.0
var _uhr := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array) -> void:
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
		var oben := k < anzahl * 3 / 10
		for versuch in 40:
			var r := sqrt(z.randf_range(FREIE_MITTE * FREIE_MITTE, 16.6 * 16.6))
			var a := z.randf() * TAU
			b.x = sin(a) * r
			b.z = cos(a) * r
			var eng := false
			for c in liste:
				if Vector2(c.x - b.x, c.z - b.z).length() < (4.6 if oben else 2.5) * (1.0 - versuch / 60.0):
					eng = true
			for q in 3: # die Fadenenden bleiben erreichbar
				eng = eng or Vector2(b.x - sin(Knoten.ENDEN[q]) * Knoten.ENDE_R, b.z - cos(Knoten.ENDEN[q]) * Knoten.ENDE_R).length() < 4.2
			if not eng and (t.nr != 2 or absf(atan2(b.x, b.z)) > 0.3): # die Rutsche bleibt frei
				break
		b.radius = z.randf_range(1.85, 2.45)
		var h := t.oberflaeche(b.x, b.z)
		var grund := w.gelaende.haut(b.x, b.z)
		b.y0 = h + b.radius * z.randf_range(-0.1, 0.35) if oben else lerpf(grund + b.radius, h - b.radius, z.randf())
		b.y = b.y0
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.bild = _bild_bauen(k, z)
		add_child(b.bild)
		liste.append(b)
		b.y = _soll(b)
		_stellen(b)

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.rotation = Vector3(z.randf(), z.randf(), z.randf()) * TAU
	var farbe := thema.farbe(z)
	for fern in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = thema.stoff == "kruemel"
		mm.mesh = Look.netz(thema.netz_gross, thema.formen_gross[fern] % (k % thema.gross_sorten))
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		mm.set_instance_color(0, farbe)
		if mm.use_custom_data:
			mm.set_instance_custom_data(0, Color(1, 1, 1, z.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material(thema.stoff)
		mi.visibility_range_begin = 18.0 if fern else 0.0
		mi.visibility_range_end = 0.0 if fern else 18.0
		n.add_child(mi)
	return n

func groesse(b: Berg) -> float:
	return b.radius * pow(clampf(b.rest / voll, 0.08, 1.0), 0.33)

func _soll(b: Berg) -> float:
	return minf(b.y0, masse.hoehe(b.x, b.z) + groesse(b) * 0.35)

func _stellen(b: Berg) -> void:
	var g := groesse(b)
	b.frei = b.rest > 0.0 and b.y + g > masse.hoehe(b.x, b.z) + 0.35
	b.bild.visible = b.rest > 0.0 and b.y + g > masse.hoehe(b.x, b.z) - 0.3
	if b.bild.visible:
		b.bild.position = Vector3(b.x, b.y + welt.gelaende.versatz(b.x, b.z), b.z) + b.neig.x
		var weg := (b.bild.position.distance_to(welt.ich.kamera.global_position) if welt.ich else INF) - KAMERA_LUFT
		b.bild.scale = Vector3.ONE * minf(g, maxf(weg / 1.15, g * 0.35)) * 2.0

func _process(dt: float) -> void:
	_uhr += dt
	for b in liste:
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		var soll := _soll(b)
		if b.y > soll + 0.02:
			b.fall += 11.0 * dt
			b.y = maxf(soll, b.y - b.fall * dt)
			if b.y <= soll + 0.02:
				if b.fall > 3.0:
					Klang.spiele("landen", Vector3(b.x, b.y, b.z), 0.5, clampf(b.fall / 9.0, 0.2, 1.0))
					welt.effekte.zeigen("staub", Vector3(b.x, b.y, b.z))
				b.fall = 0.0
		else:
			b.y = lerpf(b.y, soll, minf(1.0, dt * 4.0))
			b.fall = 0.0
		b.zug_uhr -= dt
		b.neig.ziel = b.zug * (0.25 + 0.5 * fmod(b.arbeit * 7.0, 1.0)) + Vector3(sin(_uhr * 61.0), 0, cos(_uhr * 57.0)) * 0.03 if b.zug_uhr > 0.0 else Vector3.ZERO
		if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
		_stellen(b)

## Der Brocken, auf den jemand schaut, höchstens so weit weg. -1 = keiner
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	for k in liste.size():
		var b := liste[k]
		if not b.frei:
			continue
		var g := groesse(b)
		var d := Vector3(b.x, b.y, b.z) - auge
		var l := d.length() - g
		if l > weite:
			continue
		var quer := (d - blick * d.dot(blick)).length()
		var note := maxf(l, 0.0) + quer * 1.5 # was in der Mitte steht, zählt mehr als was am nächsten ist
		if (d.dot(blick) > 0.0 and quer < g + 0.5 or l < 0.4) and note < beste:
			beste = note
			bestes = k
	return bestes

func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y, liste[k].z)

## Freie Brocken sind im Weg, bis man oben draufsteht.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62:
				p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 and Vector2(p.x - b.x, p.z - b.z).length() < g + r:
				return true
	return false

func standhoehe(x: float, z: float, h: float) -> float:
	for b in liste:
		if b.frei:
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2))
	return h

## Nur beim Gastgeber: Arbeit am Brocken. kraft = Fusseln, die gerade gelöst werden könnten, geteilt durch die Härte
func arbeiten(k: int, geleistet: float, kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0:
		return
	var noetig := voll * Spiel.bal.flocke(thema.nr) * haerte
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig)
	var schuebe := clampi(roundi(noetig / maxf(kraft_je_s, 0.01) / 3.0), 3, 14)
	# jeder Schub kommt etwas später und bringt mehr als der vorige
	var geloest := 0.0
	for s in range(1, schuebe + 1):
		if b.arbeit >= pow(float(s) / schuebe, 1.25) - 0.0001:
			geloest = pow(float(s) / schuebe, 1.9)
	var soll_rest := voll * (1.0 - geloest)
	if b.arbeit >= 1.0:
		soll_rest = 0.0
	if b.rest - soll_rest > 0.5 or (soll_rest == 0.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll_rest, soll_rest == 0.0, von)

func zieht_an(k: int, von: Vector3) -> void:
	var b := liste[k]
	b.zug = ((von - ort(k)) * Vector3(1, 0, 1)).normalized() * 0.6 + Vector3.DOWN * 0.1
	b.zug_uhr = 0.25

## Bei allen: ein Stück bricht heraus und rutscht als Hang herunter.
func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	b.rest = maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	if letzter:
		b.rest = 0.0
		b.frei = false # sonst hängt die Harke an nichts
	var o := ort(k)
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	var los := flocken * 0.45
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var g := groesse(b)
	for q in teile:
		var seite := hin.rotated(Vector3.UP, z.randf_range(-1.1, 1.1))
		var p := o + seite * g * z.randf_range(0.5, 1.0) + Vector3.UP * g * z.randf_range(0.1, 0.9)
		var menge := los / teile * flocke
		welt.fusselfeld.anlegen(p, seite * z.randf_range(2.0, 5.5) + Vector3.UP * z.randf_range(1.0, 4.0), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	masse.schuetten(o.x + hin.x * g * 0.7, o.z + hin.z * g * 0.7, flocken - (los if teile > 0 else 0.0), 5.5)
	var anteil := flocken / voll
	masse.lockern(o.x + hin.x * 2.0, o.z + hin.z * 2.0, 7.5 if letzter else 2.5 + 6.0 * anteil, 2.6 if letzter else 0.7)
	b.neig.stoss(hin * (2.0 + 9.0 * anteil))
	welt.effekte.zeigen("staub", o + hin * g)
	welt.effekte.zeigen("flusen", o + Vector3.UP * g)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 24.0, 0.0, 1.0)
	Klang.spiele(thema.klang_rutsch if letzter else thema.klang_rutsch + "_klein", o, randf_range(0.92, 1.08), 1.0 if letzter else 0.45 + anteil)
	welt.ich.wackeln((1.1 if letzter else 0.25 + anteil) * nah)
	if letzter:
		for q in 4:
			welt.effekte.zeigen("staub", o + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2)))
		var weg := welt.ich.ort - o
		if weg.length() < 8.0 and welt.ich.am_boden: # die Welle trägt einen ein Stück mit
			welt.ich.schleudern((weg * Vector3(1, 0, 1)).normalized() * 5.0 + Vector3.UP * 3.2)

func packen() -> Array:
	var a := []
	for b in liste:
		a.append([snappedf(b.rest, 0.01), snappedf(b.arbeit, 0.0001), b.schuebe])
	return a
