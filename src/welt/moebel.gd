class_name Moebel
extends Brocken
## Brunos Möbel: In vier Schüben klappen sie zusammen wie Papier, jeder gibt mehr als der vorige. Gelöst wird mit dem Beutel, dem
## Hammer oder der Harke, die Arbeit bucht der Gastgeber. Formen aus moebelform.gd, Plätze aus hausplan.gd.

const MELDEN_S := 0.4
const FALTET_JE_S := 1.5
const FERN_AB := 19.0
const KLAPPT_S := 0.45                  # so lange sieht man den letzten Knick
const KLEIN := ["stuhl", "kommode", "nachttisch"] # gehen beim Möbelschlucker nach dem ersten Knick hindurch
const LUFT := 0.05

var plan: Array[Hausplan.Stueck] = []
var gefaltet_n := 0                     # wie viele schon weg sind, zählt für Klang und Leere
var _neu: Dictionary = {}
var _melde_uhr := 0.0
var _klappt: Dictionary = {}            # Nummer -> Restzeit
var _huepft := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	plan = Hausplan.plan(anzahl)
	var z := RandomNumberGenerator.new()
	z.seed = 917
	for k in anzahl:
		var b := Berg.new()
		b.wo = k # die eigene Nummer
		b.sorte = t.grosse[0]
		b.x = plan[k].x
		b.z = plan[k].z
		b.gier = plan[k].gier
		b.y0 = INF
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.frost = Schlafzimmer.gefaltet(b.arbeit)
		b.radius = maxf(plan[k].halb().x, plan[k].halb().y)
		gefaltet_n += int(b.rest <= 0.0)
		b.bild = _bild_bauen(k, z)
		add_child(b.bild)
		liste.append(b)
	for b in liste:
		b.y = _soll(b)
	for b in liste:
		_stellen(b)

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var p := plan[k]
	var ton := Color.WHITE * z.randf_range(0.92, 1.1)
	ton.a = 1.0
	var zufall := z.randf()
	for fern in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Moebelform.netz(p.form, fern == 0, p.art)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D())
		mm.set_instance_color(0, ton)
		mm.set_instance_custom_data(0, Color(0, 0, 0, zufall))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("moebel")
		mi.visibility_range_begin = FERN_AB if fern else 0.0
		mi.visibility_range_end = 0.0 if fern else FERN_AB
		mi.custom_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 10, 8)) # der Beutel zieht Kanten weit heraus
		n.add_child(mi)
	return n

# ---------- Maße ----------

func hoehe(k: int) -> float:
	return plan[k].hoch() * lerpf(1.0, 0.085, smoothstep(0.12, 1.0, liste[k].frost))

func groesse(b: Berg) -> float:
	return b.radius * lerpf(1.0, 0.8, b.frost)

func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y + minf(hoehe(k) * 0.5, 2.2), liste[k].z)

func _soll(b: Berg) -> float:
	var u := plan[b.wo].unter
	while u >= 0 and liste[u].rest <= 0.0: # der Stuhl fällt auf das nächste, was noch steht
		u = plan[u].unter
	if u >= 0:
		return liste[u].y + hoehe(u)
	return masse.boden[masse._punkt(b.x, b.z)]

func _stellen(b: Berg) -> void:
	b.frei = b.rest > 0.0
	b.bild.visible = b.frei
	if not b.frei:
		return
	_risse_zeigen(b)
	var hoch := 0.0
	if _huepft > 0.0: # der Wecker klingelt: Alles trampelt auf der Stelle
		hoch = absf(sin(_uhr * 13.0 + b.x * 2.1 + b.z)) * 0.42 * minf(1.0, _huepft)
	b.bild.position = Vector3(b.x, b.y + hoch, b.z) + b.neig.x * Vector3(1, 0.5, 1)
	b.bild.basis = Basis.from_euler(Vector3(b.neig.x.z * 0.10, b.gier + hoch * 0.16 * sin(b.x * 9.0), -b.neig.x.x * 0.10)).scaled(Vector3.ONE * plan[b.wo].mass)

func _risse_zeigen(b: Berg) -> void:
	b.frost = move_toward(b.frost, Schlafzimmer.gefaltet(b.arbeit), get_process_delta_time() * FALTET_JE_S)
	b.hart = move_toward(b.hart, 1.0 if b.nach > 0.0 else 0.0, get_process_delta_time() * 1.2) # rosa Watte
	var st := roundi(b.frost * 200.0) * 100 + roundi(b.hart * 20.0)
	if st == b.stufe:
		return
	b.stufe = st
	for mi: MultiMeshInstance3D in b.bild.get_children():
		var c := mi.multimesh.get_instance_custom_data(0)
		mi.multimesh.set_instance_custom_data(0, Color(b.frost, clampf(b.arbeit * 1.4, 0.0, 1.0), b.hart, c.a))

func _process(dt: float) -> void:
	super._process(dt)
	_huepft = maxf(0.0, _huepft - dt)
	for b in liste:
		b.nach = maxf(0.0, b.nach - dt) # so lange wickelt noch jemand Watte darum
	for k: int in _klappt.keys():
		_klappt[k] -= dt
		var b := liste[k]
		var t := clampf(_klappt[k] / KLAPPT_S, 0.0, 1.0)
		b.bild.visible = t > 0.0
		if t >= 1.0:
			continue
		if t <= 0.0:
			_klappt.erase(k)
			continue
		b.bild.basis = Basis(Vector3.UP, b.gier + (1.0 - t) * 0.7).scaled(Vector3.ONE * plan[k].mass * lerpf(0.25, 1.0, t))
		b.bild.position = Vector3(b.x, b.y + sin(t * PI) * 0.5, b.z)
		for mi: MultiMeshInstance3D in b.bild.get_children():
			var c := mi.multimesh.get_instance_custom_data(0)
			mi.multimesh.set_instance_custom_data(0, Color(lerpf(1.0, c.r, t), 1.0, c.b, c.a))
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
		welt.schichtwelt.zimmer.falten_stand.rpc(ks, werte)
	_neu.clear()

## Gastgeber: Der Wecker reißt an, was noch keiner angefasst hat
func anreissen(bis: float) -> void:
	for k in liste.size():
		if liste[k].frei and liste[k].arbeit < bis:
			liste[k].arbeit = bis
			_neu[k] = true

## Der Auszug: Was noch dasteht, klappt eins nach dem anderen von selbst zusammen.
func alles_weg() -> void:
	for k in liste.size():
		var b := liste[k]
		if b.frei:
			b.frei = false
			b.rest = 0.0
			b.arbeit = 1.0
			_klappt[k] = KLAPPT_S + fmod(k * 0.37, 2.6)
	Klang.spiele_flach("falten_2", 0.9, 0.6)

## Brunos Wecker klingelt
func huepfen(sekunden: float) -> void:
	_huepft = sekunden

# ---------- Arbeit ----------

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * haerte))
	_neu[k] = true
	var soll := voll * (1.0 - Schlafzimmer.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	var o := ort(k)
	if letzter:
		b.frei = false
		b.arbeit = 1.0
		_klappt[k] = KLAPPT_S
		gefaltet_n += 1
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var hin := ((von - o) * Vector3(1, 0, 1)).normalized()
	var g := groesse(b)
	var hoch := maxf(0.6, hoehe(k))
	for q in teile: # flache, handliche Stücke, sie segeln zu dem, der zieht
		var seite := hin.rotated(Vector3.UP, z.randf_range(-1.2, 1.2))
		var p := Vector3(o.x, b.y, o.z) + seite * g * z.randf_range(0.5, 1.0) + Vector3.UP * hoch * z.randf_range(0.2, 1.0)
		var menge := flocken / teile * flocke
		welt.fusselfeld.anlegen(p, seite * z.randf_range(1.5, 4.0) + Vector3.UP * z.randf_range(1.0, 3.0), menge, menge * wert, thema.farbe(z), Tank.art_fuer(5 if menge > 8.0 * flocke else 0, thema.nr), basis + q)
	b.neig.stoss(hin * 3.0)
	welt.effekte.zeigen("staub", o + hin * g * 0.6)
	welt.effekte.zeigen("staub", o + Vector3.UP * hoch * 0.4)
	Klang.spiele("falten_%d" % clampi(b.schuebe - 1, 0, 3), o, randf_range(0.93, 1.07), 0.8 + 0.2 * float(letzter))
	if b.schuebe == 1:
		Klang.spiele("moebel_knarrt_%d" % (k % 4), o)
	if letzter:
		welt.schichtwelt.zimmer.buegel(o, k)
	welt.ich.wackeln((0.35 if letzter else 0.15) * clampf(1.0 - welt.ich.ort.distance_to(o) / 16.0, 0.0, 1.0))

func zieht_an(k: int, von: Vector3) -> void:
	super.zieht_an(k, von)
	if randf() < 0.012:
		Klang.spiele("moebel_knarrt_%d" % (randi() % 4), ort(k), 1.1, 0.4)

# ---------- Möbelschlucker ----------

func schluckbar(k: int) -> bool:
	var b := liste[k]
	if not b.frei or traegt_etwas(k):
		return false
	return Ueberraschung.hat("maul") or Spiel.stand.stufen.has("moebelschlucker") and b.arbeit >= (0.25 if plan[k].form in KLEIN else SCHLUCK_AB)

func traegt_etwas(k: int) -> bool:
	for q in plan.size():
		if plan[q].unter == k and liste[q].rest > 0.0:
			return true
	return false

func verschlucken(k: int, wer: int, kennung: int) -> void:
	if liste[k].rest <= 0.0:
		return
	super.verschlucken(k, wer, kennung)
	liste[k].arbeit = 1.0
	gefaltet_n += 1
	Klang.spiele("treppenhaus_%d" % (k % 3), ort(k))
	welt.schichtwelt.zimmer.geschluckt(ort(k))

# ---------- Umkreis, Blick, Körper ----------

## Punkt im Haus -> Punkt im Kasten dieses Möbels, der Boden ist 0
func _drin(k: int, p: Vector3) -> Vector3:
	return (p - Vector3(liste[k].x, liste[k].y, liste[k].z)).rotated(Vector3.UP, -liste[k].gier)

func abstand(k: int, p: Vector3) -> float:
	var q := _drin(k, p)
	var h := plan[k].halb()
	return Vector3(maxf(absf(q.x) - h.x, 0.0), maxf(maxf(-q.y, q.y - hoehe(k)), 0.0), maxf(absf(q.z) - h.y, 0.0)).length()

## Das nächste Möbel im Umkreis. Angefangene gehen vor, sonst bliebe überall ein Rest stehen. -1 = keins
func im_umkreis(o: Vector3, r: float) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if not liste[k].frei:
			continue
		var d := abstand(k, o)
		if d <= r and d - 2.0 * liste[k].arbeit < best:
			best = d - 2.0 * liste[k].arbeit
			aus = k
	return aus

func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if not liste[k].frei:
			continue
		var h := plan[k].halb()
		var hoch := hoehe(k)
		var kasten := AABB(Vector3(-h.x, 0, -h.y), Vector3(h.x * 2.0, hoch, h.y * 2.0)).grow(0.2)
		var a := _drin(k, auge)
		var t: Variant = kasten.intersects_ray(a, blick.rotated(Vector3.UP, -liste[k].gier))
		var note := INF
		if kasten.has_point(a):
			note = 0.0
		elif t != null and (t as Vector3).distance_to(a) <= weite:
			note = (t as Vector3).distance_to(a)
		elif abstand(k, auge) <= weite:
			var w := blick.angle_to(ort(k) - auge)
			note = 100.0 + w if w < 0.5 else INF
		if note < best:
			best = note
			aus = k
	return aus

## Kästen schieben an der nächsten Seite hinaus. Wer schon drinsteckt, wird nur sanft herausgeschoben (siehe Welt.hindernisse_weg).
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in liste.size():
		var b := liste[k]
		if not b.frei or absf(p.x - b.x) > 5.0 or absf(p.z - b.z) > 5.0:
			continue
		var hoch := hoehe(k)
		if p.y > b.y + hoch - 0.35 or p.y + 1.7 < b.y:
			continue
		p = welt.aus_kasten(p, Vector3(b.x, b.y, b.z), plan[k].halb() + Vector2.ONE * (r + LUFT), b.gier)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for k in liste.size():
		if liste[k].frei and p.y < liste[k].y + hoehe(k) - 0.35 and p.y + 1.7 > liste[k].y:
			var q := _drin(k, p)
			if absf(q.x) < plan[k].halb().x + r and absf(q.z) < plan[k].halb().y + r:
				return true
	return false

func standhoehe(x: float, z: float, h: float) -> float:
	for k in liste.size():
		var b := liste[k]
		if b.frei and absf(x - b.x) < 5.0 and absf(z - b.z) < 5.0:
			var q := _drin(k, Vector3(x, 0, z))
			if absf(q.x) < plan[k].halb().x and absf(q.z) < plan[k].halb().y:
				h = maxf(h, b.y + hoehe(k))
	return h
