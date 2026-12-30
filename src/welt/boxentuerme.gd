class_name Boxentuerme
extends Brocken
## Die 109 Boxentürme im Boxengraben. Jeder steckt im Staubmantel, der in vier Schüben von unten nach oben aufreißt. Blank wird er
## von zwei Milben auf den Schlag zu seinem Platz geschoben, und von da an spielt er mit. Die Arbeit bucht der Gastgeber.

const MELDEN_S := 0.4
const HOPSER_M := 2.1                 # so weit kommt ein Turm je Schlag
const UMZUG_S := 14.0                 # danach steht er auf jeden Fall an seinem Platz
const SCHIEBER := 2                   # Milben je Turm
const SCHIEBEN_HOECHSTENS := 10       # Türme, bei denen man die Milben sieht
const FEIN_M := [5.5, 13.0]           # bis hier die feinste und die mittlere Fassung einer Box
const FEIN_LUFT := 1.0                # erst so viel weiter weg wird sie wieder gröber, sonst flackert es an der Grenze

enum W {GRABEN, ZIEHT, SPIELT}

class Turm:
	var formen := PackedInt32Array()
	var versatz := PackedVector3Array()   # Box: seitlicher Versatz x, z und Drehung y
	var fuss := PackedFloat32Array()      # Box: Unterkante über dem Fuß des Turms, in Kanten
	var hoehe := 0.0                      # alle Boxen zusammen, in Kanten
	var fein := 2                         # 0 nah, 1 mittel, 2 fern
	var neigung := Vector2.ZERO
	var kante := 1.2
	var wo := W.GRABEN
	var platz := -1
	var gier := 0.0
	var gier_ziel := 0.0
	var hoch := 0.0                       # Höhe des Hüpfers beim Umziehen
	var von := Vector3.ZERO
	var nach := Vector3.ZERO
	var uhr := 0.0
	var gezeigt := 0.0                    # Arbeit, wie man sie sieht
	var beult := 0.0
	var spielt := 0.0                     # 0 stumm, 1 dabei
	var wackelt := 0.0
	var erste := 0                        # Nummer der untersten Box

signal steht_am_platz(k: int)

var tuerme: Array[Turm] = []
var plaetze: Array = Boxengraben.plaetze()
var schon_laut := false               # Rocko steht schon auf elf (spätere Runde)
var bebt := 0.0                       # Finger und Durchbruch
var lautlos := 0.0                    # Stromausfall: Alle Membranen stehen still
var membran := 0.0                    # Durchbruch: So weit wölbt sich der Boden unter ihnen
var _box_mm: Array[MultiMesh] = []    # Form * 3 + Feinheit
var _belegt: Array[PackedInt32Array] = [] # je Netz: welche Box auf welchem Platz liegt
var _in := PackedInt32Array()         # je Box: in welchem Netz, -1 = unter dem Staub
var _an_platz := PackedInt32Array()
var _form := PackedInt32Array()
var _neu: Dictionary = {}
var _melde_uhr := 0.0
var _schieber: MultiMesh
var _westen: MultiMesh
var _schlag := 0.0

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	var zahl := int(l["brocken"][2]["anzahl"])
	voll = float(l["brocken"][2]["flocken"]) * float(anzahl) / zahl # zu mehreren ist der Mantel dicker, nach einem Nieser dünner
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 1400
	var lagen := Boxengraben.tuerme(zahl, t.trichter)
	schon_laut = Spiel.stand.rocko.get("auf_elf", false) and Nieser.ist_alt(Spiel.stand, t.nr)
	if schon_laut: # nach einem Nieser spielen die meisten von Anfang an, der Rest trägt ihren Staub mit
		voll *= 3.0
	var kaesten := 0
	for k in zahl:
		var b := Berg.new()
		b.sorte = t.grosse[k % t.grosse.size()]
		b.x = lagen[k][0].x
		b.z = lagen[k][0].y
		b.y0 = -t.tiefe
		b.y = b.y0
		b.rest = voll
		var tu := Turm.new()
		tu.kante = lagen[k][2]
		tu.gier = [0.0, PI * 0.5, PI, -PI * 0.5][z.randi() % 4] + z.randf_range(-0.35, 0.35)
		tu.neigung = Vector2(z.randf_range(-0.05, 0.05), z.randf_range(-0.05, 0.05))
		tu.erste = kaesten
		while tu.hoehe < float(lagen[k][1]) - 0.35: # Radios sind flach, Kopfhörer hoch: gestapelt wird bis zur Höhe des Turms
			var form := z.randi() % Grabenbau.BOX_MASS.size()
			tu.versatz.append(Vector3(z.randf_range(-0.07, 0.07), z.randf_range(-0.26, 0.26), z.randf_range(-0.05, 0.05)) * (0.3 if tu.formen.is_empty() else 1.0))
			tu.formen.append(form)
			tu.fuss.append(tu.hoehe)
			tu.hoehe += Grabenbau.hoch(form)
			_form.append(form)
			kaesten += 1
		b.radius = tu.kante * 0.6
		b.bild = Node3D.new() # gezeichnet wird gemeinsam, siehe _zeichnen
		add_child(b.bild)
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
			if (gesichert[k] as Array).size() > 3:
				tu.platz = int(gesichert[k][3])
		elif schon_laut and k % 3 != 0:
			b.rest = 0.0
			b.arbeit = 1.0
		tu.gezeigt = b.arbeit
		liste.append(b)
		tuerme.append(tu)
	_bauen(kaesten)
	for k in zahl:
		if liste[k].rest <= 0.0:
			_hinstellen(k)
		_turm_stellen(k)
		_zeichnen(k)

func _bauen(kaesten: int) -> void:
	_in.resize(kaesten)
	_in.fill(-1)
	_an_platz.resize(kaesten)
	for f in Grabenbau.BOX_MASS.size():
		for fein in 3:
			_box_mm.append(_viele(Grabenbau.box(f, fein), _form.count(f), Look.material("box")))
			_box_mm.back().visible_instance_count = 0
			_belegt.append(PackedInt32Array())
	_schieber = _viele(Look.netz("milbe_fern", "Fern_nuss"), SCHIEBER * SCHIEBEN_HOECHSTENS, Look.material("milbe"))
	_schieber.visible_instance_count = 0
	var weste := CylinderMesh.new()
	weste.top_radius = 0.135
	weste.bottom_radius = 0.165
	weste.height = 0.13
	weste.cap_top = false
	weste.cap_bottom = false
	weste.radial_segments = 14
	_westen = _viele(weste, SCHIEBER * SCHIEBEN_HOECHSTENS, Look.stoff("Bleistift"))
	_westen.visible_instance_count = 0

func _viele(netz: Mesh, n: int, stoff: Material = null) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = netz
	mm.instance_count = n
	for i in n:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3(0, -200, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.custom_aabb = AABB(Vector3(-18, -78, -18), Vector3(36, 24, 36))
	add_child(mi)
	return mm

# ---------- Fragen ----------

func groesse(b: Berg) -> float:
	return b.radius

func hoch(k: int) -> float:
	return tuerme[k].hoehe * tuerme[k].kante

func oben(k: int) -> float:
	return liste[k].y + tuerme[k].hoch + hoch(k)

## Die Stelle, auf die man zielt: der Teil, der über dem Staub steht.
func ort(k: int) -> Vector3:
	var b := liste[k]
	var unten := maxf(b.y, masse.hoehe(b.x, b.z))
	return Vector3(b.x, clampf(unten + 1.1, b.y + 0.3, maxf(b.y + 0.4, oben(k) - 0.4)), b.z)

func offen(k: int) -> float:
	return maxf(0.0, 1.0 - liste[k].arbeit) if liste[k].rest > 0.0 else 0.0

func noetig() -> float:
	return voll * Spiel.bal.flocke(thema.nr) * haerte * (0.1 if schon_laut else 1.0)

func spielend() -> int:
	var n := 0
	for tu in tuerme:
		n += int(tu.wo == W.SPIELT)
	return n

func spielende_orte() -> PackedVector2Array:
	var l := PackedVector2Array()
	for k in tuerme.size():
		if tuerme[k].wo == W.SPIELT:
			l.append(Vector2(liste[k].x, liste[k].z))
	return l

## Auf welcher befreiten Box steht man hier? -1 = auf keiner
func box_unter(p: Vector3) -> int:
	for k in tuerme.size():
		if tuerme[k].wo == W.SPIELT and absf(p.y - oben(k)) < 0.5 and Vector2(p.x - liste[k].x, p.z - liste[k].z).length() < tuerme[k].kante * 0.62:
			return k
	return -1

func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	for k in liste.size():
		var b := liste[k]
		if not b.frei:
			continue
		var flach := Vector2(b.x - auge.x, b.z - auge.z)
		var l := flach.length()
		if l - b.radius > weite:
			continue
		var y := clampf(auge.y + blick.y / maxf(0.15, Vector2(blick.x, blick.z).length()) * l, maxf(b.y, masse.hoehe(b.x, b.z)), oben(k))
		var d := Vector3(b.x, y, b.z) - auge
		var quer := (d - blick * d.dot(blick)).length()
		var note := maxf(l - b.radius, 0.0) + quer * 1.5
		if (d.dot(blick) > 0.0 and quer < b.radius + 0.5 or l - b.radius < 0.4) and note < beste:
			beste = note
			bestes = k
	return bestes

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in liste.size():
		if _steht_heraus(k) and p.y < oben(k) - 0.45 and p.y > liste[k].y - 2.0:
			p = welt._raus(p, liste[k].x, liste[k].z, tuerme[k].kante * 0.56 + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

func _steht_heraus(k: int) -> bool:
	return liste[k].frei or tuerme[k].wo == W.SPIELT

func standhoehe(x: float, z: float, h: float) -> float:
	for k in liste.size():
		if _steht_heraus(k):
			var g := tuerme[k].kante * 0.54
			if (x - liste[k].x) * (x - liste[k].x) + (z - liste[k].z) * (z - liste[k].z) < g * g:
				h = maxf(h, oben(k))
	return h

func schluckbar(_k: int) -> bool:
	return false

# ---------- Arbeit ----------

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig())
	_neu[k] = true
	var soll := voll * (1.0 - Boxengraben.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

func stand_setzen(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < liste.size():
			liste[ks[q]].arbeit = werte[q]

## Eine Box platzt aus dem Mantel: Fladen fliegen ringsum weg, und eine Staubrolle läuft über den Boden.
func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var tu := tuerme[k]
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	b.arbeit = maxf(b.arbeit, float(b.schuebe) / Boxengraben.SCHUEBE)
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var unten := maxf(b.y, masse.hoehe(b.x, b.z)) + 0.3
	var band := maxf(unten, b.y + hoch(k) * (b.schuebe - 0.5) / Boxengraben.SCHUEBE)
	var o := Vector3(b.x, band, b.z)
	for q in teile:
		var w := z.randf() * TAU
		var weg := Vector3(sin(w), 0, cos(w))
		var menge := flocken / teile * flocke
		welt.fusselfeld.anlegen(o + weg * tu.kante * 0.62 + Vector3.UP * z.randf_range(-0.4, 0.4), weg * z.randf_range(2.4, 5.2) + Vector3.UP * z.randf_range(1.5, 4.0), menge, menge * wert, thema.farbe(z), Tank.art_fuer(5 if menge > flocke * 3.0 else 0, thema.nr), basis + q)
	tu.beult = 1.0
	tu.wackelt = 1.0
	Klang.spiele("mantel_womp_%d" % clampi(b.schuebe - 1, 0, 3), o)
	welt.effekte.zeigen("staubrolle", Vector3(b.x, unten, b.z))
	welt.effekte.zeigen("filzfetzen", o)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 22.0, 0.0, 1.0)
	welt.ich.wackeln((0.55 if letzter else 0.28) * nah)
	if letzter:
		b.frei = false
		var spitze := Vector3(b.x, oben(k), b.z)
		get_tree().create_timer(0.22, false).timeout.connect(func() -> void:
			Klang.spiele("box_pfropfen", spitze)
			welt.effekte.zeigen("flusen", spitze, Color("a39b9b")))
	if Spiel.bin_gastgeber() and letzter:
		welt.schichtwelt.graben.turm_frei.rpc(k, _platz_fuer(k))

## Der freie Platz, der am meisten bringt: erst vor Bühne und Gitter, dann dahinter. Unter gleich guten der nächste.
func _platz_fuer(k: int) -> int:
	var belegt := {}
	for tu in tuerme:
		if tu.platz >= 0:
			belegt[tu.platz] = true
	var best := INF
	var wahl := k % plaetze.size()
	for p in plaetze.size():
		if belegt.has(p) or Grabenereignisse.reserviert(plaetze[p][0]):
			continue
		var note: float = (plaetze[p][0] as Vector2).distance_to(Vector2(liste[k].x, liste[k].z)) + floorf(p / 14.0) * 6.0
		if note < best:
			best = note
			wahl = p
	return wahl

func umziehen(k: int, platz: int) -> void:
	var tu := tuerme[k]
	if tu.wo != W.GRABEN:
		return
	liste[k].rest = 0.0
	liste[k].arbeit = 1.0
	liste[k].frei = false
	tu.platz = clampi(platz, 0, plaetze.size() - 1)
	tu.wo = W.ZIEHT
	tu.uhr = 0.0
	tu.gier_ziel = plaetze[tu.platz][1]
	tu.von = Vector3(liste[k].x, liste[k].y, liste[k].z)
	tu.nach = tu.von

func _hinstellen(k: int) -> void:
	var tu := tuerme[k]
	if tu.platz < 0:
		tu.platz = _platz_fuer(k)
	var p: Array = plaetze[tu.platz]
	liste[k].x = p[0].x
	liste[k].z = p[0].y
	tu.gier = p[1]
	tu.gier_ziel = p[1]
	tu.neigung *= 0.3
	tu.hoch = 0.0
	tu.wo = W.SPIELT
	liste[k].y = _fuss(k)
	tu.gezeigt = 1.0

## Worauf er steht: an seinem Platz auf dem Bretterboden oder, solange dort noch Staub liegt, oben darauf.
func _fuss(k: int) -> float:
	return maxf(Boxengraben.grund(liste[k].x, liste[k].z) + _beule(k), masse.hoehe(liste[k].x, liste[k].z) - 0.12)

func _beule(k: int) -> float:
	return Boxengraben.beule(liste[k].x, liste[k].z, membran) if membran > 0.0 and absf(liste[k].x) < Boxengraben.HALB else 0.0

## Jeder Schlag ein Hopser in Richtung Platz, um andere Türme herum.
func geschlagen() -> void:
	for k in tuerme.size():
		var tu := tuerme[k]
		if tu.wo != W.ZIEHT or tu.uhr < 0.5:
			continue
		tu.von = Vector3(liste[k].x, liste[k].y, liste[k].z)
		var ziel: Vector2 = plaetze[tu.platz][0]
		var hier := Vector2(tu.von.x, tu.von.z)
		var neu := ziel
		if hier.distance_to(ziel) > HOPSER_M:
			for w: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
				neu = hier + (ziel - hier).normalized().rotated(w) * HOPSER_M
				if tu.uhr > UMZUG_S * 0.6 or _platz_da(k, neu):
					break
		tu.nach = Vector3(neu.x, 0, neu.y)
		var alt := Vector2(liste[k].x, liste[k].z)
		liste[k].x = neu.x
		liste[k].z = neu.y
		tu.nach.y = _fuss(k)
		liste[k].x = alt.x
		liste[k].z = alt.y
		Klang.spiele("box_sprung", tu.nach, randf_range(0.7, 0.85), 0.35)

func _platz_da(k: int, p: Vector2) -> bool:
	for q in tuerme.size():
		if q != k and tuerme[q].wo != W.ZIEHT and _steht_heraus(q) and p.distance_to(Vector2(liste[q].x, liste[q].z)) < (tuerme[k].kante + tuerme[q].kante) * 0.52:
			return false
	return true

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	_uhr += dt
	_schlag = exp(-Klang.takt.phase() * 4.5) if Klang.takt.laeuft() and lautlos < 0.5 else 0.0
	var stoff := Look.material("box") as ShaderMaterial
	stoff.set_shader_parameter("stoss", _schlag)
	stoff.set_shader_parameter("bebt", bebt)
	var auge := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else welt.ich.ort
	var schiebt := 0
	for k in tuerme.size():
		var tu := tuerme[k]
		var b := liste[k]
		var neu := false
		if tu.wo == W.ZIEHT:
			schiebt = _schieben_zeigen(k, schiebt)
			_ziehen(k, dt)
			neu = true
		elif b.stuerzt:
			b.fall += 11.0 * dt
			b.y -= b.fall * dt
			neu = true
		elif tu.wo == W.SPIELT:
			var fuss := _fuss(k)
			if absf(fuss - b.y) > 0.004:
				b.y = fuss if membran > 0.0 else move_toward(b.y, fuss, dt * 1.6)
				neu = true
			if tu.spielt < 1.0:
				tu.spielt = minf(1.0, tu.spielt + dt * 1.4)
				neu = true
		if tu.gezeigt != b.arbeit or tu.beult > 0.0 or tu.wackelt > 0.0:
			tu.gezeigt = move_toward(tu.gezeigt, b.arbeit, dt * 0.9)
			tu.beult = maxf(0.0, tu.beult - dt * 2.6)
			tu.wackelt = maxf(0.0, tu.wackelt - dt * 1.7)
			neu = true
		var war := b.frei
		b.frei = tu.wo == W.GRABEN and b.rest > 0.0 and not b.stuerzt and oben(k) > masse.hoehe(b.x, b.z) + Boxengraben.HOCHSTAND
		var bild := k + Engine.get_process_frames()
		if bild % 8 == 0:
			var weit := Vector3(b.x, clampf(auge.y, b.y, oben(k)), b.z).distance_to(auge)
			var fein := 0 if weit < FEIN_M[0] + (FEIN_LUFT if tu.fein < 1 else 0.0) else 1 if weit < FEIN_M[1] + (FEIN_LUFT if tu.fein < 2 else 0.0) else 2
			neu = neu or fein != tu.fein
			tu.fein = fein
		if neu or war != b.frei or bild % 30 == 0:
			_zeichnen(k)
	_schieber.visible_instance_count = schiebt * SCHIEBER
	_westen.visible_instance_count = schiebt * SCHIEBER
	_melden(dt)

func _ziehen(k: int, dt: float) -> void:
	var tu := tuerme[k]
	var b := liste[k]
	tu.uhr += dt
	var t := smoothstep(0.0, 0.72, Klang.takt.phase()) if Klang.takt.laeuft() else fmod(tu.uhr * 2.0, 1.0)
	var p := tu.von.lerp(tu.nach, t)
	b.x = p.x
	b.z = p.z
	b.y = p.y
	tu.hoch = 0.75 * sin(PI * t) if tu.von != tu.nach else 0.0
	tu.gier = lerp_angle(tu.gier, tu.gier_ziel, minf(1.0, dt * 2.5))
	tu.neigung = tu.neigung.lerp(Vector2(tu.nach.z - tu.von.z, tu.von.x - tu.nach.x) * 0.04 * sin(PI * t), minf(1.0, dt * 8.0))
	var ziel: Vector2 = plaetze[tu.platz][0]
	if Vector2(b.x, b.z).distance_to(ziel) < 0.06 and t > 0.95 or tu.uhr > UMZUG_S:
		_hinstellen(k)
		tu.wackelt = 0.8
		Klang.spiele("box_spielt_an", Vector3(b.x, b.y + 1.0, b.z))
		welt.effekte.zeigen("staub", Vector3(b.x, b.y + 0.3, b.z))
		steht_am_platz.emit(k)

func _schieben_zeigen(k: int, nr: int) -> int:
	if nr >= SCHIEBEN_HOECHSTENS:
		return nr
	var tu := tuerme[k]
	var b := liste[k]
	var hin := (tu.nach - tu.von) * Vector3(1, 0, 1)
	hin = hin.normalized() if hin.length() > 0.05 else Vector3(sin(tu.gier), 0, cos(tu.gier))
	for i in SCHIEBER:
		var seite := hin.cross(Vector3.UP) * (0.34 if i else -0.34) * tu.kante
		var p := Vector3(b.x, 0, b.z) - hin * tu.kante * 0.78 + seite
		p.y = maxf(masse.hoehe(p.x, p.z), Boxengraben.grund(p.x, p.z)) + welt.gelaende.versatz(p.x, p.z) + tu.hoch * 0.3
		var lage := Transform3D(Basis(Vector3.UP, atan2(hin.x, hin.z)).scaled(Vector3.ONE * 1.5), p)
		_schieber.set_instance_transform(nr * SCHIEBER + i, lage)
		_schieber.set_instance_custom_data(nr * SCHIEBER + i, Color(2.0, 1.6, fmod(k * 0.37 + i * 0.5, 1.0), fmod(k * 0.61 + i * 0.3, 1.0)))
		_westen.set_instance_transform(nr * SCHIEBER + i, lage * Transform3D(Basis(), Vector3(0, 0.16, 0)))
	return nr + 1

func _turm_stellen(k: int) -> void:
	var b := liste[k]
	b.frei = tuerme[k].wo == W.GRABEN and b.rest > 0.0 and oben(k) > masse.hoehe(b.x, b.z) + Boxengraben.HOCHSTAND

## Schreibt Lage und Zustand jeder Box dieses Turms in die gemeinsamen Netze.
func _zeichnen(k: int) -> void:
	var tu := tuerme[k]
	var b := liste[k]
	var n := tu.formen.size()
	var decke := masse.hoehe(b.x, b.z)
	var fuss := Vector3(b.x, b.y + tu.hoch, b.z)
	var schief := tu.neigung + Vector2(sin(_uhr * 47.0 + k), cos(_uhr * 41.0)) * 0.035 * tu.wackelt
	var turm := Transform3D(Basis(Vector3.RIGHT, schief.x) * Basis(Vector3.BACK, schief.y) * Basis(Vector3.UP, tu.gier), fuss)
	for i in n:
		var form := tu.formen[i]
		var v := tu.versatz[i]
		var unten := tu.fuss[i] * tu.kante
		if fuss.y + unten + Grabenbau.hoch(form) * tu.kante < decke - 0.25: # ganz im Staub
			_einordnen(tu.erste + i, -1)
			continue
		_einordnen(tu.erste + i, form * 3 + tu.fein)
		var lage := turm * Transform3D(Basis(Vector3.UP, v.y).scaled(Vector3.ONE * tu.kante * Grabenbau.BOX_MASS[form]), Vector3(v.x * tu.kante, unten, v.z * tu.kante))
		var blank := clampf(tu.gezeigt * n - i, 0.0, 1.0) if tu.wo == W.GRABEN else 1.0
		var beult := tu.beult * maxf(0.0, 1.0 - absf(i + 0.5 - b.schuebe * n / 4.0))
		var mm := _box_mm[_in[tu.erste + i]]
		mm.set_instance_transform(_an_platz[tu.erste + i], lage)
		mm.set_instance_custom_data(_an_platz[tu.erste + i], Color(1.0 - blank, 0.5 + 0.5 * beult, tu.spielt * (1.0 - lautlos), fmod((tu.erste + i) * 0.618, 1.0)))

## Nimmt eine Box aus ihrem Netz und legt sie in ein anderes. Die letzte im alten Netz rückt in die Lücke.
func _einordnen(q: int, wohin: int) -> void:
	var war := _in[q]
	if war == wohin:
		return
	if war >= 0:
		var l := _belegt[war]
		var mm := _box_mm[war]
		var letzte := l[l.size() - 1]
		var p := _an_platz[q]
		if letzte != q:
			mm.set_instance_transform(p, mm.get_instance_transform(l.size() - 1))
			mm.set_instance_custom_data(p, mm.get_instance_custom_data(l.size() - 1))
			l[p] = letzte
			_an_platz[letzte] = p
		l.remove_at(l.size() - 1)
		_belegt[war] = l
		mm.visible_instance_count = l.size()
	_in[q] = wohin
	if wohin >= 0:
		_an_platz[q] = _belegt[wohin].size()
		_belegt[wohin].append(q)
		_box_mm[wohin].visible_instance_count = _belegt[wohin].size()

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
		welt.schichtwelt.graben.mantel_stand.rpc(ks, werte)
	_neu.clear()

func alle_neu_zeichnen() -> void:
	for k in tuerme.size():
		_zeichnen(k)

func packen() -> Array:
	var a := super.packen()
	for k in a.size():
		if tuerme[k].platz >= 0:
			a[k].append(tuerme[k].platz)
	return a

## Der Boden ist weg: Was noch im Staub steckt und was vorn steht, fällt mit. Auf Bühne und Tribüne bleibt alles stehen.
func abstuerzen() -> void:
	for k in liste.size():
		if absf(liste[k].x) < Boxengraben.HALB:
			liste[k].stuerzt = true
