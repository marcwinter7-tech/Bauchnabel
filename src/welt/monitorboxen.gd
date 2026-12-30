class_name Monitorboxen
extends Node3D
## Rückkopplung: Jeder stellt zwei Monitorboxen hin. Sehen sich zwei, schaukelt sich nach einem Treffer der Ton dazwischen auf, und
## die Kraft des Schützen arbeitet dort 20 s weiter, solange er nicht selbst schießt. Boxen verschiedener Spieler zählen auch als Paar.

const TAKT_S := 0.25
const BREIT := 1.6                    # so nah an der Linie wird ein Turm getroffen
const PUNKTE := 28

class Box:
	var id := 0
	var wer := 1
	var ort := Vector3.ZERO
	var gier := 0.0
	var bild: Node3D
	var uhr := 0.0

var welt: Welt
var welle: Druckwelle
var liste: Array[Box] = []
var laeuft_noch := 0.0                # so lange arbeitet es zwischen dem Paar noch
var paar: Array[Box] = []
var _wer := 1
var _pause := 0.0                     # der Schütze schießt gerade selbst
var _uhr := 0.0
var _zaehler := 0
var _flirren: MeshInstance3D
var _punkte := MultiMesh.new()

func _ready() -> void:
	welle.geschossen.connect(func(wer: int, _o: Vector3, _h: Vector3, _l: float) -> void:
		if wer == _wer:
			_pause = Klang.takt.schlag_s() * 4.5 if Klang.takt.laeuft() else 2.0)
	_flirren = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.subdivide_width = 24
	q.subdivide_depth = 4
	_flirren.mesh = q
	_flirren.material_override = stoff()
	_flirren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flirren.visible = false
	add_child(_flirren)
	_punkte.transform_format = MultiMesh.TRANSFORM_3D
	var k := SphereMesh.new()
	k.radius = 0.05
	k.height = 0.1
	k.radial_segments = 8
	k.rings = 4
	_punkte.mesh = k
	_punkte.instance_count = PUNKTE
	_punkte.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _punkte
	mi.material_override = Look.stoff("Messing")
	mi.custom_aabb = AABB(Vector3(-20, -140, -20), Vector3(40, 160, 40))
	add_child(mi)

static func stoff() -> ShaderMaterial:
	if not Look._mat.has("flirren"):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/welt/flirren.gdshader")
		m.set_shader_parameter("rausch", load("res://assets/texturen/rausch3d.res"))
		Look._mat["flirren"] = m
	return Look._mat["flirren"]

# ---------- Hinstellen ----------

func hinstellen(s: Spieler) -> void:
	var hin := (s.blick() * Vector3(1, 0, 1)).normalized()
	var o := s.ort + hin * 1.8
	o = welt.hindernisse_weg(o, 0.5, false, s.ort, 0.5)
	o.y = welt.standhoehe(o.x, o.z)
	if absf(o.y - s.ort.y) > 2.5:
		Klang.spiele_flach("ui_nein")
		return
	# sie schaut zur anderen Box, sonst dorthin, wohin man selbst schaut
	var ziel := o + hin * 6.0
	for b in liste:
		if b.wer == s.id and b.ort.distance_to(o) > 1.5 and b.ort.distance_to(o) <= _weit():
			ziel = b.ort
	_stellen.rpc(o, atan2(ziel.x - o.x, ziel.z - o.z))

func _weit() -> float:
	return float(Boxengraben.zahlen(Spiel.bal)["rueckkopplung"]["abstand_hoechstens_m"])

@rpc("any_peer", "call_local", "reliable")
func _stellen(o: Vector3, gier: float) -> void:
	if not o.is_finite() or not is_finite(gier) or not Spiel.frei("rueckkopplung"):
		return
	var wer := welt._absender()
	var eigene := liste.filter(func(b: Box) -> bool: return b.wer == wer)
	var b: Box
	if eigene.size() >= int(Boxengraben.zahlen(Spiel.bal)["rueckkopplung"]["boxen_je_spieler"]):
		b = eigene[0] # die ältere zieht um
		liste.erase(b)
		liste.append(b)
	else:
		b = _neu(wer)
	b.ort = o
	b.gier = gier
	b.uhr = 0.0
	for a in eigene: # die andere dreht sich zu ihr hin
		if a != b and a.ort.distance_to(o) <= _weit():
			a.gier = atan2(o.x - a.ort.x, o.z - a.ort.z)
	Klang.spiele("box_spielt_an", o, 1.3, 0.5)
	laeuft_noch = 0.0

func _neu(wer: int) -> Box:
	var b := Box.new()
	_zaehler += 1
	b.id = _zaehler
	b.wer = wer
	b.bild = RockoPlatzhalter.modell("monitorbox")
	add_child(b.bild)
	liste.append(b)
	return b

## Das nächste Paar zu diesem Ort, das sich sieht: höchstens 14 m auseinander
func paar_bei(o: Vector3) -> Array[Box]:
	var best: Array[Box] = []
	var beste := INF
	for i in liste.size():
		for j in range(i + 1, liste.size()):
			var l := liste[i].ort.distance_to(liste[j].ort)
			if l <= _weit() and l > 1.5:
				var d := minf(liste[i].ort.distance_to(o), liste[j].ort.distance_to(o))
				if d < beste:
					beste = d
					best = [liste[i], liste[j]]
	return best

## Nur beim Gastgeber: Hat die Welle eine der beiden erwischt, geht es los.
func angeschossen(o: Vector3, hin: Vector3, wer: int) -> void:
	var p := paar_bei(o + hin * 5.0)
	if not p.is_empty() and p.any(func(b: Box) -> bool: return Boxengraben.im_kegel(Spiel.bal, o, hin, b.ort, 0.4)):
		_los.rpc(p[0].ort, p[1].ort, wer)

@rpc("authority", "call_local", "reliable")
func _los(a: Vector3, b: Vector3, wer: int) -> void:
	paar.clear()
	for q: Vector3 in [a, b]:
		for x in liste:
			if x.ort.distance_to(q) < 0.1 and not paar.has(x):
				paar.append(x)
				break
	if paar.size() < 2:
		return
	if laeuft_noch <= 0.0:
		_uhr = 0.0
	laeuft_noch = float(Boxengraben.zahlen(Spiel.bal)["rueckkopplung"]["laeuft_nach_s"])
	_wer = wer

# ---------- Jedes Bild ----------

func _process(dt: float) -> void:
	for b in liste:
		b.uhr += dt
		var da := smoothstep(0.0, 0.3, b.uhr)
		var bebt := 0.02 * sin(b.uhr * 90.0) if laeuft_noch > 0.0 and paar.has(b) else 0.0
		b.bild.transform = Transform3D(Basis(Vector3.UP, b.gier).scaled(Vector3.ONE * maxf(0.05, da * (1.0 + 0.2 * sin(da * PI)))), Vector3(b.ort.x + bebt, maxf(b.ort.y, welt.gelaende.hoehe(b.ort.x, b.ort.z) - 0.1) + welt.gelaende.versatz(b.ort.x, b.ort.z), b.ort.z))
	_pause = maxf(0.0, _pause - dt)
	laeuft_noch = maxf(0.0, laeuft_noch - dt)
	if laeuft_noch > 0.0 and (paar.size() < 2 or not liste.has(paar[0]) or not liste.has(paar[1])):
		laeuft_noch = 0.0
	_zeigen(dt)
	_linie()
	if laeuft_noch <= 0.0 or not Spiel.bin_gastgeber():
		return
	_uhr += dt
	if _uhr >= TAKT_S:
		_uhr -= TAKT_S
		if _pause <= 0.0:
			_arbeiten(TAKT_S)

func _arbeiten(s: float) -> void:
	var a := paar[0].ort
	var b := paar[1].ort
	var br := welt.schichtwelt.brocken
	var trifft := PackedInt32Array()
	var reihe: Array[Vector2] = []
	for k in br.liste.size():
		if br.liste[k].frei:
			var p := Vector2(br.liste[k].x, br.liste[k].z)
			var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z)))
			if d < BREIT + br.liste[k].radius:
				trifft.append(k)
			else:
				reihe.append(Vector2(d, k))
	welle.verteilen(trifft, reihe, Druckwelle.kraft_von(_wer) * s, (a + b) * 0.5, _wer)

func _zeigen(_dt: float) -> void:
	var an := laeuft_noch > 0.0
	_flirren.visible = an
	if not an:
		Klang.schleife("rueckkopplung", 0.0)
		return
	var a := paar[0].bild.position + Vector3.UP * 0.6
	var b := paar[1].bild.position + Vector3.UP * 0.6
	var mitte := (a + b) * 0.5
	var weg := b - a
	var auge := welt.ich.auge() - mitte
	var x := weg.normalized()
	var z := (auge - x * auge.dot(x)).normalized()
	_flirren.global_transform = Transform3D(Basis(x * weg.length(), z.cross(x) * 1.9, z), mitte)
	var steigt := 1.0 - laeuft_noch / float(Boxengraben.zahlen(Spiel.bal)["rueckkopplung"]["laeuft_nach_s"])
	_flirren.set_instance_shader_parameter("staerke", smoothstep(0.0, 0.08, steigt) * smoothstep(1.0, 0.94, steigt) * (0.35 if _pause > 0.0 else 1.0))
	_flirren.set_instance_shader_parameter("lang", weg.length())
	var d := Geometry3D.get_closest_point_to_segment(welt.ich.auge(), a, b).distance_to(welt.ich.auge())
	Klang.schleife("rueckkopplung", clampf(1.0 - d / 22.0, 0.0, 1.0) * 0.55, 0.85 + 0.3 * steigt)

## Steht nur eine da, zeigt eine gepunktete Linie, bis wohin die zweite kommen darf.
func _linie() -> void:
	var n := 0
	if Basskanone.in_der_hand(welt.ich):
		var eigene := liste.filter(func(b: Box) -> bool: return b.wer == welt.ich.id)
		if not eigene.is_empty() and paar_bei(welt.ich.ort).is_empty():
			var b: Box = eigene[0]
			for k in PUNKTE:
				var p := b.ort + Vector3(sin(b.gier), 0, cos(b.gier)) * (0.8 + k * (_weit() - 0.8) / PUNKTE)
				if Vector2(p.x, p.z).length() > 17.0:
					break
				p.y = welt.gelaende.hoehe(p.x, p.z) + 0.25 + welt.gelaende.versatz(p.x, p.z)
				_punkte.set_instance_transform(n, Transform3D(Basis(), p))
				n += 1
	_punkte.visible_instance_count = n

func hindernis_weg(p: Vector3, r: float) -> Vector3:
	for b in liste:
		if absf(p.y - b.ort.y) < 0.8:
			p = welt._raus(p, b.ort.x, b.ort.z, 0.45 + r)
	return p

# ---------- Speichern, Dazukommen, Weggehen ----------

func packen() -> Array:
	var l := []
	for b in liste:
		if b.wer == 1:
			l.append([snappedf(b.ort.x, 0.01), snappedf(b.ort.y, 0.01), snappedf(b.ort.z, 0.01), snappedf(b.gier, 0.01)])
	return l

func auspacken(l: Array) -> void:
	for a: Array in l:
		var b := _neu(1)
		b.ort = Vector3(a[0], a[1], a[2])
		b.gier = a[3]

func welt_packen() -> Array:
	return liste.map(func(b: Box) -> Array: return [b.wer, b.ort, b.gier])

func welt_auspacken(l: Array) -> void:
	for b in liste:
		b.bild.queue_free()
	liste.clear()
	for a: Array in l:
		var b := _neu(a[0])
		b.ort = a[1]
		b.gier = a[2]

func spieler_weg(wer: int) -> void:
	for b: Box in liste.duplicate():
		if b.wer == wer:
			b.bild.queue_free()
			liste.erase(b)
