class_name Festplatz
extends Node3D
## Schicht 15: das Milben-Festival. Hält Schwarm, Bühne, Zelte, Garderobe, Menge, Ereignisse und die Große Motte zusammen.
## Der Fortschritt ist der Abend: vom späten Gold bis zu tausend kleinen Lichtern.

const BUEHNE := Vector2(0.0, -13.2)
const BUEHNE_HALB := Vector2(4.0, 2.2)
const BUEHNE_HOCH := 0.94
const GARDEROBE := Vector2(9.7, -9.9)
const GARDEROBE_HALB := Vector2(2.6, 2.1)
const ANKUNFT := Vector2(4.8, 13.0)   # neben dem ersten Fangtrichter, von hier sieht man die Bühne
const TOR := Vector2(-4.6, 13.4)
const INFO := Vector2(-13.6, 3.4)
const ZELTE := [Vector2(-10.6, -10.2), Vector2(-13.9, -4.4), Vector2(14.0, -2.6), Vector2(13.6, 4.6), Vector2(-10.0, 10.6), Vector2(10.4, 11.4)]
const KETTEN_M := 3.0                 # Abstand der Lichterketten, die Nester hängen genau darunter
const KETTEN_Y := -81.6
const TUER_M := 3.4
const VERSATZ_BAND_S := 180.0         # so lange spielt eine Band, dann zieht die nächste etwas anderes an
const BANDS := ["nuss", "gasmaske", "party", "zylinder"]
const FANS_VORHER := 260
const FANS := 2000
const HUETE := ["Fern_nuss", "Fern_party", "Fern_erbse", "Fern_zylinder", "Fern_gasmaske"]
const GASSE_M := 2.3                  # so viel Platz machen sie einem Spieler
const REIHUM := 7                     # jedes Bild kommt ein Siebtel der Menge an die Reihe

class Fan:
	var heim := Vector2.ZERO
	var ort := Vector2.ZERO
	var y := 0.0
	var gier := 0.0
	var gross := 0.8
	var hut := 0
	var platz := 0
	var gang := -1.0
	var grund := 0.0                  # was sie tun, wenn niemand vorbeikommt: 0 stehen, 3 jubeln
	var hoch := 0.0

var welt: Welt
var zug := Mottenzug.new()
var ereignisse := Festivalereignisse.new()
var motte := GrosseMotte.new()
var abend := 0.0
var aus := 0.0                        # 1 = alle Lichter sind aus (Durchbruch)
var licht_hoch := 0.0                 # so viele Milben halten gerade ein Licht hoch, 0 bis 1
var fans: Array[Fan] = []
var _da := 0                          # so viele sind schon da
var _mm: Array[MultiMesh] = []
var _halter: Array[Node3D] = []
var _reihe := 0
var _nah: Dictionary = {}             # Nummern der Fans, die sich gerade bewegen
var _nah_uhr := 0.0
var _jubel := 0.0
var _teile: Array = []                # [Bild, Ort, wie tief]: folgt dem Boden, wenn er sinkt
var _buehne: Node3D
var _band: Array[Node3D] = []
var _band_nr := -1
var _spots: Array[SpotLight3D] = []
var _tuer: Node3D
var _tuer_weit := 0.0
var _tuer_auf := false
var _ausstehend := 0                  # so viele Funde liegen noch in der Garderobe
var _kettenstoff: Array[StandardMaterial3D] = []
var _abend_uhr := 0.0
var _gesetzt := Vector2(-1, -1)
var _licht_mm: MultiMesh
var _uhr := 0.0

func aufbauen(w: Welt, d: Dictionary) -> void:
	welt = w
	name = "Festplatz"
	zug.name = "Mottenzug"
	zug.welt = w
	add_child(zug)
	_buehne = _hinstellen("hauptbuehne", BUEHNE, 0.0)
	for k in 4:
		var m := Moorereignisse.tanzmilbe(false)
		m.scale = Vector3.ONE * 1.5
		(_buehne.find_child("Tanz_%d" % k, true, false) as Node3D).add_child(m)
		_band.append(m)
	for k in 2:
		var s := SpotLight3D.new()
		s.light_color = [Color(1.0, 0.45, 0.6), Color(0.4, 0.7, 1.0)][k]
		s.spot_range = 26.0
		s.spot_angle = 19.0
		s.position = Vector3(3.4 if k else -3.4, 5.6, 2.2)
		_buehne.add_child(s)
		_spots.append(s)
	_hinstellen("festtor", TOR, atan2(-TOR.x, -TOR.y))
	_hinstellen("infozelt", INFO, atan2(-INFO.x, -INFO.y))
	for z: Vector2 in ZELTE:
		_hinstellen("teezelt", z, atan2(-z.x, -z.y) + 0.4 * sin(z.x * 3.0))
	_tuer = _hinstellen("garderobe", GARDEROBE, atan2(-GARDEROBE.x, -GARDEROBE.y)).find_child("Tuer", true, false)
	_ketten_bauen()
	_menge_bauen()
	_ausstehend = int(d.get("garderobe", 0))
	_tuer_auf = _besucht() == Spiel.stand.nieser
	abend = _abend_soll()
	add_child(ereignisse)
	ereignisse.aufbauen(w, d.get("ereignisse", {}))
	add_child(motte)
	motte.aufbauen(w, d.get("motte", {}))
	_licht_setzen()

func packen() -> Dictionary:
	return {"garderobe": _ausstehend, "ereignisse": ereignisse.packen(), "motte": motte.packen()}

func welt_packen() -> Dictionary:
	return {"arbeit": welt.schichtwelt.brocken.liste.map(func(b: Brocken.Berg) -> float: return snappedf(b.arbeit, 0.001))}

func welt_auspacken(d: Dictionary) -> void:
	var l: Array = d["arbeit"]
	for k in mini(l.size(), welt.schichtwelt.brocken.liste.size()):
		welt.schichtwelt.brocken.liste[k].arbeit = float(l[k])

@rpc("authority", "call_remote", "reliable")
func nest_stand(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	var br := welt.schichtwelt.brocken
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < br.liste.size():
			br.liste[ks[q]].arbeit = werte[q]

func laeuft() -> bool:
	return ereignisse.laeuft() or motte.laeuft()

func aufforderung(s: Spieler) -> String:
	var t := motte.aufforderung()
	if t == "" and s.im_nabel():
		t = ereignisse.aufforderung(s)
	if t == "" and tuer_nah(s.ort):
		if not Spiel.frei("buehnenpass"):
			return "Rockos Garderobe. Nur mit Bühnenpass!"
		t = "" if _tuer_auf else "E: Rockos Garderobe öffnen"
	return t

## E im Nabel. true = damit ist es erledigt
func benutzen(st: Steuerung) -> bool:
	if motte.benutzen(st) or ereignisse.benutzen(st):
		return true
	if st.benutzen_neu and tuer_nah(welt.ich.ort) and Spiel.frei("buehnenpass") and not _tuer_auf:
		garderobe_oeffnen.rpc_id(1)
		return true
	return false

# ---------- Platz ----------

func _hinstellen(name_: String, o: Vector2, gier: float) -> Node3D:
	var n := FestivalPlatzhalter.bau(name_)
	add_child(n)
	n.rotation.y = gier
	_teile.append([n, o])
	n.position = _auf_boden(o)
	return n

func _auf_boden(o: Vector2) -> Vector3:
	return Vector3(o.x, welt.gelaende.hoehe(o.x, o.y) + welt.gelaende.versatz(o.x, o.y), o.y)

static func _im_kasten(x: float, z: float, mitte: Vector2, halb: Vector2, plus: float) -> bool:
	var p := (Vector2(x, z) - mitte).rotated(atan2(-mitte.x, -mitte.y))
	return absf(p.x) < halb.x + plus and absf(p.y) < halb.y + plus

## Die Gasse vom Ankunftsplatz zur Bühne: Hier versperrt kein Nest die Sicht, an der Bühne breiter als am Anfang
static func in_der_sicht(x: float, z: float, r: float) -> bool:
	var p := Vector2(x, z)
	var hin := Vector2(BUEHNE.x, BUEHNE.y + 3.0)
	var t := clampf((p - ANKUNFT).dot(hin - ANKUNFT) / ANKUNFT.distance_squared_to(hin), 0.0, 1.0)
	return p.distance_to(ANKUNFT.lerp(hin, t)) < r + lerpf(1.6, 3.4, t)

## Hier steht schon etwas: kein Nest am Boden und kein Fan
static func freier_platz(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if _im_kasten(x, z, BUEHNE, BUEHNE_HALB, 1.6) or _im_kasten(x, z, GARDEROBE, GARDEROBE_HALB, 1.0) or p.distance_to(GARDEROBE * 0.72) < 2.4:
		return true
	if p.distance_to(TOR) < 3.0 or p.distance_to(INFO) < 2.6 or p.distance_to(INFO * 0.8) < 2.0:
		return true
	for q: Vector2 in Festivalereignisse.KIND_ORTE:
		if p.distance_to(q) < 1.8:
			return true
	for q: Vector2 in ZELTE:
		if p.distance_to(q) < 2.4:
			return true
	return false

## Auf die Bühne kommt man hinauf. Wer unter dem Dach steht, tanzt mit.
func standhoehe(x: float, z: float, h: float) -> float:
	if absf(x - BUEHNE.x) < BUEHNE_HALB.x and absf(z - BUEHNE.y) < BUEHNE_HALB.y:
		return maxf(h, _buehne.position.y - welt.gelaende.versatz(BUEHNE.x, BUEHNE.y) + BUEHNE_HOCH)
	return h

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if p.y > welt.gelaende.hoehe(p.x, p.z) + 5.0:
		return p
	for z: Vector2 in ZELTE:
		p = welt._raus(p, z.x, z.y, 1.2 + r)
	p = welt._raus(p, INFO.x, INFO.y, 1.2 + r)
	if _im_kasten(p.x, p.z, GARDEROBE, GARDEROBE_HALB, r): # zur nächsten Wand hinaus
		var dreh := atan2(-GARDEROBE.x, -GARDEROBE.y)
		var q := (Vector2(p.x, p.z) - GARDEROBE).rotated(dreh)
		var weg := GARDEROBE_HALB + Vector2(r, r) - q.abs()
		if weg.x < weg.y:
			q.x += weg.x * signf(q.x)
		else:
			q.y += weg.y * signf(q.y)
		q = q.rotated(-dreh) + GARDEROBE
		p = Vector3(q.x, p.y, q.y)
	return p

# ---------- Garderobe ----------

func _tuer_ort() -> Vector2:
	return GARDEROBE * (1.0 - 2.4 / GARDEROBE.length())

func tuer_nah(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(_tuer_ort()) < TUER_M - 1.0 and absf(p.y - welt.gelaende.hoehe(p.x, p.z)) < 4.0

## In welcher Runde (Zahl der Nieser) zuletzt jemand hier war, -1 = noch nie
func _besucht() -> int:
	return int(Spiel.stand.rocko.get("garderobe", -1))

@rpc("any_peer", "call_local", "reliable")
func garderobe_oeffnen() -> void:
	if not Spiel.bin_gastgeber() or _tuer_auf or not Spiel.frei("buehnenpass"):
		return
	var z: Dictionary = Festival.zahlen(Spiel.bal)["garderobe"]
	_ausstehend = int(z["funde_erstmals"] if _besucht() < 0 else z["funde_je_runde"])
	_garderobe_auf.rpc(_besucht() < 0)
	Spiel.rocko_merken("garderobe", Spiel.stand.nieser)

@rpc("authority", "call_local", "reliable")
func _garderobe_auf(erstes_mal: bool) -> void:
	_tuer_auf = true
	Klang.spiele("bitte_sehr", _tuer.global_position)
	if erstes_mal:
		welt.einblendung.emit("Rockos Garderobe", "Am Spiegel klebt ein Zettel: „Wenn ich mal berühmt bin, darf Mutti in der ersten Reihe sitzen.“")
	else:
		welt.hinweis.emit("In der Garderobe liegt wieder etwas für euch.")

func _garderobe_schritt(dt: float) -> void:
	_tuer_weit = move_toward(_tuer_weit, 1.0 if _tuer_auf else 0.0, dt * 1.1)
	_tuer.rotation.y = -1.9 * smoothstep(0.0, 1.0, _tuer_weit)
	var f := welt.schichtwelt.funde
	if Spiel.bin_gastgeber() and _ausstehend > 0 and _tuer_weit >= 1.0 and f.liegt == "" and not Spiel.stand.unten_offen():
		_ausstehend -= 1
		var o := _tuer_ort() * (1.0 - 1.0 / _tuer_ort().length())
		f.vorziehen(o.x, o.y)

# ---------- Lichterketten ----------

static func kette_y(z: float, halb: float) -> float:
	return KETTEN_Y - 0.6 * (1.0 - (z / halb) * (z / halb))

func _ketten_bauen() -> void:
	var birne := RockoPlatzhalter.kugel(0.11)
	birne.radial_segments = 8
	birne.rings = 5
	var draht := StandardMaterial3D.new()
	draht.albedo_color = Color(0.05, 0.04, 0.05)
	draht.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in range(-5, 6):
		var x := k * KETTEN_M
		var halb := sqrt(maxf(1.0, 18.5 * 18.5 - x * x))
		var s := FestivalPlatzhalter.leuchtet([Color(1.0, 0.72, 0.36), Color(1.0, 0.56, 0.42), Color(1.0, 0.82, 0.5)][posmod(k, 3)], 2.4).duplicate() as StandardMaterial3D
		_kettenstoff.append(s)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = birne
		mm.instance_count = int(halb * 2.0 / 1.1)
		for q in mm.instance_count:
			var z := -halb + (q + 0.5) * 1.1
			mm.set_instance_transform(q, Transform3D(Basis(), Vector3(x, kette_y(z, halb) - 0.16, z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = s
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in 16: # zwei gekreuzte Bänder genügen für ein Kabel
			var a := -halb + q * halb / 8.0
			var b := a + halb / 8.0
			for quer: Vector3 in [Vector3(0.02, 0, 0), Vector3(0, 0.02, 0)]:
				var p := Vector3(x, kette_y(a, halb), a)
				var r := Vector3(x, kette_y(b, halb), b)
				for v: Vector3 in [p - quer, r - quer, r + quer, p - quer, r + quer, p + quer]:
					st.add_vertex(v)
		var kabel := MeshInstance3D.new()
		kabel.mesh = st.commit()
		kabel.material_override = draht
		draht.cull_mode = BaseMaterial3D.CULL_DISABLED
		kabel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(kabel)

# ---------- Abend ----------

func _abend_soll() -> float:
	return 1.0 if Spiel.stand.unten_offen() else Festival.abend(Spiel.stand.anteil(Spiel.bal))

func _licht_setzen() -> void:
	if absf(_gesetzt.x - abend) < 0.004 and absf(_gesetzt.y - aus) < 0.004:
		return
	_gesetzt = Vector2(abend, aus)
	Look.abend_setzen(abend, aus, welt.schichtwelt.raum.lichter())
	for k in _kettenstoff.size(): # sie gehen eine nach der anderen aus
		_kettenstoff[k].emission_energy_multiplier = lerpf(1.1, 3.0, abend) * (1.0 - smoothstep(k, k + 1.0, aus * (_kettenstoff.size() + 1.0)))
	(welt.schichtwelt.brocken as Mottennester).aus = aus

# ---------- Die Menge ----------

func _menge_bauen() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 1504
	var zaehler := [0, 0, 0, 0, 0]
	var nester := welt.schichtwelt.brocken as Mottennester
	var gruppen: Array[Vector2] = []
	while fans.size() < FANS:
		var p := Vector2.ZERO
		var gruppe := fans.size() / 8
		if fans.size() < FANS_VORHER or fans.size() % 5 == 0: # Grüppchen auf der Wiese
			if gruppen.size() <= gruppe % 60:
				gruppen.append(Vector2.from_angle(z.randf() * TAU) * 14.0 * sqrt(z.randf()))
			p = gruppen[gruppe % 60 if gruppe % 60 < gruppen.size() else 0] + Vector2.from_angle(z.randf() * TAU) * z.randf_range(0.5, 1.6)
		else: # und dicht an dicht auf dem Rang
			p = Vector2.from_angle(z.randf() * TAU) * lerpf(12.2, 16.7, sqrt(z.randf()))
		if p.length() > 16.7 or freier_platz(p.x, p.y) and not _vor_der_buehne(p) or p.distance_to(welt.schichtwelt.thema.trichter) < 3.2:
			gruppen.resize(maxi(0, gruppen.size() - (1 if z.randf() < 0.1 else 0)))
			continue
		var eng := false
		for k in range(2, nester.liste.size(), 3):
			if Vector2(nester.liste[k].x, nester.liste[k].z).distance_squared_to(p) < pow(nester.liste[k].radius + 0.3, 2.0):
				eng = true
				break
		if eng and z.randf() < 0.95:
			continue
		var f := Fan.new()
		f.heim = p
		f.ort = p
		f.gross = z.randf_range(0.62, 0.95)
		f.hut = (fans.size() / 8 + (1 if z.randf() < 0.2 else 0)) % HUETE.size() # jede Gruppe hat ihren eigenen Hut
		f.platz = zaehler[f.hut]
		zaehler[f.hut] += 1
		f.gier = atan2(-(BUEHNE.x - p.x), -(BUEHNE.y - p.y)) + z.randf_range(-0.7, 0.7)
		f.grund = 3.0 if z.randf() < 0.3 or p.distance_to(BUEHNE) < 8.0 else 0.0
		f.y = welt.gelaende.hoehe(p.x, p.y)
		fans.append(f)
	for h in HUETE.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Look.netz("milbe_fern", HUETE[h])
		mm.instance_count = zaehler[h]
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("milbe")
		mi.custom_aabb = AABB(Vector3(-19, -132, -19), Vector3(38, 45, 38))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		welt.volk.naehe.menge(mi, String(HUETE[h]).trim_prefix("Fern_"))
		_mm.append(mm)
		_halter.append(mi)
	_licht_mm = MultiMesh.new() # die hochgehaltenen Lichter beim Durchbruch
	_licht_mm.transform_format = MultiMesh.TRANSFORM_3D
	var k := QuadMesh.new()
	k.size = Vector2.ONE * 0.42
	_licht_mm.mesh = k
	_licht_mm.instance_count = FANS
	_licht_mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _licht_mm
	var schein := FestivalPlatzhalter.zuglicht(Color(1.0, 0.72, 0.38)) # weicher Schein statt harter Kugeln
	schein.albedo_texture = Discokugeln.fleckbild()
	schein.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mi.material_override = schein
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-19, -132, -19), Vector3(38, 45, 38))
	add_child(mi)
	_wie_viele()

static func _vor_der_buehne(p: Vector2) -> bool:
	return p.y > BUEHNE.y + BUEHNE_HALB.y + 0.7 and absf(p.x) < 6.0 and p.y < -8.6

func _wie_viele() -> void:
	var n := FANS if Spiel.frei("fanclub") else FANS_VORHER
	if n == _da:
		return
	var alt := _da
	_da = n
	var je := [0, 0, 0, 0, 0]
	for i in n:
		je[fans[i].hut] += 1
	for h in _mm.size():
		_mm[h].visible_instance_count = je[h]
	for i in range(alt, n):
		var f := fans[i]
		f.gang = -1.0
		_fan_stellen(f, f.grund)

## Alle jubeln für so viele Sekunden
func jubeln(s: float) -> void:
	_jubel = maxf(_jubel, s)

func _fan_stellen(f: Fan, gang: float) -> void:
	var o := Vector3(f.ort.x, f.y + f.hoch + welt.gelaende.versatz(f.ort.x, f.ort.y), f.ort.y)
	_mm[f.hut].set_instance_transform(f.platz, Transform3D(Basis(Vector3.UP, f.gier).scaled(Vector3.ONE * f.gross), o))
	if gang != f.gang:
		f.gang = gang
		_mm[f.hut].set_instance_custom_data(f.platz, Color(gang, 1.0 if gang > 0.0 and gang < 3.0 else 0.001, fmod(f.platz * 0.618034, 1.0), fmod(f.platz * 0.381966 + f.hut * 0.2, 1.0)))

func _menge_schritt(dt: float) -> void:
	_jubel = maxf(0.0, _jubel - dt)
	_nah_uhr -= dt
	if _nah_uhr <= 0.0:
		_nah_uhr = 0.2
		for i in _da:
			for s: Spieler in welt.spieler.values():
				if absf(fans[i].ort.x - s.ort.x) < 5.0 and absf(fans[i].ort.y - s.ort.z) < 5.0:
					_nah[i] = true
					break
	for i: int in _nah.keys():
		if not _ausweichen(fans[i], dt):
			_nah.erase(i)
	var g := welt.gelaende
	for q in range(_reihe, _da, REIHUM):
		if not _nah.has(q):
			var f := fans[q]
			f.y = g.hoehe(f.ort.x, f.ort.y)
			_fan_stellen(f, 3.0 if _jubel > 0.0 else f.grund)
	_reihe = (_reihe + 1) % REIHUM
	# Die ganze Wiese wippt im Takt, jede Hutsorte ein wenig anders
	for h in _halter.size():
		var a := Klang.takt.phase() if Klang.takt.laeuft() else 0.0
		_halter[h].position.y = absf(sin((a + 0.0 if h % 2 == 0 else a * 0.5 + 0.5 * posmod(floori(Klang.takt.schlag()), 2)) * PI)) * (0.10 if h % 2 == 0 else 0.16) * (1.0 - ereignisse.leise())

## Sie machen eine Gasse, schauen einen an und schließen sie hinter einem wieder. false = steht wieder an seinem Platz
func _ausweichen(f: Fan, dt: float) -> bool:
	var ziel := f.heim
	var nah := false
	var schaut := 0.0
	for s: Spieler in welt.spieler.values():
		var p := Vector2(s.ort.x, s.ort.z)
		if s.ort.y > f.y + 4.0:
			continue
		var hin := Vector2(-sin(s.gier), -cos(s.gier))
		var t := clampf((f.heim - p).dot(hin), 0.0, 3.6) # auch der Blick bekommt eine Gasse
		var ab := f.heim - (p + hin * t)
		var l := ab.length()
		var weit := GASSE_M - 0.25 * t
		if l < weit:
			ziel = p + hin * t + (ab / l if l > 0.05 else Vector2(hin.y, -hin.x)) * weit
			nah = true
		if (f.heim - p).length() < 5.5:
			nah = true
			schaut = atan2(-(p.x - f.ort.x), -(p.y - f.ort.y))
	var weg := ziel - f.ort
	var laeuft_noch := weg.length() > 0.03
	f.ort += weg.limit_length(5.5 * dt)
	if f.ort.length() > 16.9:
		f.ort = f.ort.normalized() * 16.9
	f.y = lerpf(f.y, welt.gelaende.hoehe(f.ort.x, f.ort.y), 1.0 - exp(-dt * 12.0))
	f.hoch = lerpf(f.hoch, 0.7 * welt.surfen.hoch(f.ort.x, f.ort.y), 1.0 - exp(-dt * 9.0))
	if nah and schaut != 0.0:
		f.gier = lerp_angle(f.gier, schaut, minf(1.0, dt * 4.0))
	_fan_stellen(f, 1.0 if weg.length() > 0.25 else 3.0 if nah and (f.hoch > 0.05 or f.platz % 3 == 0) else f.grund)
	return nah or laeuft_noch or f.hoch > 0.02

## Beim Durchbruch heben immer mehr Milben ein Licht hoch, bis die ganze Wiese ein Sternenhimmel ist.
func _lichter_zeigen() -> void:
	var n := int(_da * licht_hoch)
	if n > 0:
		var t := Time.get_ticks_msec() * 0.001
		for q in range(_reihe, n, 3):
			var f := fans[(q * 7) % _da if _da % 7 else q]
			_licht_mm.set_instance_transform(q, Transform3D(Basis(), Vector3(f.ort.x + 0.08 * sin(t * 1.4 + q), f.y + f.gross * 0.98 + 0.1, f.ort.y)))
	_licht_mm.visible_instance_count = n

# ---------- Die Wiese geht auf ----------

var _faellt := -1.0

## Wie eine Schallplatte: Alle drehen sich mit.
func drehen(winkel: float) -> void:
	if _faellt >= 0.0:
		return
	for f in fans:
		f.heim = f.heim.rotated(-winkel)
		f.ort = f.ort.rotated(-winkel)
		f.gier += winkel

func weg() -> void:
	_faellt = 0.0
	_jubel = 0.0

func _fallen(dt: float) -> void:
	_faellt += dt
	for h in _halter: # die Milben hängen an kleinen Schirmen und schweben mit hinunter
		h.position.y = -3.4 * _faellt
	for t: Array in _teile:
		(t[0] as Node3D).position.y -= 9.0 * _faellt * dt

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	_uhr += dt
	_abend_uhr -= dt
	if _abend_uhr <= 0.0:
		_abend_uhr = 0.1
		abend = move_toward(abend, _abend_soll(), 0.004)
	_licht_setzen()
	if _faellt >= 0.0:
		_fallen(dt)
		Klang.schleife("menge", 0.0)
		return
	_garderobe_schritt(dt)
	_wie_viele()
	_menge_schritt(dt)
	_lichter_zeigen()
	for t: Array in _teile:
		var o: Vector2 = t[1]
		var soll := _auf_boden(o)
		var n: Node3D = t[0]
		n.position.y = soll.y if absf(n.position.y - soll.y) > 3.0 else lerpf(n.position.y, soll.y, 1.0 - exp(-dt * 3.0))
	_buehne_schritt()
	var ich := welt.ich
	var nah := 0.0
	if ich and ich.im_nabel():
		nah = 0.25 + 0.35 * smoothstep(16.0, 4.0, Vector2(ich.ort.x, ich.ort.z).distance_to(BUEHNE))
		nah *= (0.55 if _da < 1000 else 1.0) * (1.0 - 0.9 * ereignisse.leise()) * (1.0 - 0.9 * aus)
	Klang.schleife("menge", nah)

func _buehne_schritt() -> void:
	var nr := int(_uhr / VERSATZ_BAND_S) % BANDS.size()
	if nr != _band_nr: # vier Bands, alle spielen dieselbe Musik, nur verschieden angezogen
		_band_nr = nr
		for m in _band:
			for h: Node3D in m.find_children("Hut_*", "Node3D", true, false):
				h.visible = h.name.begins_with("Hut_" + str(BANDS[nr]))
	var schlag := Klang.takt.schlag() if Klang.takt.laeuft() else _uhr
	var hell := (0.4 + 0.6 * abend) * (1.0 - aus) * (1.0 - ereignisse.leise())
	for k in _spots.size():
		var s := _spots[k]
		s.light_energy = 5.0 * hell * (0.6 + 0.4 * exp(-4.0 * fmod(schlag + 0.5 * k, 1.0)))
		s.visible = s.light_energy > 0.05
		s.rotation = Vector3(-0.55 + 0.16 * sin(schlag * 0.4 + k * 2.0), PI + (0.5 if k else -0.5) * sin(schlag * 0.26), 0)

func _exit_tree() -> void:
	Klang.schleife("menge", 0.0)
