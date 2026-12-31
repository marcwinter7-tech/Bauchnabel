class_name Rostplatten
extends Brocken
## Der Rost auf dem Piercingring: 104 schuppige Platten in Ringkoordinaten (piercing.gd) und 51 Felsen am Boden.
## Ein Drittel der Platten steckt im Boden, bis das Riesenrad sie nach oben dreht. Die Arbeit bucht der Gastgeber.

const MELDEN_S := 0.4
const AUF_METALL := 0.02              # so hoch sitzt eine Platte über dem Metall
const LOCKER := 0.24                  # knapp vor dem ersten Schub
const DICKE := 0.2                    # so viel höher steht man auf Rost als auf blankem Silber
const HALB := 1.45                    # Halbmesser der Platte im Netz
const FREI_VOM_RING := 3.2            # Felsen lassen Platz, damit man an den Ring herankommt

var ring := PackedVector2Array()      # [w, v] der Platten, danach kommen die Felsen
var dreh := 0.0                       # so weit hat das Riesenrad gedreht
var alles_faellt := false             # vom ganzen Ring auf einmal: wenige, dafür schwere Schuppen, sonst ruckelt es
var schoen := false                   # der Ring hat schon einmal geläutet: nur noch dünner Flugrost
var geaendert := true                 # eine Platte ist weg oder der Ring hat sich gedreht
var surrt := PackedFloat32Array()     # zittert gerade, 0 bis 1
var im_boden := PackedByteArray()
var _grenze := 0.0
var _sieht := PackedInt32Array()       # was gerade an Rissen, Zittern und Abtrag gezeigt wird
var _neu: Dictionary = {}
var _melde_uhr := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	var zahl := int(l["brocken"][2]["anzahl"])
	voll = float(l["brocken"][2]["flocken"]) * float(anzahl) / zahl # zu mehreren sind sie dicker, nach einem Nieser dünner
	haerte = float(l["haerte"])
	schoen = Spiel.stand.rocko.get("ring_gelaeutet", false)
	_grenze = Piercing.bodenhoehe(Spiel.bal)
	for p: Vector2 in Piercing.platten():
		ring.append(p)
	surrt.resize(zahl)
	im_boden.resize(ring.size())
	_sieht.resize(zahl)
	_sieht.fill(-1)
	var z := RandomNumberGenerator.new()
	z.seed = 900 + t.nr
	for k in zahl:
		var b := Berg.new()
		b.sorte = t.grosse[k % t.grosse.size()]
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		elif am_ring(k): # manche sitzen von Anfang an lockerer: So springt im Bauch laufend etwas ab, nicht erst nach einer Minute alles auf einmal
			b.arbeit = fposmod(k * 0.618, 1.0) * LOCKER
		if am_ring(k):
			b.radius = HALB
		else:
			_fels_legen(b, k, z)
		b.bild = _bild_fuer(k, z)
		add_child(b.bild)
		liste.append(b)
	stellen()

func _fels_legen(b: Berg, k: int, z: RandomNumberGenerator) -> void:
	b.radius = z.randf_range(1.2, 1.9)
	for versuch in 60:
		var r := sqrt(z.randf_range(4.0, pow(thema.rand - 1.8, 2.0)))
		var a := z.randf() * TAU
		b.x = sin(a) * r
		b.z = cos(a) * r
		var eng := frei_halten(b.x, b.z)
		for q in range(ring.size(), k):
			eng = eng or Vector2(liste[q].x - b.x, liste[q].z - b.z).length() < 3.0 * (1.0 - versuch / 75.0)
		if not eng:
			break
	var grund := masse.boden[masse._punkt(b.x, b.z)]
	b.y0 = thema.oberflaeche(b.x, b.z) + b.radius * z.randf_range(-0.2, 0.45)
	b.y0 = maxf(b.y0, grund + b.radius * 0.4)
	b.y = b.y0

func frei_halten(x: float, z: float) -> bool:
	return absf(z) < FREI_VOM_RING or Vector2(x, z).distance_to(thema.trichter) < 3.6 or Laeuten.frei_halten(x, z)

func am_ring(k: int) -> bool:
	return k >= 0 and k < ring.size()

const WEIT := [0.0, 11.0, 26.0, 0.0]   # ab hier mittel, ab hier grob

func _bild_fuer(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var platte := am_ring(k)
	var lage := Transform3D(Basis(Vector3.UP, z.randf_range(-0.3, 0.3) + (PI if z.randf() < 0.5 else 0.0)).scaled(Vector3.ONE * z.randf_range(1.02, 1.16)))
	if not platte: # der Fuß des Netzes liegt auf Null, gerechnet wird ab der Mitte. 2,7 m sind hier 1 m
		lage = Transform3D(Basis.from_scale(Vector3.ONE / 2.7), Vector3.DOWN * 0.2)
		n.rotation = Vector3(z.randf_range(-0.16, 0.16), z.randf() * TAU, z.randf_range(-0.16, 0.16))
	var zufall := z.randf()
	for stufe in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Look.netz("gestein_rostplatte", ("Rostplatte%s%d" if platte else "Rostfels%s%d") % [["Nah", "Mittel", "Fern"][stufe], k % (5 if platte else 3)])
		mm.instance_count = 1
		mm.set_instance_transform(0, lage)
		mm.set_instance_custom_data(0, Color(0, 0, 0, zufall))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("rostplatte" if platte else "rostfels")
		mi.visibility_range_begin = WEIT[stufe]
		mi.visibility_range_end = WEIT[stufe + 1]
		n.add_child(mi)
	return n

## Risse nach der Arbeit, der Rand zittert unter der Gabel, und mit jedem Schub blättert mehr ab.
func _werte_zeigen(k: int) -> void:
	var b := liste[k]
	var surren := roundi(surrt[k] * 12.0)
	var ab := roundi((1.0 - b.rest / voll) * 10.0) if am_ring(k) else 0 # Felsen werden stattdessen kleiner
	var st := roundi(b.arbeit * 12.0) * 10000 + surren * 100 + ab
	if st == _sieht[k]:
		return
	_sieht[k] = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(clampf(b.arbeit * 1.15, 0.0, 1.0), surren / 12.0, ab / 10.0, c.a))

# ---------- Fragen ----------

func norm(k: int) -> Vector3:
	return Piercing.normale(ring[k].x + dreh, ring[k].y) if am_ring(k) else Vector3.UP

## Mitte der Platte auf dem Metall, in Ruhehöhe
func ort_metall(k: int) -> Vector3:
	return Piercing.punkt(Spiel.bal, ring[k].x + dreh, ring[k].y)

func sitzt(k: int) -> bool:
	return liste[k].rest > 0.0

func offen(k: int) -> float:
	return maxf(0.0, 1.0 - liste[k].arbeit) if liste[k].rest > 0.0 else 0.0

## Platten am Ring, an die man gerade herankommt
func erreichbare() -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in ring.size():
		if liste[k].frei:
			l.append(k)
	return l

func felsen() -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in range(ring.size(), liste.size()):
		if liste[k].frei:
			l.append(k)
	return l

func orte(ks: PackedInt32Array) -> PackedVector3Array:
	var l := PackedVector3Array()
	for k in ks:
		l.append(ort(k))
	return l

## Wie hoch liegt hier Rost über dem Metall? w und v in der Welt, das Riesenrad ist schon eingerechnet.
func rost_hoehe(w: float, v: float) -> float:
	var p := Piercing.punkt(Spiel.bal, w, v)
	var h := 0.0
	for k in ring.size():
		if liste[k].rest > 0.0:
			var d := p.distance_to(Piercing.punkt(Spiel.bal, ring[k].x + dreh, ring[k].y)) / groesse(liste[k])
			h = maxf(h, DICKE * (1.0 - smoothstep(0.72, 1.02, d)))
	return h

## Anteil des Rings, der schon blank ist
func sauber() -> float:
	var n := 0
	for k in ring.size():
		n += int(liste[k].rest <= 0.0)
	return float(n) / ring.size()

## Wer oben steht, schaut nicht durch das Rohr hindurch: Platten auf der anderen Seite zählen nur mit durch = true.
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	return im_blick_durch(auge, blick, weite, false)

func im_blick_durch(auge: Vector3, blick: Vector3, weite: float, durch: bool) -> int:
	var bestes := -1
	var beste := INF
	for k in liste.size():
		var b := liste[k]
		if not b.frei:
			continue
		var d := ort(k) - auge
		if am_ring(k) and not durch and norm(k).dot(d) > 0.4 * d.length():
			continue
		var g := groesse(b)
		var l := d.length() - g
		if l > weite:
			continue
		var quer := (d - blick * d.dot(blick)).length()
		var note := maxf(l, 0.0) * (0.25 if durch else 1.0) + quer * (2.5 if durch else 1.5)
		if (d.dot(blick) > 0.0 and quer < g + 0.5 or l < 0.4) and note < beste:
			beste = note
			bestes = k
	return bestes

# Im Weg sind nur die Felsen. Auf den Platten läuft man, darum kümmert sich ringlauf.gd.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in range(ring.size(), liste.size()):
		var b := liste[k]
		if b.frei:
			var g := groesse(b) * ABSTAND
			if p.y < b.y + g * 0.62 * b.sorte.dicke:
				p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

func standhoehe(x: float, z: float, h: float) -> float:
	for k in range(ring.size(), liste.size()):
		var b := liste[k]
		if b.frei:
			var g := groesse(b) * 0.92
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2) * b.sorte.dicke)
	return h

# ---------- Arbeit ----------

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig(k))
	_neu[k] = true
	var soll := voll * (1.0 - Piercing.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von, 6 if alles_faellt and am_ring(k) else 26)

## Helfer tragen einen Schub ab, ohne dass etwas herunterfällt. Reichen die Flocken noch nicht, bleibt alles, wie es ist.
func abknabbern(k: int, flocken: float) -> bool:
	var b := liste[k]
	var bis := minf(1.0, (floorf(b.arbeit * Piercing.SCHUEBE + 0.001) + 1.0) / Piercing.SCHUEBE)
	var weg := b.rest - voll * (1.0 - Piercing.geloest(bis))
	if flocken < weg:
		return false
	b.arbeit = bis
	_neu[k] = true
	welt.schichtwelt._schub.rpc(k, weg, bis >= 1.0, Vector3.ZERO, 0, 0)
	return true

## Arbeit für ein ganzes Stück. Flugrost auf einem Ring, der schon geläutet hat, fällt fast von allein.
func noetig(k: int) -> float:
	return voll * Spiel.bal.flocke(thema.nr) * haerte * (0.05 if schoen and am_ring(k) else 1.0)

## Verteilt Arbeit gleichmäßig auf diese Stücke. Was einem zu viel wird, bekommen die anderen.
func verteilen(ks: PackedInt32Array, arbeit: float, von: Vector3) -> void:
	if ks.is_empty():
		return
	var fehlt := PackedFloat32Array()
	for k in ks:
		fehlt.append(offen(k) * noetig(k) / noetig(ks[0]))
	var teile := Haarspray.verteilen(fehlt, arbeit / noetig(ks[0]))
	for i in ks.size():
		arbeiten(ks[i], teile[i] * noetig(ks[0]), 0.0, von)

func surren(k: int, staerke := 1.0) -> void:
	surrt[k] = maxf(surrt[k], staerke)

func stand_setzen(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < liste.size():
			liste[ks[q]].arbeit = werte[q]

## Schuppen springen ab, stehen einen Moment über dem Metall und fallen dann zum Boden der Schicht.
func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	if not am_ring(k):
		super.schub(k, flocken, letzter, von, basis, teile)
		return
	var b := liste[k]
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	if letzter:
		b.frei = false
		geaendert = true
	var n := norm(k)
	var o := ort(k)
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var quer := n.cross(Vector3.BACK if absf(n.z) < 0.8 else Vector3.RIGHT).normalized()
	var hebt := 1.6 + 2.6 * maxf(0.0, n.y)
	for q in teile:
		var seite := quer.rotated(n, z.randf() * TAU)
		var menge := flocken / teile * flocke
		welt.fusselfeld.anlegen(o + n * 0.45 + seite * HALB * z.randf_range(0.2, 1.0), n * hebt + seite * z.randf_range(1.5, 3.4), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	surren(k, 0.6)
	b.neig.stoss(n * 3.0)
	welt.effekte.zeigen("kruemel", o + n * 0.4)
	welt.effekte.zeigen("staub", o + n * 0.4)
	Klang.spiele("rost_springt", o, 1.0, 1.0 if letzter else 0.7)
	if letzter:
		welt.effekte.zeigen("funken", o + n * 0.3)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 16.0, 0.0, 1.0)
	welt.ich.wackeln((0.4 if letzter else 0.15) * nah)

# ---------- Jedes Bild ----------

func stellen() -> void:
	for k in ring.size():
		im_boden[k] = int(Piercing.vergraben(Spiel.bal, ring[k], dreh, _grenze))
	geaendert = true
	for k in liste.size():
		if am_ring(k):
			_ring_stellen(k)
		else:
			_stellen(liste[k])

func _ring_stellen(k: int) -> void:
	var b := liste[k]
	var p := ort_metall(k)
	b.x = p.x
	b.y = p.y
	b.z = p.z
	b.frei = b.rest > 0.0 and im_boden[k] == 0
	b.bild.visible = b.rest > 0.0
	if not b.bild.visible:
		return
	var n := norm(k)
	var lang := Piercing.entlang(ring[k].x + dreh)
	b.bild.transform = Transform3D(Basis(lang, n, lang.cross(n)), p + n * AUF_METALL + b.neig.x * 0.3 + Vector3.UP * welt.gelaende.luft)
	_werte_zeigen(k)

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		if am_ring(k):
			if surrt[k] > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
				surrt[k] = maxf(0.0, surrt[k] - dt * 2.5)
				b.neig.schritt(dt)
				_ring_stellen(k)
			continue
		if b.rest <= 0.0:
			b.bild.visible = false
			continue
		var soll := _soll(b)
		if b.y > soll + 0.02:
			b.fall += 11.0 * dt
			b.y = maxf(soll, b.y - b.fall * dt)
			if b.y <= soll + 0.02:
				if b.stuerzt:
					b.rest = 0.0
				elif b.fall > 3.0:
					Klang.spiele("landen", ort(k), 0.5, clampf(b.fall / 9.0, 0.2, 1.0))
					welt.effekte.zeigen("staub", ort(k))
				b.fall = 0.0
		else:
			b.y = lerpf(b.y, soll, minf(1.0, dt * 4.0))
			b.fall = 0.0
		b.zug_uhr -= dt
		surrt[k] = maxf(0.0, surrt[k] - dt * 2.5)
		b.neig.ziel = Vector3(sin(_uhr * 61.0), absf(sin(_uhr * 74.0)), cos(_uhr * 57.0)) * 0.05 * surrt[k]
		if surrt[k] > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
		_stellen(b)
		_werte_zeigen(k)
	_melden(dt)

func _melden(dt: float) -> void:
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
		welt.schichtwelt.piercing.rost_stand.rpc(ks, werte)
	_neu.clear()

func _risse_zeigen(_b: Berg) -> void:
	pass # siehe _werte_zeigen

## Der Boden sinkt: Die Felsen gehen mit. Was am Ring sitzt, bleibt am Ring.
func abstuerzen() -> void:
	for k in range(ring.size(), liste.size()):
		liste[k].y0 = INF
		liste[k].stuerzt = true
