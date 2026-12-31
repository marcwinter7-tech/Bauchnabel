class_name Fusseljunge
extends Node3D
## Die Jungen des Urfussels: lösen sich aus seinem Fell, sammeln Loses und bringen es Papa zurück.
## Saugt man eines ein, kommt es als zufriedene Kugel hinten wieder heraus und reist ab dann mit.
## Der Gastgeber sagt, wohin sie laufen. Laufen lässt sie jeder selbst.

enum Z {SPRINGT, SUCHT, TRAEGT, KLEBT}

const HOECHSTENS_MIT := 8             # so viele reisen mit jedem Spieler
const FANG_WEIT := 1.15               # Reichweite des Saugers mal das
const GREIFT := 1.6                   # in diesem Umkreis nimmt es Loses auf
const HAENDE_S := 14.0                # findet es so lange nichts, geht es ohne nach Hause

class Kind:
	var nr := 0
	var n: Node3D
	var ap: AnimationPlayer
	var ort := Vector3.ZERO
	var v := Vector3.ZERO
	var ziel := Vector3.ZERO
	var zustand := Z.SPRINGT
	var uhr := 0.0
	var menge := 0.0
	var wert := 0.0
	var ball: MeshInstance3D

var welt: Welt
var nest: Urfusselnest
var liste: Array[Kind] = []
var mit: Dictionary = {}              # Profil -> Zahl der mitgereisten
var angekommen := 0
var gefangen := 0
var _mitgereist: Dictionary = {}      # Spieler -> Array[Kind]
var _uhr := 6.0
var _nummer := 0
var _quiek := 0.0
var _gefragt: Dictionary = {}

func _zahlen() -> Dictionary:
	return Urnest.zahlen(Spiel.bal)["junge"]

func aufbauen(w: Welt, n: Urfusselnest, d: Dictionary) -> void:
	welt = w
	nest = n
	for profil: String in d.get("mit", {}):
		mit[profil] = int(d["mit"][profil])

func packen() -> Dictionary:
	return {"mit": mit.duplicate()}

func _neu() -> Kind:
	var i := Kind.new()
	i.n = Modelle.laden("fusseljunges")
	add_child(i.n)
	i.ap = i.n.find_child("AnimationPlayer", true, false)
	for a in ["laufen", "tragen", "kuscheln", "sitzen"]:
		i.ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return i

# ---------- Gastgeber ----------

func _losschicken(dt: float) -> void:
	_uhr -= dt
	var keins := mit.is_empty() and liste.is_empty()
	if _uhr > 0.0 or nest.akt >= Urnest.KLEIN or nest.akt > Urnest.SCHLAEFT and not keins or not nest._jemand_da() or nest.tut != Urfusselnest.E.NICHTS:
		return
	_uhr = float(_zahlen()["alle_s"])
	var a: Array = _zahlen()["anzahl"]
	var n := mini(randi_range(int(a[0]), int(a[1])), int(_zahlen()["gleichzeitig"]) - liste.size())
	if n > 0:
		_kommen.rpc(_nummer, n, randi())
		_nummer += n

@rpc("authority", "call_local", "reliable")
func _kommen(ab: int, n: int, saat: int) -> void:
	var z := RandomNumberGenerator.new()
	z.seed = saat
	for k in n:
		var i := _neu()
		i.nr = ab + k
		var w := z.randf() * TAU
		var r := nest.figur.radius()
		i.ort = nest.figur.ort + Vector3(sin(w) * r * 0.9, nest.figur.gross * z.randf_range(0.25, 0.5), cos(w) * r * 0.9)
		i.v = Vector3(sin(w), 0, cos(w)) * z.randf_range(2.5, 4.5) + Vector3.UP * z.randf_range(2.0, 4.0)
		i.ap.play("laufen")
		liste.append(i)
		Klang.spiele("junges", i.ort, z.randf_range(0.95, 1.15), 0.8)
	_nummer = maxi(_nummer, ab + n)

func _von(nr: int) -> Kind:
	for i in liste:
		if i.nr == nr:
			return i
	return null

## Wohin als Nächstes? Zum nächsten losen Teil, das nicht direkt vor Papas Füßen liegt.
func _suchen(i: Kind) -> void:
	var best := Vector3.INF
	var weit := INF
	for p: Array in _stichprobe():
		var o: Vector3 = p[0]
		var d := o.distance_to(i.ort)
		if d < weit and Vector2(o.x, o.z).length() > nest.figur.radius() + 1.5:
			weit = d
			best = o
	if best == Vector3.INF:
		var a := randf() * TAU
		best = Vector3(sin(a), 0, cos(a)) * randf_range(8.0, 13.0)
	_schicken.rpc(i.nr, Z.SUCHT, best)

func _stichprobe() -> Array:
	var feld := welt.fusselfeld
	var l := []
	for q in 160:
		var k := randi() % Fusselfeld.MAX
		if feld._z[k] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.DECKE] and feld._ort[k].y < Urfusselnest.GRUND + 9.0:
			l.append([feld._ort[k]])
	return l

@rpc("authority", "call_local", "reliable")
func _schicken(nr: int, was: int, ziel: Vector3) -> void:
	var i := _von(nr)
	if i:
		i.zustand = was as Z
		i.ziel = ziel
		i.uhr = 0.0

## Es hat etwas gefunden: Die Teile verschwinden bei allen und liegen jetzt als Bündel über seinem Kopf.
@rpc("authority", "call_local", "reliable")
func _aufheben(nr: int, kennungen: PackedInt64Array, menge: float, wert: float) -> void:
	var feld := welt.fusselfeld
	for k in kennungen:
		var j: int = feld._nach_schl.get(k, -1)
		if j >= 0:
			if feld._z[j] == Fusselfeld.Z.DECKE:
				feld._wer_saugt = 0
				feld.decke.genommen(j)
			feld._entfernen(j)
	var i := _von(nr)
	if i == null:
		return
	i.menge = menge
	i.wert = wert
	i.zustand = Z.TRAEGT
	i.uhr = 0.0
	Nachlauf.spiele(i.ap, "tragen", 0.15)
	i.ball = MeshInstance3D.new()
	i.ball.mesh = Thema.fuer(10).sorten[nr % 5].netz(1)
	var mm := MultiMesh.new() # die Fusselfarbe kommt je Stück, das geht nur so
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = i.ball.mesh
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * 0.62), Vector3.UP * 0.2))
	mm.set_instance_color(0, Thema.FELLTON[nr % 4])
	i.ball.mesh = null
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Look.material("fussel")
	i.ball.add_child(mi)
	(i.n.find_child("Traegt", true, false) as Node3D).add_child(i.ball)
	Klang.spiele("junges", i.ort, 1.2, 0.7)

func _greifen(i: Kind) -> void:
	var feld := welt.fusselfeld
	var kennungen := PackedInt64Array()
	var menge := 0.0
	var wert := 0.0
	for k in feld.im_kegel(i.ort + Vector3.UP * 0.4, Vector3.FORWARD, GREIFT, -1.0):
		if kennungen.size() >= int(_zahlen()["traegt_teile"]):
			break
		if feld._z[k] in [Fusselfeld.Z.LIEGT, Fusselfeld.Z.DECKE] and Tank.schicht_von(feld._art[k]) == 10 and feld._menge[k] < Spiel.bal.flocke(10) * 8.0:
			kennungen.append(feld.kennung(k))
			menge += feld._menge[k]
			wert += feld._wert[k]
	if not kennungen.is_empty():
		_aufheben.rpc(i.nr, kennungen, menge, wert)
	elif i.uhr > HAENDE_S:
		_schicken.rpc(i.nr, Z.TRAEGT, Vector3.ZERO)
	else:
		_suchen(i)

## Zu Hause: Es klebt sein Bündel wieder an, und es liegt wieder lose am Nest. Der Fortschritt sinkt dadurch nie.
@rpc("authority", "call_local", "reliable")
func _kleben(nr: int, kennung: int) -> void:
	var i := _von(nr)
	if i == null:
		return
	i.zustand = Z.KLEBT
	i.uhr = 0.0
	Nachlauf.spiele(i.ap, "ankleben", 0.1)
	angekommen += 1
	if i.menge > 0.0:
		var hin := (i.ort - nest.figur.ort) * Vector3(1, 0, 1)
		hin = hin.normalized() if hin.length() > 0.1 else Vector3.BACK
		welt.fusselfeld.anlegen(i.ort + Vector3.UP * 0.8, hin * 3.0 + Vector3.UP * 3.0, i.menge, i.wert, Thema.FELLTON[nr % 4], Tank.art_fuer(0, 10), kennung)
	i.menge = 0.0
	if i.ball:
		i.ball.queue_free()
		i.ball = null

# ---------- Einsaugen ----------

func _fangen() -> void:
	var s := welt.ich
	if not s.saugen.an or s.saugen.anlauf < 0.5:
		return
	var weit := Spiel.wert("saug_reichweite") * FANG_WEIT
	var c := cos(deg_to_rad(minf(Spiel.wert("saug_winkel_grad"), 75.0)))
	for i in liste:
		var d := i.ort + Vector3.UP * 0.3 - s.auge()
		if i.zustand != Z.KLEBT and d.length() < weit and d.normalized().dot(s.blick()) > c and not _gefragt.has(i.nr):
			_gefragt[i.nr] = true
			_will.rpc_id(1, i.nr)
			return

@rpc("any_peer", "call_local", "reliable")
func _will(nr: int) -> void:
	if Spiel.bin_gastgeber() and _von(nr):
		_geschluckt.rpc(nr, welt._absender(), welt.fusselfeld.kennungen_holen(1))

@rpc("authority", "call_local", "reliable")
func _geschluckt(nr: int, wer: int, kennung: int) -> void:
	var i := _von(nr)
	var s: Spieler = welt.spieler.get(wer)
	if i == null or s == null:
		return
	liste.erase(i)
	gefangen += 1
	if i.menge > 0.0: # sein Bündel lässt es fallen
		welt.fusselfeld.anlegen(i.ort + Vector3.UP * 0.6, Vector3.UP * 3.0, i.menge, i.wert, Thema.FELLTON[nr % 4], Tank.art_fuer(0, 10), kennung)
	if i.ball:
		i.ball.queue_free()
		i.ball = null
	Klang.spiele("junges_plopp", s.ort + Vector3.UP, 1.0)
	if s.lokal:
		s.ansicht.rueckstoss(Vector3(0, 0.3, 1.2), Vector3(0.8, 0, 0))
	var profil := Spiel.profil_von(wer)
	var n := int(mit.get(profil, 0))
	if n >= HOECHSTENS_MIT: # hinten heraus und zurück zu Papa
		i.n.queue_free()
		welt.effekte.zeigen("flusen", s.ort + Vector3.UP * 0.8)
		return
	mit[profil] = n + 1
	i.ort = s.ort - Vector3(-sin(s.gier), 0, -cos(s.gier)) * 0.7 + Vector3.UP * 1.1
	i.v = -Vector3(-sin(s.gier), 0, -cos(s.gier)) * 2.0 + Vector3.UP * 3.0
	i.ap.play("plopp")
	i.ap.queue("sitzen")
	if not _mitgereist.has(wer):
		_mitgereist[wer] = []
	(_mitgereist[wer] as Array).append(i)
	if n == 0 and s.lokal:
		welt.hinweis.emit("Plopp! Es kommt hinten wieder heraus, und es mag dich. Es reist jetzt mit.")

# ---------- Bewegung ----------

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_quiek -= dt
	if Spiel.bin_gastgeber() and Spiel.laeuft:
		_losschicken(dt)
	_fangen()
	for q in range(liste.size() - 1, -1, -1):
		var i := liste[q]
		i.uhr += dt
		match i.zustand:
			Z.SPRINGT:
				if _fallen(i, dt) and Spiel.bin_gastgeber():
					_suchen(i)
			Z.SUCHT:
				if _laufen(i, i.ziel, dt) < 0.7 and Spiel.bin_gastgeber():
					_greifen(i)
			Z.TRAEGT:
				if _laufen(i, nest.figur.ort, dt) < nest.figur.radius() + 0.7 and Spiel.bin_gastgeber():
					_kleben.rpc(i.nr, welt.fusselfeld.kennungen_holen(1))
			Z.KLEBT:
				if i.uhr > 0.6:
					i.n.queue_free()
					liste.remove_at(q)
					_gefragt.erase(i.nr)
					continue
		_zeigen(i)
	_mitreisen(dt)

func _fallen(i: Kind, dt: float) -> bool:
	i.v.y -= 13.0 * dt
	i.ort += i.v * dt
	var h := welt.gelaende.hoehe(i.ort.x, i.ort.z)
	if i.ort.y <= h:
		i.ort.y = h
		return true
	return false

func _laufen(i: Kind, ziel: Vector3, dt: float) -> float:
	var hin := (ziel - i.ort) * Vector3(1, 0, 1)
	var weit := hin.length()
	if weit > 0.05:
		var v := hin / weit * float(_zahlen()["tempo_m_s"]) * (0.75 if i.zustand == Z.TRAEGT else 1.0)
		i.v = i.v.lerp(v.rotated(Vector3.UP, 0.3 * sin(i.uhr * 3.0 + i.nr)), 1.0 - exp(-dt * 6.0))
	var neu := i.ort + i.v * Vector3(1, 0, 1) * dt
	neu = welt.schichtwelt.trichter.hindernis_weg(neu, 0.3)
	neu.y = welt.gelaende.hoehe(neu.x, neu.z)
	i.ort = neu
	if _quiek <= 0.0 and i.ort.distance_to(welt.ich.ort) < 9.0:
		_quiek = randf_range(0.7, 2.2)
		Klang.spiele("junges", i.ort, randf_range(0.95, 1.2), 0.5)
	return weit

func _zeigen(i: Kind) -> void:
	var gier := atan2(i.v.x, i.v.z) if Vector2(i.v.x, i.v.z).length() > 0.2 else i.n.rotation.y
	i.n.position = i.ort + Vector3.UP * welt.gelaende.versatz(i.ort.x, i.ort.z)
	i.n.rotation.y = lerp_angle(i.n.rotation.y, gier, 0.2)

## Zahl der Jungen, die mit irgendwem reisen
func alle_mit() -> int:
	var n := 0
	for p: String in mit:
		n += int(mit[p])
	return n

## Sie sitzen am Bein und hüpfen hinterher.
func _mitreisen(dt: float) -> void:
	for wer: int in welt.spieler:
		var s: Spieler = welt.spieler[wer]
		var soll := int(mit.get(Spiel.profil_von(wer), 0))
		if soll > 0 and not _mitgereist.has(wer):
			_mitgereist[wer] = []
		var l: Array = _mitgereist.get(wer, [])
		while l.size() < soll: # nach dem Laden
			var i := _neu()
			i.ort = s.ort
			i.ap.play("sitzen")
			l.append(i)
		for k in l.size():
			var i: Kind = l[k]
			var a := s.gier + PI + (k - (l.size() - 1) * 0.5) * 0.55
			var platz := s.ort + Vector3(-sin(a), 0, -cos(a)) * (0.75 + 0.18 * (k % 2))
			_huepfen(i, platz, dt)
	for wer: int in _mitgereist.keys():
		if not welt.spieler.has(wer):
			for i: Kind in _mitgereist[wer]:
				i.n.queue_free()
			_mitgereist.erase(wer)

func _huepfen(i: Kind, platz: Vector3, dt: float) -> void:
	var hin := (platz - i.ort) * Vector3(1, 0, 1)
	var h := welt.gelaende.hoehe(i.ort.x, i.ort.z)
	if hin.length() > 14.0 or absf(platz.y - i.ort.y) > 6.0:
		i.ort = platz
		i.v = Vector3.ZERO
	var unten := i.ort.y <= h + 0.02
	if unten:
		i.ort.y = h
		if hin.length() > 0.5:
			var v := hin.normalized() * minf(hin.length() * 2.6, 9.5)
			i.v = Vector3(v.x, 2.6, v.z)
			if i.ap.current_animation != "laufen":
				Nachlauf.spiele(i.ap, "laufen", 0.1)
			if randf() < 0.04:
				Klang.spiele("junges", i.ort, randf_range(1.1, 1.3), 0.4)
		else:
			i.v = Vector3.ZERO
			if i.ap.current_animation in ["laufen", ""]:
				Nachlauf.spiele(i.ap, "sitzen", 0.2)
	i.v.y -= 15.0 * dt
	i.ort += i.v * dt
	i.ort.y = maxf(i.ort.y, welt.gelaende.hoehe(i.ort.x, i.ort.z))
	_zeigen(i)
