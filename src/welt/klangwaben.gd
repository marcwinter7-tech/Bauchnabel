class_name Klangwaben
extends Brocken
## Die Klangwaben des Ohrwurms: goldene Platten aus Sechsecken an Boden, Wand und Säule. Sein Borstenhintern bürstet sie ab,
## in vier gleichen Schüben brechen Sechsecke heraus. Jede Wabe hält einen seiner acht Töne fest.
## Die Arbeit bucht der Gastgeber. Je Form gibt es ein einziges Netz für alle Waben.

const MELDEN_S := 0.35
const BRUST_M := 1.0                  # Mitte einer Bodenwabe über ihrer Unterseite, dort arbeitet man
const DICK := 0.21                    # so dick ist eine Wabe, bezogen auf ihre Breite

var ort_art := PackedInt32Array()     # Wabe -> Ohrwurm.ORT
var _hoch := PackedFloat32Array()     # Höhe über dem Höhlenboden, Boden: 0
var _dreh: Array[Basis] = []
var _breite := PackedFloat32Array()
var _ton := PackedFloat32Array()      # leuchtet nach, 0 bis 1
var _zufall := PackedFloat32Array()
var _zeigt := PackedFloat32Array()    # gezeigte Arbeit
var _alt := PackedFloat32Array()      # Höhe beim letzten Stellen
var _mm: Array[MultiMesh] = []
var _platz := PackedInt32Array()      # Wabe -> Nummer in ihrem Netz
var _neu: Dictionary = {}
var _melde_uhr := 0.0
var _fall_tempo := PackedFloat32Array()

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"]) * maxf(1.0, float(anzahl) / Ohrwurm.WABEN) # zu mehreren sind sie dicker, nicht enger
	haerte = float(l["haerte"])
	var z := RandomNumberGenerator.new()
	z.seed = 1600
	var wand := func(p: Vector3) -> float: return Look.wandradius(p + Vector3.DOWN * t.tiefe) + 0.25
	var liste_orte := Ohrwurm.plaetze(mini(anzahl, Ohrwurm.WABEN), _frei, wand)
	for k in liste_orte.size():
		var art: int = liste_orte[k][0]
		var p: Vector3 = liste_orte[k][1]
		var b := Berg.new()
		b.sorte = t.grosse[0]
		b.x = p.x
		b.z = p.z
		var breit := z.randf_range(4.0, 4.7)
		var hin := Vector3(-p.x, 0, -p.z).normalized() # von der Wand weg
		match art:
			Ohrwurm.ORT.BODEN:
				breit = z.randf_range(2.7, 3.4)
				hin = Vector3.UP
			Ohrwurm.ORT.SAEULE:
				breit = z.randf_range(3.2, 3.6)
				hin = -hin
		var quer := Vector3.UP.cross(hin).normalized() if art != Ohrwurm.ORT.BODEN else Vector3.RIGHT
		_dreh.append(Basis(quer, hin, quer.cross(hin)) * Basis(Vector3.UP, z.randf() * TAU))
		_breite.append(breit)
		b.radius = breit * 0.5
		b.rest = voll
		if k < gesichert.size():
			b.rest = float(gesichert[k][0])
			b.arbeit = float(gesichert[k][1])
			b.schuebe = int(gesichert[k][2])
		b.frei = b.rest > 0.0
		ort_art.append(art)
		_hoch.append(p.y)
		_ton.append(0.0)
		_zufall.append(z.randf())
		_zeigt.append(b.arbeit)
		_alt.append(INF)
		_fall_tempo.append(0.0)
		liste.append(b)
		b.y = _soll_y(k)
	_bilder_bauen()

## Am Boden hat der Trichter vier Meter Platz, und mitten an der Säule liegt nichts.
func _frei(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(thema.trichter) > 3.9

func frei_halten(x: float, z: float) -> bool:
	return not _frei(x, z)

func _bilder_bauen() -> void:
	var zahl := PackedInt32Array()
	zahl.resize(WurmPlatzhalter.FORMEN)
	for k in liste.size():
		var f := k % WurmPlatzhalter.FORMEN
		_platz.append(zahl[f])
		zahl[f] += 1
	for f in WurmPlatzhalter.FORMEN:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = WurmPlatzhalter.wabe(f)
		mm.instance_count = zahl[f]
		_mm.append(mm)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Look.material("klangwabe")
		mi.custom_aabb = AABB(Vector3(-20, -thema.tiefe - 4, -20), Vector3(40, 24, 40))
		add_child(mi)
	for k in liste.size():
		_stellen_wabe(k)

# ---------- Fragen ----------

func groesse(b: Berg) -> float:
	return b.radius

func _soll_y(k: int) -> float:
	if ort_art[k] == Ohrwurm.ORT.BODEN:
		return masse.hoehe(liste[k].x, liste[k].z) - 0.12
	return -thema.tiefe + 1.0 + _hoch[k]

func ort(k: int) -> Vector3:
	return Vector3(liste[k].x, liste[k].y, liste[k].z) + _dreh[k].y * (_breite[k] * DICK * 0.6)

## Höhe des Mittelpunkts über dem Höhlenboden, so wie der Wurm rechnet
func ueber_boden(k: int) -> float:
	return _hoch[k]

func steht(k: int) -> bool:
	return liste[k].rest > 0.0

func normale(k: int) -> Vector3:
	return _dreh[k].y

func noetig() -> float:
	return voll * Spiel.bal.flocke(thema.nr) * haerte

func tonhoehe(k: int) -> int:
	return k % Ohrwurm.TOENE

func naechste(o: Vector3, ausser := -1) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if k != ausser and steht(k) and ort(k).distance_squared_to(o) < best:
			best = ort(k).distance_squared_to(o)
			aus = k
	return aus

func stehende(art: int) -> int:
	var n := 0
	for k in liste.size():
		n += int(ort_art[k] == art and steht(k))
	return n

## Mit alten Werkzeugen schaut man auf die Platte, nicht auf eine Kugel: Es zählt, wo der Blick ihre Ebene trifft.
func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	for k in liste.size():
		if not steht(k):
			continue
		var d := ort(k) - auge
		var g := _breite[k] * 0.5
		if d.length() - g > weite:
			continue
		var n := _dreh[k].y
		var schraeg := blick.dot(n)
		var quer := (d - blick * d.dot(blick)).length()
		if schraeg < -0.05: # genau auf die Fläche gezielt
			quer = minf(quer, (blick * (d.dot(n) / schraeg) - d).length())
		if d.dot(blick) < 0.0 and d.length() > g or quer > g + 0.3:
			continue
		var note := maxf(0.0, d.length() - g) + quer * 1.5
		if note < beste:
			beste = note
			bestes = k
	return bestes

## Bodenwaben betritt man, sie steigen am Rand sanft an.
func standhoehe(x: float, z: float, h: float) -> float:
	for k in liste.size():
		if ort_art[k] != Ohrwurm.ORT.BODEN or not steht(k):
			continue
		var b := liste[k]
		var d2 := (x - b.x) * (x - b.x) + (z - b.z) * (z - b.z)
		var g := _breite[k] * 0.5
		if d2 < g * g:
			h = maxf(h, b.y + (_breite[k] * DICK) * (1.0 - smoothstep(0.45, 1.0, sqrt(d2) / g)) * (1.0 - 0.35 * Ohrwurm.geloest(b.arbeit)))
	return h

## Im Weg ist nur, was an der Wand hängt: Man läuft nicht hinein.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	var weit := Vector2(p.x, p.z).length()
	if weit < 13.5:
		return p
	for k in liste.size():
		if ort_art[k] == Ohrwurm.ORT.WAND and steht(k) and absf(p.y + 0.9 - liste[k].y) < _breite[k] * 0.42 + 0.9:
			var quer := Vector2(p.x - liste[k].x, p.z - liste[k].z)
			var tief := -quer.dot(Vector2(_dreh[k].y.x, _dreh[k].y.z))
			if quer.length() < _breite[k] * 0.45 and tief > -(_breite[k] * DICK + r):
				var neu := Vector2(p.x, p.z) + Vector2(_dreh[k].y.x, _dreh[k].y.z) * (tief + _breite[k] * DICK + r)
				p = Vector3(neu.x, p.y, neu.y)
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return hindernis_weg(p, r) != p

# ---------- Lösen ----------

## Nur beim Gastgeber
func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := liste[k]
	if b.rest <= 0.0 or geleistet <= 0.0:
		return
	b.arbeit = minf(1.0, b.arbeit + geleistet / noetig())
	_neu[k] = true
	var soll := voll * (1.0 - Ohrwurm.geloest(b.arbeit))
	if b.rest - soll > 0.5 or (b.arbeit >= 1.0 and b.rest > 0.0):
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

## So viele Waben verlieren sofort einen Schub (Rockos Finger im Ohr). Nur beim Gastgeber
func ruetteln(anzahl: int, von: Vector3) -> void:
	var da := range(liste.size()).filter(steht)
	da.shuffle()
	for k: int in da.slice(0, anzahl):
		arbeiten(k, noetig() * 1.001 / Ohrwurm.SCHUEBE, 0.0, von)

func stand_setzen(ks: PackedInt32Array, werte: PackedFloat32Array) -> void:
	for q in mini(ks.size(), werte.size()):
		if ks[q] >= 0 and ks[q] < liste.size() and is_finite(werte[q]):
			liste[ks[q]].arbeit = werte[q]

func schub(k: int, flocken: float, letzter: bool, _von: Vector3, basis: int, teile: int) -> void:
	var b := liste[k]
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	b.frei = b.rest > 0.0
	b.arbeit = maxf(b.arbeit, 1.0 if letzter else float(b.schuebe) / Ohrwurm.SCHUEBE)
	_zeigt[k] = b.arbeit
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var hin := _dreh[k].y
	var g := _breite[k] * 0.5
	var menge := flocken / maxi(1, teile) * Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	for q in teile:
		var a := z.randf() * TAU
		var auf := (_dreh[k].x * cos(a) + _dreh[k].z * sin(a)) * g * z.randf_range(0.1, 0.8)
		welt.fusselfeld.anlegen(ort(k) + auf + hin * 0.4, hin * z.randf_range(1.5, 4.0) + auf.normalized() * z.randf_range(0.3, 1.6) + Vector3.UP * z.randf_range(1.0, 3.2), menge, menge * wert, thema.farbe(z), Tank.art_fuer(0, thema.nr), basis + q)
	if teile == 0:
		masse.schuetten(b.x + hin.x * 1.5, b.z + hin.z * 1.5, flocken, 4.0)
	masse.lockern(b.x + hin.x * 1.5, b.z + hin.z * 1.5, 4.0 if letzter else 2.4, 1.4 if letzter else 0.5)
	b.neig.stoss(-hin * 2.4)
	_ton[k] = 1.0
	var o := ort(k)
	welt.effekte.zeigen("wabensplitter", o + hin * 0.3)
	if letzter:
		welt.effekte.zeigen("wabensplitter", o + hin * 0.3 + _dreh[k].x * g * 0.5)
		welt.effekte.zeigen("glitzer", o + hin * 0.4)
	Klang.spiele("wabe_schub_%d" % tonhoehe(k), o, 1.0, 1.0 if letzter else 0.7)
	if letzter:
		Klang.spiele(thema.klang_rutsch, o, 1.0, 0.6)
	welt.ich.wackeln((0.35 if letzter else 0.15) * clampf(1.0 - welt.ich.ort.distance_to(o) / 16.0, 0.0, 1.0))

## Eine lockere Wabe verschwindet am Stück im Sauger und klingt dabei noch einmal.
func verschlucken(k: int, wer: int, kennung: int) -> void:
	var b := liste[k]
	var menge := b.rest * Spiel.bal.flocke(thema.nr)
	var z := RandomNumberGenerator.new()
	z.seed = k
	b.rest = 0.0
	b.arbeit = 1.0
	b.schuebe = Ohrwurm.SCHUEBE
	b.frei = false
	_zeigt[k] = 1.0
	_ton[k] = 1.0
	var o := ort(k)
	var i := welt.fusselfeld.anlegen(o, Vector3.ZERO, menge, menge * float(Spiel.bal.schicht(thema.nr)["wert"]), thema.farbe(z), Tank.art_fuer(5, thema.nr), kennung)
	if i >= 0:
		welt.fusselfeld._groesse[i] = 1.6
		welt.fusselfeld.ansaugen(kennung, wer, 0.8)
	Klang.spiele("glomp", o)
	Klang.spiele("wabe_schub_%d" % tonhoehe(k), o)
	welt.effekte.zeigen("wabensplitter", o)

## Der gefangene Ton leuchtet auf
func leuchten(k: int, wie := 1.0) -> void:
	_ton[k] = maxf(_ton[k], wie)

func alle_leuchten(ton: int, wie := 1.0) -> void:
	for k in liste.size():
		if steht(k) and (ton < 0 or tonhoehe(k) == ton):
			_ton[k] = maxf(_ton[k], wie)

func abstuerzen() -> void:
	for b in liste:
		b.stuerzt = true

func _process(dt: float) -> void:
	_uhr += dt
	for k in liste.size():
		var b := liste[k]
		if b.rest <= 0.0 and _zeigt[k] >= 1.0 and _alt[k] == -INF:
			continue
		b.zug_uhr -= dt
		b.neig.ziel = Vector3(sin(_uhr * 61.0), 0, cos(_uhr * 57.0)) * 0.025 if b.zug_uhr > 0.0 else Vector3.ZERO
		if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
		_ton[k] = maxf(0.0, _ton[k] - dt * 1.3)
		_zeigt[k] = move_toward(_zeigt[k], b.arbeit, dt * 0.8)
		if b.stuerzt:
			_fall_tempo[k] = minf(_fall_tempo[k] + dt * 2.0, 5.0 + _zufall[k] * 3.0)
			b.y -= _fall_tempo[k] * dt
		elif ort_art[k] == Ohrwurm.ORT.BODEN:
			b.y = lerpf(b.y, _soll_y(k), minf(1.0, dt * 4.0))
		_stellen_wabe(k)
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
		welt.schichtwelt.wurmhoehle.waben_stand.rpc(ks, werte)
	_neu.clear()

func _stellen_wabe(k: int) -> void:
	var b := liste[k]
	var mm := _mm[k % WurmPlatzhalter.FORMEN]
	var wo := b.y + b.neig.x.length_squared() * 50.0
	if absf(wo - _alt[k]) > 0.004 or b.rest <= 0.0:
		_alt[k] = wo if b.rest > 0.0 else -INF
		var mass := Vector3(_breite[k], _breite[k], _breite[k]) if b.rest > 0.0 else Vector3.ONE * 0.0001
		mm.set_instance_transform(_platz[k], Transform3D(_dreh[k].scaled_local(mass), Vector3(b.x, b.y, b.z) + b.neig.x))
	mm.set_instance_custom_data(_platz[k], Color(clampf(_zeigt[k], 0.0, 1.0), _ton[k], tonhoehe(k) / float(Ohrwurm.TOENE), _zufall[k]))
