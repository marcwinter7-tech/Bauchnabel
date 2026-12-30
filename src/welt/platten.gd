class_name Platten
extends Brocken
## Krustenplatten der Schicht 8: flache Schollen, die schindelartig auf der Haut liegen. Gas von unten hebt sie an, der Knall
## wirft sie hoch und bricht sie in acht Schüben vom Rand her. Wo eine lag, kommt frische rosige Haut zum Vorschein.

const AM_SCHLOT := 3.0                # so nah liegt keine Platte an der Mitte eines Schlots
const AM_TRICHTER := 2.4
const BILD := 160                     # Punkte des Bilds "sauber" für 40 x 40 m
const HEBT_M := 0.55                  # so weit hebt Gas von unten eine Platte an

var _platz := PackedByteArray()       # hier lag eine Platte
var _duenn := PackedByteArray()       # hier ist die lose Asche weg
var _anfangs := PackedFloat32Array()
var _sauber: Image
var _sauber_bild: ImageTexture
var _neu := false
var _mal_uhr := 0.0
var _boden: Array[Quaternion] = []
var _kipp: Array[Vector3] = []        # Achse, um die sie sich beim Anheben neigt

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 900 + t.nr
	var aussen := t.rand - 1.0
	for k in anzahl:
		var b := Berg.new()
		b.sorte = t.grosse[z.randi() % 4]
		b.radius = z.randf_range(1.08, 1.5)
		for versuch in 60:
			var r := sqrt(z.randf()) * aussen
			var a := z.randf() * TAU
			b.x = sin(a) * r
			b.z = cos(a) * r
			var eng := Vector2(b.x - t.trichter.x, b.z - t.trichter.y).length() < AM_TRICHTER
			for q: Array in Look.SCHLOTE:
				eng = eng or Vector2(b.x - q[0], b.z - q[1]).length() < AM_SCHLOT
			if eng:
				continue
			for c in liste:
				if Vector2(c.x - b.x, c.z - b.z).length() < 2.3 * (1.0 - versuch / 75.0):
					eng = true
					break
			if not eng:
				break
		b.gier = z.randf() * TAU
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.frei = b.rest > 0.0
		b.bild = _bild_bauen(t.grosse.find(b.sorte), z)
		add_child(b.bild)
		liste.append(b)
		_boden.append(Quaternion.IDENTITY)
		_kipp.append(Vector3(z.randf_range(-1, 1), 0, z.randf_range(-1, 1)).normalized())
		b.y = _soll(b)
		_anschmiegen(k)
		_stellen(b)
	_haut_vorbereiten()

func _anschmiegen(k: int) -> void:
	var b := liste[k]
	var g := 0.8
	var n := Vector3(masse.hoehe(b.x - g, b.z) - masse.hoehe(b.x + g, b.z), 2.0 * g, masse.hoehe(b.x, b.z - g) - masse.hoehe(b.x, b.z + g))
	n += Vector3(sin(k * 12.9), 0, cos(k * 7.3)) * 0.14 * g # Schollen liegen nie ganz glatt
	_boden[k] = Quaternion(Vector3.UP, n.normalized())

func groesse(b: Berg) -> float:
	return b.radius * sqrt(clampf(b.rest / voll, 0.16, 1.0))

func _soll(b: Berg) -> float:
	return masse.hoehe(b.x, b.z) + groesse(b) * 0.06 + 0.04

func _stellen(b: Berg) -> void:
	b.bild.visible = b.rest > 0.0
	if not b.bild.visible:
		return
	var k := liste.find(b) if _boden.size() < liste.size() else b.bild.get_index()
	var g := groesse(b)
	var hub := maxf(b.neig.x.y, -0.08) + b.luft * HEBT_M
	b.bild.position = Vector3(b.x + b.neig.x.x * 0.3, b.y + hub, b.z + b.neig.x.z * 0.3)
	var kipp := Vector3(b.neig.x.z, 0, -b.neig.x.x) * 0.55 + _kipp[k] * b.luft * 0.34
	var q := Quaternion.IDENTITY if kipp.length_squared() < 0.000001 else Quaternion(kipp.normalized(), minf(kipp.length(), 1.2))
	b.bild.basis = Basis(q * _boden[k] * Quaternion(Vector3.UP, b.gier)).scaled_local(Vector3.ONE * g * 2.0)
	var risse := maxf(fmod(b.arbeit * SCHUB, 1.0) if b.arbeit < 1.0 else 1.0, maxf(b.luft, b.glut * 0.8)) if b.arbeit > 0.0 or b.luft > 0.0 or b.glut > 0.0 else 0.0
	var gehoben := clampf(hub / 0.7, 0.0, 1.0)
	var st := roundi(risse * 24.0) * 100 + roundi(gehoben * 20.0)
	if st != b.stufe:
		b.stufe = st
		for mi: MultiMeshInstance3D in b.bild.get_children():
			mi.multimesh.set_instance_custom_data(0, Color(risse, gehoben, 0, mi.multimesh.get_instance_custom_data(0).a))

const SCHUB := float(Pupsschlote.SCHUEBE)

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		if b.rest <= 0.0:
			if b.bild.visible:
				b.bild.visible = false
			continue
		var soll := _soll(b)
		var ruht := absf(soll - b.y) < 0.004
		if not ruht:
			b.y = lerpf(b.y, soll, minf(1.0, dt * 5.0))
			if (k + Engine.get_process_frames()) % 6 == 0:
				_anschmiegen(k)
		b.zug_uhr -= dt
		b.glut = maxf(0.0, b.glut - dt * 1.4)
		if b.luft != b.luft_soll:
			b.luft = move_toward(b.luft, b.luft_soll, dt * (1.6 if b.luft_soll > b.luft else 0.8))
			ruht = false
		b.neig.ziel = Vector3(sin(_uhr * 61.0), 0, cos(_uhr * 57.0)) * 0.03 if b.zug_uhr > 0.0 else Vector3.ZERO
		if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
			ruht = false
		if not ruht or b.glut > 0.0:
			_stellen(b)
	_mal_uhr -= dt
	if _neu and _mal_uhr <= 0.0:
		_mal_uhr = 0.12
		_neu = false
		_malen()

# ---------- Im Weg und darauf: Platten sind flach, man läuft darüber. Nur die Schlote stehen im Weg ----------

func hindernis_weg(p: Vector3, _r: float) -> Vector3:
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return welt.schichtwelt.schlote != null and welt.schichtwelt.schlote.im_weg(p, r)

func standhoehe(x: float, z: float, h: float) -> float:
	for b in liste:
		if b.rest > 0.0 and b.neig.x.y < 0.3:
			var g := groesse(b)
			var d2 := ((x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)) / (g * g)
			if d2 < 1.0:
				h = maxf(h, b.y + b.luft * HEBT_M * 0.6 + g * 0.3 * (1.0 - d2 * d2))
	return welt.schichtwelt.schlote.standhoehe(x, z, h) if welt.schichtwelt and welt.schichtwelt.schlote else h

# ---------- Lösen ----------

## Arbeit, die eine Platte noch braucht, bis sie ganz weg ist
func braucht(k: int) -> float:
	return 0.0 if liste[k].rest <= 0.0 else (1.0 - liste[k].arbeit) * voll * Spiel.bal.flocke(thema.nr) * haerte

## Arbeit, bis bei dieser Platte das nächste Stück abbricht
func bis_schub(k: int) -> float:
	var a := liste[k].arbeit
	return (minf(1.0, (floorf(a * SCHUB + 0.0001) + 1.0) / SCHUB) - a + 0.00002) * voll * Spiel.bal.flocke(thema.nr) * haerte

## Die Platte, die am nächsten liegt, -1 = keine im Umkreis
func naechste(o: Vector3, weit: float) -> int:
	var beste := -1
	for k in liste.size():
		var d := Vector2(liste[k].x - o.x, liste[k].z - o.z).length()
		if liste[k].rest > 0.0 and d < weit:
			weit = d
			beste = k
	return beste

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	var alt := int(b.arbeit * 24.0)
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * haerte))
	if int(b.arbeit * 24.0) != alt and Netz.verbunden:
		welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	if int(b.arbeit * 24.0) != alt:
		_stellen(b)
	var soll := 0.0 if b.arbeit > 0.9999 else voll * (1.0 - floorf(b.arbeit * SCHUB + 0.0001) / SCHUB)
	if b.rest - soll > 0.5 or (soll == 0.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, soll == 0.0, von)

func orte() -> PackedVector3Array:
	var o := PackedVector3Array()
	for b in liste:
		o.append(Vector3(b.x, b.y, b.z))
	return o

func bedarf() -> PackedFloat32Array:
	var r := PackedFloat32Array()
	for k in liste.size():
		r.append(braucht(k))
	return r

## Bei allen: Ein Knall hebt, kippt und schleudert alles, was in der Nähe liegt.
func hochwerfen(o: Vector3, weit: float, wucht: float) -> void:
	for b in liste:
		if b.rest <= 0.0:
			continue
		var d := Vector3(b.x - o.x, 0, b.z - o.z)
		var s := 1.0 - d.length() / (weit * 1.5)
		if s > 0.0:
			b.neig.stoss(d.normalized() * 7.0 * s * wucht + Vector3.UP * 13.0 * s * wucht)
			b.glut = maxf(b.glut, s)

## Ein schwerer Schritt: Die Risse leuchten kurz auf, die Platte ruckt.
func stampfen(o: Vector3, weit: float) -> void:
	for b in liste:
		var d := Vector2(b.x - o.x, b.z - o.z).length()
		if b.rest > 0.0 and d < weit:
			b.glut = maxf(b.glut, 1.0 - d / weit * 0.6)
			b.neig.stoss(Vector3((b.x - o.x) * 0.5, 1.2, (b.z - o.z) * 0.5))

## Gas sickert darunter: Die Platte hebt sich auf einer Seite.
func anheben(k: int, wie: float) -> void:
	liste[k].luft_soll = clampf(wie, 0.0, 1.0)

func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var g := groesse(b)
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	var o := ort(k) + Vector3.UP * maxf(b.neig.x.y, 0.0)
	var anteil := flocken / voll
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var weg := ((o - von) * Vector3(1, 0, 1)).normalized()
	var menge := flocken / maxi(teile, 1) * flocke
	for q in teile: # zerbricht in der Luft: Die Stücke fliegen hoch und von einem weg
		var a := z.randf() * TAU
		var seite := Vector3(sin(a), 0, cos(a))
		welt.fusselfeld.anlegen(o + seite * g * z.randf_range(0.3, 1.0) + Vector3.UP * z.randf_range(0.3, 1.0), seite * z.randf_range(0.8, 3.0) + weg * z.randf_range(0.0, 1.8) + Vector3.UP * z.randf_range(2.5, 4.0 + 5.0 * anteil), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	if teile == 0:
		masse.schuetten(o.x, o.z, flocken, 3.0)
	_loch(b, flocken)
	_haut_frei(b)
	var nah := clampf(1.0 - welt.ich.ort.distance_to(o) / 22.0, 0.0, 1.0)
	Klang.spiele("kruste_faellt" if letzter else "kruste_hebt", o, randf_range(0.94, 1.06), 0.55 + 0.45 * minf(1.0, anteil * 3.0))
	welt.effekte.zeigen("staub", o + Vector3.UP * 0.3)
	welt.effekte.zeigen("russ", o + Vector3.UP * 0.5)
	welt.ich.wackeln((0.55 if letzter else 0.18) * nah)
	b.neig.stoss(Vector3(z.randf_range(-1, 1), 2.0, z.randf_range(-1, 1)) * (1.0 + 2.0 * anteil))
	if letzter:
		b.frei = false
		b.luft_soll = 0.0
		welt.effekte.zeigen("staub", o + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)))

func schluckbar(k: int) -> bool:
	return liste[k].frei and (Ueberraschung.hat("maul") or (liste[k].arbeit >= 0.5 and Spiel.wert("schluckgroesse") >= 4.0))

func verschlucken(k: int, wer: int, kennung: int) -> void:
	super(k, wer, kennung)
	liste[k].arbeit = 1.0
	_haut_frei(liste[k])

func an_den_rand(_r: float, _dauer: float) -> void:
	pass

func abstuerzen() -> void:
	pass

# ---------- Frische Haut ----------

func _haut_vorbereiten() -> void:
	_platz.resize(BILD * BILD)
	_duenn.resize(BILD * BILD)
	_anfangs.resize(Masse.N * Masse.N)
	for k in _anfangs.size():
		var x := (k % Masse.N) * Masse.M - Masse.HALB
		var z := (k / Masse.N) * Masse.M - Masse.HALB
		_anfangs[k] = maxf(0.0, thema.oberflaeche(x, z) - Thema.schlothaut(x, z)) if Masse.liegt_drin(x, z) else 0.0
	_sauber = Image.create(BILD, BILD, false, Image.FORMAT_L8)
	_sauber_bild = ImageTexture.create_from_image(_sauber)
	(Look.material("schlot_boden") as ShaderMaterial).set_shader_parameter("sauber", _sauber_bild)
	for b in liste:
		if b.schuebe > 0:
			_haut_frei(b)
	var alle := {}
	for k in _anfangs.size():
		alle[k] = true
	ausgeduennt(alle)
	_malen()

## Das Bild der Masse meldet, wo sich die Höhe geändert hat.
func ausgeduennt(punkte: Dictionary) -> void:
	for k: int in punkte:
		if _anfangs[k] < 0.3: # am Fuß der Schlote liegt von Anfang an nichts
			continue
		var wie := int(255.0 * (1.0 - smoothstep(0.06, 0.34, masse.hoch[k] - masse.boden[k])))
		var i := (k % Masse.N) * 2
		var j := (k / Masse.N) * 2
		for di in 2:
			for dj in 2:
				if i + di < BILD and j + dj < BILD:
					var q := (j + dj) * BILD + i + di
					if _duenn[q] != wie:
						_duenn[q] = wie
						_neu = true

func _haut_frei(b: Berg) -> void:
	var r := b.radius * 1.12
	var ci := roundi((b.x + 20.0) * 4.0)
	var cj := roundi((b.z + 20.0) * 4.0)
	var n := ceili(r * 4.0) + 1
	for j in range(maxi(0, cj - n), mini(BILD, cj + n + 1)):
		for i in range(maxi(0, ci - n), mini(BILD, ci + n + 1)):
			var d := Vector2(i * 0.25 - 20.0 - b.x, j * 0.25 - 20.0 - b.z).length() / r
			if d < 1.0:
				var q := j * BILD + i
				_platz[q] = maxi(_platz[q], int(255.0 * smoothstep(1.0, 0.45, d)))
	_neu = true

func _malen() -> void:
	var d := PackedByteArray()
	d.resize(BILD * BILD)
	for q in d.size():
		d[q] = maxi(_platz[q], _duenn[q])
	_sauber.set_data(BILD, BILD, false, Image.FORMAT_L8, d)
	_sauber_bild.update(_sauber)

func offene() -> int:
	var n := 0
	for b in liste:
		if b.rest > 0.0:
			n += 1
	return n
