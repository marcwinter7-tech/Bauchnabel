class_name Haeuser
extends Brocken
## Die leeren Häuser der Kleinstadt. Sie stehen aufrecht an Straßen und gehen in vier Schüben: Dach, Stock, Stock, Keller.
## Auf dem leeren Platz bleibt ein Blumenbeet. Die Arbeit bucht der Gastgeber, siehe juckpulver.gd.

const MELDEN_S := 0.4
const RUND := 0.86                    # so weit reicht ein Haus wirklich, im Verhältnis zu seinem Radius
const REST_HOCH := [1.0, 0.70, 0.40, 0.10] # so hoch steht es noch nach so vielen Schüben
const NAH_AB := 20.0
const FURCHE_M := [2.5, 11.0]          # so weit rollt es beim Kratzen
const FLUG_S := 1.5                   # so lange fliegt ein geschnipster Block

var strasse := PackedInt32Array()
var gier := PackedFloat32Array()      # dorthin schaut die Haustür
var _neu: Dictionary = {}
var _melde_uhr := 0.0
var _licht := PackedFloat32Array()
var _wackelt := PackedFloat32Array()
var _beete: MultiMesh
var _beet_uhr := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, adern_gesichert: Array = []) -> void:
	super.aufbauen(w, m, t, anzahl, gesichert, adern_gesichert)
	var z := RandomNumberGenerator.new()
	z.seed = 1818
	var orte := PackedVector2Array()
	var plaetze := plaetze_suchen(liste.size(), t.rand - 1.6, t.trichter)
	for k in liste.size():
		var b := liste[k]
		b.wo = k # hier die eigene Nummer
		b.x = plaetze[k].x
		b.z = plaetze[k].y
		orte.append(Vector2(b.x, b.z))
		b.radius = clampf(plaetze[k].z * z.randf_range(0.52, 0.60), 0.85, 1.6)
		var h := t.oberflaeche(b.x, b.z)
		var halb := b.radius * b.sorte.dicke
		# Ein Drittel steht oben auf dem Flaum, die anderen stecken bis über den First darin und kommen beim Aufräumen heraus
		b.y0 = h + halb * z.randf_range(0.45, 0.85) if k % 10 < 3 else maxf(-t.tiefe + halb, h - halb - z.randf_range(0.1, 1.5))
		_licht.append(1.0 if z.randf() < 0.4 else 0.0)
		_wackelt.append(0.0)
	strasse = Kleinstadt.strassen(orte)
	for k in liste.size(): # die Tür zeigt quer zur Straße, zur Mitte hin
		var nachbar := -1
		for q in liste.size():
			if q != k and strasse[q] == strasse[k] and (nachbar < 0 or orte[q].distance_squared_to(orte[k]) < orte[nachbar].distance_squared_to(orte[k])):
				nachbar = q
		var quer := (orte[nachbar] - orte[k]).orthogonal().normalized() if nachbar >= 0 else -orte[k].normalized()
		if quer.dot(orte[k]) > 0.0:
			quer = -quer
		gier.append(atan2(quer.x, quer.y))
		liste[k].bild.rotation = Vector3(0, gier[k], 0)
		liste[k].frost = Kleinstadt.geloest(liste[k].arbeit)
		liste[k].y = _soll(liste[k])
		_stellen(liste[k])
	var mi := MultiMeshInstance3D.new()
	_beete = MultiMesh.new()
	_beete.transform_format = MultiMesh.TRANSFORM_3D
	_beete.use_colors = true
	_beete.use_custom_data = true
	_beete.mesh = Stadtnetz.netz("Beet")
	_beete.instance_count = liste.size()
	mi.multimesh = _beete
	Stadtnetz.stoff()
	mi.material_override = Look._mat["stadtkram"]
	mi.custom_aabb = AABB(Vector3(-20, -60, -20), Vector3(40, 30, 40))
	add_child(mi)
	_beete_legen()

## Verteilt n Häuser gleichmäßig: Von vielen Plätzen gewinnt immer der, der am weitesten von allen anderen weg ist.
## x, z und in der dritten Zahl der Abstand zum nächsten Nachbarn
static func plaetze_suchen(n: int, rand: float, trichter: Vector2) -> Array[Vector3]:
	var z := RandomNumberGenerator.new()
	z.seed = 18
	var aus: Array[Vector3] = []
	while aus.size() < n:
		var best := Vector3.ZERO
		for q in 90:
			var a := z.randf() * TAU
			var r := rand * sqrt(z.randf())
			var p := Vector2(sin(a) * r, cos(a) * r)
			if Kleinstadtwelt.freier_platz(p.x, p.y) or p.distance_to(trichter) < 3.4:
				continue
			var nah := 9.0
			for o in aus:
				nah = minf(nah, p.distance_to(Vector2(o.x, o.y)))
			if nah > best.z:
				best = Vector3(p.x, p.y, nah)
		aus.append(best)
	for i in n: # wer spät dazukam, macht auch den Nachbarn enger
		aus[i].z = 9.0
		for j in n:
			if i != j:
				aus[i].z = minf(aus[i].z, Vector2(aus[i].x, aus[i].y).distance_to(Vector2(aus[j].x, aus[j].y)))
	return aus

func frei_halten(x: float, z: float) -> bool:
	return Kleinstadtwelt.freier_platz(x, z) or Vector2(x, z).distance_to(thema.trichter) < 3.6

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var so := thema.grosse[k % thema.grosse.size()]
	var zufall := z.randf()
	for fern in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = so.netz(fern)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		mm.set_instance_color(0, Color.WHITE)
		mm.set_instance_custom_data(0, Color(0, 0, 0, zufall))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Stadtnetz.stoff()
		mi.visibility_range_begin = NAH_AB if fern else 0.0
		mi.visibility_range_end = 0.0 if fern else NAH_AB
		n.add_child(mi)
	return n

# ---------- Maße ----------

func groesse(b: Berg) -> float:
	return b.radius

func stufen_weg(b: Berg) -> int:
	return clampi(floori(b.arbeit * 4.0 + 0.0001), 0, 3)

## Höhe der Oberkante, so wie es gerade noch steht
func oben(b: Berg) -> float:
	var halb := b.radius * b.sorte.dicke
	return b.y - halb + 2.0 * halb * REST_HOCH[stufen_weg(b)]

func _soll(b: Berg) -> float:
	return minf(b.y0, masse.hoehe(b.x, b.z) + b.radius * b.sorte.dicke * 0.92)

func _stellen(b: Berg) -> void:
	var h := masse.hoehe(b.x, b.z)
	var o := oben(b)
	b.frei = b.rest > 0.0 and (o > h + 0.5 or b.arbeit > 0.0 and o > h - 0.2)
	_risse_zeigen(b)
	b.bild.visible = b.rest > 0.0 and b.y + b.radius * b.sorte.dicke > h - 0.3
	if b.bild.visible:
		b.bild.position = Vector3(b.x, b.y, b.z) + b.neig.x * 0.4
		b.bild.scale = Vector3.ONE * b.radius * 2.0

## Zusatzwerte für den Shader: gelöst, Wackeln, Licht im Fenster, Zufall
func _risse_zeigen(b: Berg) -> void:
	var dt := get_process_delta_time()
	var k := b.wo if _licht.size() == liste.size() else -1
	if k < 0:
		return
	b.frost = move_toward(b.frost, Kleinstadt.geloest(b.arbeit), dt * 0.8)
	_wackelt[k] = move_toward(_wackelt[k], 1.0 if b.zug_uhr > 0.0 else 0.0, dt * 4.0)
	var st := roundi(b.frost * 60.0) * 100 + roundi(_wackelt[k] * 20.0) + (50 if _licht[k] > 0.0 else 0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.frost, _wackelt[k], _licht[k] * (1.0 - smoothstep(0.0, 0.2, b.frost)), c.a))

func alle_lichter(an: bool) -> void:
	for k in _licht.size():
		_licht[k] = 1.0 if an else 0.0

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		if b.frei and p.y < oben(b) - 0.5:
			p = welt._raus(p, b.x, b.z, b.radius * RUND + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b in liste:
		if b.frei and p.y < oben(b) - 0.5 and Vector2(p.x - b.x, p.z - b.z).length() < b.radius * RUND + r:
			return true
	return false

## Auf Dächern kann man stehen. Zum Rand hin fallen sie ab.
func standhoehe(x: float, z: float, h: float) -> float:
	for b in liste:
		if b.frei:
			var d := Vector2(x - b.x, z - b.z).length() / b.radius
			if d < 0.8:
				h = maxf(h, oben(b) - (0.75 * d * b.radius if stufen_weg(b) == 0 else 0.0))
	return h

# ---------- Fragen ----------

## Häuser, die ein Streifen Juckpulver berührt
func im_streifen(von: Vector3, bis: Vector3, halbe_breite: float) -> PackedInt32Array:
	var aus := PackedInt32Array()
	for k in liste.size():
		if liste[k].frei and Kleinstadt.abstand(Vector3(liste[k].x, 0, liste[k].z), von, bis) < halbe_breite + liste[k].radius * RUND:
			aus.append(k)
	return aus

func naechstes(o: Vector3, ausser := PackedInt32Array()) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if liste[k].frei and k not in ausser:
			var d := Vector2(liste[k].x - o.x, liste[k].z - o.z).length_squared()
			if d < best:
				best = d
				aus = k
	return aus

func noetig(b: Berg) -> float:
	return voll * Spiel.bal.flocke(thema.nr) * _haerte(b)

## So viel Arbeit fehlt noch, in Fusseln mal Härte
func fehlt(k: int) -> float:
	return (1.0 - liste[k].arbeit) * noetig(liste[k])

## Steht an dieser Straße kein Haus mehr?
func leer(nr: int) -> bool:
	for k in liste.size():
		if strasse[k] == nr and liste[k].rest > 0.0:
			return false
	return true

func strassen_zahl() -> int:
	var n := 0
	for s in strasse:
		n = maxi(n, s + 1)
	return n

func reste() -> PackedFloat32Array:
	var aus := PackedFloat32Array()
	for b in liste:
		aus.append(b.rest)
	return aus

# ---------- Lösen ----------

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	arbeiten_mit(k, geleistet, von, "")

## weise = "schnipsen", "kratzen" oder "": Davon hängt nur ab, wohin die Teile fliegen.
func arbeiten_mit(k: int, geleistet: float, von: Vector3, weise: String) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig(b))
	b.zug_uhr = 0.5
	_neu[k] = true
	var soll := voll * (1.0 - Kleinstadt.geloest(b.arbeit))
	if b.arbeit >= 1.0:
		soll = 0.0
	if b.rest - soll > 0.5 or soll == 0.0:
		var weg := b.rest - soll
		var teile := clampi(roundi(weg / 4.5), 2, maxi(2, mini(26, welt.fusselfeld.plaetze_frei() - 300)))
		welt.schichtwelt.kleinstadt.haus_schub.rpc(k, weg, soll == 0.0, von, welt.fusselfeld.kennungen_holen(teile), teile, weise)

func _process(dt: float) -> void:
	super._process(dt)
	_beet_uhr -= dt
	if _beet_uhr <= 0.0:
		_beet_uhr = 0.5
		_beete_legen()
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
		welt.schichtwelt.kleinstadt.haus_stand.rpc(ks, werte)
	_neu.clear()

## Wo ein Haus stand, blüht es.
func _beete_legen() -> void:
	for k in liste.size():
		var b := liste[k]
		var da := b.rest <= 0.0 and not b.stuerzt
		_beete.set_instance_transform(k, Transform3D(Basis(Vector3.UP, gier[k]).scaled(Vector3.ONE * b.radius * 0.95), Vector3(b.x, masse.hoehe(b.x, b.z) - 0.05, b.z)) if da else Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -80, 0)))
		_beete.set_instance_color(k, Color.WHITE)
		_beete.set_instance_custom_data(k, Color(0, 0, 0, fmod(k * 0.618, 1.0)))

func schub_mit(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int, weise: String) -> void:
	var b := liste[k]
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	var stufe := mini(b.schuebe, 3)
	b.schuebe += 1
	if letzter:
		b.arbeit = 1.0
		b.frei = false
	var o := Vector3(b.x, minf(oben(b) + 0.4, b.y + b.radius), b.z)
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var hier := Vector2(b.x, b.z)
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	var ziel := hier
	var tr := _trichter_nah(hier)
	if weise == "schnipsen":
		ziel = Kleinstadt.landeplatz(hier, tr, thema.rand - 1.2, z.randf())
	elif weise == "kratzen": # Furche: alles rollt zum tieferen Ende
		hin = _bergab(hier, tr)
	for q in teile:
		var menge := flocken / teile * flocke
		var a := z.randf() * TAU
		var p := o + Vector3(sin(a), 0, cos(a)) * b.radius * z.randf_range(0.3, 0.9) + Vector3.UP * z.randf_range(0.0, 0.8)
		var v: Vector3
		if weise == "schnipsen":
			var fl := FLUG_S + z.randf_range(-0.15, 0.25) + (0.25 if stufe == 0 else 0.0) # die Dächer kommen später
			var za := z.randf() * TAU
			var zp := ziel + Vector2(sin(za), cos(za)) * z.randf_range(0.0, 1.3)
			v = Vector3((zp.x - p.x) / fl, (masse.hoehe(zp.x, zp.y) - p.y) / fl + Fusselfeld.SCHWERKRAFT * fl * 0.5, (zp.y - p.z) / fl) * (1.0 + 0.16 * fl) # die Luft bremst etwas
		elif weise == "kratzen": # in einer langen Reihe zum unteren Ende der Furche, nie in den Trichter
			var fl := 0.75 + z.randf_range(-0.1, 0.2)
			var zp := hier + Vector2(hin.x, hin.z) * lerpf(FURCHE_M[0], minf(FURCHE_M[1], maxf(FURCHE_M[0], hier.distance_to(tr) - 4.0)), sqrt(z.randf()))
			zp = (zp + Vector2(z.randf_range(-0.9, 0.9), z.randf_range(-0.9, 0.9))).limit_length(thema.rand - 1.2)
			v = Vector3((zp.x - p.x) / fl, (masse.hoehe(zp.x, zp.y) - p.y) / fl + Fusselfeld.SCHWERKRAFT * fl * 0.5, (zp.y - p.z) / fl) * (1.0 + 0.16 * fl)
		else:
			v = hin.rotated(Vector3.UP, z.randf_range(-1.2, 1.2)) * z.randf_range(2.7, 5.4) + Vector3.UP * z.randf_range(1.5, 4.0)
		welt.fusselfeld.anlegen(p, v, menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	masse.lockern(b.x, b.z, 7.0 if letzter else 3.0, 2.0 if letzter else 0.6)
	b.neig.stoss(hin * 2.5 + Vector3.UP * 1.5)
	welt.effekte.zeigen("staub", o + hin)
	welt.effekte.zeigen("schnipsel", o, thema.farbe(z))
	Klang.spiele("haus_schub_%d" % stufe, o)
	if letzter:
		Klang.spiele("haus_keller", o)
		welt.effekte.zeigen("bluete", Vector3(b.x, masse.hoehe(b.x, b.z) + 0.6, b.z))
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 20.0, 0.0, 1.0)
	welt.ich.wackeln((0.45 if letzter else 0.2) * nah)

func _trichter_nah(p: Vector2) -> Vector2:
	var best := thema.trichter
	for t in welt.schichtwelt.trichter.liste:
		if Vector2(t.x, t.z).distance_to(p) < best.distance_to(p):
			best = Vector2(t.x, t.z)
	return best

func _bergab(p: Vector2, tr: Vector2) -> Vector3:
	var w := 2.5
	var g := Vector2(masse.hoehe(p.x - w, p.y) - masse.hoehe(p.x + w, p.y), masse.hoehe(p.x, p.y - w) - masse.hoehe(p.x, p.y + w))
	var d := (g.normalized() * minf(g.length(), 1.0) + (tr - p).normalized() * 0.8).normalized()
	return Vector3(d.x, 0, d.y)
