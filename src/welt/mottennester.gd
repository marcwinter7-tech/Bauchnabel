class_name Mottennester
extends Brocken
## Die Mottennester des Festivals: seidige Kokons, zwei Drittel hängen über den Köpfen, ein Drittel sitzt am Boden.
## Licht oder jedes andere Werkzeug öffnet sie in vier Schüben, nichts geht kaputt. Ein leeres Nest wird für immer eine Laterne.

const MELDEN_S := 0.4                 # so oft hören die Mitspieler, wie weit ein Nest offen ist
const OBEN_Y := -81.6                 # in dieser Höhe hängen die Lichterketten, an denen die Nester festgemacht sind
const OBEN_JE := 0.62                 # so weit reicht der Kokon über seine Mitte, je Meter Durchmesser
const UNTEN_JE := 0.52
const SINKT_M := 3.0                  # nass vom Festivalregen
const LICHTER := 6                    # so viele echte Lampen für die nächsten Laternen
const MEINE_SCHUHE_S := 25.0

var nass := 0.0                       # 0 bis 1, setzt der Festivalregen
var laternen: Dictionary = {}         # Nummer -> Zeit, seit sie leuchtet
var _sinkt := 0.0
var _neu: Dictionary = {}
var _melde_uhr := 0.0
var _faeden: MultiMesh
var _lampen_mm: MultiMesh
var _hof: MultiMesh
var _lichter: Array[OmniLight3D] = []
var _licht_uhr := 0.0
var _ruf_uhr := 0.0
var _ton := 0
var _schnarch_uhr := 5.0
var aus := 0.0                        # Durchbruch: alle Laternen gehen aus

static var _hofstoff: StandardMaterial3D

## Jedes Nest würfelt für sich, damit es immer am selben Platz hängt, egal wie viele es gibt.
func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	_faeden = _viele(RockoPlatzhalter.rolle(0.035, 0.035, 1.0, 5), Look.stoff("Creme"), anzahl, false)
	for k in anzahl:
		var z := RandomNumberGenerator.new()
		z.seed = 15000 + k * 77
		var b := Berg.new()
		b.sorte = t.grosse[0]
		var haengt := k % 3 != 2
		b.radius = z.randf_range(1.35, 2.2) if haengt else z.randf_range(1.3, 1.9)
		for versuch in 60:
			var r := 15.4 * sqrt(z.randf())
			var a := z.randf() * TAU
			b.x = sin(a) * r
			b.z = cos(a) * r
			if haengt: # genau unter einer Lichterkette
				b.x = roundf(b.x / Festplatz.KETTEN_M) * Festplatz.KETTEN_M
			var h := t.oberflaeche(b.x, b.z)
			var sicht := Festplatz.in_der_sicht(b.x, b.z, b.radius)
			b.y0 = h + z.randf_range(8.2 if sicht else 4.0, 11.5) + b.radius if haengt else h + b.radius * 0.72
			var eng := (sicht or frei_halten(b.x, b.z)) if not haengt else Vector2(b.x - Festplatz.BUEHNE.x, b.z - Festplatz.BUEHNE.y).length() < 6.6
			for q in liste.size():
				var c := liste[q]
				var platz := (b.radius + c.radius) * (1.0 - versuch / 110.0)
				eng = eng or (is_finite(c.nach) == haengt or absf(c.y0 - b.y0) < platz) and Vector3(c.x - b.x, (c.y0 - b.y0) * 0.8, c.z - b.z).length() < platz
			if not eng:
				break
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.nach = minf(OBEN_Y - 0.4, b.y0 + b.radius * 2.0 * OBEN_JE) if haengt else INF
		b.bild = _bild_bauen(k, z)
		add_child(b.bild)
		liste.append(b)
		b.y = _soll(b)
		_stellen(b)
	_lampen_mm = _viele(FestivalPlatzhalter.nestnetz(1), FestivalPlatzhalter.seide(), anzahl, true)
	if _hofstoff == null:
		_hofstoff = FestivalPlatzhalter.zuglicht(Color(1, 1, 1))
		_hofstoff.albedo_texture = Discokugeln.fleckbild()
		_hofstoff.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_hofstoff.vertex_color_use_as_albedo = true
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 5.0)
	_hof = _viele(q, _hofstoff, anzahl, false)
	for k in LICHTER:
		var li := OmniLight3D.new()
		li.light_color = Color(1.0, 0.70, 0.36)
		li.omni_range = 9.0
		li.light_energy = 0.0
		add_child(li)
		_lichter.append(li)
	for k: Variant in Spiel.stand.rocko.get("laternen", []): # sie bleiben für immer hängen
		if int(k) < anzahl:
			laternen[int(k)] = 9.0

func _viele(netz: Mesh, stoff: Material, n: int, zusatz: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = zusatz
	mm.use_colors = not zusatz
	mm.mesh = netz
	mm.instance_count = n
	for k in n:
		mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -90, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-20, -130, -20), Vector3(40, 60, 40))
	add_child(mi)
	return mm

func frei_halten(x: float, z: float) -> bool:
	return Festplatz.freier_platz(x, z) or Vector2(x, z).distance_to(thema.trichter) < 4.2

func haengt(k: int) -> bool:
	return is_finite(liste[k].nach) # Berg.nach = Höhe des Aufhängepunkts, INF = sitzt am Boden

func _bild_bauen(k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.rotation.y = z.randf() * TAU
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = FestivalPlatzhalter.nestnetz(k % 3)
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	mm.set_instance_custom_data(0, Color(0, 0, 0, z.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = FestivalPlatzhalter.seide()
	n.add_child(mi)
	return n

## Der Boden geht auf: Was noch hängt, fällt mit. Die Laternen bleiben, wo sie sind.
func abstuerzen() -> void:
	for b in liste:
		b.stuerzt = true

func _soll(b: Berg) -> float:
	if b.stuerzt:
		return masse.hoehe(b.x, b.z)
	if is_finite(b.nach):
		return b.nach - groesse(b) * 2.0 * OBEN_JE - SINKT_M * _sinkt
	return minf(b.y0, masse.hoehe(b.x, b.z) + groesse(b) * 0.72)

func _stellen(b: Berg) -> void:
	b.frei = b.rest > 0.0 and not b.stuerzt
	b.bild.visible = b.rest > 0.0
	if not b.bild.visible:
		return
	_risse_zeigen(b)
	b.bild.position = Vector3(b.x, b.y, b.z) + b.neig.x
	b.bild.scale = Vector3.ONE * groesse(b) * 2.0

## Zugewickelt ist es grau, im Licht wird es durchsichtig, und darin raschelt es.
func _risse_zeigen(b: Berg) -> void:
	b.weich = move_toward(b.weich, b.arbeit, get_process_delta_time() * 1.2)
	var r := clampf(b.glut, 0.0, 1.0) * maxf(0.3, Festival.raschelt(b.arbeit))
	var st := roundi(b.weich * 60.0) * 100 + roundi(r * 24.0)
	if st == b.stufe:
		return
	b.stufe = st
	var mm := (b.bild.get_child(0) as MultiMeshInstance3D).multimesh
	mm.set_instance_custom_data(0, Color(b.weich, r, 0, mm.get_instance_custom_data(0).a))

## Dieses Nest steht gerade im Licht
func im_licht(k: int) -> void:
	liste[k].glut = 1.1

func im_kegel(auge: Vector3, blick: Vector3, weit: float, halb: float) -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in liste.size():
		if not liste[k].frei:
			continue
		var d := ort(k) - auge
		var g := groesse(liste[k])
		var weg := d.length()
		if weg - g < weit and (weg < g or blick.angle_to(d) < halb + asin(clampf(g * 0.7 / weg, 0.0, 1.0))):
			l.append(k)
	return l

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * _haerte(b)))
	_neu[k] = true
	var soll := voll * (1.0 - Festival.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

func _haerte(_b: Berg) -> float:
	return haerte

func _process(dt: float) -> void:
	_sinkt = move_toward(_sinkt, nass, dt * 0.25)
	super._process(dt)
	for k in liste.size():
		_faden_legen(k)
	_laternen_zeigen(dt)
	_ruf_uhr -= dt
	_schnarch_uhr -= dt
	if _schnarch_uhr <= 0.0: # in einem Nest in der Nähe schläft immer noch eine
		_schnarch_uhr = randf_range(6.0, 11.0)
		for k in liste.size():
			var b := liste[(k + int(_schnarch_uhr * 7.0)) % liste.size()]
			if b.frei and Vector3(b.x, b.y, b.z).distance_to(welt.ich.ort) < 13.0:
				Klang.spiele("motte_schnarcht", Vector3(b.x, b.y, b.z))
				break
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
		welt.schichtwelt.festplatz.nest_stand.rpc(ks, werte)
	_neu.clear()

func _faden_legen(k: int) -> void:
	if not haengt(k):
		return
	var b := liste[k]
	var bis := b.y + groesse(b) * 1.9 * OBEN_JE if b.rest > 0.0 else _laterne_ort(k).y + 0.6
	var lang := maxf(0.05, OBEN_Y - bis)
	_faeden.set_instance_transform(k, Transform3D(Basis().scaled(Vector3(1, lang, 1)), Vector3(b.x, bis + lang * 0.5 + welt.gelaende.luft, b.z) + b.neig.x * 0.5))
	_faeden.set_instance_color(k, Color.WHITE)

## Bei allen: Ein Schwung Motten kommt heraus, jede mit einem Stück Beute. Der Gastgeber sagt danach, wem sie folgen.
func schub(k: int, flocken: float, letzter: bool, von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	var o := ort(k)
	var g := groesse(b)
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	if letzter:
		b.frei = false
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var flocke := Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for q in teile:
		var d := Vector3(z.randf_range(-1, 1), z.randf_range(-0.6, 0.9), z.randf_range(-1, 1)).normalized()
		var menge := flocken / teile * flocke
		welt.fusselfeld.anlegen(o + d * g * 0.8, d * z.randf_range(1.0, 2.6) + Vector3.UP * z.randf_range(0.5, 2.5), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	b.neig.stoss(Vector3(randf_range(-1, 1), -1.4, randf_range(-1, 1)) * 2.0)
	Klang.spiele("nest_schub_%d" % (mini(b.schuebe, 4) - 1), o)
	welt.effekte.zeigen("staub", o)
	welt.ich.wackeln((0.35 if letzter else 0.1) * clampf(1.0 - welt.ich.ort.distance_to(o) / 20.0, 0.0, 1.0))
	if letzter:
		anzuenden(k)
	if Spiel.bin_gastgeber() and teile > 0:
		welt.schichtwelt.festplatz.zug.verteilen(basis, teile, o, von)

func anzuenden(k: int) -> void:
	laternen[k] = 0.0
	Spiel.stand.rocko["laternen"] = laternen.keys()
	Klang.spiele("laterne_an_%d" % (_ton % 8), _laterne_ort(k))
	_ton += 1
	if _ruf_uhr <= 0.0 and welt.ich.im_nabel():
		_ruf_uhr = MEINE_SCHUHE_S
		Klang.spiele("meine_schuhe", _laterne_ort(k) + Vector3.DOWN * 4.0)

## Hängt noch ein volles Nest da, rückt die Laterne vom letzten Mal zur Seite. Vom Boden steigt sie auf.
func _laterne_ort(k: int) -> Vector3:
	var b := liste[k]
	var hier := Vector3(b.x, minf(OBEN_Y - 1.6, b.y0 + 0.4), b.z)
	if not haengt(k):
		hier.y = b.y0 + 3.2 + 2.6 * fmod(k * 0.618, 1.0) + 0.25 * sin(_uhr * 0.7 + k)
	if b.rest > 0.0:
		hier += Vector3(sin(k * 2.4), 0.3, cos(k * 2.4)) * b.radius * 1.25
	return hier

func _laternen_zeigen(dt: float) -> void:
	var hell := (0.35 + 0.65 * welt.schichtwelt.festplatz.abend) * (1.0 - aus)
	for k: int in laternen:
		laternen[k] = float(laternen[k]) + dt
		var da := smoothstep(0.0, 1.2, float(laternen[k]))
		var puls := 1.0 + 0.4 * sin(clampf(float(laternen[k]) / 0.9, 0.0, 1.0) * PI)
		var o := _laterne_ort(k)
		if not haengt(k) and laternen[k] < 6.0:
			o.y = lerpf(liste[k].y0, o.y, smoothstep(0.0, 6.0, float(laternen[k])))
		o.y += welt.gelaende.luft
		_lampen_mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.7 + 0.2 * sin(_uhr * 0.6 + k)).scaled(Vector3(1.05, 0.95, 1.05) * da * puls), o))
		_lampen_mm.set_instance_custom_data(k, Color(0.4, hell, 1, fmod(k * 0.37, 1.0)))
		_hof.set_instance_transform(k, Transform3D(Basis(), o))
		var h := hell * da * puls * 0.34
		_hof.set_instance_color(k, Color(h, h * 0.62, h * 0.28))
	_licht_uhr -= dt
	if _licht_uhr <= 0.0 and welt.ich:
		_licht_uhr = 0.5
		var l := laternen.keys()
		l.sort_custom(func(a: int, c: int) -> bool: return _laterne_ort(a).distance_squared_to(welt.ich.ort) < _laterne_ort(c).distance_squared_to(welt.ich.ort))
		for q in LICHTER:
			_lichter[q].set_meta("k", l[q] if q < l.size() else -1)
	for li in _lichter:
		var k: int = li.get_meta("k", -1)
		var soll := 0.0 if k < 0 else 1.1 * hell
		if k >= 0 and li.position.distance_to(_laterne_ort(k)) > 0.6: # erst dunkel werden, dann umziehen
			soll = 0.0
			if li.light_energy <= 0.02:
				li.position = _laterne_ort(k)
		li.light_energy = move_toward(li.light_energy, soll, dt * 2.5)
		li.visible = li.light_energy > 0.01

# ---------- Im Weg: Unter einem hängenden Nest läuft man hindurch ----------

func _beruehrt(b: Berg, p: Vector3, g: float) -> bool:
	return b.frei and p.y < b.y + g * 0.7 and p.y + 1.9 > b.y - g * 0.95

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		var g := groesse(b) * 0.86
		if _beruehrt(b, p, g):
			p = welt._raus(p, b.x, b.z, g + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	for b in liste:
		var g := groesse(b) * 0.86
		if _beruehrt(b, p, g) and Vector2(p.x - b.x, p.z - b.z).length() < g + r:
			return true
	return false

func standhoehe(x: float, z: float, h: float) -> float:
	for k in range(2, liste.size(), 3): # nur auf denen am Boden kann man stehen
		var b := liste[k]
		if b.frei:
			var g := groesse(b) * 0.8
			var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
			if d2 < g * g:
				h = maxf(h, b.y + sqrt(g * g - d2) * 1.1)
	return h
