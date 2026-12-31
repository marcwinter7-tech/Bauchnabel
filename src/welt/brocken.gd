class_name Brocken
extends Node3D
## Die großen, festen Stücke einer Schicht (Bergballen, Keksfelsen). Man löst sie mit Harke oder Hammer,
## dann geben sie Schub für Schub nach. Jeder Schub größer als der vorige, der letzte ist die Lawine.

const ADERN := 12
const SCHLUCK_AB := 0.5           # ab diesem Riss passt ein Fels am Stück in die Hamsterbacken
const ABSTAND := 1.04             # so nah kommt man heran, bezogen auf die Größe
const KAMERA_LUFT := 0.95         # wer ihn mit der Nase berührt, drückt ihn ein, statt hineinzusehen
const INSELN_OBEN := 24            # so viele Schlamminseln ragen von Anfang an heraus
const FREIE_MITTE := 6.5          # dort liegt der Große Knoten

class Berg:
	var gier := 0.0               # Schlamminsel: Drehung um die Hochachse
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
	var sorte: Thema.Sorte
	var ziel := Vector2.INF       # dorthin rutscht er gerade
	var stufe := -1               # gezeigte Rissstufe
	var glut := 0.0
	var stuerzt := false
	var ader := -1
	var schaum := 0.0             # 0 bis 1: so dick liegt Schaum darauf
	var weich := 0.0              # gezeigter Wert: so weit zusammengesackt
	# nur in der Kaugummihöhle, siehe klumpen.gd
	var wo := 0                   # 0 Boden, 1 Wand, 2 hängt an Fäden, 3 heruntergefallen
	var frost := 0.0              # gezeigter Wert
	var hart := 0.0               # so viele Sekunden ist er noch Glas
	var nach := 0.0               # Nachsprühen, wenn er angetaut ist
	var luft := 0.0               # aufgepumpt: 0 bis 1
	var luft_soll := 0.0
	var gepumpt := false          # jeder nur einmal
	# nur in der Fundgrube, siehe geruempel.gd
	var auf := 0.0                # so weit steht das Metall auf
	var inhalt := "krempel"
	var kette: Node3D

var welt: Welt
var masse: Masse
var thema: Thema
var liste: Array[Berg] = []
var adern: Array = []             # je Ader die Nummern ihrer Felsen
var ader_da: Array = []           # noch nicht gezündet
var m3_je_flocke := 0.0           # Raum, den eine Flocke Fels in der Schicht einnimmt
var voll := 110.0
var haerte := 5.0
var _uhr := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, adern_gesichert: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 900 + t.nr
	var innen := FREIE_MITTE if t.nr == 2 else 0.0
	var aussen := minf(16.6, t.rand - 1.8)
	if t.schlamm:
		_inseln_legen(z, anzahl, gesichert)
		return
	for k in anzahl:
		var b := Berg.new()
		b.sorte = t.grosse[k % t.grosse.size()]
		var oben := k < anzahl * 3 / 10
		for versuch in 40:
			var r := sqrt(z.randf_range(innen * innen, aussen * aussen))
			var a := z.randf() * TAU
			b.x = sin(a) * r
			b.z = cos(a) * r
			var eng := false
			for c in liste:
				if Vector2(c.x - b.x, c.z - b.z).length() < (4.6 if oben else 2.5) * (1.0 - versuch / 60.0):
					eng = true
			for q in (3 if t.nr == 2 else 0): # die Fadenenden bleiben erreichbar
				eng = eng or Vector2(b.x - sin(Knoten.ENDEN[q]) * Knoten.ENDE_R, b.z - cos(Knoten.ENDEN[q]) * Knoten.ENDE_R).length() < 4.2
			eng = eng or frei_halten(b.x, b.z)
			if not eng and (t.nr != 2 or absf(atan2(b.x, b.z)) > 0.3): # die Rutsche bleibt frei
				break
		b.radius = z.randf_range(1.85, 2.45) if not t.stein else z.randf_range(1.35, 2.05)
		var h := t.oberflaeche(b.x, b.z)
		var grund := m.boden[m._punkt(b.x, b.z)]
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
	if t.nr == 3:
		_adern_legen(adern_gesichert)

## Hier darf nichts stehen, weil dort etwas anderes hingehört.
func frei_halten(_x: float, _z: float) -> bool:
	return false

## Schlamminseln: einige ragen von Anfang an heraus, die anderen stecken im See und tauchen mit sinkendem Spiegel auf.
func _inseln_legen(z: RandomNumberGenerator, anzahl: int, gesichert: Array) -> void:
	var see := masse as SeeMasse
	for k in anzahl:
		var b := Berg.new()
		b.sorte = thema.grosse[k % thema.grosse.size()]
		b.radius = z.randf_range(1.4, 2.4)
		var oben := k < INSELN_OBEN
		var hoch := b.radius * b.sorte.dicke
		for versuch in 60:
			var r := sqrt(z.randf_range(16.0, 256.0))
			var a := z.randf() * TAU
			b.x = sin(a) * r
			b.z = cos(a) * r
			var frei := Vector2(b.x - Fangtrichter.ERSTER.x, b.z - Fangtrichter.ERSTER.y).length() > 3.4 and Vector2(b.x - Badeente.LAGE.x, b.z - Badeente.LAGE.z).length() > 6.4
			if not oben:
				frei = frei and see.grund(b.x, b.z) < thema.frisch - 2.0 * hoch
			for c in liste:
				if Vector2(c.x - b.x, c.z - b.z).length() < (4.2 if oben else 1.8) * (1.0 - versuch / 90.0):
					frei = false
			if frei:
				break
		var grund := see.grund(b.x, b.z)
		b.y0 = INF if oben else lerpf(grund + 0.3 * hoch, maxf(grund, thema.frisch - 1.3 * hoch), z.randf())
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.weich = b.arbeit
		b.bild = _bild_bauen(k, z)
		b.gier = b.bild.rotation.y
		add_child(b.bild)
		liste.append(b)
		b.y = _soll(b)
		_stellen(b)

## Eine versteckte Insel kommt sofort hoch.
func auftauchen(k: int) -> void:
	var b := liste[k]
	b.y0 = INF
	Klang.spiele("schlamm_blase", Vector3(b.x, masse.hoehe(b.x, b.z), b.z), 0.6)
	welt.effekte.zeigen("schlammspritzer", Vector3(b.x, masse.hoehe(b.x, b.z), b.z))

func einschaeumen(k: int) -> void:
	liste[k].schaum = minf(1.0, liste[k].schaum + 0.09)

## Zuckeradern: Ketten aus vier bis acht nahen Felsen, durch die eine weiße Linie läuft.
func _adern_legen(gesichert: Array) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 333
	for nr in ADERN:
		var start := -1
		for versuch in 30:
			var k := z.randi() % liste.size()
			if liste[k].ader < 0:
				start = k
				break
		if start < 0:
			return
		var kette: Array[int] = [start]
		liste[start].ader = nr
		while kette.size() < 4 + nr % 5:
			var von := ort(kette[-1])
			var bester := -1
			var nah := 9.0
			for k in liste.size():
				if liste[k].ader < 0 and ort(k).distance_to(von) < nah:
					nah = ort(k).distance_to(von)
					bester = k
			if bester < 0:
				break
			liste[bester].ader = nr
			kette.append(bester)
		adern.append(kette)
		ader_da.append(nr >= gesichert.size() or bool(gesichert[nr]))

func adern_offen() -> Array:
	return ader_da

## Ein Funke läuft die Ader entlang und knackt jeden Felsen zu 60 %. Je Fels ein höherer Ton.
func ader_laufen(nr: int, von: int) -> void:
	if not ader_da[nr]:
		return
	ader_da[nr] = false
	var kette: Array = adern[nr].duplicate()
	kette.sort_custom(func(a: int, b: int) -> bool: return ort(a).distance_to(ort(von)) < ort(b).distance_to(ort(von)))
	welt.hinweis.emit("Zuckerader! Der Funke läuft.")
	for i in kette.size():
		var k: int = kette[i]
		get_tree().create_timer(0.16 * i, false).timeout.connect(func() -> void:
			var b := liste[k]
			if b.rest <= 0.0:
				return
			Klang.spiele("knistern_gold", ort(k), 0.85 * pow(2.0, i / 7.0))
			welt.effekte.zeigen("funken", ort(k))
			b.glut = 1.5
			b.neig.stoss(Vector3(randf_range(-1, 1), 2.0, randf_range(-1, 1)))
			if Spiel.bin_gastgeber():
				arbeiten(k, voll * Spiel.bal.flocke(thema.nr) * _haerte(b) * 0.6, Spiel.wert("loesekraft") * 2.2, welt.ich.ort))

func _haerte(b: Berg) -> float:
	return haerte * (0.6 if b.sorte.art == "chips" else 1.0)

## Hamsterbacken: Angeknackste Felsen passen am Stück in den Sauger.
func schluckbar(k: int) -> bool:
	return liste[k].frei and (Ueberraschung.hat("maul") or (liste[k].arbeit >= SCHLUCK_AB and Spiel.wert("schluckgroesse") >= 3.0))

func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	var menge := b.rest * Spiel.bal.flocke(thema.nr)
	var g := groesse(b)
	_loch(b, b.rest)
	b.rest = 0.0
	b.frei = false
	b.bild.visible = false
	var z := RandomNumberGenerator.new()
	z.seed = k
	var i := welt.fusselfeld.anlegen(ort(k), Vector3.ZERO, menge, menge * float(Spiel.bal.schicht(thema.nr)["wert"]), thema.farbe(z), Tank.art_fuer(5, thema.nr), kennung)
	if i >= 0:
		welt.fusselfeld._groesse[i] = g * 1.8
		welt.fusselfeld.ansaugen(kennung, wer, 0.8)
	Klang.spiele("glomp", ort(k))
	welt.effekte.zeigen("staub", ort(k))

## Wo ein Fels verschwindet, sackt der Bruch nach.
func _loch(b: Berg, flocken: float) -> void:
	if m3_je_flocke > 0.0:
		masse.nehmen(b.x, b.z, flocken * m3_je_flocke / masse.flocke_m3, 4.5)

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var so := thema.grosse[k % thema.grosse.size()]
	# Fussel liegen kreuz und quer, Steinplatten eher flach
	n.rotation = Vector3(0, z.randf() * TAU, 0) if thema.schlamm else Vector3(z.randf(), z.randf(), z.randf()) * TAU * (Vector3(0.09, 1.0, 0.09) if thema.stein else Vector3.ONE)
	var farbe := thema.farbe(z)
	for fern in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = thema.stein
		mm.mesh = so.netz(fern * (2 if not thema.stein else 1))
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(1, so.flach, 1))))
		mm.set_instance_color(0, thema.toenung(farbe, false))
		if thema.stein:
			mm.set_instance_custom_data(0, Color(0, 0, 0, z.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material(so.stoff_fern if fern else so.stoff)
		mi.visibility_range_begin = 18.0 if fern else 0.0
		mi.visibility_range_end = 0.0 if fern else 18.0
		n.add_child(mi)
	return n

func groesse(b: Berg) -> float:
	return b.radius * pow(clampf(b.rest / voll, 0.08, 1.0), 0.33)

func _soll(b: Berg) -> float:
	return minf(b.y0, masse.hoehe(b.x, b.z) + groesse(b) * (0.35 if not thema.stein else 0.3 * b.sorte.dicke))

func _stellen(b: Berg) -> void:
	var g := groesse(b)
	var oben := b.y + g * b.sorte.dicke
	b.frei = b.rest > 0.0 and oben > masse.hoehe(b.x, b.z) + 0.35
	_risse_zeigen(b)
	b.bild.visible = b.rest > 0.0 and oben > masse.hoehe(b.x, b.z) - 0.3
	if b.bild.visible:
		b.bild.position = Vector3(b.x, b.y, b.z) + b.neig.x # atmen lässt ihn der Shader
		var weg := (b.bild.position.distance_to(welt.ich.kamera.global_position) if welt.ich else INF) - KAMERA_LUFT
		var gross := Vector3.ONE * minf(g, maxf(weg / 1.2, g * 0.3)) * 2.0
		if thema.schlamm:
			b.bild.basis = (Basis(_hang(b, g)) * Basis(Vector3.UP, b.gier)).scaled_local(gross)
		else:
			b.bild.scale = gross

## Liegt der See tiefer als eine Insel, sackt sie auf den Hang und schmiegt sich an. Sonst stünde ihr flacher Rand in der Luft.
func _hang(b: Berg, g: float) -> Quaternion:
	var see := masse as SeeMasse
	var trocken := smoothstep(-0.4, 0.9, see.grund(b.x, b.z) - see.spiegel)
	if trocken <= 0.0:
		return Quaternion.IDENTITY
	var w := maxf(1.0, g * 0.8)
	var n := Vector3(see.grund(b.x - w, b.z) - see.grund(b.x + w, b.z), 2.0 * w, see.grund(b.x, b.z - w) - see.grund(b.x, b.z + w)).normalized()
	return Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP, n), trocken * 0.92)

## Risse in vier Stufen und Glut. Die Zuckerader glitzert, bis ein Funke durch ist.
func _risse_zeigen(b: Berg) -> void:
	if not thema.stein:
		return
	if thema.schlamm:
		_schlamm_zeigen(b)
		return
	var glut := b.glut
	if b.ader >= 0 and ader_da[b.ader]:
		glut = maxf(glut, 0.35 + 0.25 * sin(_uhr * 2.4 + b.ader))
	var st := mini(4, ceili(b.arbeit * 4.0 - 0.01)) * 100 + roundi(glut * 12.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(st / 100 * 0.25, glut, 0, c.a))

## Erst liegt Schaum darauf, dann sackt sie zusammen.
func _schlamm_zeigen(b: Berg) -> void:
	var st := roundi(b.weich * 40.0) * 100 + roundi(b.schaum * 20.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.weich, b.schaum, 0, c.a))

func _process(dt: float) -> void:
	_uhr += dt
	for b in liste:
		b.schaum = maxf(0.0, b.schaum - dt / 20.0)
		b.weich = move_toward(b.weich, b.arbeit * 0.85, dt * 0.35)
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		if b.ziel != Vector2.INF:
			_wandern(b, dt)
		var soll := _soll(b)
		if b.y > soll + 0.02:
			b.fall += 11.0 * dt
			b.y = maxf(soll, b.y - b.fall * dt)
			if b.y <= soll + 0.02 and b.stuerzt:
				b.rest = 0.0
			elif b.y <= soll + 0.02:
				if b.fall > 3.0 and not thema.schlamm:
					Klang.spiele("landen", Vector3(b.x, b.y, b.z), 0.5, clampf(b.fall / 9.0, 0.2, 1.0))
					welt.effekte.zeigen("staub", Vector3(b.x, b.y, b.z))
				b.fall = 0.0
		else:
			b.y = lerpf(b.y, soll, minf(1.0, dt * 4.0))
			b.fall = 0.0
		b.zug_uhr -= dt
		b.glut = maxf(0.0, b.glut - dt * 1.6)
		b.neig.ziel = b.zug * (0.25 + 0.5 * fmod(b.arbeit * 7.0, 1.0)) + Vector3(sin(_uhr * 61.0), 0, cos(_uhr * 57.0)) * 0.03 if b.zug_uhr > 0.0 else Vector3.ZERO
		if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
		_stellen(b)

## Rutscht der ganze Bruch, wandern die Felsen mit an die Wand.
func an_den_rand(r: float, _dauer: float) -> void:
	for b in liste:
		var p := Vector2(b.x, b.z)
		if b.rest > 0.0 and p.length() < r:
			b.y0 = INF
			b.ziel = (p if p.length() > 0.1 else Vector2.RIGHT).normalized() * r

func _wandern(b: Berg, dt: float) -> void:
	var p := Vector2(b.x, b.z)
	var neu := p.move_toward(b.ziel, dt * (2.5 + p.distance_to(b.ziel) * 0.8))
	b.x = neu.x
	b.z = neu.y
	b.bild.rotate(Vector3(neu.y - p.y, 0, p.x - neu.x).normalized() if neu != p else Vector3.UP, neu.distance_to(p) / b.radius * 0.6)
	if neu == b.ziel:
		b.ziel = Vector2.INF

## Der Boden ist weg: alles, was noch da ist, verschwindet in der Tiefe.
func abstuerzen() -> void:
	for b in liste:
		b.y0 = INF
		b.stuerzt = true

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

## Alles Freie in einem Umkreis, für Stürme
func in_reichweite(o: Vector3, r: float) -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in liste.size():
		var b := liste[k]
		if b.frei and Vector2(b.x - o.x, b.z - o.z).length() < r + groesse(b) and b.y > o.y - 3.0:
			l.append(k)
	return l

## Manches Festes gibt einem bestimmten Werkzeug leichter nach (Krusten in Schicht 10)
func werkzeug_mal(_k: int, _werkzeug: String) -> float:
	return 1.0

## Der nächste Brocken rund um einen Ort, gemessen bis zu seiner Oberfläche. -1 = keiner
func im_umkreis(o: Vector3, r: float) -> int:
	var aus := -1
	for k in liste.size():
		var d := ort(k).distance_to(o) - groesse(liste[k]) if liste[k].frei else INF
		if d <= r:
			r = d
			aus = k
	return aus

func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y, liste[k].z)

## Freie Brocken sind im Weg, bis man oben draufsteht.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 * b.sorte.dicke:
				p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b in liste:
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 * b.sorte.dicke and Vector2(p.x - b.x, p.z - b.z).length() < g + r:
				return true
	return false

func standhoehe(x: float, z: float, h: float) -> float:
	for b in liste:
		if b.frei:
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2) * b.sorte.dicke)
	return h

## Nur beim Gastgeber: Arbeit am Brocken. kraft = Fusseln, die gerade gelöst werden könnten, geteilt durch die Härte
func arbeiten(k: int, geleistet: float, kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0:
		return
	var noetig := voll * Spiel.bal.flocke(thema.nr) * _haerte(b)
	var stufe_alt := int(b.arbeit * 4.0)
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig)
	if int(b.arbeit * 4.0) != stufe_alt and Netz.verbunden:
		welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	if b.ader >= 0 and ader_da[b.ader] and Spiel.frei("zuckeradern"):
		welt.schichtwelt.ader_zuenden.rpc(b.ader, k)
	var schuebe := clampi(roundi(noetig / maxf(kraft_je_s, 0.01) / 3.0), 3, 14)
	if b.sorte.art == "chips": # eine Platte hält, oder sie zerspringt ganz
		schuebe = 1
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
	if thema.schlamm:
		_abfliessen(k, flocken, letzter, von, basis, teile)
		return
	b.rest = maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	if letzter:
		b.rest = 0.0
		b.frei = false # sonst hängt die Harke an nichts
	var o := ort(k)
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	var los := flocken * (1.0 if thema.stein else 0.45)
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
	if flocken - los > 0.01 or teile == 0:
		masse.schuetten(o.x + hin.x * g * 0.7, o.z + hin.z * g * 0.7, flocken - (los if teile > 0 else 0.0), 5.5)
	_loch(b, flocken)
	var anteil := flocken / voll
	masse.lockern(o.x + hin.x * 2.0, o.z + hin.z * 2.0, 7.5 if letzter else 2.5 + 6.0 * anteil, 2.6 if letzter else 0.7)
	b.neig.stoss(hin * (2.0 + 9.0 * anteil))
	welt.effekte.zeigen("staub", o + hin * g)
	welt.effekte.zeigen("flusen" if not thema.stein else "kruemel", o + Vector3.UP * g * b.sorte.dicke)
	if b.sorte.art == "zwieback":
		welt.effekte.zeigen("staub", o + Vector3.UP * g)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 24.0, 0.0, 1.0)
	if b.sorte.art == "chips":
		Klang.spiele("chip_gong", o)
	elif thema.stein:
		Klang.spiele(thema.klang_bruch, o, 1.1 - 0.4 * anteil)
	var klein := not letzter and Klang.kennt(thema.klang_rutsch + "_klein")
	Klang.spiele(thema.klang_rutsch + ("_klein" if klein else ""), o, randf_range(0.92, 1.08) * (1.0 if letzter or klein else 1.25), 1.0 if letzter else 0.45 + anteil)
	welt.ich.wackeln((1.1 if letzter else 0.25 + anteil) * nah)
	if letzter:
		for q in 4:
			welt.effekte.zeigen("staub", o + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2)))
		var weg := welt.ich.ort - o
		if weg.length() < 8.0 and welt.ich.am_boden: # die Welle trägt einen ein Stück mit
			welt.ich.schleudern((weg * Vector3(1, 0, 1)).normalized() * 5.0 + Vector3.UP * 3.2)

## Schlamm bricht nicht, er läuft davon: ein paar Batzen klatschen heraus, der Rest wird ein Bach.
func _abfliessen(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var g := groesse(b)
	var o := ort(k)
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	if letzter:
		b.frei = false
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for q in teile:
		var seite := hin.rotated(Vector3.UP, z.randf_range(-1.3, 1.3))
		welt.fusselfeld.anlegen(o + seite * g * 0.8 + Vector3.UP * g * 0.4, seite * z.randf_range(1.5, 3.5) + Vector3.UP * z.randf_range(1.5, 3.5), flocke, flocke * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	welt.schichtwelt.see.fliessen(o + hin.rotated(Vector3.UP, z.randf_range(-0.5, 0.5)) * g * 0.7, flocken - teile)
	b.neig.stoss(Vector3.DOWN * 1.5)
	var anteil := flocken / voll
	welt.effekte.zeigen("schlammspritzer", o + hin * g * 0.8 + Vector3.UP * 0.3)
	if letzter:
		welt.effekte.zeigen("schlammspritzer", o)
	Klang.spiele("insel_sackt" if letzter else "schlamm_blase", o, randf_range(0.92, 1.08) * (1.0 if letzter else 0.8), 1.0 if letzter else 0.5 + anteil)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 20.0, 0.0, 1.0)
	welt.ich.wackeln((0.5 if letzter else 0.12) * nah)

func packen() -> Array:
	var a := []
	for b in liste:
		a.append([snappedf(b.rest, 0.01), snappedf(b.arbeit, 0.0001), b.schuebe])
	return a
