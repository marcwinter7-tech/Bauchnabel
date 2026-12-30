class_name Salzkristalle
extends RefCounted
## Regeln der Schicht 9: wie Strahlen laufen, sich teilen und spiegeln, wie die Kraft sich verteilt, Töne, Tank, Segel.
## Nur Rechnung, kein Bild. Zahlen stehen in balancing.json, Block "salzkristalle".

const SCHUEBE := 4                    # ein Kristall fällt in vier Stücken von oben nach unten
const SOG := 4.0                      # so viel mehr Licht bekommt ein fast durchgeschnittener Kristall
const OHNE_LICHT := 4.0               # Hammer und Harke: viermal so zäh
const WAND_M := 18.4                  # hier endet ein Strahl an der Wand
const BODEN := -125.0
const HIMMEL := 34.0                  # so hoch über dem Boden endet ein Strahl nach oben
const NACHBAR_M := 17.0
const TEILT_RAD := 0.55               # so weit weichen die zwei neuen Strahlen im Mittel ab
const FAENGT_RAD := 0.62              # so weit daneben darf der nächste Kristall stehen
const JE_POINTER := 64
const ALLE := 160
const SPIEGELN := 6                   # Spiegel gegen Spiegel: danach ist Schluss

## Einfache Form je Kristall, als stehende Rollen: [quer, vor, Radius, von, bis] in Anteilen von Breite und Höhe.
## Säule, Orgelpfeifen, Bogen (zwei Beine und der Scheitel, man geht darunter durch), Nadeln, Klotz
const FORMEN := [
	[[0.0, 0.0, 0.2, 0.0, 1.0]],
	[[-0.27, 0.0, 0.15, 0.0, 0.86], [0.0, 0.0, 0.15, 0.0, 1.0], [0.27, 0.0, 0.15, 0.0, 0.86]],
	[[-0.36, 0.0, 0.12, 0.0, 1.0], [0.36, 0.0, 0.12, 0.0, 1.0], [0.0, 0.0, 0.3, 0.76, 1.0]],
	[[0.0, 0.0, 0.13, 0.0, 1.0]],
	[[0.0, 0.0, 0.36, 0.0, 1.0]]]

class Spiegel:
	var id := 0
	var mitte := Vector3.ZERO
	var normale := Vector3.FORWARD
	var radius := 0.9
	var muehle := false               # Lichtmühle: schluckt den Strahl und dreht sich

## Der Raum, wie die Strahlen ihn sehen. Wird nur neu gebaut, wenn ein Stück gefallen ist.
class Raum:
	var fuss := PackedVector3Array()  # je Kristall
	var hoch := PackedFloat32Array()  # so viel steht noch, 0 = weg
	var farbe := PackedInt32Array()
	var zufall := PackedFloat32Array()
	var mitte := PackedVector3Array() # hierhin zielen geteilte Strahlen (beim Bogen ein Bein)
	var dick := PackedFloat32Array()  # Radius an dieser Stelle
	var rollen := PackedFloat32Array()  # x, z, r, unten, oben je Rolle
	var wessen := PackedInt32Array()  # Rolle -> Kristall
	var nachbarn: Array[PackedInt32Array] = []
	var spiegel: Array[Spiegel] = []

class Lauf:
	var stuecke: Array = []           # [von, nach, Farbe 0..6 oder -1, Kraft, Kristall oder -1, Weg]
	var treffer: Dictionary = {}      # Kristall -> Ort, an dem das Licht eintritt
	var leer: Array[Vector3] = []     # Enden an der Wand, dort warten Leuchtmilben
	var muehle := false
	var spiegel: Dictionary = {}      # Nummer des Spiegels -> Richtung, aus der das Licht kommt

static func zahlen(bal: Balancing) -> Dictionary:
	return bal.roh["salzkristalle"]

## plan aus Look.salzplan, rest je Kristall 0..1
static func raum(plan: Array, rest: PackedFloat32Array) -> Raum:
	var r := Raum.new()
	for k in plan.size():
		var e: Dictionary = plan[k]
		var t: Transform3D = e["t"]
		var h := float(e["hoehe"]) * rest[k]
		var br := t.basis.x.length()
		var x := t.basis.x / br
		r.fuss.append(t.origin)
		r.hoch.append(h)
		r.farbe.append(int(e["farbe"]))
		r.zufall.append(float(e["zufall"]))
		var erste: Array = FORMEN[e["form"]][1 if int(e["form"]) in [1, 2] else 0]
		r.mitte.append(t.origin + x * br * float(erste[0]))
		r.dick.append(br * float(erste[2]))
		if h > 0.05:
			for f: Array in FORMEN[e["form"]]:
				var oben := minf(h, float(e["hoehe"]) * float(f[4]))
				var unten := float(e["hoehe"]) * float(f[3])
				if oben > unten:
					var o := t.origin + x * br * float(f[0])
					r.rollen.append_array([o.x, o.z, br * float(f[2]), t.origin.y + unten - 0.3, t.origin.y + oben])
					r.wessen.append(k)
	r.nachbarn.resize(plan.size())
	for k in plan.size():
		r.nachbarn[k] = _nachbarn(r, k) if r.hoch[k] > 0.05 else PackedInt32Array()
	return r

static func _nachbarn(r: Raum, k: int) -> PackedInt32Array:
	var l: Array = []
	for q in r.fuss.size():
		if q != k and r.hoch[q] > 0.05:
			var d := r.mitte[q].distance_to(r.mitte[k])
			if d < NACHBAR_M:
				l.append([d, q])
	l.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var aus := PackedInt32Array()
	for e: Array in l:
		if aus.size() >= 12:
			break
		# Steht einer davor, geht der Strahl zu dem
		var frei := true
		for s in aus:
			var a := Vector2(r.mitte[s].x - r.mitte[k].x, r.mitte[s].z - r.mitte[k].z)
			var b := Vector2(r.mitte[e[1]].x - r.mitte[k].x, r.mitte[e[1]].z - r.mitte[k].z)
			if a.length() < b.length() and absf(a.cross(b.normalized())) < r.dick[s] and a.dot(b) > 0.0:
				frei = false
				break
		if frei:
			aus.append(e[1])
	return aus

## Erste Rolle auf dem Weg: [Abstand, Kristall]. Kristall -1 = keiner
static func trifft(r: Raum, o: Vector3, d: Vector3, weit: float, ausser := -1) -> Array:
	var a := d.x * d.x + d.z * d.z
	var best := weit
	var k := -1
	if a < 0.000001:
		return [best, k]
	for i in r.wessen.size():
		var j := i * 5
		var x := o.x - r.rollen[j]
		var z := o.z - r.rollen[j + 1]
		var b := x * d.x + z * d.z
		if b > 0.0:
			continue
		var c := x * x + z * z - r.rollen[j + 2] * r.rollen[j + 2]
		var w := b * b - a * c
		if w <= 0.0 or r.wessen[i] == ausser:
			continue
		var t := (-b - sqrt(w)) / a
		if t < 0.0:
			t = 0.0
		if t < best:
			var y := o.y + d.y * t
			if y > r.rollen[j + 3] and y < r.rollen[j + 4]:
				best = t
				k = r.wessen[i]
	return [best, k]

## Wo ein Strahl ohne Kristall endet: Wand, Boden oder Himmel
static func ende(o: Vector3, d: Vector3, weit: float) -> float:
	var t := weit
	if d.y < -0.0001:
		t = minf(t, maxf(0.0, (BODEN - o.y) / d.y))
	elif d.y > 0.0001:
		t = minf(t, maxf(0.0, (BODEN + HIMMEL - o.y) / d.y))
	var a := d.x * d.x + d.z * d.z
	if a > 0.000001:
		var b := o.x * d.x + o.z * d.z
		var c := o.x * o.x + o.z * o.z - WAND_M * WAND_M
		var w := b * b - a * c
		if w > 0.0:
			t = minf(t, maxf(0.0, (-b + sqrt(w)) / a))
	return t

## Der nächste Spiegel vor dem Ziel: [Abstand, Nummer in der Liste]
static func _spiegel(r: Raum, o: Vector3, d: Vector3, weit: float, ausser: int) -> Array:
	var best := weit
	var k := -1
	for i in r.spiegel.size():
		if i == ausser:
			continue
		var s := r.spiegel[i]
		var nd := s.normale.dot(d)
		if s.muehle:
			var ab := s.mitte - o
			var t := ab.dot(d)
			if t > 0.0 and t < best and (ab - d * t).length() < s.radius:
				best = t
				k = i
			continue
		if absf(nd) < 0.02:
			continue
		var t := (s.mitte - o).dot(s.normale) / nd
		if t > 0.02 and t < best and (o + d * t).distance_to(s.mitte) < s.radius:
			best = t
			k = i
	return [best, k]

## Verfolgt alle Strahlen eines Pointers. quellen = [[Ort, Richtung, Farbe, eigenes Visier in der Spiegelliste], ...] (Prisma: sieben), teilungen = so oft teilt ein Kristall weiter.
static func strahlen(r: Raum, quellen: Array, weite: float, teilungen: int, hoechstens := JE_POINTER) -> Lauf:
	var aus := Lauf.new()
	var offen: Array = []             # [Ort, Richtung, Farbe, Teilungen, Kraft, aus Kristall, aus Spiegel, Weg, Ziel, Spiegelungen, Weite]
	for q in quellen.size():
		offen.append([quellen[q][0], quellen[q][1], quellen[q][2], 0, 1.0, -1, int(quellen[q][3]) if (quellen[q] as Array).size() > 3 else -1, q + 1, -1, 0, weite])
	var i := 0
	while i < offen.size() and aus.stuecke.size() < hoechstens:
		var s: Array = offen[i]
		i += 1
		var o: Vector3 = s[0]
		var d: Vector3 = s[1]
		var ziel: int = s[8]
		var t := 0.0
		var k := ziel
		if ziel >= 0:                 # geteilte Strahlen kennen ihren Kristall schon
			t = float(s[10])
		else:
			var h := trifft(r, o, d, ende(o, d, float(s[10])), int(s[5]))
			t = h[0]
			k = h[1]
		var sp := _spiegel(r, o, d, t, int(s[6]))
		if int(sp[1]) >= 0:
			t = sp[0]
			var m := r.spiegel[sp[1]]
			var p := o + d * t
			aus.stuecke.append([o, p, s[2], s[4], -1, s[7]])
			if not aus.spiegel.has(m.id):
				aus.spiegel[m.id] = d
			if m.muehle:
				aus.muehle = true
			elif int(s[9]) < SPIEGELN:
				offen.append([p, d.bounce(m.normale).normalized(), s[2], s[3], s[4], -1, sp[1], int(s[7]) * 4 + 3, -1, int(s[9]) + 1, weite])
			continue
		var p := o + d * t
		aus.stuecke.append([o, p, s[2], s[4], k, s[7]])
		if k < 0:
			aus.leer.append(p)
			continue
		if aus.treffer.has(k):
			continue
		aus.treffer[k] = p
		if int(s[3]) < teilungen:
			for seite in 2:
				var neu := _teil(r, aus.treffer, k, p, d, seite, int(s[3]))
				offen.append([neu[0], neu[1], r.farbe[k], int(s[3]) + 1, float(s[4]) * 0.84, k, -1, int(s[7]) * 4 + 1 + seite, neu[2], s[9], neu[3]])
	if aus.treffer.is_empty() and aus.muehle: # nur die Mühle: Die Kraft bekommt der Kristall, der ihr am nächsten steht
		var n := naechster(r, aus.stuecke[0][1])
		if n >= 0:
			aus.treffer[n] = _punkt(r, n, 0)
	elif aus.treffer.is_empty() and not aus.stuecke.is_empty(): # nichts getroffen: Das Salz in der Wand wirft ihn auf den nächsten Kristall
		var letztes: Array = aus.stuecke[0]
		var n := naechster(r, letztes[1])
		if n >= 0:
			var hin := _punkt(r, n, 0)
			aus.stuecke.append([letztes[1], hin, letztes[2], 0.5, n, int(letztes[5]) * 4])
			aus.treffer[n] = hin
			aus.leer.clear()
	return aus

## Auf der anderen Seite tritt ein neuer Strahl aus, nach links oder rechts geknickt. Steht dort ein Kristall, geht er zu ihm.
static func _teil(r: Raum, schon: Dictionary, k: int, p: Vector3, d: Vector3, seite: int, tiefe: int) -> Array:
	var flach := Vector2(d.x, d.z)
	flach = flach.normalized() if flach.length() > 0.01 else Vector2(1, 0).rotated(r.zufall[k] * TAU)
	var w := TEILT_RAD * (0.55 + 0.9 * fposmod(r.zufall[k] * 7.3 + seite * 0.37 + tiefe * 0.21, 1.0)) * (1.0 if seite else -1.0)
	var soll := flach.rotated(w)
	var best := -1
	var nah := FAENGT_RAD
	var sonst := -1
	var sonst_nah := FAENGT_RAD
	for q in r.nachbarn[k]:
		var hin := Vector2(r.mitte[q].x - r.mitte[k].x, r.mitte[q].z - r.mitte[k].z)
		var ab := absf(soll.angle_to(hin))
		if ab < nah and not schon.has(q):
			nah = ab
			best = q
		elif ab < sonst_nah:
			sonst_nah = ab
			sonst = q
	if best < 0:
		best = sonst
	var o := Vector3(r.mitte[k].x, clampf(p.y, r.fuss[k].y + 0.3, r.fuss[k].y + r.hoch[k] - 0.05), r.mitte[k].z)
	if best < 0:
		var frei := Vector3(soll.x, 0.12 - 0.3 * fposmod(r.zufall[k] * 3.1 + seite * 0.5, 1.0), soll.y).normalized()
		return [o, frei, -1, ende(o, frei, 45.0)]
	var ziel := _punkt(r, best, tiefe)
	var hin := ziel - o
	return [o, hin.normalized(), best, maxf(0.05, hin.length() - r.dick[best] * 0.8)]

## Die Stelle, an der ein geteilter Strahl eintritt: je Kristall fest, damit nichts zittert
static func _punkt(r: Raum, k: int, _tiefe: int) -> Vector3:
	return r.mitte[k] + Vector3.UP * minf(r.hoch[k] * (0.4 + 0.45 * r.zufall[k]), 1.2 + 4.2 * r.zufall[k])

## Der nächste Kristall, der noch steht
static func naechster(r: Raum, p: Vector3, weit := INF) -> int:
	var best := -1
	for k in r.fuss.size():
		if r.hoch[k] > 0.05:
			var d := Vector2(r.mitte[k].x - p.x, r.mitte[k].z - p.z).length()
			if d < weit:
				weit = d
				best = k
	return best

## Prisma: sieben Strahlen aufgefächert, jeder in seiner Farbe
static func faecher(ort: Vector3, hin: Vector3, zahl: int, weit_rad := 0.5) -> Array:
	var l := []
	var quer := hin.cross(Vector3.UP)
	var oben := quer.cross(hin).normalized() if quer.length() > 0.01 else Vector3.RIGHT
	for i in zahl:
		l.append([ort, hin.rotated(oben, (float(i) / maxi(1, zahl - 1) - 0.5) * weit_rad), i % 7])
	return l

## Die Kraft eines Pointers, verteilt auf alle Kristalle, die er trifft. Zusammen immer genau dieselbe.
## vorn: Anteil für den ersten Kristall im Strahl, denn auf den zielt man. weit[i] 0..1: So nah ist Treffer i am nächsten Schnitt.
## Angeschnittenes Salz zieht das Licht an, sonst wären alle erst nach Minuten und dann auf einmal so weit.
static func verteilen(kraft: float, treffer: Array, vorn := 0.0, weit := PackedFloat32Array()) -> Dictionary:
	var aus := {}
	var summe := 0.0
	for i in treffer.size():
		summe += 1.0 + SOG * (weit[i] if i < weit.size() else 0.0)
	for i in treffer.size():
		aus[treffer[i]] = kraft * (1.0 - vorn) * (1.0 + SOG * (weit[i] if i < weit.size() else 0.0)) / summe
	if not treffer.is_empty():
		aus[treffer[0]] += kraft * vorn
	return aus

## Gläserner Ton: Klingt die Farbe des Ziels nach, wirkt von 1 + a nur 1 am Ziel, a verteilt sich auf dieselbe Farbe.
static func mitschwingen(arbeit: Dictionary, klingt: PackedByteArray, r: Raum, a: float) -> Dictionary:
	var aus := {}
	for k: int in arbeit:
		var gleiche: Array[int] = []
		if klingt[r.farbe[k]] == 1:
			for q in r.farbe.size():
				if q != k and r.farbe[q] == r.farbe[k] and r.hoch[q] > 0.05:
					gleiche.append(q)
		var ab := 0.0 if gleiche.is_empty() else float(arbeit[k]) * a / (1.0 + a)
		aus[k] = float(aus.get(k, 0.0)) + float(arbeit[k]) - ab
		for q in gleiche:
			aus[q] = float(aus.get(q, 0.0)) + ab / gleiche.size()
	return aus

## Merkt sich, welche Kristalle zuletzt klangen. Drei verschiedene derselben Farbe im Fenster: Alle dieser Farbe schwingen mit.
class Tonbuch:
	var braucht := 3
	var fenster := 5.0
	var klaenge: Array = []           # [Zeit, Kristall, Farbe]
	var bis := PackedFloat64Array([0, 0, 0, 0, 0, 0, 0])

	## true = gerade eben ist die Farbe angesprungen
	func klang(zeit: float, k: int, farbe: int) -> bool:
		while not klaenge.is_empty() and float(klaenge[0][0]) < zeit - fenster:
			klaenge.pop_front()
		for e: Array in klaenge:
			if e[1] == k:
				e[0] = zeit
				klaenge.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
				return _pruefen(zeit, farbe)
		klaenge.append([zeit, k, farbe])
		return _pruefen(zeit, farbe)

	func _pruefen(zeit: float, farbe: int) -> bool:
		var n := 0
		for e: Array in klaenge:
			n += int(e[2] == farbe)
		if n < braucht:
			return false
		var neu := bis[farbe] < zeit
		bis[farbe] = zeit + fenster
		return neu

	func klingt(zeit: float) -> PackedByteArray:
		var b := PackedByteArray()
		for f in 7:
			b.append(int(bis[f] >= zeit))
		return b

## Kristalltank: mit jedem eingesaugten Kristall 1 % größer, bis zum 1,4-Fachen
static func tank_mal(z: Dictionary, kristalle: int) -> float:
	return minf(float(z["kristalltank"]["hoechstens_mal"]), 1.0 + kristalle * float(z["kristalltank"]["je_kristall"]))

## Regenbogenfussel: So viele Teile verschwinden bis zum nächsten. Der erste kommt nach dem Kauf sicher noch in derselben Schicht.
static func bis_regenbogen(erster: bool, zufall: float) -> float:
	return lerpf(1800.0, 4200.0, zufall) if erster else lerpf(7000.0, 13000.0, zufall)

## Punkte in einem Streifen vor einem: Lichtsense (breit, eine Höhe) und Peitsche (schmal, lang)
static func im_streifen(p: Vector3, von: Vector3, hin: Vector3, lang: float, breit: float, dick := 0.0) -> bool:
	var h := Vector2(hin.x, hin.z).normalized()
	var d := Vector2(p.x - von.x, p.z - von.z)
	var vor := d.dot(h)
	return vor > -dick and vor < lang + dick and absf(d.cross(h)) < breit * 0.5 + dick

## Der Sonnenstrahl wandert einmal quer durch den Raum: Ort seiner Mitte am Boden, f = 0..1
static func sonnenbahn(f: float, saat: int) -> Vector2:
	var w := fmod(saat * 0.618, 1.0) * TAU
	return Vector2(lerpf(-13.0, 13.0, f), 7.0 * sin(f * PI) - 3.0).rotated(w)

## Niesmühle: Der Luftzug kommt alle paar Sekunden. Liefert, wie weit weg der nächste ist (0 = genau jetzt, sonst -/+ Sekunden)
static func bis_schniefen(z: Dictionary, zeit: float) -> float:
	var alle := float(z["niesmuehle"]["alle_s"])
	var t := fmod(zeit, alle)
	return -t if t < alle * 0.5 else alle - t

static func niesen_gefangen(z: Dictionary, zeit: float) -> bool:
	return absf(bis_schniefen(z, zeit)) <= float(z["niesmuehle"]["fenster_s"]) * 0.5
