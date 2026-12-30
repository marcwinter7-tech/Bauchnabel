class_name Kruste
extends Brocken
## Die verschütteten Häuser der Milbenstadt. Jede Kruste gibt in vier Schüben nach: Dach, Fenster, Tür, Garten.
## Jede Platte fällt als Ganzes. Das Haus darunter bleibt stehen, es gehört der Stadt (siehe stadt.gd).

const MITTE := 1.35                   # Höhe der Mitte über dem Boden, je Hausgröße
const HOCH := 2.9
const ENG := 0.6
const LEIB := 1.25                    # so breit ist ein Haus ohne Kruste, halber Durchmesser

var stadt: Stadt
var haus := PackedInt32Array()        # Kruste -> Nummer des Hauses im Stadtplan
var _von_haus: Dictionary = {}

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	for k in anzahl:
		var g: Array = gesichert[k] if k < gesichert.size() else []
		var nr := int(g[3]) if g.size() > 3 else _haus_waehlen(k)
		var o: Transform3D = stadt.plan[nr][0]
		var b := Berg.new()
		b.sorte = t.grosse[0]
		b.radius = 1.6 * o.basis.get_scale().x
		b.x = o.origin.x
		b.z = o.origin.z
		b.y0 = o.origin.y
		b.y = b.y0 + MITTE * o.basis.get_scale().x
		b.rest = voll
		if g.size() > 2:
			b.rest = float(g[0])
			b.arbeit = float(g[1])
			b.schuebe = int(g[2])
		b.frei = b.rest > 0.0
		haus.append(nr)
		_von_haus[nr] = k
		liste.append(b)

## Nach einem Nieser liegt nur auf einem Teil der Häuser neue Kruste, zuerst auf denen, die noch nie frei waren.
func _haus_waehlen(k: int) -> int:
	var reihe := PackedInt32Array()
	for runde in 2:
		for i in stadt.plan.size():
			var nr := (i * 67 + 13) % stadt.plan.size()
			if (nr in Spiel.stand.haus_licht) == (runde == 1):
				reihe.append(nr)
	return reihe[k % reihe.size()]

func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y, liste[k].z)

func groesse(b: Berg) -> float:
	return b.radius

## Platten, die noch auf diesem Haus liegen (0 bis 4)
func platten(nr: int) -> int:
	var k: int = _von_haus.get(nr, -1)
	return 0 if k < 0 or liste[k].rest <= 0.0 else 4 - int(roundf((1.0 - liste[k].rest / voll) * 4.0))

func risse(nr: int) -> float:
	var k: int = _von_haus.get(nr, -1)
	return 0.0 if k < 0 else fmod(minf(liste[k].arbeit, 0.9999) * 4.0, 1.0)

func ruck(nr: int) -> Vector3:
	var k: int = _von_haus.get(nr, -1)
	return Vector3.ZERO if k < 0 else liste[k].neig.x

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		if b.rest <= 0.0:
			continue
		b.zug_uhr -= dt
		var wackelt := b.zug_uhr > 0.0
		if wackelt:
			b.neig.ziel = Vector3(sin(_uhr * 61.0), 0, cos(_uhr * 57.0)) * 0.03
		else:
			b.neig.ziel = Vector3.ZERO
		if wackelt or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
			stadt.unruhig = true

func zieht_an(k: int, von: Vector3) -> void:
	super(k, von)
	stadt.unruhig = true

# ---------- Im Weg und darauf: gilt für jedes Haus, auch für befreite ----------

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for nr in stadt.plan.size():
		var o: Transform3D = stadt.plan[nr][0]
		var s := o.basis.get_scale().x
		if p.y < o.origin.y + (HOCH - 0.5) * s and p.y + Spieler.AUGE > o.origin.y:
			var dick := LEIB + (0.35 if platten(nr) > 1 else 0.0)
			if p.x * p.x + p.z * p.z > (o.origin.x * o.origin.x + o.origin.z * o.origin.z) * 1.04: # hinter dem Haus vor der Stufe: Von dort muss man sich herauszwängen können
				dick = LEIB * ENG
			p = welt._raus(p, o.origin.x, o.origin.z, dick * s + r)
	for k in Stadt.FESTES.size():
		var f: Array = Stadt.FESTES[k]
		var weg := stadt.brunnen if k == 0 else Vector3.ZERO
		if p.y < -98.0 + f[3] - 0.4:
			p = welt._raus(p, f[0] + weg.x, f[1] + weg.z, f[2] + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

## Aufs Dach kommt, wer von oben kommt.
func standhoehe(x: float, z: float, h: float) -> float:
	var fuss := welt.ich.ort.y if welt.ich else -INF
	for p: Array in stadt.plan:
		var o: Transform3D = p[0]
		var s := o.basis.get_scale().x
		var d := Vector2(x - o.origin.x, z - o.origin.z).length() / s
		if d < 1.35:
			var oben := o.origin.y + (HOCH - 0.35 * d) * s
			if oben < fuss + 0.75:
				h = maxf(h, oben)
	for k in Stadt.FESTES.size():
		var f: Array = Stadt.FESTES[k]
		var weg := stadt.brunnen if k == 0 else Vector3.ZERO
		var oben: float = -98.0 + f[3]
		if oben < fuss + 0.75 and Vector2(x - f[0] - weg.x, z - f[1] - weg.z).length() < f[2]:
			h = maxf(h, oben)
	return h - 30.0 if stadt.loch > 0.0 and Vector2(x, z).length() < stadt.loch else h

# ---------- Lösen ----------

## Arbeit in vier gleichen Schüben. Nur beim Gastgeber.
func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	_arbeit_dazu(k, geleistet / (voll * Spiel.bal.flocke(thema.nr) * haerte), von, false)

## Was das Volk hier schafft, ist schon gebucht: Die Platte zerbröselt, und die Milben tragen sie weg.
func volk_arbeitet(k: int, flocken: float) -> void:
	_arbeit_dazu(k, flocken / voll, welt.ich.ort, true)

func _arbeit_dazu(k: int, anteil: float, von: Vector3, volk: bool) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or anteil <= 0.0:
		return
	var alt := int(b.arbeit * 12.0)
	b.arbeit = minf(1.0, b.arbeit + anteil)
	if int(b.arbeit * 12.0) != alt and Netz.verbunden:
		welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	var soll := voll * (1.0 - floorf(b.arbeit * 4.0 + 0.0001) / 4.0)
	if b.rest - soll < 0.5:
		return
	var flocken := b.rest - soll
	if volk:
		welt.schichtwelt._schub.rpc(k, flocken, soll <= 0.0, von, 0, 0)
	else:
		welt.schichtwelt.schub_senden(k, flocken, soll <= 0.0, von)

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var vorher := platten(haus[k])
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	b.frei = not letzter
	var o := ort(k)
	var t: Transform3D = stadt.plan[haus[k]][0]
	var vorn := t.basis.z.normalized()
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	hin = (hin + vorn).normalized() if hin.dot(vorn) > -0.8 else vorn
	stadt.platten_fallen(haus[k], vorher, platten(haus[k]), hin)
	_streuen(k, o, hin, flocken, basis, teile)
	b.neig.stoss(hin * 1.4)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 20.0, 0.0, 1.0)
	Klang.spiele("kruste_faellt", o, 1.08 - 0.07 * b.schuebe)
	welt.effekte.zeigen("staub", o + hin * b.radius)
	welt.effekte.zeigen("kruemel", o + hin * b.radius * 0.7 + Vector3.UP * 0.6, Color.TRANSPARENT)
	welt.ich.wackeln((0.5 if letzter else 0.3) * nah)
	if letzter:
		stadt.befreien(haus[k])

func _streuen(k: int, o: Vector3, hin: Vector3, flocken: float, basis: int, teile: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + liste[k].schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for q in teile:
		var seite := hin.rotated(Vector3.UP, z.randf_range(-0.8, 0.8))
		var menge := flocken / teile * flocke
		welt.fusselfeld.anlegen(o + seite * liste[k].radius * z.randf_range(0.9, 1.15) + Vector3.UP * z.randf_range(-0.6, 0.8), seite * z.randf_range(0.8, 2.6) + Vector3.UP * z.randf_range(0.6, 2.4), menge, menge * wert, thema.farbe(z), Tank.art_fuer(5 if q == 0 else 0, thema.nr), basis + q)

func schluckbar(k: int) -> bool:
	return liste[k].frei and (Ueberraschung.hat("maul") or (liste[k].arbeit >= 0.75 and Spiel.wert("schluckgroesse") >= 4.0))

## Riesenmaul: Die ganze restliche Kruste verschwindet am Stück, das Haus steht blank da.
func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	var vorher := platten(haus[k])
	var menge := b.rest * Spiel.bal.flocke(thema.nr)
	b.rest = 0.0
	b.arbeit = 1.0
	b.frei = false
	var i := welt.fusselfeld.anlegen(ort(k), Vector3.ZERO, menge, menge * float(Spiel.bal.schicht(thema.nr)["wert"]), Color.WHITE, Tank.art_fuer(5, thema.nr), kennung)
	if i >= 0:
		welt.fusselfeld._groesse[i] = b.radius * 1.5
		welt.fusselfeld.ansaugen(kennung, wer, 0.8)
	Klang.spiele("glomp", ort(k))
	welt.effekte.zeigen("staub", ort(k))
	stadt.platten_weg(haus[k], vorher)
	stadt.befreien(haus[k])

## Häuser stürzen nie ab. Was noch Kruste trägt, behält sie.
func abstuerzen() -> void:
	pass

func an_den_rand(_r: float, _dauer: float) -> void:
	pass

func packen() -> Array:
	var a := super()
	for k in a.size():
		a[k].append(haus[k])
	return a
