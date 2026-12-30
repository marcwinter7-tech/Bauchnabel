class_name Schleimrutsche
extends Node3D
## Umschalt+T zieht eine Rutsche aus grünem Schleim vom Standort zum Blickpunkt, höchstens drei zugleich.
## Spieler sausen darauf, lose Teile auch. Endet sie am Trichter, landet alles darin.

const BREIT := 0.62                    # halbe Breite der Rinne
const RAND := 0.42                     # so hoch ist ihr Rand
const FREI := 0.34                     # so weit schwebt sie über dem Boden
const NAHE_TRICHTER := 3.4             # Blick so nah am Trichter: sie endet genau darüber
const WAECHST_S := 0.7
const TEMPO := Vector2(7.0, 17.0)      # am Anfang mindestens, höchstens
const GREIFT := 1.15                   # so nah muss Loses sein
const TAKT_S := 0.1

class Rutsche:
	var von := Vector3.ZERO
	var bis := Vector3.ZERO
	var bahn := Curve3D.new()
	var netz: MeshInstance3D
	var alter := 0.0
	var zittert := 0.0

var welt: Welt
var liste: Array[Rutsche] = []
var _fahrt: Array = []                 # eigener Spieler: [Rutsche, Meter, Tempo]
var _pause := 0.0                      # eben abgesprungen
var _takt := 0.0

func zahlen() -> Dictionary:
	return Kaugummi.zahlen(Spiel.bal)["schleimrutsche"]

func aufbauen(w: Welt, orte: Array) -> void:
	welt = w
	for o: Array in orte:
		if o.size() == 6:
			legen(Vector3(o[0], o[1], o[2]), Vector3(o[3], o[4], o[5]), false)

func packen() -> Array:
	var a := []
	for r in liste:
		a.append([snappedf(r.von.x, 0.01), snappedf(r.von.y, 0.01), snappedf(r.von.z, 0.01), snappedf(r.bis.x, 0.01), snappedf(r.bis.y, 0.01), snappedf(r.bis.z, 0.01)])
	return a

## Wohin schaut der Spieler? INF, wenn dort nichts ist.
func ziel(sp: Spieler) -> Vector3:
	var weit := float(zahlen()["laenge_m"])
	var auge := sp.ort + Vector3.UP * Spieler.AUGE
	var b := sp.blick()
	for t in welt.schichtwelt.trichter.liste:
		var oben := Vector3(t.x, t.y, t.z)
		var d := oben - auge
		if d.length() < weit and d.normalized().dot(b) > 0.93 and (auge + b * d.dot(b)).distance_to(oben) < NAHE_TRICHTER:
			return oben + Vector3.UP * 0.9
	var s := 2.5
	while s < weit - 1.0:
		var p := auge + b * s
		var r := Vector2(p.x, p.z).length()
		if p.y < welt.gelaende.hoehe(p.x, p.z) + 0.2 or r > Gelaende.WAND - 1.0:
			if r > Gelaende.WAND - 1.0:
				p *= Vector3((Gelaende.WAND - 1.4) / r, 1.0, (Gelaende.WAND - 1.4) / r)
			p.y = maxf(p.y, welt.gelaende.hoehe(p.x, p.z) + FREI)
			return p
		s += 0.35
	return Vector3.INF

func ziehen(sp: Spieler) -> void:
	var z := ziel(sp)
	var von := sp.ort + Vector3(sp.blick().x, 0, sp.blick().z).normalized() * 1.3
	von.y = maxf(sp.ort.y, welt.gelaende.hoehe(von.x, von.z)) + 0.55
	if z == Vector3.INF or not sp.im_nabel():
		welt.hinweis.emit("Die Schleimrutsche braucht im Nabel eine Stelle, an der sie kleben kann.")
		Klang.spiele_flach("ui_nein")
	elif von.distance_to(z) < 4.0:
		welt.hinweis.emit("Zu nah. Schau weiter weg oder auf den Trichter.")
		Klang.spiele_flach("ui_nein")
	else:
		welt.schichtwelt.rutsche_legen.rpc(von, z)

func gueltig(von: Vector3, bis: Vector3) -> bool:
	return von.is_finite() and bis.is_finite() and von.distance_to(bis) <= float(zahlen()["laenge_m"]) + 2.0 and Vector2(von.x, von.z).length() < Gelaende.WAND + 0.5 and Vector2(bis.x, bis.z).length() < Gelaende.WAND + 0.5

func legen(von: Vector3, bis: Vector3, frisch := true) -> void:
	if not gueltig(von, bis):
		return
	if liste.size() >= int(zahlen()["hoechstens"]):
		var alt: Rutsche = liste.pop_front()
		if not _fahrt.is_empty() and _fahrt[0] == alt:
			_fahrt.clear()
		var w := alt.netz.create_tween()
		w.tween_property(alt.netz, "scale:y", 0.02, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		w.tween_callback(alt.netz.queue_free)
	var r := Rutsche.new()
	r.von = von
	r.bis = bis
	_bahn(r)
	r.netz = MeshInstance3D.new()
	r.netz.mesh = _netz(r)
	var m := ShaderMaterial.new()
	m.shader = load("res://src/welt/schleim.gdshader")
	r.netz.material_override = m
	r.netz.set_instance_shader_parameter("lang", r.bahn.get_baked_length())
	add_child(r.netz)
	r.alter = 0.0 if frisch else 9.0
	liste.append(r)
	if frisch:
		Klang.spiele("faden_boing", von, 0.7)
		_pause = 0.5

## Hängt leicht durch, bleibt aber über dem Boden.
func _bahn(r: Rutsche) -> void:
	r.bahn.bake_interval = 0.25
	var n := maxi(4, roundi(r.von.distance_to(r.bis) / 1.2))
	var p := PackedVector3Array()
	for k in n + 1:
		var t := float(k) / n
		var q := r.von.lerp(r.bis, t)
		q.y -= sin(t * PI) * r.von.distance_to(r.bis) * 0.07
		q.y = maxf(q.y, welt.gelaende.hoehe(q.x, q.z) + FREI)
		p.append(q)
	for runde in 3: # Buckel glätten
		for k in range(1, n):
			p[k].y = maxf(p[k].y, (p[k - 1].y + p[k + 1].y) * 0.5)
	for k in n + 1:
		var tang := (p[mini(k + 1, n)] - p[maxi(k - 1, 0)]) * 0.17
		r.bahn.add_point(p[k], -tang, tang)

static func _quer(r: Rutsche, s: float) -> Vector3:
	var d := r.bahn.sample_baked(minf(s + 0.3, r.bahn.get_baked_length())) - r.bahn.sample_baked(maxf(s - 0.3, 0.0))
	return Vector3(d.z, 0, -d.x).normalized()

func _netz(r: Rutsche) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lang := r.bahn.get_baked_length()
	var n := maxi(8, roundi(lang / 0.3))
	# Querschnitt: außen hoch, innen Rinne, unten tropft es
	var form: Array[Vector2] = []
	for k in 9:
		var x := (k / 8.0 - 0.5) * 2.0
		form.append(Vector2(x * BREIT, RAND * x * x * x * x))
	for k in 8:
		var x := (0.5 - (k + 0.5) / 8.0) * 2.0
		form.append(Vector2(x * BREIT * 1.12, RAND * x * x * x * x - 0.13 - 0.05 * (1.0 - x * x)))
	form.append(form[0])
	for i in n + 1:
		var s := lang * i / n
		var m := r.bahn.sample_baked(s)
		var q := _quer(r, s)
		var weit := 1.0 + 0.5 * pow(1.0 - minf(s, lang - s) / (lang * 0.5), 6.0) # an beiden Enden läuft der Schleim breit
		for k in form.size():
			var f := form[k]
			var tropf := 0.0
			if k > 8 and k < form.size() - 1:
				tropf = pow(maxf(0.0, sin(s * 2.3 + k * 1.9) * sin(s * 0.9 + k * 0.7)), 3.0) * 0.55
			st.set_uv(Vector2(float(k) / (form.size() - 1), s))
			st.add_vertex(m + q * f.x * weit + Vector3.UP * (f.y - tropf))
	for i in n:
		for k in form.size() - 1:
			var a := i * form.size() + k
			var b := a + form.size()
			for e: int in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(e)
	st.generate_normals()
	return st.commit()

# ---------- Fahren ----------

func faehrt() -> bool:
	return not _fahrt.is_empty()

## Übernimmt die Bewegung des eigenen Spielers, solange er auf einer Rutsche ist.
func schritt(sp: Spieler, dt: float) -> bool:
	_pause = maxf(0.0, _pause - dt)
	if _fahrt.is_empty():
		if _pause > 0.0 or sp.tempo.y > 1.0:
			return false
		for r in liste:
			if r.alter < WAECHST_S:
				continue
			var s := r.bahn.get_closest_offset(sp.ort)
			var p := r.bahn.sample_baked(s)
			var lang := r.bahn.get_baked_length()
			if s > lang - 2.5 or Vector2(p.x - sp.ort.x, p.z - sp.ort.z).length() > BREIT + 0.25 or absf(p.y - sp.ort.y) > 0.75:
				continue
			var hin := _hin(r, s)
			if sp.am_boden and sp.tempo.dot(hin) < 0.5: # quer darüber laufen darf man
				continue
			_fahrt = [r, s, clampf(sp.tempo.dot(hin), TEMPO.x, TEMPO.y)]
			r.zittert = 1.0
			Klang.spiele("schlamm_eintauchen", sp.ort, 1.5, 0.6)
			break
		if _fahrt.is_empty():
			return false
	var r: Rutsche = _fahrt[0]
	var hin := _hin(r, _fahrt[1])
	_fahrt[2] = clampf(float(_fahrt[2]) + (-hin.y * 22.0 + 3.0) * dt, TEMPO.x, TEMPO.y)
	_fahrt[1] = float(_fahrt[1]) + float(_fahrt[2]) * dt
	var lang := r.bahn.get_baked_length()
	var p := r.bahn.sample_baked(minf(_fahrt[1], lang))
	sp.ort = p + Vector3.UP * 0.05
	sp.tempo = hin * float(_fahrt[2])
	sp.am_boden = true
	sp.rutscht = true
	if sp.steuerung.springen or _fahrt[1] >= lang:
		var v := hin * float(_fahrt[2])
		sp.rutscht = false
		sp.schleudern(Vector3(v.x, maxf(v.y, 0.0) + (7.0 if sp.steuerung.springen else 3.5), v.z))
		Klang.spiele("plopp", sp.ort)
		r.zittert = 1.0
		_fahrt.clear()
		_pause = 0.8
	return true

static func _hin(r: Rutsche, s: float) -> Vector3:
	var lang := r.bahn.get_baked_length()
	return (r.bahn.sample_baked(minf(s + 0.35, lang)) - r.bahn.sample_baked(maxf(minf(s, lang) - 0.35, 0.0))).normalized()

func _process(dt: float) -> void:
	for r in liste:
		r.alter += dt
		r.zittert = move_toward(r.zittert, 0.0, dt * 0.8)
		r.netz.set_instance_shader_parameter("da", clampf(r.alter / WAECHST_S, 0.0, 1.0))
		r.netz.set_instance_shader_parameter("zittert", r.zittert)
		r.netz.position.y = welt.gelaende.versatz(r.von.x, r.von.z)
	_takt -= dt
	if _takt <= 0.0 and Spiel.bin_gastgeber():
		_takt = TAKT_S
		for r in liste:
			if r.alter > WAECHST_S:
				_mitnehmen(r)

## Loses in der Rinne gleitet mit, folgt der Höhe der Bahn und fliegt am Ende im Bogen weiter.
func _mitnehmen(r: Rutsche) -> void:
	var feld := welt.fusselfeld
	var lang := r.bahn.get_baked_length()
	var s := 0.0
	var schon := {}
	while s < lang:
		var p := r.bahn.sample_baked(s)
		for i in feld.im_kegel(p, Vector3.UP, 1.5, -1.0, 1.5):
			if schon.has(i) or schon.size() > 90:
				continue
			schon[i] = true
			var o := feld.ort_von(i)
			var weg := r.bahn.get_closest_offset(o)
			var q := r.bahn.sample_baked(weg)
			if o.distance_to(q) > GREIFT:
				continue
			var soll := _hin(r, weg) * 11.0 + (q + Vector3.UP * 0.25 - o) * 7.0
			if weg > lang - 0.7:
				soll += Vector3.UP * 2.0
			feld.zupfen(i, (soll - feld.tempo_von(i)) * 0.8 + Vector3.UP * Fusselfeld.SCHWERKRAFT * TAKT_S * 0.5)
		s += 2.2
