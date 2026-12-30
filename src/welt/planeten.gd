class_name Planeten
extends Brocken
## 127 Planeten aus zwölf Stoffen, die man schon kennt. Der Gastgeber rechnet, wie sie treiben, am Seil hängen und zusammenstoßen,
## die anderen bekommen zehnmal in der Sekunde, wo die bewegten gerade sind. Jeder geht in vier Schüben auf, Schale für Schale.

const FERN_AB := 26.0
const BEWEGT := 12                    # höchstens so viele zugleich, der Rest steht still
const REIBUNG := 0.12                 # je Sekunde: Hier draußen hört nichts so schnell auf
const STILL := 0.05                   # m/s
const TAKT_S := 0.1                   # Abgleich
const NAH_M := 0.7                    # so nah gilt es noch als berühren
const HAFTET_S := 1.2                 # so lange arbeiten zwei nach der Berührung weiter
const MUEHLE_R := 10.5                # Um den Rasen herum bleibt es frei
const SCHNELL := 26.0
const KERN_S := 1.7
const SCHALE_S := 2.6

class Planet extends Brocken.Berg:
	var tempo := Vector3.ZERO
	var sorte_nr := 0
	var achse := Vector3.UP
	var dreht := 0.1                  # Bogenmaß je Sekunde
	var wach := false
	var halter := PackedInt32Array()  # wer ihn am Seil hat
	var platz := -1                   # Umlaufbahn: der wievielte
	var wirbelt := 0.0                # Schleuder: Schwung von 0 bis 1
	var fliegt := 0.0                 # Schleuder: so lange zählt der nächste Stoß als Treffer
	var werfer := 0
	var ziel_ort := Vector3.ZERO      # nur beim Mitspieler: dorthin wandert er
	var beruehrt := {}                # Nummer -> bis zu dieser Uhrzeit
	var haut: Array[MeshInstance3D] = []
	var ring: Node3D
	var kern_uhr := -1.0
	var stampft := 0.0                # jemand rennt darauf
	var parade := -1                  # Platz in der Reihe
	var g := 0.0                      # Halbmesser, passend zu g_rest
	var g_rest := -1.0
	var im_netz := Vector3.INF        # hier ist er im Suchnetz eingetragen
	var zellen: Array[Vector3i] = []

signal gestossen(a: int, b: int, ort: Vector3, wucht: float, werfer: int)
signal zerfallen(k: int, ort: Vector3)

var _abgleich := 0.0
var _schalen: Array = []              # [Bild, Alter, von, bis]
var _reibt := 0.0
var haelt_an := false                 # Finsternis: Alles hält an
var schwer := 1.0                     # Traum "Schwere"

func aufbauen(w: Welt, m: Masse, t: Thema, anzahl: int, gesichert: Array, _adern: Array = []) -> void:
	welt = w
	masse = m
	thema = t
	var l := Spiel.bal.schicht(t.nr)
	voll = float(l["brocken"][2]["flocken"])
	haerte = float(l["haerte"])
	var dicke: Array = Sternstaub.zahlen(Spiel.bal)["lasso"]["planet_m"]
	var wo := Sternstaub.planeten_legen(anzahl, Sternstaub.radius(Spiel.bal), Vector2(dicke[0], dicke[1]))
	var z := RandomNumberGenerator.new()
	z.seed = 2121
	for k in anzahl:
		var b := Planet.new()
		b.sorte = t.grosse[0]
		b.sorte_nr = k % Sternstaub.SCHALEN * 3 + (k / 4) % 3 # nebeneinander liegen verschiedene
		var o: Vector3 = wo[k][0] + Gelaende.ALL_MITTE
		b.radius = wo[k][1]
		b.rest = voll
		if k < gesichert.size():
			var g: Array = gesichert[k]
			b.rest = float(g[0])
			b.arbeit = float(g[1])
			b.schuebe = int(g[2])
			if g.size() > 5:
				o = Vector3(g[3], g[4], g[5])
		b.x = o.x
		b.y = o.y
		b.z = o.z
		b.ziel_ort = o
		b.achse = Vector3(z.randfn() * 0.35, 1, z.randfn() * 0.35).normalized()
		b.dreht = z.randf_range(0.04, 0.12) * (1.0 if z.randf() < 0.7 else -1.0)
		b.frei = b.rest > 0.0
		b.bild = _planet_bauen(b, k, z)
		add_child(b.bild)
		liste.append(b)
		_stellen(b)
		_eintragen(b, k)

func _planet_bauen(b: Planet, k: int, z: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.basis = Basis.from_euler(Vector3(z.randf(), z.randf(), z.randf()) * TAU)
	var art: String = Sternstaub.SORTEN[b.sorte_nr]
	for fern in 2:
		var m := _haut(art, 4 if fern == 0 else 3, fmod(k * 0.618, 1.0))
		m.visibility_range_begin = FERN_AB if fern else 0.0
		m.visibility_range_end = 0.0 if fern else FERN_AB
		n.add_child(m)
		b.haut.append(m)
	var h: Dictionary = SternPlatzhalter.HAEUTE[art]
	if h.has("ring"):
		b.ring = SternPlatzhalter.ringfeld(Color(str(h["ring"])), k)
		b.ring.rotation = Vector3(0.35, 0, 0.2)
		n.add_child(b.ring)
	_riss_zeigen(b)
	return n

static func _haut(art: String, stufe: int, zufall: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = SternPlatzhalter.kugelnetz(stufe)
	m.material_override = SternPlatzhalter.hautstoff(art)
	m.set_instance_shader_parameter("zufall", zufall)
	return m

func _riss_zeigen(b: Planet) -> void:
	for m in b.haut:
		m.set_instance_shader_parameter("riss", b.arbeit)
		m.set_instance_shader_parameter("gluht", b.glut)
		m.set_instance_shader_parameter("gross", groesse(b))

func groesse(b: Brocken.Berg) -> float:
	var q := b as Planet
	if q.g_rest != q.rest:
		q.g_rest = q.rest
		q.g = q.radius * pow(clampf(q.rest / voll, 0.14, 1.0), 0.33)
	return q.g

# ---------- Suchnetz: Welche Planeten sind hier in der Nähe? ----------

const ZELLE_M := 6.0
const RESERVE_M := 2.6                # so viel weiter als der Planet selbst reicht sein Eintrag
var _netz: Dictionary = {}

func _eintragen(b: Planet, k: int) -> void:
	for c in b.zellen:
		(_netz[c] as PackedInt32Array).erase(k)
	b.zellen.clear()
	if not b.frei:
		b.im_netz = Vector3.INF
		return
	b.im_netz = ort_von(b)
	var r := Vector3.ONE * (b.radius + RESERVE_M)
	var a := Vector3i(((b.im_netz - r) / ZELLE_M).floor())
	var z := Vector3i(((b.im_netz + r) / ZELLE_M).floor())
	for x in range(a.x, z.x + 1):
		for y in range(a.y, z.y + 1):
			for q in range(a.z, z.z + 1):
				var c := Vector3i(x, y, q)
				if not _netz.has(c):
					_netz[c] = PackedInt32Array()
				_netz[c].append(k)
				b.zellen.append(c)

func _netz_pflegen(b: Planet, k: int) -> void:
	if b.frei and (b.im_netz == Vector3.INF or b.im_netz.distance_squared_to(ort_von(b)) > 0.36) or not b.frei and b.im_netz != Vector3.INF:
		_eintragen(b, k)

## Alle, die diesem auf weniger als zwei Meter nahe sein können
func nachbarn(k: int) -> PackedInt32Array:
	var aus := PackedInt32Array()
	for c in planet(k).zellen:
		for j in _netz[c]:
			if j != k and j not in aus:
				aus.append(j)
	return aus

func _soll(b: Brocken.Berg) -> float:
	return b.y

func _stellen(b: Brocken.Berg) -> void:
	b.bild.visible = b.frei
	if b.frei:
		b.bild.position = ort_von(b) + b.neig.x * 0.3
		b.bild.basis = b.bild.basis.orthonormalized().scaled(Vector3.ONE * groesse(b))

static func ort_von(b: Brocken.Berg) -> Vector3:
	return Vector3(b.x, b.y, b.z)

func planet(k: int) -> Planet:
	return liste[k] as Planet

func setzen(b: Planet, o: Vector3) -> void:
	b.x = o.x
	b.y = o.y
	b.z = o.z

# ---------- Bewegung ----------

func _process(dt: float) -> void:
	_uhr += dt
	var gast := Netz.verbunden and not Spiel.bin_gastgeber()
	if not haelt_an and not gast:
		_rechnen(minf(dt, 0.05))
	for k in liste.size():
		var b := planet(k)
		if b.kern_uhr >= 0.0:
			_kern_glueht(b, k, dt)
		if b.frei or b.im_netz != Vector3.INF:
			_netz_pflegen(b, k)
		if not b.frei:
			continue
		if gast and b.wach:
			b.ziel_ort += b.tempo * dt
			setzen(b, ort_von(b).lerp(b.ziel_ort, 1.0 - exp(-dt * 12.0)))
		b.stampft = move_toward(b.stampft, 0.0, dt * 0.25)
		if not haelt_an:
			b.bild.basis = Basis(b.achse, (b.dreht + signf(b.dreht) * (b.stampft + b.tempo.length() * 0.04)) * dt) * b.bild.basis
		b.zug_uhr -= dt
		var war := b.glut
		b.glut = move_toward(b.glut, 1.0 if b.zug_uhr > 0.0 else 0.0, dt * 1.5)
		b.neig.ziel = Vector3(sin(_uhr * 41.0), sin(_uhr * 33.0), cos(_uhr * 37.0)) * 0.03 if b.zug_uhr > 0.0 and not b.beruehrt.is_empty() else Vector3.ZERO
		if b.zug_uhr > 0.0 or b.neig.v.length_squared() + b.neig.x.length_squared() > 0.00001:
			b.neig.schritt(dt)
		if absf(war - b.glut) > 0.0001:
			_riss_zeigen(b)
		_stellen(b)
	_beruehrungen()
	_schalen_oeffnen(dt)
	_reiben()

## Nur beim Gastgeber
func _rechnen(dt: float) -> void:
	var wache: Array[int] = []
	for k in liste.size():
		var b := planet(k)
		if b.frei and (b.wach or not b.halter.is_empty()):
			wache.append(k)
	if wache.size() > BEWEGT: # die langsamsten schlafen ein
		wache.sort_custom(func(a: int, c: int) -> bool: return _wichtig(planet(a)) > _wichtig(planet(c)))
		for q in range(BEWEGT, wache.size()):
			planet(wache[q]).tempo *= exp(-dt * 4.0)
	for k in wache:
		_bewegen(planet(k), k, dt)
	for k in wache:
		_stossen_lassen(k)
	_abgleich += dt
	if Netz.verbunden and _abgleich >= TAKT_S:
		_abgleich = 0.0
		_verschicken(wache)

func _wichtig(b: Planet) -> float:
	return b.tempo.length() + (1000.0 if not b.halter.is_empty() or b.parade >= 0 else 0.0)

func _bewegen(b: Planet, _k: int, dt: float) -> void:
	var o := ort_von(b)
	var g := groesse(b)
	b.fliegt = maxf(0.0, b.fliegt - dt)
	if b.parade >= 0:
		setzen(b, o + b.tempo * dt)
		return
	if not b.halter.is_empty():
		for wer in b.halter:
			_am_seil(b, o, g, wer, dt)
	var bremst := REIBUNG if b.halter.is_empty() else 0.5
	if b.fliegt > 0.0:
		bremst = 0.02
	b.tempo = (b.tempo * exp(-bremst * dt)).limit_length(SCHNELL)
	o += b.tempo * dt
	var weg := o - Gelaende.ALL_MITTE
	var frei := MUEHLE_R + g # die Mühle: Die Milben schieben ihn sanft weg
	if weg.length() < frei:
		var n := weg.normalized() if weg.length() > 0.1 else Vector3.UP
		b.tempo += n * (frei - weg.length()) * 6.0 * dt
		b.tempo -= n * minf(0.0, b.tempo.dot(n)) * minf(1.0, 5.0 * dt)
	var rand := Sternstaub.rand_prall(weg, b.tempo, Gelaende.ALL_R - 1.0 - g)
	if rand[1] != b.tempo:
		welt.schichtwelt.sterne.schimmern(o, b.tempo.length())
	setzen(b, rand[0] + Gelaende.ALL_MITTE)
	b.tempo = rand[1]
	b.wach = b.tempo.length() > STILL or not b.halter.is_empty()
	if not b.wach:
		b.tempo = Vector3.ZERO

func _am_seil(b: Planet, o: Vector3, g: float, wer: int, dt: float) -> void:
	var s: Spieler = welt.spieler.get(wer)
	if s == null or not s.im_nabel():
		return
	var z := Sternstaub.zahlen(Spiel.bal)
	var hand := s.auge() - s.oben.y * 0.5
	if b.platz >= 0: # Umlaufbahn
		var r := float(z["umlaufbahn"]["radius_m"]) + maxf(0.0, g - 3.0) * 0.5
		var w := _uhr * 1.05 + TAU * b.platz / float(z["umlaufbahn"]["planeten"])
		var quer := Vector3(cos(w), 0.28 * sin(w + 0.6), sin(w)).normalized()
		var soll := hand + quer * r
		var lauf := Vector3(-sin(w), 0.28 * cos(w + 0.6), cos(w)) * r * 1.05 + s.tempo
		b.tempo = b.tempo.lerp(lauf + (soll - o).limit_length(9.0) * 2.2, 1.0 - exp(-dt * 2.6))
		return
	if b.wirbelt > 0.0: # die Schleuder dreht auf
		var seite := (o - hand)
		var fl := seite - Vector3.UP * seite.y
		if fl.length() < 0.5:
			fl = s.blick()
		var rr := lerpf(5.0, 8.0, b.wirbelt) + g
		var bahn := fl.normalized().rotated(Vector3.UP, 0.35)
		var tt := Vector3.UP.cross(fl.normalized()) * lerpf(4.0, 19.0, b.wirbelt)
		b.tempo = b.tempo.lerp(tt + s.tempo + (hand + bahn * rr - o).limit_length(6.0) * 2.0, 1.0 - exp(-dt * 3.2))
		return
	b.tempo += Sternstaub.seilzug(o, b.tempo, hand, s.tempo, float(z["lasso"]["seil_m"]) * (0.45 if s.lasso_zieht else 1.0) + g) * dt
	b.tempo -= (b.tempo - s.tempo) * minf(1.0, 0.25 * dt)

## Stoß mit jedem anderen. Ruhende wachen dabei auf.
func _stossen_lassen(k: int) -> void:
	var a := planet(k)
	if not a.frei or a.parade >= 0:
		return
	var ga := groesse(a)
	var oa := ort_von(a)
	for j in nachbarn(k):
		var c := planet(j)
		if not c.frei or c.parade >= 0:
			continue
		var oc := ort_von(c)
		var gc := groesse(c)
		var eng := ga + gc
		var d := oa.distance_to(oc)
		if d > eng + NAH_M:
			continue
		var n := (oc - oa) / maxf(d, 0.01)
		if d < eng:
			var ma := ga * ga * ga * (4.0 if not a.halter.is_empty() else 1.0)
			var mc := gc * gc * gc * (4.0 if not c.halter.is_empty() else 1.0)
			var wucht := (a.tempo - c.tempo).dot(n)
			if wucht > 0.0:
				var neu := Sternstaub.stoss(oa, a.tempo, ma, oc, c.tempo, mc)
				if a.halter.is_empty() and c.halter.is_empty():
					a.tempo = neu[0]
					c.tempo = neu[1]
				else: # am Seil reiben sie aneinander, statt abzuprallen
					var mitte := (a.tempo * ma + c.tempo * mc) / (ma + mc)
					a.tempo = a.tempo.lerp(mitte, 0.5) if not a.halter.is_empty() else neu[0].lerp(mitte, 0.7)
					c.tempo = c.tempo.lerp(mitte, 0.5) if not c.halter.is_empty() else neu[1].lerp(mitte, 0.7)
				if wucht > 2.0 or a.fliegt > 0.0 or c.fliegt > 0.0:
					var werfer := a.werfer if a.fliegt > 0.0 else c.werfer if c.fliegt > 0.0 else 0
					welt.schichtwelt.sterne.stoss_melden(k, j, oa + n * ga, wucht, werfer)
					a.fliegt = 0.0
					c.fliegt = 0.0
			var raus := (eng - d) * 0.5
			setzen(a, oa - n * raus)
			setzen(c, oc + n * raus)
			oa = ort_von(a)
			c.wach = true
		elif not a.halter.is_empty() and c.halter.is_empty(): # das Gestoßene bleibt ein wenig hängen, damit beide weiterreiben
			c.tempo = c.tempo.lerp(a.tempo - n * 0.5, 0.02)
			c.wach = true

var _pruef := 0

## Wer berührt wen? Reihum, nur am Abstand, darum bei allen gleich.
func _beruehrungen() -> void:
	for q in 6: # die bewegten oft, die ruhenden selten
		for w in 20:
			_pruef = (_pruef + 1) % maxi(1, liste.size())
			if planet(_pruef).wach or w == 19:
				break
		beruehrt_pruefen(_pruef)

func beruehrt_pruefen(k: int) -> void:
	var a := planet(k)
	for j: int in a.beruehrt.keys():
		if a.beruehrt[j] < _uhr or not liste[j].frei:
			a.beruehrt.erase(j)
	if not a.frei:
		a.beruehrt.clear()
		return
	for j in nachbarn(k):
		if liste[j].frei and ort_von(a).distance_to(ort_von(liste[j])) < groesse(a) + groesse(liste[j]) + NAH_M:
			a.beruehrt[j] = _uhr + HAFTET_S
			planet(j).beruehrt[k] = _uhr + HAFTET_S

func beruehrte(k: int) -> PackedInt32Array:
	beruehrt_pruefen(k)
	return PackedInt32Array(planet(k).beruehrt.keys())

## Der Stein singt, solange etwas reibt
func _reiben() -> void:
	var ich := welt.ich
	var laut := 0.0
	if ich and ich.im_nabel():
		for k in liste.size():
			var b := planet(k)
			if b.frei and b.zug_uhr > 0.0 and not b.beruehrt.is_empty():
				laut = maxf(laut, 1.0 - smoothstep(8.0, 34.0, ort_von(b).distance_to(ich.ort)))
	_reibt = move_toward(_reibt, laut, get_process_delta_time() * 2.0)
	Klang.schleife("planet_reibt", 0.6 * _reibt)

func _verschicken(wache: Array[int]) -> void:
	var a := PackedFloat32Array()
	for k in wache:
		var b := planet(k)
		a.append_array([k, b.x, b.y, b.z, b.tempo.x, b.tempo.y, b.tempo.z, b.wirbelt, b.platz])
	welt.schichtwelt.sterne.lagen_setzen.rpc(a)

func lagen_setzen(a: PackedFloat32Array) -> void:
	for b: Planet in liste:
		b.wach = false
	for q in range(0, a.size() - 8, 9):
		var k := int(a[q])
		if k < 0 or k >= liste.size():
			continue
		var b := planet(k)
		b.wach = true
		b.ziel_ort = Vector3(a[q + 1], a[q + 2], a[q + 3])
		b.tempo = Vector3(a[q + 4], a[q + 5], a[q + 6])
		b.wirbelt = a[q + 7]
		b.platz = int(a[q + 8])

# ---------- Am Seil ----------

func gehalten_von(wer: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	for k in liste.size():
		if liste[k].frei and wer in planet(k).halter:
			l.append(k)
	return l

func festhalten(k: int, wer: int, umlauf: bool) -> void:
	var b := planet(k)
	if not b.frei or wer in b.halter:
		return
	b.halter.append(wer)
	b.wach = true
	b.fliegt = 0.0
	b.platz = -1
	if umlauf and b.halter.size() == 1:
		var frei := [0, 1, 2]
		for j in gehalten_von(wer):
			frei.erase(planet(j).platz)
		b.platz = frei[0] if not frei.is_empty() else 0

func loslassen(k: int, wer: int, wurf := Vector3.ZERO) -> void:
	var b := planet(k)
	var i := b.halter.find(wer)
	if i < 0:
		return
	b.halter.remove_at(i)
	b.platz = -1
	b.wirbelt = 0.0
	if wurf != Vector3.ZERO:
		b.tempo = wurf
		b.fliegt = 3.5
		b.werfer = wer

func naechster(o: Vector3, ausser := -1) -> int:
	var best := INF
	var aus := -1
	for k in liste.size():
		if liste[k].frei and k != ausser:
			var d := ort_von(liste[k]).distance_to(o) - groesse(liste[k])
			if d < best:
				best = d
				aus = k
	return aus

func abstand(k: int, o: Vector3) -> float:
	return ort_von(liste[k]).distance_to(o) - groesse(liste[k])

func alle_orte() -> PackedVector3Array:
	var l := PackedVector3Array()
	for b in liste:
		l.append(ort_von(b) if b.frei else Vector3(0, 1e6, 0))
	return l

func im_blick(auge: Vector3, blick: Vector3, weite: float) -> int:
	var bestes := -1
	var beste := INF
	for k in liste.size():
		if not liste[k].frei:
			continue
		var d := ort_von(liste[k]) - auge
		var g := groesse(liste[k])
		var l := d.length() - g
		if l > weite:
			continue
		var quer := (d - blick * d.dot(blick)).length()
		var note := maxf(l, 0.0) * 0.5 + maxf(0.0, quer - g) * 4.0
		if (d.dot(blick) > 0.0 and quer < g + 0.6 + 0.08 * d.length() or l < 0.3) and note < beste:
			beste = note
			bestes = k
	return bestes

# ---------- Lösen ----------

func fehlt(k: int) -> float:
	return (1.0 - liste[k].arbeit) * voll * Spiel.bal.flocke(thema.nr) * haerte if liste[k].rest > 0.0 else 0.0

func uebrig() -> int:
	var n := 0
	for b in liste:
		n += int(b.frei)
	return n

func schluckbar(_k: int) -> bool:
	return false

func arbeiten(k: int, geleistet: float, _kraft_je_s: float, von: Vector3) -> void:
	var b := planet(k)
	if b.rest <= 0.0 or geleistet <= 0.0 or b.parade >= 0:
		return
	var vorher := int(b.arbeit * 20.0)
	b.arbeit = minf(1.0, b.arbeit + geleistet / (voll * Spiel.bal.flocke(thema.nr) * haerte))
	if b.arbeit > 1.0 - 1e-7:
		b.arbeit = 1.0
	_riss_zeigen(b)
	if int(b.arbeit * 20.0) != vorher and Netz.verbunden:
		welt.schichtwelt.riss_melden.rpc(k, b.arbeit)
	var soll := voll * (1.0 - Sternstaub.geloest(b.arbeit))
	if b.rest - soll > 0.5 or b.arbeit >= 1.0:
		welt.schichtwelt.schub_senden(k, b.rest - soll, b.arbeit >= 1.0, von)

func zieht_an(k: int, _von: Vector3) -> void:
	liste[k].zug_uhr = 0.6

## Bei allen: Eine Schale löst sich und geht auf wie eine Blüte in Zeitlupe.
func schub(k: int, flocken: float, letzter: bool, _von: Vector3, basis: int, teile: int) -> void:
	var b := planet(k)
	var g := groesse(b)
	b.rest = 0.0 if letzter else maxf(0.0, b.rest - flocken)
	b.schuebe += 1
	b.frei = b.rest > 0.0
	var o := ort_von(b)
	var z := RandomNumberGenerator.new()
	z.seed = k * 977 + b.schuebe
	var menge := flocken * Spiel.bal.flocke(thema.nr)
	var wert := float(Spiel.bal.schicht(thema.nr)["wert"])
	var ton := Color(str(SternPlatzhalter.HAEUTE[Sternstaub.SORTEN[b.sorte_nr]]["ton"]))
	for q in teile:
		var h := 1.0 - 2.0 * (q + 0.5) / teile # gleichmäßig ringsum
		var a := q * 2.399 + z.randf() * 0.5
		var hin := Vector3(sqrt(1.0 - h * h) * cos(a), h, sqrt(1.0 - h * h) * sin(a))
		welt.fusselfeld.anlegen(o + hin * g * 0.95, hin * z.randf_range(3.0, 7.5) + b.tempo * 0.3, menge / teile, menge / teile * wert, ton.lerp(thema.farbe(z), 0.35), Tank.art_fuer(5 if q % 3 == 0 else 0, thema.nr), basis + q)
	_schale_loesen(b, g)
	Klang.spiele("planet_schub_%d" % clampi(b.schuebe - 1, 0, 3), o)
	Klang.spiele("planet_klingt_%d" % b.sorte_nr, o, 1.0, 0.8)
	welt.ich.wackeln((0.6 if letzter else 0.25) * clampf(1.0 - welt.ich.ort.distance_to(o) / 26.0, 0.0, 1.0))
	if letzter:
		b.kern_uhr = 0.0
		b.halter.clear()
		b.platz = -1
		b.beruehrt.clear()
		Klang.spiele("planet_bricht", o)
		_kern_zeigen(b, k, o)
		zerfallen.emit(k, o)
	else:
		_riss_zeigen(b)
	_stellen(b)

func _schale_loesen(b: Planet, g: float) -> void:
	if _schalen.size() >= 5:
		(_schalen.pop_front()[0] as Node3D).queue_free()
	var m := _haut(Sternstaub.SORTEN[b.sorte_nr], 4, float(b.haut[0].get_instance_shader_parameter("zufall")))
	m.set_instance_shader_parameter("riss", 1.0)
	m.set_instance_shader_parameter("gross", g)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = Transform3D(b.bild.basis.orthonormalized().scaled(Vector3.ONE * g), ort_von(b))
	add_child(m)
	_schalen.append([m, 0.0, g, b.dreht, b.achse])

func _schalen_oeffnen(dt: float) -> void:
	for s: Array in _schalen.duplicate():
		s[1] += dt / SCHALE_S
		var m: MeshInstance3D = s[0]
		var t: float = s[1]
		if t >= 1.0:
			m.queue_free()
			_schalen.erase(s)
			continue
		m.basis = (Basis(s[4], s[3] * dt) * m.basis).orthonormalized().scaled(Vector3.ONE * s[2] * (1.0 + 0.75 * (1.0 - pow(1.0 - t, 2.2))))
		m.set_instance_shader_parameter("aufgeloest", 0.12 + 0.88 * t)

func _kern_zeigen(b: Planet, k: int, o: Vector3) -> void:
	for m in b.haut:
		m.queue_free()
	b.haut.clear()
	if b.ring:
		b.ring.queue_free()
		b.ring = null
	b.bild.queue_free()
	var kern := MeshInstance3D.new()
	kern.mesh = SternPlatzhalter.kugelnetz(3)
	kern.material_override = SternPlatzhalter.leuchtstoff(Color(str(SternPlatzhalter.KERNFARBEN[b.sorte_nr % 6])), 1.5)
	kern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(kern)
	kern.position = o
	kern.scale = Vector3.ONE * 0.45
	b.bild = kern
	b.kern_uhr = 0.0
	b.glut = float(k)

## Der Kern glüht noch einen Moment weiter, dann geht er mit einem leisen "tick" aus.
func _kern_glueht(b: Planet, _k: int, dt: float) -> void:
	var war := b.kern_uhr
	b.kern_uhr += dt
	var kern := b.bild as MeshInstance3D
	if kern == null:
		return
	kern.visible = true
	kern.scale = Vector3.ONE * 0.45 * (1.0 + 0.06 * sin(b.kern_uhr * 9.0)) * (1.0 - smoothstep(KERN_S - 0.1, KERN_S, b.kern_uhr))
	if war < KERN_S and b.kern_uhr >= KERN_S:
		Klang.spiele("planet_kern_aus", kern.position)
		kern.queue_free()
		b.bild = Node3D.new()
		add_child(b.bild)
		b.kern_uhr = -1.0

# ---------- Im Weg ----------

## Jeder Planet ist eine Kugel, an der man abgleitet.
func hindernis_weg(p: Vector3, r: float) -> Vector3:
	if p.y > Gelaende.ALL_AB:
		return p
	for b in liste:
		if b.frei:
			var d := p + Vector3.UP * 0.9 - ort_von(b)
			var eng := groesse(b) + r + 0.5
			if d.length_squared() < eng * eng:
				p += d.normalized() * (eng - d.length()) if d.length() > 0.01 else Vector3.UP * eng
	return p

func im_weg(p: Vector3, r: float) -> bool:
	return trifft(p, r)

func trifft(p: Vector3, r := 0.0) -> bool:
	for b in liste:
		if b.frei and p.distance_squared_to(ort_von(b)) < pow(groesse(b) + r, 2.0):
			return true
	return false

## Loses steckt nie in einem Planeten.
func schieben(p: Vector3, r: float) -> Vector3:
	var z: Variant = _netz.get(Vector3i((p / ZELLE_M).floor()))
	if z == null:
		return p
	for k: int in z:
		var b := liste[k]
		if b.frei:
			var eng := groesse(b) * 1.04 + r
			var d := p - ort_von(b)
			if d.length_squared() < eng * eng and d.length_squared() > 0.001:
				p = ort_von(b) + d.normalized() * eng
	return p

func standhoehe(_x: float, _z: float, h: float) -> float:
	return h

func frei_halten(_x: float, _z: float) -> bool:
	return false

func auspacken(l: Array, h: Array) -> void:
	for k in mini(l.size(), liste.size()):
		var b := planet(k)
		var war := b.frei
		b.rest = float(l[k][0])
		b.arbeit = float(l[k][1])
		b.schuebe = int(l[k][2])
		b.frei = b.rest > 0.0
		if war or b.frei:
			setzen(b, Vector3(l[k][3], l[k][4], l[k][5]))
			b.ziel_ort = ort_von(b)
			b.halter = PackedInt32Array((h[k] as Array).slice(0, -1))
			b.platz = int(h[k][-1])
			_riss_zeigen(b)
			_stellen(b)

func packen() -> Array:
	var a := []
	for b in liste:
		a.append([snappedf(b.rest, 0.01), snappedf(b.arbeit, 0.0001), b.schuebe, snappedf(b.x, 0.1), snappedf(b.y, 0.1), snappedf(b.z, 0.1)])
	return a

## Parade: Diese werden zu den sieben, alle übrigen treiben an den Rand.
func beiseite(weg: PackedInt32Array) -> void:
	for k in liste.size():
		var b := planet(k)
		b.halter.clear()
		b.platz = -1
		b.wirbelt = 0.0
		if k in weg:
			b.frei = false
			b.rest = 0.0
			b.bild.visible = false
		elif b.frei:
			var hin := ort_von(b) - Gelaende.ALL_MITTE
			var frei := hin - Parade.achse() * hin.dot(Parade.achse())
			b.tempo = (hin.normalized() + (frei - Parade.quer() * 21.0).normalized()).normalized() * 7.0
			b.wach = true

func geworfen() -> int:
	var n := 0
	for b: Planet in liste:
		n += int(b.fliegt > 0.0)
	return n
