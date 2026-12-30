class_name Gewitterberge
extends Brocken
## 91 Gewitter: ein Teil steht auf der Insel, die anderen schweben ringsum in der Luft. Blitze (oder die Harke) lösen sie in vier
## Schüben: Grau platzt ab, Weiß quillt heraus und fliegt zur Insel. Übrig bleibt ein zufriedenes Wölkchen, das einem nachschwebt.

const AUF_INSEL := 24
const FERN_AB := 34.0
const WURF_S := 2.4                   # so lange fliegt die Wolle von einem schwebenden Berg zur Insel
const HOCH := Vector2(8.0, 15.0)

class Turm extends Brocken.Berg:
	var hoch := 10.0                  # Höhe des frischen Berges
	var schwebt := false
	var laune := 0.0                  # gezeigt: 0 dunkelgrau, 1 weiß
	var licht := 0.0                  # gezeigtes Leuchten im Inneren
	var geladen := 0.0                # so viele Sekunden arbeitet noch ein Blitz darin
	var mms: Array[MultiMesh] = []

signal zufrieden(k: int, ort: Vector3)

var laeuft_zum := Vector3.INF         # Durchbruch: Alle ziehen hierher
var _zieht := 0.0

static func orte(anzahl: int, trichter: Vector2) -> Array:
	var z := RandomNumberGenerator.new()
	z.seed = 1909
	var l := []
	var drauf := roundi(float(anzahl) * AUF_INSEL / 91.0)
	for k in anzahl:
		var oben := k >= drauf
		var p := Vector3.ZERO
		for versuch in 80:
			var a := z.randf() * TAU
			var r := sqrt(z.randf_range(22.0 * 22.0, 45.0 * 45.0)) if oben else sqrt(z.randf_range(9.0, 14.6 * 14.6))
			p = Vector3(sin(a) * r, z.randf_range(-90.0, -60.0) if oben else 0.0, cos(a) * r)
			var eng := Vector2(p.x, p.z).distance_to(trichter) < 3.6 and not oben
			for b in Himmelsblick.BAENKE:
				eng = eng or oben and Vector2(p.x - b.x, p.z - b.z).length() < b.w + 2.6 and absf(p.y - b.y) < 9.0
			for q: Vector3 in l:
				eng = eng or p.distance_to(q) < (7.0 if oben else 4.4) * (1.0 - versuch / 110.0)
			if not eng:
				break
		l.append(p)
	return l

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var wo := orte(anzahl, t.trichter)
	var z := RandomNumberGenerator.new()
	z.seed = 919
	for k in anzahl:
		var b := Turm.new()
		b.sorte = t.grosse[0]
		b.x = wo[k].x
		b.z = wo[k].z
		b.schwebt = wo[k].y != 0.0
		b.hoch = z.randf_range(HOCH.x, HOCH.y) * (0.72 if not b.schwebt else 1.0)
		b.radius = b.hoch * z.randf_range(0.27, 0.33)
		b.y0 = wo[k].y if b.schwebt else INF
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.laune = _soll_laune(b)
		b.bild = _turm_bauen(b, k, z)
		add_child(b.bild)
		b.frei = b.rest > 0.0
		liste.append(b)
		b.y = _soll(b)
		_stellen(b)

func _turm_bauen(b: Turm, k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.rotation.y = z.randf() * TAU
	for fern in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = WolkenPlatzhalter.netz("Gewitter%s%d" % ["Fern" if fern else "Nah", k % 5])
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D.IDENTITY)
		mm.set_instance_color(0, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("gewitter")
		mi.visibility_range_begin = FERN_AB if fern else 0.0
		mi.visibility_range_end = 0.0 if fern else FERN_AB
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		b.mms.append(mm)
	_laune_zeigen(b, k)
	return n

func _soll_laune(b: Turm) -> float:
	return 0.75 * pow(1.0 - b.rest / voll, 0.8) + 0.12 * b.arbeit

func _laune_zeigen(b: Turm, k: int) -> void:
	for mm in b.mms:
		mm.set_instance_custom_data(0, Color(b.laune, b.licht, 0, fmod(k * 0.618, 1.0)))

func groesse(b: Brocken.Berg) -> float:
	return b.radius * pow(clampf(b.rest / voll, 0.12, 1.0), 0.33)

func hoehe_von(b: Turm) -> float:
	return b.hoch * pow(clampf(b.rest / voll, 0.12, 1.0), 0.33)

## Mitte des Berges
func _soll(b: Brocken.Berg) -> float:
	var t := b as Turm
	return t.y0 if t.schwebt else masse.hoehe(b.x, b.z) + hoehe_von(t) * 0.33

func _stellen(b: Brocken.Berg) -> void:
	var t := b as Turm
	b.frei = b.rest > 0.0
	b.bild.visible = b.frei
	if not b.frei:
		return
	var h := hoehe_von(t)
	var g := groesse(b)
	b.bild.position = Vector3(b.x, b.y, b.z) + b.neig.x + Vector3.UP * (0.35 * sin(_uhr * 0.5 + b.x) if t.schwebt else 0.0)
	b.bild.scale = Vector3(g * 2.25, h * 1.12, g * 2.25)

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k] as Turm
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		if laeuft_zum != Vector3.INF:
			_zusammenziehen(b, k, dt)
			if Vector3(b.x, b.y, b.z).distance_to(laeuft_zum) < 13.0: # im Amboss aufgegangen
				b.bild.visible = false
				b.frei = false
				continue
		else:
			b.y = lerpf(b.y, _soll(b), minf(1.0, dt * 3.0))
		b.geladen = maxf(0.0, b.geladen - dt)
		var laune := move_toward(b.laune, _soll_laune(b), dt * 0.5)
		var grollt := 0.16 * smoothstep(0.55, 1.0, sin(_uhr * 0.7 + k * 1.7)) # wer schlecht hört, sieht das Grummeln
		var licht := lerpf(b.licht, (0.75 + 0.2 * sin(_uhr * 3.1 + k)) if b.geladen > 0.0 else grollt, 1.0 - exp(-dt * 2.4))
		if absf(laune - b.laune) + absf(licht - b.licht) > 0.002:
			b.laune = laune
			b.licht = licht
			_laune_zeigen(b, k)
		b.zug_uhr -= dt
		b.neig.ziel = b.zug * 0.4 + Vector3(sin(_uhr * 41.0), 0, cos(_uhr * 37.0)) * 0.02 if b.zug_uhr > 0.0 else Vector3.ZERO
		b.neig.schritt(dt)
		_stellen(b)

func _zusammenziehen(b: Turm, k: int, dt: float) -> void:
	_zieht += dt / maxf(1.0, liste.size())
	var ziel := laeuft_zum + Vector3(sin(k * 2.4) * 7.0, (k % 7 - 3) * 1.8, cos(k * 2.4) * 7.0)
	var o := Vector3(b.x, b.y, b.z).lerp(ziel, 1.0 - exp(-dt * minf(1.4, 0.15 + _zieht * 0.4)))
	b.x = o.x
	b.y = o.y
	b.z = o.z

## Berge, die einem den Weg versperren: ein Zylinder vom Boden bis zur Kuppe. Wer fliegt, darf hindurch.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b: Turm in liste:
		if b.frei and not b.schwebt and p.y < b.y + hoehe_von(b) * 0.30:
			p = welt._raus(p, b.x, b.z, groesse(b) * 0.86 + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b: Turm in liste:
		if b.frei and absf(p.y - b.y) < hoehe_von(b) * 0.4 and Vector2(p.x - b.x, p.z - b.z).length() < groesse(b) * 0.86 + r:
			return true
	return false

## Kuppen tragen, auch die in der Luft. y = Füße: Was darüber schwebt, zählt nicht.
func standhoehe(x: float, z: float, h: float) -> float:
	return h

func kuppe(x: float, z: float, y: float) -> float:
	var aus := -INF
	for b: Turm in liste:
		if not b.frei:
			continue
		var g := groesse(b) * 0.8
		var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
		if d2 < g * g:
			var oben := b.y + hoehe_von(b) * (0.52 - 0.22 * d2 / (g * g))
			if oben <= y + 0.7:
				aus = maxf(aus, oben)
	return aus

func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	var flach := Vector2(blick.x, blick.z).length()
	for k in liste.size():
		var b := liste[k] as Turm
		if not b.frei:
			continue
		var g := groesse(b)
		var weg := Vector2(b.x - auge.x, b.z - auge.z).length()
		var h := hoehe_von(b)
		var y := clampf(auge.y + blick.y / maxf(flach, 0.05) * weg, b.y - h * 0.34, b.y + h * 0.42)
		var d := Vector3(b.x, y, b.z) - auge
		var l := d.length() - g
		if l > weite:
			continue
		var quer := (d - blick * d.dot(blick)).length()
		var note := maxf(l, 0.0) + quer * 1.5
		if (d.dot(blick) > 0.0 and quer < g * 0.95 + 0.6 or l < 0.2) and note < beste:
			beste = note
			bestes = k
	return bestes

func alle_orte() -> PackedVector3Array:
	var l := PackedVector3Array()
	for b in liste: # leere liegen weit weg, damit kein Blitz sie wählt
		l.append(Vector3(b.x, b.y, b.z) if b.rest > 0.0 else Vector3(0, 1e6, 0))
	return l

func naechster(o: Vector3) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if liste[k].rest > 0.0 and ort(k).distance_squared_to(o) < best:
			best = ort(k).distance_squared_to(o)
			aus = k
	return aus

## Fusseln, die an diesem Berg noch zu tun sind, mal Härte: dieselbe Einheit wie die Kraft
func fehlt(k: int) -> float:
	return (1.0 - liste[k].arbeit) * voll * Spiel.bal.flocke(thema.nr) * haerte if liste[k].rest > 0.0 else 0.0

func schluckbar(_k: int) -> bool:
	return false # ein Gewitter passt in keinen Sauger

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	var vier := int(b.arbeit * 20.0)
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * haerte))
	if b.arbeit > 1.0 - 1e-7:
		b.arbeit = 1.0
	if int(b.arbeit * 20.0) != vier and Netz.verbunden:
		welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	var soll := voll * (1.0 - Wolken.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

## Dorthin auf der Insel fällt, was hier herauskommt
func landeplatz(k: int, saat := 0) -> Vector2:
	var p := Vector2(liste[k].x, liste[k].z)
	if (liste[k] as Turm).schwebt:
		p = p.normalized() * (8.0 + fmod(k * 3.7, 6.0))
		p = p.rotated(0.35 * sin(k * 5.0 + saat))
	return p

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k] as Turm
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	b.frei = b.rest > 0.0
	var o := ort(k)
	var ziel := landeplatz(k, b.schuebe)
	var los := flocken * 0.45
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var g := groesse(b)
	var eis := Spiel.frei("eiswolke") and b.schuebe == 1
	for q in teile:
		var a := z.randf() * TAU
		var p := o + Vector3(sin(a), z.randf_range(-0.4, 0.8), cos(a)) * g
		var v := Vector3(sin(a) * z.randf_range(1.5, 4.0), z.randf_range(1.5, 5.0), cos(a) * z.randf_range(1.5, 4.0))
		if b.schwebt: # im Bogen auf die Insel
			var hin := Vector3(ziel.x + sin(a) * 2.5, 0, ziel.y + cos(a) * 2.5)
			hin.y = masse.hoehe(hin.x, hin.z) + 0.5
			var t := WURF_S * z.randf_range(0.85, 1.15)
			v = (hin - p) / t + Vector3.UP * Fusselfeld.SCHWERKRAFT * t * 0.5
		var menge := los / teile * flocke
		welt.fusselfeld.anlegen(p, v, menge, menge * wert, Color(0.74, 0.90, 1.0) if eis else thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	var rest := flocken - (los if teile > 0 else 0.0)
	masse.schuetten(ziel.x, ziel.y, rest, 5.0)
	b.neig.stoss(Vector3(z.randf_range(-1, 1), 1.5, z.randf_range(-1, 1)) * 2.0)
	welt.schichtwelt.wolken.schub_zeigen(k, o, ziel, b.schuebe, letzter, eis)
	if letzter:
		zufrieden.emit(k, o)

func zieht_an(k: int, _von: Vector3) -> void:
	liste[k].zug = Vector3.UP * 0.12
	liste[k].zug_uhr = 0.25
