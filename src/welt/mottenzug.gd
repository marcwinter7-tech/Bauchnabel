class_name Mottenzug
extends Schwarm
## Der Schweif aus Motten: Jede trägt ein loses Teil und fliegt dem Lichtfleck hinterher. Je Spieler gibt es einen Punkt, dem alle folgen.
## Der Gastgeber vergibt die Beute, der Besitzer lässt los. Beim Loslassen reist der Ort mit, so liegt der Haufen bei allen gleich.

const DIEBE := -15                    # "Spieler" des Mottenraubzugs, siehe festivalereignisse.gd
const LAMPEN := ["mottenlampe", "mottenschwarm"]
const GLUT_M := 10.0
const FLIEHT_S := 2.2
const UEBERGABE_M := 9.0              # so nah muss die andere Lampe leuchten, wenn man den Schweif übergibt

var punkt: Dictionary = {}            # Spieler -> Ort, dem sein Schweif folgt
var licht: Dictionary = {}            # Spieler -> Lichtfleck
var glut: Dictionary = {}             # Spieler -> hat einen Glutkern dabei
var _seit: Dictionary = {}            # Spieler -> Zeitpunkt, seit dem seine Lampe an ist
var _fliehen: Array = []              # [Ort, Tempo, Alter, Zufall]
var _bilder: MultiMesh
var _reiter: MultiMesh
var _huch_uhr := 0.0
var _ruf_uhr := 4.0
var abgelegt := 0                     # nur zum Messen: Teile, und wie viele davon nah am Trichter
var abgelegt_nah := 0

func _ready() -> void:
	super._ready()
	_bilder = _viele(FestivalPlatzhalter.mottennetz(), FestivalPlatzhalter.mottenstoff(), Festival.MOTTEN_MAX + 60)
	_reiter = _viele(Look.netz("milbe_fern", "Fern_gasmaske") if Look.netz("milbe_fern", "Fern_gasmaske") else Look.netz("milbe_fern", "Fern_nuss"), Look.material("milbe"), 48)
	welt.volk.naehe.menge(get_child(-1), "gasmaske")

func _viele(netz: Mesh, stoff: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = netz
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.custom_aabb = AABB(Vector3(-20, -130, -20), Vector3(40, 60, 40))
	add_child(mi)
	return mm

# ---------- Wer führt? ----------

static func leuchtet(s: Spieler) -> bool:
	return s.werkzeug in LAMPEN and (s.mottenlampe.an if s.lokal else s.figur.arbeitet) and s.im_nabel()

func fuehrt(s: Spieler) -> bool:
	return leuchtet(s) or glut.has(s.id) and s.im_nabel()

## Wem folgen Motten, die hier herauskommen? Die nähere Lampe gewinnt, bei gleichem Abstand die zuletzt eingeschaltete. 0 = niemand
func fuehrer_bei(o: Vector3, nicht := 0, weit := INF) -> int:
	var best := INF
	var wer := 0
	for s: Spieler in welt.spieler.values():
		if s.id == nicht or not fuehrt(s):
			continue
		var lampe := leuchtet(s)
		if not lampe and s.ort.distance_to(o) > GLUT_M + 3.0:
			continue
		var d := (licht.get(s.id, s.ort) as Vector3).distance_to(o) + (0.0 if lampe else 50.0) - 0.001 * float(_seit.get(s.id, 0.0))
		if d < best and d < weit + (0.0 if lampe else 50.0):
			best = d
			wer = s.id
	return wer

func fliegen() -> int:
	var n := 0
	for l: Array in _listen.values():
		n += l.size()
	return n

## Nur beim Gastgeber, gleich nach einem Schub. Was niemand führt, fällt einfach herunter.
func verteilen(basis: int, teile: int, o: Vector3, _von: Vector3) -> void:
	var wer := fuehrer_bei(o)
	var n := mini(teile, Festival.platz(fliegen()))
	if wer == 0 or n <= 0:
		return
	var l := PackedInt64Array()
	for q in n:
		l.append(basis + q)
	_nehmen.rpc(l, wer)

@rpc("authority", "call_local", "reliable")
func _nehmen(kennungen: PackedInt64Array, wer: int) -> void:
	var leer: bool = von(wer).is_empty()
	_dazu(kennungen, wer)
	if leer and not kennungen.is_empty():
		punkt[wer] = welt.fusselfeld.ort_zu(kennungen[0])
	Klang.spiele("motte_flattert", punkt.get(wer, Vector3.ZERO), 1.0, 0.5)

# ---------- Loslassen ----------

func fallen_lassen() -> void:
	if not von(welt.ich.id).is_empty():
		_ablegen.rpc(punkt.get(welt.ich.id, _mitte(welt.ich.id)))

@rpc("any_peer", "call_local", "reliable")
func _ablegen(o: Vector3) -> void:
	if o.is_finite():
		ablegen(welt._absender(), o)

## "Huch?" Alle schauen sich im Dunkeln an und lassen los. Die Beute regnet auf einen Haufen.
func ablegen(wer: int, o: Vector3) -> void:
	var l: Array = von(wer).duplicate()
	if l.is_empty():
		return
	_listen.erase(wer)
	var f := welt.fusselfeld
	l.sort_custom(func(a: int, b: int) -> bool: return f.kennung(a) < f.kennung(b))
	var kennungen := PackedInt64Array()
	for q in l.size():
		var i: int = l[q]
		kennungen.append(f.kennung(i))
		var hin := Festival.haufen(q, l.size())
		var ziel := welt.gelaende.begrenzen(Vector3(o.x + hin.x, o.y, o.z + hin.y), 1.0)
		var weg := Vector3(ziel.x - f._ort[i].x, 0, ziel.z - f._ort[i].z)
		var fall := sqrt(maxf(0.1, 2.0 * (f._ort[i].y - welt.gelaende.hoehe(ziel.x, ziel.z)) / Fusselfeld.SCHWERKRAFT))
		f.aus_dem_schwarm(i, (weg / maxf(fall, 0.35)).limit_length(9.0))
		_fliehen.append([f._ort[i] + Vector3.UP * 0.4, Vector3(randf_range(-1, 1), randf_range(0.6, 1.6), randf_range(-1, 1)), randf() * -0.3, fmod(i * 0.618, 1.0)])
	abgelegt += l.size()
	for t in f.trichter:
		if Vector2(t.x - o.x, t.z - o.z).length() < 10.0 and absf(t.y - o.y) < 14.0:
			abgelegt_nah += l.size()
			break
	Klang.spiele("motte_huch", o)
	Klang.spiele("plopp_klein", Vector3(o.x, welt.gelaende.hoehe(o.x, o.z), o.z), 0.8, 0.8)
	if wer == welt.ich.id and not Spiel.stand.rocko.get("huch_erklaert", false):
		Spiel.stand.rocko["huch_erklaert"] = true
		welt.hinweis.emit("„Huch?“ Licht aus, und alles fällt genau dorthin. Am besten neben den Trichter.")
	if Spiel.bin_gastgeber(): # leuchtet im selben Moment jemand anders hier, schwenkt der ganze Schweif um
		var neu := fuehrer_bei(o, wer, UEBERGABE_M)
		if neu != 0 and leuchtet(welt.spieler[neu]):
			_nehmen.rpc(kennungen, neu)

func _exit_tree() -> void:
	super._exit_tree()
	Klang.schleife("schwarm", 0.0)

# ---------- Bewegen ----------

func _mitte(wer: int) -> Vector3:
	return punkt.get(wer, Vector3.ZERO)

func _process(dt: float) -> void:
	_uhr += dt
	for s: Spieler in welt.spieler.values():
		var an := leuchtet(s)
		if an and not _seit.has(s.id):
			_seit[s.id] = _uhr
		elif not an:
			_seit.erase(s.id)
		if fuehrt(s):
			licht[s.id] = _lichtfleck(s) if an else s.ort + Vector3(sin(s.gier), 0, cos(s.gier)) * 1.6 + Vector3.UP * 2.6
	for wer: int in _listen.keys():
		var l: Array = _listen[wer]
		_listen[wer] = l.filter(func(i: int) -> bool: return welt.fusselfeld._z[i] == Fusselfeld.Z.SCHWARM and welt.fusselfeld._wer[i] == wer)
		if (_listen[wer] as Array).is_empty():
			_listen.erase(wer)
			continue
		if wer == DIEBE:
			continue
		if not welt.spieler.has(wer): # wer geht, lädt sofort ab
			ablegen(wer, _mitte(wer))
			continue
		_alter[wer] = float(_alter.get(wer, 0.0)) + dt
		var s: Spieler = welt.spieler[wer]
		if fuehrt(s):
			var tr: Array[Vector3] = []
			if not Spiel.frei("zahme_motten"): # sie haben keine Angst mehr
				tr = welt.fusselfeld.trichter
			punkt[wer] = Festival.folgen(Spiel.bal, _mitte(wer), licht[wer], tr, dt, 1.25 if s.werkzeug == "mottenschwarm" else 1.0)
			punkt[wer].y = maxf(punkt[wer].y, welt.gelaende.hoehe(punkt[wer].x, punkt[wer].z) + 1.9)
	var ich := welt.ich
	if ich and _listen.has(ich.id) and (not fuehrt(ich) or float(_alter[ich.id]) > float(Festival.zahlen(Spiel.bal)["lampe"]["traegt_s"])):
		fallen_lassen()
	_motten_zeigen(dt)
	var nah := 0.0
	for wer: int in _listen:
		nah = maxf(nah, minf(1.0, 0.25 + _listen[wer].size() / 90.0) * (1.0 - smoothstep(6.0, 26.0, _mitte(wer).distance_to(ich.ort))))
	Klang.schleife("schwarm", nah * 0.8)

## Wohin der Strahl trifft: ein Nest, der Boden, die Wand oder mitten in die Luft
func _lichtfleck(s: Spieler) -> Vector3:
	var weit := float(Festival.zahlen(Spiel.bal)["lampe"]["reichweite_m"])
	var p := s.auge()
	var schritt := s.blick() * 0.5
	for k in int(weit / 0.5):
		p += schritt
		if Vector2(p.x, p.z).length() > Masse.rand - 1.2 or p.y < welt.gelaende.hoehe(p.x, p.z) + 0.8:
			break
	return p

## Je Motte eine weiche Spirale um den gemeinsamen Punkt, im Takt der Musik wippend
func bewegen(i: int, dt: float) -> bool:
	var f := welt.fusselfeld
	var wer := f._wer[i]
	if wer != DIEBE and not welt.spieler.has(wer):
		f.aus_dem_schwarm(i, Vector3.ZERO)
		return true
	f._uhr[i] += dt
	var eigen := fmod(absf(float(f._schl[i] % 1000)) * 0.6180339, 1.0)
	var zwei := fmod(eigen * 7.31, 1.0)
	var viele := float(von(wer).size())
	var r := (0.7 + 1.3 * zwei) * (0.8 + 0.035 * sqrt(viele) * 4.0)
	var w := eigen * TAU * 5.0 + _uhr * (1.1 + 1.0 * eigen)
	var takt := absf(sin(Klang.takt.phase() * PI)) if Klang.takt.laeuft() else 0.0
	var ziel := _mitte(wer) + Vector3(cos(w) * r, (zwei - 0.45) * 2.2 + 0.4 * sin(w * 1.7) + 0.28 * takt, sin(w) * r)
	var v := f._tempo[i]
	var los := smoothstep(0.0, 0.9, f._uhr[i])
	v += ((ziel - f._ort[i]) * 16.0 * los - v * (3.0 + 4.0 * los)) * dt
	f._tempo[i] = v.limit_length(16.0)
	var p := f._ort[i] + f._tempo[i] * dt
	p.y = maxf(p.y, welt.gelaende.hoehe(p.x, p.z) + 0.5)
	f._ort[i] = p
	f._dreh[i] = f._dreh[i].rotated(Vector3.UP, dt * (0.5 + eigen)).orthonormalized()
	f._zeigen(i, f._dreh[i].scaled(Vector3.ONE * f._groesse[i] * 0.85))
	return true

func _motten_zeigen(dt: float) -> void:
	var f := welt.fusselfeld
	var n := 0
	for wer: int in _listen:
		for i: int in _listen[wer]:
			if n >= Festival.MOTTEN_MAX:
				break
			var v := f._tempo[i]
			var eigen := fmod(absf(float(f._schl[i] % 1000)) * 0.6180339, 1.0)
			_motte_stellen(n, f._ort[i] + Vector3.UP * (f._groesse[i] * 0.5 + 0.16), v, eigen, 1.0)
			n += 1
	for q in range(_fliehen.size() - 1, -1, -1): # verlegen davonflattern
		var m: Array = _fliehen[q]
		m[2] += dt
		if m[2] > FLIEHT_S:
			_fliehen.remove_at(q)
			continue
		if m[2] > 0.0:
			m[1] += Vector3(sin(_uhr * 5.0 + m[3] * 40.0), 2.2, cos(_uhr * 4.0 + m[3] * 60.0)) * dt * 2.4
			m[0] += m[1] * dt
		if n < _bilder.instance_count:
			_motte_stellen(n, m[0], m[1], m[3], 1.0 - smoothstep(FLIEHT_S - 0.7, FLIEHT_S, m[2]))
			n += 1
	_bilder.visible_instance_count = n
	n = 0
	for s: Spieler in welt.spieler.values(): # Umbau: Milben mit Fliegerbrille reiten voraus
		if s.werkzeug != "mottenschwarm" or not leuchtet(s):
			continue
		var mitte: Vector3 = _mitte(s.id) if _listen.has(s.id) else licht[s.id]
		for k in int(Festival.zahlen(Spiel.bal)["umbau"]["reiter"]):
			var w := k * TAU / 12.0 + _uhr * 1.6
			var o := mitte + Vector3(cos(w) * 2.6, 0.5 * sin(w * 2.0) + 0.4, sin(w) * 2.6)
			var b := Basis(Vector3.UP, -w - PI)
			if _bilder.visible_instance_count < _bilder.instance_count and n < _reiter.instance_count:
				_bilder.set_instance_transform(_bilder.visible_instance_count, Transform3D(b.scaled(Vector3.ONE * 1.5), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)))
				_bilder.set_instance_custom_data(_bilder.visible_instance_count, Color(1.0, fmod(k * 0.37, 1.0), 0, 0.1))
				_bilder.visible_instance_count += 1
				_reiter.set_instance_transform(n, Transform3D(Basis(Vector3.UP, -w).scaled(Vector3.ONE * 0.62), o + Vector3.UP * (0.14 + welt.gelaende.versatz(o.x, o.z))))
				_reiter.set_instance_color(n, Color.WHITE)
				_reiter.set_instance_custom_data(n, Color(3.0 if k == 0 else 0.0, 0.001, fmod(k * 0.618, 1.0), fmod(k * 0.382, 1.0)))
				n += 1
		_ruf_uhr -= dt
		if _ruf_uhr <= 0.0:
			_ruf_uhr = randf_range(5.0, 9.0)
			Klang.spiele("milben_hey", mitte, 1.5, 0.5) # "Jaaaaa!"
	_reiter.visible_instance_count = n

func _motte_stellen(n: int, o: Vector3, v: Vector3, zufall: float, gross: float) -> void:
	var g := 0.95 * gross * (clampf(o.distance_to(welt.ich.auge()) / 2.6, 0.25, 1.0) if welt.ich else 1.0)
	var gier := atan2(-v.x, -v.z) if v.x * v.x + v.z * v.z > 0.05 else zufall * TAU
	_bilder.set_instance_transform(n, Transform3D(Basis(Vector3.UP, gier).scaled(Vector3.ONE * maxf(0.001, g)), o + Vector3.UP * welt.gelaende.versatz(o.x, o.z)))
	_bilder.set_instance_custom_data(n, Color(0.85 + 0.4 * zufall, zufall, 0, 0.12))

# ---------- Glutkern: Motten lieben ihn ----------

func glut_melden(ja: bool) -> void:
	_glut.rpc(ja)

@rpc("any_peer", "call_local", "reliable")
func _glut(ja: bool) -> void:
	if ja:
		glut[welt._absender()] = true
	else:
		glut.erase(welt._absender())
