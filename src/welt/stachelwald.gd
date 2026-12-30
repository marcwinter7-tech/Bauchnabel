class_name Stachelwald
extends Brocken
## Rockos Stachelhaare: 155 lackierte Haare in Reihen, 8 bis 24 m hoch. Jedes gibt in vier Schüben nach, von der Spitze nach unten.
## Wer auf der Vier trifft, verteilt seinen Schlag auf die ganze Reihe (reihe_arbeiten), sonst geht alles in das eine Haar.

const DICKE := 0.5                    # halber Durchmesser am Boden
const FEUER_S := 1.6                  # so lange brennt ein Haar nach
const FORMEN := 4                     # gerade, gebogen, doppelspitzig, gedreht
const FEINHEITEN := ["Nah", "Mittel", "Fern"]
const AB_M: Array[float] = [9.0, 30.0] # ab hier reicht die nächstgröbere

var reihen := PackedInt32Array()      # Haar -> Nummer seiner Reihe, -1 gehört zu keiner mehr
var gruppe := 5                       # Haare je Reihe, mit Stylisten acht
var glut := PackedFloat32Array()      # Haar -> brennt, 0 bis 1
var _gerufen := -9000                 # wann zuletzt eine Milbe "Baum fällt!" rief
var grau := -1                        # das eine graue Haar
var schuebe := 4
var bestes_leuchten := 0.0
var _hoch := PackedFloat32Array()
var _form := PackedInt32Array()
var _farbe := PackedFloat32Array()    # Farbe der Spitze: 0 Pink, 0,33 Petrol, 0,66 Gelb. Eine Reihe hat immer dieselbe
var _zufall := PackedFloat32Array()
var _lage: Array[Transform3D] = []
var _zeigt := PackedFloat32Array()    # so viel ist noch zu sehen, läuft dem echten Rest hinterher
var _mm: Array[MultiMesh] = []        # je Form drei Feinheiten, am Ende noch einmal drei für das graue Haar
var _blitz := PackedFloat32Array()    # leuchtet nach einem Treffer
var _regen: Array = []                # abgeplatzte Spitzen, die gerade kippen

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	var zahl := mini(anzahl, Haarspray.HAARE)
	voll = float(l["brocken"][2]["flocken"]) * maxf(1.0, float(anzahl) / Haarspray.HAARE) # zu mehreren sind sie dicker, nicht enger
	haerte = float(l["haerte"])
	schuebe = int(Haarspray.zahlen(Spiel.bal)["schuebe"])
	var plaetze := Haarspray.plaetze()
	var wo := _auswahl(zahl)
	for k in zahl:
		var p: Array = plaetze[wo[k]]
		var b := Berg.new()
		b.sorte = t.grosse[0] if not t.grosse.is_empty() else null
		b.x = p[0].x
		b.z = p[0].y
		b.radius = DICKE
		b.y0 = -t.tiefe
		b.y = b.y0 + 1.6
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.frei = b.rest > 0.0
		reihen.append(int(gesichert[k][3]) if k < gesichert.size() and (gesichert[k] as Array).size() > 3 else int(p[1]))
		_hoch.append(Haarspray.hoehe(Spiel.bal, wo[k], p[0]))
		_form.append((wo[k] * 7 + wo[k] / 5) % FORMEN)
		_zeigt.append(b.rest / voll)
		glut.append(0.0)
		_blitz.append(0.0)
		liste.append(b)
	if not gesichert.is_empty() and reihen.size() > 0:
		gruppe = int(Haarspray.zahlen(Spiel.bal)["reihe_mit_stylisten" if Spiel.frei("stylisten") else "reihe"])
	_bilder_bauen(wo)

## Nach einem Nieser wächst nur ein Teil nach. Damit keine halben Reihen stehen, fallen ganze Reihen weg.
func _auswahl(zahl: int) -> PackedInt32Array:
	var alle := PackedInt32Array()
	var reihen_n := Haarspray.HAARE / 5
	for q in reihen_n:
		var r := (q * 12) % reihen_n if zahl < Haarspray.HAARE else q
		for i in 5:
			alle.append(r * 5 + i)
	return alle.slice(0, zahl)

func _bilder_bauen(wo: PackedInt32Array) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 1111
	for k in liste.size():
		var b := liste[k]
		var aussen := Vector2(b.x, b.z).angle()
		var neigen := Basis(Vector3(-sin(aussen), 0, cos(aussen)), z.randf_range(-0.02, 0.05)) # die Krone neigt sich leicht nach außen
		_lage.append(Transform3D((neigen * Basis(Vector3.UP, z.randf() * TAU)).scaled_local(Vector3(1, _hoch[k], 1)), Vector3(b.x, b.y0 - 0.3, b.z)))
		_farbe.append(_reihenfarbe(k))
		_zufall.append(fmod(wo[k] * 0.754877, 1.0))
	for f in FORMEN:
		for stufe in 3:
			_mm.append(_mm_bauen(f, stufe, liste.size(), Look.material("stachelhaar")))
	for stufe in 3:
		_mm.append(_mm_bauen(0, stufe, 1, _graustoff()))

func _mm_bauen(form: int, stufe: int, anzahl: int, stoff: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Look.netz("gestein_stachelhaar", "Stachelhaar%s%d" % [FEINHEITEN[stufe], form])
	mm.instance_count = anzahl
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = stoff
	mi.custom_aabb = AABB(Vector3(-20, -60, -20), Vector3(40, 67, 40))
	add_child(mi)
	return mm

func _reihenfarbe(k: int) -> float:
	return posmod(reihen[k] * 2 + reihen[k] / 3, 3) * 0.33 if reihen[k] >= 0 else fmod(k * 0.33, 0.99)

## Das eine graue Haar: derselbe Lack, aber silbern
static func _graustoff() -> ShaderMaterial:
	if not Look._mat.has("stachelhaar_grau"):
		var m := (Look.material("stachelhaar") as ShaderMaterial).duplicate() as ShaderMaterial
		for name: String in ["pink", "petrol", "gelb"]:
			m.set_shader_parameter(name, Color("f2f2f6"))
		m.set_shader_parameter("schwarz", Color("6d6a75"))
		m.set_shader_parameter("braun", Color("a9a6b2"))
		Look._mat["stachelhaar_grau"] = m # so folgen Licht und Tiefe wie bei allen anderen
	return Look._mat["stachelhaar_grau"]

# ---------- Fragen ----------

## Auf Brusthöhe am Haar, da arbeitet man. Ist nur noch ein Stumpf übrig, an dessen Kante.
func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y0 + clampf(spitze_hoehe(k) - 0.4, 0.6, 1.8), liste[k].z)

func groesse(b: Berg) -> float:
	return b.radius

## So hoch ragt das Haar gerade noch über den Boden der Schicht
func spitze_hoehe(k: int) -> float:
	return _hoch[k] * _zeigt[k]

func steht(k: int) -> bool:
	return liste[k].rest > 0.0

## Alle Haare dieser Reihe, die noch stehen
func reihe_von(k: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	if k < 0:
		return l
	for q in liste.size():
		if (q == k or reihen[q] == reihen[k] and reihen[k] >= 0) and steht(q):
			l.append(q)
	return l

## Nachbarn, auf die das Feuer überspringt
func nachbarn(k: int, weit: float) -> PackedInt32Array:
	var l := PackedInt32Array()
	for q in liste.size():
		if q != k and steht(q) and Vector2(liste[q].x - liste[k].x, liste[q].z - liste[k].z).length() <= weit:
			l.append(q)
	return l

## Ein Haar ist ein senkrechter Stab: Es zählt, wie nah der Blick waagerecht daran vorbeigeht, egal in welcher Höhe.
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	var flach := Vector2(blick.x, blick.z)
	var steil := flach.length()
	if steil < 0.05:
		return -1
	flach /= steil
	for k in liste.size():
		if not liste[k].frei:
			continue
		var d := Vector2(liste[k].x - auge.x, liste[k].z - auge.z)
		var vor := d.dot(flach)
		var quer := absf(d.cross(flach))
		if vor < 0.0 and d.length() > DICKE + 0.6 or quer > DICKE + 0.35 or d.length() - DICKE > weite:
			continue
		var y := auge.y + blick.y / steil * maxf(0.0, vor) - liste[k].y0
		if y < -0.6 or y > spitze_hoehe(k) + 0.6:
			continue
		var note := d.length() + quer * 1.5
		if note < beste:
			beste = note
			bestes = k
	return bestes

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for k in liste.size():
		if liste[k].frei and p.y < liste[k].y0 + spitze_hoehe(k) - 0.3:
			p = welt._raus(p, liste[k].x, liste[k].z, DICKE * 0.9 + r)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

func standhoehe(_x: float, _z: float, h: float) -> float:
	return h

# ---------- Lösen ----------

func _noetig() -> float:
	return voll * Spiel.bal.flocke(thema.nr) * haerte

## Nur beim Gastgeber: Arbeit an einem einzelnen Haar.
func arbeiten(k: int, geleistet: float, _kraft_je_s: float, _von: Vector3) -> void:
	_dazu(PackedInt32Array([k]), PackedFloat32Array([geleistet / _noetig()]))

## Nur beim Gastgeber: ein Schlag auf der Vier. Er verteilt sich gleichmäßig, was ein Haar nicht mehr braucht, bekommen die anderen.
func reihe_arbeiten(k: int, geleistet: float) -> void:
	var ks := reihe_von(k)
	var offen := PackedFloat32Array()
	for q in ks:
		offen.append(1.0 - liste[q].arbeit)
	_dazu(ks, Haarspray.verteilen(offen, geleistet / _noetig()))

## So viel brechen, dass noch dieser Anteil fehlt (Rockos Finger spielt Gitarre)
func anbrechen(ks: PackedInt32Array, bis: float) -> void:
	var je := PackedFloat32Array()
	for k in ks:
		je.append(maxf(0.0, bis - liste[k].arbeit))
	_dazu(ks, je)

func _dazu(ks: PackedInt32Array, je: PackedFloat32Array) -> void:
	var fallen := PackedInt32Array()
	var stufen := PackedInt32Array()
	for i in ks.size():
		var b := liste[ks[i]]
		if b.rest <= 0.0 or je[i] <= 0.0:
			continue
		var alt := int(b.arbeit * 24.0)
		b.arbeit = minf(1.0, b.arbeit + je[i])
		var stufe := int(floorf(b.arbeit * schuebe + 0.0001))
		if stufe > b.schuebe:
			fallen.append(ks[i])
			stufen.append(stufe)
		elif int(b.arbeit * 24.0) != alt and Netz.verbunden:
			welt.schichtwelt.riss_melden.rpc(ks[i], b.arbeit)
	if fallen.is_empty():
		return
	# Von außen nach innen gezählt läuft die Welle immer in eine Richtung durch die Reihe
	var teile := clampi(roundi(voll / schuebe / 3.0), 2, 12)
	teile = clampi(teile, 1, maxi(1, (welt.fusselfeld.plaetze_frei() - 200) / fallen.size()))
	welt.schichtwelt.haarspray.haare_brechen.rpc(fallen, stufen, welt.fusselfeld.kennungen_holen(teile * fallen.size()), teile)

## Bei allen: klirr, klirr, klirr. Gezählt ist sofort, zu sehen und zu hören ist es als Welle im halben Schlag Abstand.
func brechen(ks: PackedInt32Array, stufen: PackedInt32Array, basis: int, teile: int) -> void:
	var halb := (Klang.takt.schlag_s() if Klang.takt.laeuft() else 0.6) * 0.5
	for i in ks.size():
		var k := ks[i]
		var b := liste[k]
		var n := stufen[i] - b.schuebe
		if n <= 0:
			continue
		var flocken := voll * n / schuebe
		b.schuebe = stufen[i]
		b.arbeit = maxf(b.arbeit, float(stufen[i]) / schuebe)
		b.rest = maxf(0.0, voll * (1.0 - float(stufen[i]) / schuebe))
		var los := _platzen.bind(k, i, float(stufen[i]) / schuebe, flocken, basis + i * teile, teile)
		if i == 0:
			los.call()
		else:
			get_tree().create_timer(halb * i, false).timeout.connect(los)

func _platzen(k: int, nr: int, weg: float, flocken: float, basis: int, teile: int) -> void:
	if not is_inside_tree():
		return
	var b := liste[k]
	var oben := spitze_hoehe(k)
	_zeigt[k] = minf(_zeigt[k], 1.0 - weg)
	var unten := spitze_hoehe(k)
	b.frei = _zeigt[k] > 0.001
	_blitz[k] = 1.0
	b.neig.stoss(Vector3.UP)
	Klang.spiele("stachel_klirr_%d" % mini(nr, 7), Vector3(b.x, b.y0 + unten, b.z), 1.0)
	if not b.frei:
		Klang.spiele("lacksplitter", ort(k), 0.8, 0.8)
		if Time.get_ticks_msec() - _gerufen > 9000: # eine Milbe ruft es, aber nicht bei jedem Haar
			_gerufen = Time.get_ticks_msec()
			Klang.spiele("baum_faellt", ort(k) + Vector3.UP * 2.0)
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var menge := flocken / teile * Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var farbe := spitzenfarbe(k)
	for q in teile:
		var y := lerpf(unten, oben, (q + 0.5) / teile)
		var a := z.randf() * TAU
		var o := Vector3(b.x + cos(a) * 0.4, b.y0 + maxf(0.5, y), b.z + sin(a) * 0.4)
		welt.fusselfeld.anlegen(o, Vector3(cos(a), 0, sin(a)) * z.randf_range(0.6, 2.4) + Vector3.UP * z.randf_range(0.0, 1.6), menge, menge * wert,
			farbe if z.randf() < 0.45 else thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	for q in 3:
		welt.effekte.zeigen("eisstaub", Vector3(b.x, b.y0 + lerpf(unten, oben, q / 2.0), b.z), farbe)
	welt.ich.wackeln(0.32 * clampf(1.0 - welt.ich.ort.distance_to(ort(k)) / 16.0, 0.0, 1.0))
	if k == grau and not b.frei:
		welt.schichtwelt.haarspray.graues_haar_weg()

func spitzenfarbe(k: int) -> Color:
	if k == grau:
		return Color(1.4, 1.4, 1.5)
	return [Color(2.0, 0.25, 0.8), Color(0.15, 1.1, 1.2), Color(2.0, 1.2, 0.15)][clampi(roundi(_farbe[k] * 3.0), 0, 2)]

func schub(k: int, _flocken: float, _letzter: bool, _von: Vector3, basis: int, teile: int) -> void:
	brechen(PackedInt32Array([k]), PackedInt32Array([liste[k].schuebe + 1]), basis, maxi(teile, 1))

func zieht_an(k: int, _von: Vector3) -> void:
	liste[k].zug_uhr = 0.2

func aufblitzen(k: int, wie: float) -> void:
	_blitz[k] = maxf(_blitz[k], wie)

func ergrauen(k: int) -> void:
	if k < 0 or k >= liste.size():
		return
	grau = k
	_blitz[k] = 1.0

func brennen(k: int, wie: float) -> void:
	glut[k] = maxf(glut[k], wie)

## Stylisten-Milben kämmen um: aus Fünfern werden Achter.
func umkaemmen() -> void:
	gruppe = int(Haarspray.zahlen(Spiel.bal)["reihe_mit_stylisten"])
	reihen = Haarspray.gruppieren(reihen, steht, gruppe)
	for k in liste.size():
		if reihen[k] >= 0 and k != grau:
			_blitz[k] = 0.7
			_farbe[k] = _reihenfarbe(k)

func schluckbar(k: int) -> bool:
	return liste[k].frei and (Ueberraschung.hat("maul") or (liste[k].arbeit >= 0.75 and Spiel.wert("schluckgroesse") >= 6.0))

## Ein Stumpf verschwindet am Stück im Sauger.
func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	var menge := b.rest * Spiel.bal.flocke(thema.nr)
	b.rest = 0.0
	b.arbeit = 1.0
	b.schuebe = schuebe
	b.frei = false
	_zeigt[k] = 0.0
	var i := welt.fusselfeld.anlegen(ort(k), Vector3.ZERO, menge, menge * float(Spiel.bal.schicht(thema.nr)["wert"]), spitzenfarbe(k), Tank.art_fuer(5, thema.nr), kennung)
	if i >= 0:
		welt.fusselfeld._groesse[i] = 1.6
		welt.fusselfeld.ansaugen(kennung, wer, 0.8)
	Klang.spiele("glomp", ort(k))
	welt.effekte.zeigen("eisstaub", ort(k), spitzenfarbe(k))
	if k == grau:
		welt.schichtwelt.haarspray.graues_haar_weg()

# ---------- Jeder Frame ----------

func _process(dt: float) -> void:
	_uhr += dt
	var t := Klang.takt
	var jeder := welt.schichtwelt != null and welt.schichtwelt.haarspray != null and welt.schichtwelt.haarspray.jeder_schlag()
	var lauf := Haarspray.glanz(t.schlag(), jeder) if t.laeuft() else 0.0
	bestes_leuchten = Haarspray.leuchten(t.schlag(), jeder) if t.laeuft() else 0.0
	var kamera := get_viewport().get_camera_3d()
	var auge := (kamera.global_position if kamera else Vector3.ZERO) - position
	for mm in _mm:
		mm.visible_instance_count = 0
	for k in liste.size():
		var b := liste[k]
		b.zug_uhr -= dt
		_blitz[k] = maxf(0.0, _blitz[k] - dt * 2.2)
		glut[k] = maxf(0.0, glut[k] - dt / FEUER_S)
		if _zeigt[k] <= 0.0:
			continue
		var riss := clampf(fmod(minf(b.arbeit, 0.9999) * schuebe, 1.0) * 0.8 + 0.2 * b.arbeit, 0.0, 1.0) if b.arbeit > 0.0 else 0.0
		# Unter 0,9 läuft der Glanzstreifen von der Wurzel zur Spitze, darüber leuchtet das ganze Haar auf
		var hell := maxf(maxf(bestes_leuchten if reihen[k] >= 0 else 0.0, _blitz[k]), glut[k] * 0.8)
		var glanz := 0.9 + 0.1 * minf(1.0, hell) if hell > 0.06 else lauf * 0.9 * maxf(_zeigt[k], 0.05) if reihen[k] >= 0 else 0.0
		var weit := auge.distance_to(Vector3(b.x, clampf(auge.y, b.y0, b.y0 + spitze_hoehe(k)), b.z))
		var stufe := 0 if weit < AB_M[0] else 1 if weit < AB_M[1] else 2
		var mm := _mm[(FORMEN if k == grau else _form[k]) * 3 + stufe]
		var i := mm.visible_instance_count
		mm.visible_instance_count = i + 1
		mm.set_instance_transform(i, _lage[k])
		mm.set_instance_custom_data(i, Color(riss, glanz, _farbe[k], _zufall[k]))
		mm.set_instance_color(i, Color(1.0 + glut[k] * 2.0, 1.0, _zeigt[k]))

func abstuerzen() -> void:
	pass # Stehen gebliebene Reihen bleiben für später

func an_den_rand(_r: float, _dauer: float) -> void:
	pass

func packen() -> Array:
	var a := []
	for k in liste.size():
		a.append([snappedf(liste[k].rest, 0.01), snappedf(liste[k].arbeit, 0.0001), liste[k].schuebe, reihen[k]])
	return a
