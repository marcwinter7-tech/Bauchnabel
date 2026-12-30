class_name Spiegelwerk
extends Node3D
## Die Taschenspiegel der Schicht 9: wo sie stehen, wohin sie zeigen, wer sie gerade dreht. Der Gastgeber vergibt Nummern und zählt mit.

const AUF := 0.97                     # Mitte des Glases über dem Fuß
const VOR := 0.74                     # der Fuß steht so weit vor dem Glas
const STANGE := 4.2                   # so hoch schiebt sich der Fuß höchstens aus, um einen Strahl zu fangen
const ZU_S := 1.6

class Ding:
	var nr := 0
	var profil := ""
	var fuss := Vector3.ZERO
	var auf := Vector3.UP
	var hoch := 0.0
	var kristall := -1                # klebt an diesem Kristall
	var bild: Node3D
	var glas: Node3D
	var stange: MeshInstance3D
	var ap: AnimationPlayer
	var ein := Vector3.ZERO           # von dort kommt gerade Licht (Richtung des Strahls)
	var ein_uhr := 0.0
	var halter := 0                   # wer ihn dreht
	var halter_uhr := 0.0
	var zu := 0.0                     # klappt kurz zu, wenn ein Kristall darauf fällt
	var rastet := -1                  # auf diesen Kristall ist er eingerastet
	var r := Salzkristalle.Spiegel.new()

var werk: Lichtwerk
var dinge: Dictionary = {}            # Nummer -> Ding
var frisch := -1                      # eben selbst gesetzt
var _nr := 0
var _sende_uhr := 0.0
var _z: Dictionary
var _prueft := 0.0

func aufbauen(w: Lichtwerk, gesichert: Array) -> void:
	werk = w
	_z = Salzkristalle.zahlen(Spiel.bal)["spiegel"]
	_auflegen(gesichert)
	werk.kristalle().zersprungen.connect(_faellt)

func packen() -> Array:
	var l := []
	for d: Ding in dinge.values():
		l.append([d.nr, d.profil, Lichtwerk._l(d.fuss), Lichtwerk._l(d.auf), snappedf(d.hoch, 0.001), Lichtwerk._l(d.r.normale), d.kristall])
	return l

func auspacken(l: Array) -> void:
	for nr: int in dinge.keys():
		_entfernen(nr)
	_auflegen(l)

func _auflegen(l: Array) -> void:
	for a: Array in l:
		_dazu(int(a[0]), str(a[1]), Lichtwerk._v(a[2]), Lichtwerk._v(a[3]), float(a[4]), Lichtwerk._v(a[5]), int(a[6]))

## So sehen die Strahlen die Spiegel
func liste() -> Array[Salzkristalle.Spiegel]:
	var l: Array[Salzkristalle.Spiegel] = []
	for d: Ding in dinge.values():
		if d.zu <= 0.0:
			l.append(d.r)
	l.append_array(werk.milben.spiegel())
	if werk.welt.schichtwelt.muehlen:
		l.append_array(werk.welt.schichtwelt.muehlen.spiegel())
	if werk.welt.schichtwelt.schnitt:
		l.append_array(werk.welt.schichtwelt.schnitt.spiegel())
	return l

## Nach jeder Rechnung: Welcher Spiegel hat gerade Licht, und woher?
func beschienen(ps: Array[Lichtwerk.Pointer]) -> void:
	for p in ps:
		for nr: int in p.lauf.spiegel:
			if dinge.has(nr):
				dinge[nr].ein = p.lauf.spiegel[nr]
				dinge[nr].ein_uhr = 1.0

# ---------- Setzen ----------

## Wohin ein neuer Spiegel käme: {fuss, auf, hoch, kristall}. Läuft in der Nähe ein Strahl vorbei, fängt er ihn. Leer = zu weit weg.
func stelle(auge: Vector3, blick: Vector3, weit: float) -> Dictionary:
	var k := werk.kristalle()
	var g := werk.welt.gelaende
	var ende := Salzkristalle.ende(auge, blick, 60.0)
	var t := Salzkristalle.trifft(k.raum, auge, blick, ende)
	var fang := _strahl_nah(auge, blick, minf(weit, float(t[0])))
	if fang != Vector3.INF:
		var b := g.hoehe(fang.x, fang.z)
		if fang.y - b > 0.3 and fang.y - b < STANGE + AUF and not k.im_weg(Vector3(fang.x, b, fang.z), 0.5):
			return {"fuss": Vector3(fang.x, b, fang.z), "auf": Vector3.UP, "hoch": maxf(0.0, fang.y - b - AUF), "kristall": -1}
	if float(t[0]) > weit + 4.0:
		return {}
	var p := auge + blick * float(t[0])
	if int(t[1]) >= 0:
		var q: int = t[1]
		var weg := Vector3(p.x - k.raum.mitte[q].x, 0, p.z - k.raum.mitte[q].z)
		var n := weg.normalized() if weg.length() > 0.05 else -Vector3(blick.x, 0, blick.z).normalized()
		return {"fuss": p, "auf": n, "hoch": 0.0, "kristall": q}
	if Vector2(p.x, p.z).length() > Salzkristalle.WAND_M - 1.2 and p.y > g.hoehe(p.x, p.z) + 0.7:
		return {"fuss": p, "auf": -Vector3(p.x, 0, p.z).normalized(), "hoch": 0.0, "kristall": -1}
	if p.y > g.hoehe(p.x, p.z) + 3.0:
		return {}
	return {"fuss": Vector3(p.x, g.hoehe(p.x, p.z), p.z), "auf": Vector3.UP, "hoch": 0.0, "kristall": -1}

## Der Punkt auf einem Strahl, den man fast genau ansieht
func _strahl_nah(auge: Vector3, blick: Vector3, weit: float) -> Vector3:
	var best := Vector3.INF
	var note := 0.09
	for p in werk.alle():
		if p.lauf == null:
			continue
		for s: Array in p.lauf.stuecke:
			var ab: PackedVector3Array = Geometry3D.get_closest_points_between_segments(s[0], s[1], auge, auge + blick * weit)
			var d := auge.distance_to(ab[1])
			var w := ab[0].distance_to(ab[1]) / maxf(d, 1.0)
			if w < note and d > 1.5 and ab[0].distance_to(s[0]) > 1.0 and ab[0].distance_to(s[1]) > 0.8:
				note = w
				best = ab[0]
	return best

func setzen(o: Dictionary) -> void:
	frisch = -1
	_setzen.rpc_id(1, o["fuss"], o["auf"], o["hoch"], o["kristall"])

@rpc("any_peer", "call_local", "reliable")
func _setzen(fuss: Vector3, auf: Vector3, hoch: float, kristall: int) -> void:
	if not Spiel.bin_gastgeber() or not Spiel.frei("spiegel") or not (fuss.is_finite() and auf.is_finite() and is_finite(hoch)):
		return
	var wer := werk.welt._absender()
	var profil := Spiel.profil_von(wer)
	var meine: Array[int] = []
	for nr: int in dinge:
		if dinge[nr].profil == profil:
			meine.append(nr)
	if meine.size() >= int(_z["je_spieler"]): # sein ältester kommt hierher
		meine.sort()
		_weg.rpc(meine[0])
	elif dinge.size() >= int(_z["hoechstens"]):
		_voll.rpc_id(wer)
		return
	_nr += 1
	var s: Spieler = werk.welt.spieler.get(wer)
	var hin := -s.blick() if s else auf
	_neu.rpc(_nr, profil, fuss, auf.normalized(), clampf(hoch, 0.0, STANGE), hin, kristall)

@rpc("authority", "call_local", "reliable")
func _voll() -> void:
	werk.welt.hinweis.emit("Acht Spiegel stehen schon. Nimm mit der rechten Maustaste einen zurück.")

@rpc("authority", "call_local", "reliable")
func _neu(nr: int, profil: String, fuss: Vector3, auf: Vector3, hoch: float, normale: Vector3, kristall: int) -> void:
	_dazu(nr, profil, fuss, auf, hoch, normale, kristall)
	Klang.spiele("spiegel_setzt", fuss)
	if profil == Spiel.profil:
		frisch = nr

func _dazu(nr: int, profil: String, fuss: Vector3, auf: Vector3, hoch: float, normale: Vector3, kristall: int) -> void:
	var d := Ding.new()
	d.nr = nr
	_nr = maxi(_nr, nr)
	d.profil = profil
	d.fuss = fuss
	d.auf = auf
	d.hoch = hoch
	d.kristall = kristall
	d.r.id = nr
	d.r.radius = float(_z["radius_m"])
	d.r.normale = normale.normalized()
	d.bild = Node3D.new()
	add_child(d.bild)
	var m := Modelle.laden("taschenspiegel_welt")
	m.position.z = VOR
	d.bild.add_child(m)
	d.glas = m.find_child("Glas", true, false)
	d.ap = m.find_child("AnimationPlayer", true, false)
	if hoch > 0.02:
		d.stange = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.05
		c.height = hoch
		c.radial_segments = 10
		d.stange.mesh = c
		d.stange.material_override = Look.stoff("Messing")
		add_child(d.stange)
	dinge[nr] = d
	d.ap.play("setzen")
	_stellen(d)

func _stellen(d: Ding) -> void:
	var o := d.fuss + d.auf * d.hoch
	d.r.mitte = o + d.auf * AUF
	# Der Fuß dreht sich mit, das Glas kippt genau in seine Richtung
	var vor := d.r.normale - d.auf * d.r.normale.dot(d.auf)
	if vor.length() < 0.08:
		vor = d.bild.basis.z if d.bild.basis.z.length() > 0.5 else d.auf.cross(Vector3(0.3, 0.1, 0.9))
		vor -= d.auf * vor.dot(d.auf)
	vor = vor.normalized()
	d.bild.transform = Transform3D(Basis(d.auf.cross(vor), d.auf, vor), o)
	if d.stange:
		var s := d.bild.transform * Vector3(0, 0, VOR)
		d.stange.transform = Transform3D(Basis.IDENTITY, s - Vector3.UP * d.hoch * 0.5)
	_glas_drehen(d)

func _glas_drehen(d: Ding) -> void:
	var n := d.r.normale
	var x := d.auf.cross(n)
	x = x.normalized() if x.length() > 0.05 else d.bild.global_basis.x.normalized()
	d.glas.global_basis = Basis(x, n.cross(x), n)

# ---------- Drehen ----------

func im_blick(auge: Vector3, blick: Vector3, weit: float) -> int:
	var best := -1
	var note := weit
	for d: Ding in dinge.values():
		var ab := d.r.mitte - auge
		var t := ab.dot(blick)
		if t > 0.3 and t < note and (ab - blick * t).length() < 0.95:
			note = t
			best = d.nr
	return best

## Wer zuerst zugreift, hält ihn.
func greifen(nr: int) -> bool:
	var d: Ding = dinge.get(nr)
	if d == null or d.halter_uhr > 0.0 and d.halter != werk.welt.ich.id:
		return false
	d.halter = werk.welt.ich.id
	d.halter_uhr = 0.6
	d.rastet = -1
	return true

## Dreht den Spiegel so, dass das Licht dorthin fällt, wohin man schaut. Fast richtig rastet ein. false = weg
func dreht(nr: int, auge: Vector3, blick: Vector3, dt: float) -> bool:
	var d: Ding = dinge.get(nr)
	if d == null or d.halter != werk.welt.ich.id:
		return false
	d.halter_uhr = 0.6
	var k := werk.kristalle()
	var t := Salzkristalle.trifft(k.raum, auge, blick, Salzkristalle.ende(auge, blick, 45.0))
	var ziel := auge + blick * float(t[0])
	if ziel.distance_to(d.r.mitte) < 1.6: # er schaut noch auf den Spiegel selbst
		return true
	var hin := (ziel - d.r.mitte).normalized()
	var rastet := -1
	var nah := deg_to_rad(float(_z["rastet_grad"]))
	for q in k.raum.fuss.size():
		if k.raum.hoch[q] > 0.05 and q != d.kristall:
			var zu := (Salzkristalle._punkt(k.raum, q, 0) - d.r.mitte).normalized()
			if zu.angle_to(hin) < nah:
				nah = zu.angle_to(hin)
				rastet = q
				hin = zu
	if rastet >= 0 and rastet != d.rastet:
		Klang.spiele("spiegel_rastet", d.r.mitte, 1.0, 0.8)
		d.ap.play("einrasten")
	d.rastet = rastet
	var n := (hin - d.ein).normalized() if d.ein != Vector3.ZERO and (hin - d.ein).length() > 0.05 else hin
	if n.dot(d.auf) < -0.35: # nicht in den Boden hinein
		n = (n - d.auf * (n.dot(d.auf) + 0.35)).normalized()
	var war := d.r.normale
	d.r.normale = d.r.normale.slerp(n, 1.0 - exp(-dt * 14.0)).normalized() if war.dot(n) > -0.98 else n
	_dreh_laut = maxf(_dreh_laut, clampf(war.angle_to(d.r.normale) / maxf(dt, 0.001) * 0.6, 0.0, 1.0))
	_stellen(d)
	_sende_uhr -= dt
	if Netz.verbunden and _sende_uhr <= 0.0:
		_sende_uhr = 0.1
		_gedreht.rpc(nr, d.r.normale)
	return true

func loslassen(nr: int) -> void:
	var d: Ding = dinge.get(nr)
	if d and d.halter == werk.welt.ich.id:
		d.halter_uhr = 0.0
		if Netz.verbunden:
			_steht.rpc(nr, d.r.normale)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _gedreht(nr: int, n: Vector3) -> void:
	var d: Ding = dinge.get(nr)
	var wer := multiplayer.get_remote_sender_id()
	if d and n.is_finite() and n.length_squared() > 0.5 and (d.halter == wer or d.halter_uhr <= 0.0):
		d.halter = wer
		d.halter_uhr = 0.6
		d.r.normale = n.normalized()
		_stellen(d)

@rpc("any_peer", "call_remote", "reliable")
func _steht(nr: int, n: Vector3) -> void:
	var d: Ding = dinge.get(nr)
	if d and n.is_finite() and n.length_squared() > 0.5 and (d.halter == multiplayer.get_remote_sender_id() or d.halter_uhr <= 0.0):
		d.halter_uhr = 0.0
		d.r.normale = n.normalized()
		_stellen(d)

# ---------- Zurücknehmen, umfallen ----------

func nehmen(nr: int) -> void:
	_nehmen.rpc_id(1, nr)

@rpc("any_peer", "call_local", "reliable")
func _nehmen(nr: int) -> void:
	if Spiel.bin_gastgeber() and dinge.has(nr):
		_weg.rpc(nr)

@rpc("authority", "call_local", "reliable")
func _weg(nr: int) -> void:
	if dinge.has(nr):
		Klang.spiele("spiegel_setzt", dinge[nr].fuss, 1.3, 0.7)
		_entfernen(nr)

func _entfernen(nr: int) -> void:
	var d: Ding = dinge[nr]
	d.bild.queue_free()
	if d.stange:
		d.stange.queue_free()
	dinge.erase(nr)

func mitspieler_weg(id: int) -> void: # seine Spiegel bleiben stehen und gehören dann allen
	for d: Ding in dinge.values():
		if d.profil == Spiel.profil_von(id):
			d.profil = ""

## Ein Stück Kristall landet daneben: Der Spiegel klappt zu und danach wieder auf.
func _faellt(_k: int, o: Vector3) -> void:
	for d: Ding in dinge.values():
		if Vector2(d.r.mitte.x - o.x, d.r.mitte.z - o.z).length() < 2.6 and d.zu <= 0.0:
			d.zu = ZU_S
			d.ap.play_backwards("setzen")

var _dreh_laut := 0.0

func _process(dt: float) -> void:
	Klang.schleife("spiegel_dreht", _dreh_laut * 0.5, 0.9 + 0.3 * _dreh_laut)
	_dreh_laut = move_toward(_dreh_laut, 0.0, dt * 3.0)
	for d: Ding in dinge.values():
		d.halter_uhr = maxf(0.0, d.halter_uhr - dt)
		d.ein_uhr -= dt
		if d.ein_uhr <= 0.0 and d.halter_uhr <= 0.0:
			d.ein = Vector3.ZERO
		if d.zu > 0.0:
			d.zu -= dt
			if d.zu <= 0.0:
				d.ap.play("setzen")
				_stellen(d)
		elif not d.ap.is_playing():
			_glas_drehen(d)
	_prueft -= dt
	if _prueft <= 0.0 and Spiel.bin_gastgeber():
		_prueft = 0.5
		var k := werk.kristalle()
		for d: Ding in dinge.values():
			if d.kristall >= 0 and d.kristall < k.liste.size() and d.fuss.y > k.raum.fuss[d.kristall].y + k.raum.hoch[d.kristall] - 0.2:
				_rutscht_ab.rpc(d.nr)

## Der Kristall, an dem er klebte, ist weg: Er sinkt auf den Boden und steht dort weiter.
@rpc("authority", "call_local", "reliable")
func _rutscht_ab(nr: int) -> void:
	var d: Ding = dinge.get(nr)
	if d:
		var o := d.fuss + d.auf * 0.5
		d.fuss = Vector3(o.x, werk.welt.gelaende.hoehe(o.x, o.z), o.z)
		d.auf = Vector3.UP
		d.kristall = -1
		if d.r.normale.y < -0.2:
			d.r.normale = Vector3(d.r.normale.x, 0.0, d.r.normale.z + 0.001).normalized()
		_stellen(d)
		Klang.spiele("spiegel_setzt", d.fuss)
